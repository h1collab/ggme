"""Fetch and downsize the CC0 Harper rig for Last Ferry's short opening."""
from hashlib import sha256
import io
import json
from pathlib import Path
import struct
import sys
from urllib.request import Request, urlopen
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "ferry/actor/harbor-clerk.glb"
SOURCE = (
    "https://files.innerscene.com/library/locomotion-collection-harper-3d-person-animated-797e1e2a/"
    "9f8c001a7561fb4ad2e7/locomotion-collection-harper-3d-person-animated.glb"
)
SHA256 = "90c1d54e35b2ee91f337fa7a5fdc3e49fc7b3798525d1aaf43f06644c12e6fc7"
CLIPS = {"Idle_Standing", "Walk_Relaxed"}

def options(data):
    assert sha256(data).hexdigest() == SHA256, "Harper source did not match the pinned CC0 model"
    magic, version, total, jsize, kind = struct.unpack_from("<4sIII4s", data)
    assert magic == b"glTF" and version == 2 and total == len(data) and kind == b"JSON"
    d = json.loads(data[20:20 + jsize])
    binary = memoryview(data)[28 + jsize:]
    d["animations"] = [a for a in d["animations"] if a.get("name") in CLIPS]
    assert {a["name"] for a in d["animations"]} == CLIPS and len(d["skins"][0]["joints"]) >= 50
    assert d["meshes"][0]["name"] == "Original held accessory"
    d["meshes"].pop(0)
    for node in d["nodes"]:
        if node.get("mesh") == 0:
            node.pop("mesh")
            node.pop("skin", None)
        elif "mesh" in node:
            node["mesh"] -= 1
    locs = []
    for skin in d["skins"]:
        locs.append((skin, "inverseBindMatrices"))
    for a in d["animations"]:
        for sampler in a["samplers"]:
            locs.extend(((sampler, "input"), (sampler, "output")))
    for m in d["meshes"]:
        for p in m["primitives"]:
            if "indices" in p: locs.append((p, "indices"))
            for attrs in [p["attributes"], *p.get("targets", [])]:
                locs.extend((attrs, key) for key in attrs)
    used = sorted({o[k] for o, k in locs})
    indices = {a: i for i, a in enumerate(used)}
    d["accessors"] = [d["accessors"][a] for a in used]
    for obj, key in locs:
        obj[key] = indices[obj[key]]
    image_views = {i["bufferView"]: i for i in d["images"]}
    used_views = sorted({a["bufferView"] for a in d["accessors"]} | set(image_views))
    views, result = [], bytearray()
    for old in used_views:
        view = d["bufferViews"][old].copy()
        start = view.get("byteOffset", 0)
        payload = binary[start:start + view["byteLength"]]
        if old in image_views:
            info = image_views[old]
            image = Image.open(io.BytesIO(payload))
            name = info.get("name", "").lower()
            max_px = 1024 if ("female_diffuse" in name or "fabric" in name or "elegantsuit" in name) else 512
            image.thumbnail((max_px, max_px), Image.Resampling.LANCZOS)
            alpha = "A" in image.getbands() and image.getchannel("A").getextrema()[0] < 255
            optimized = io.BytesIO()
            if alpha or "normal" in name:
                image.save(optimized, "PNG", optimize=True)
                info["mimeType"] = "image/png"
            else:
                image.convert("RGB").save(optimized, "JPEG", quality=93, optimize=True, subsampling=0)
                info["mimeType"] = "image/jpeg"
            payload = optimized.getvalue()
        result.extend(b"\0" * (-len(result) % 4))
        view["byteOffset"], view["byteLength"] = len(result), len(payload)
        views.append(view)
        result.extend(payload)
    mapping = {a: i for i, a in enumerate(used_views)}
    for item in d["accessors"] + d["images"]:
        item["bufferView"] = mapping[item["bufferView"]]
    d["bufferViews"] = views
    result.extend(b"\0" * (-len(result) % 4))
    d["buffers"][0]["byteLength"] = len(result)
    document = json.dumps(d, separators=(",", ":")).encode()
    document += b" " * (-len(document) % 4)
    size = 28 + len(document) + len(result)
    return struct.pack("<4sIII4s", b"glTF", 2, size, len(document), b"JSON") + document + struct.pack("<I4s", len(result), b"BIN\0") + result

if __name__ == "__main__":
    if len(sys.argv) > 1:
        source = Path(sys.argv[1]).read_bytes()
    else:
        with urlopen(Request(SOURCE, headers={"User-Agent": "LastFerryAssetBuilder/1.0"}), timeout=70) as f:
            source = f.read(32 * 1024 * 1024 + 1)
    DEST.parent.mkdir(parents=True, exist_ok=True)
    result = options(source)
    DEST.write_bytes(result)
    print(f"Packed CC0 Harper skeleton, walk, idle and game textures: {len(result):,} bytes")

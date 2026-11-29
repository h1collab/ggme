"""Install the original CC0 Poly Haven desk model and locked 2K maps."""
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from pathlib import Path
from time import sleep
from urllib.request import Request, urlopen

BASE = "https://dl.polyhaven.org/file/ph-assets/Models/"
ROOT = Path(__file__).resolve().parents[1] / "ferry" / "desk_asset"
ASSET = "metal_office_desk"
PATHS = [
    ("desk.gltf", f"gltf/2k/{ASSET}/{ASSET}_2k.gltf", "4323f2e6cae9abb82146449b45445ee9446068c5a9b2ca23e018503b3b0af035"),
    (f"{ASSET}.bin", f"gltf/8k/{ASSET}/{ASSET}.bin", "65b558f41a75ad4822e31cc2a97eb34ed359199279a6bfbd650deb27cef78767"),
]
for channel, digest in [
    ("arm", "23c94b99aec8c9b105ff4d843ac41f229b0effb97abe921f0f8b506ccfd76952"),
    ("diff", "3f5854edc8a7979ed4576b914c184bda64d7e6ee9969357738703be49118da30"),
    ("nor_gl", "25392e7682c43ca07abbbbe717388b9e6d40bbca663836916204f99ac0378d34"),
]:
    filename = f"{ASSET}_{channel}_2k.jpg"
    PATHS.append((f"textures/{filename}", f"jpg/2k/{ASSET}/{filename}", digest))

def install(item):
    rel, source, digest = item
    out = ROOT / rel
    if out.exists() and sha256(out.read_bytes()).hexdigest() == digest:
        return rel
    for attempt in range(3):
        try:
            with urlopen(Request(BASE + source, headers={"User-Agent":"LastFerryAssetBuilder/1.0"}), timeout=45) as response:
                data = response.read(8 * 1024 * 1024 + 1)
            if sha256(data).hexdigest() != digest:
                raise ValueError(f"Desk asset checksum mismatch: {rel}")
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_bytes(data)
            return rel
        except OSError:
            if attempt == 2:
                raise
            sleep(attempt + 1)

if __name__ == "__main__":
    with ThreadPoolExecutor(max_workers=4) as pool:
        print("Verified desk:", ", ".join(pool.map(install,PATHS)))

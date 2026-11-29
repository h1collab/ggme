"""Build the Level 94 photographic materials from pinned Poly Haven CC0 originals."""
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.request import Request, urlopen
import json
import os
import shutil
import time
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "backrooms/field94_art"
LOCK = ROOT / "tools/backrooms_94_assets.json"

def fetch(record, staging):
    expected = record["sha256"]
    name, url = record["file"], record["url"]
    reuse = os.environ.get("BACKROOMS_94_SOURCE_DIR")
    local = Path(reuse) / name if reuse else None
    for attempt in range(3):
        try:
            if local and local.is_file():
                data = local.read_bytes()
            else:
                req = Request(url, headers={"User-Agent": "BackroomsBelowZero/1.3 (CC0 asset builder)"})
                with urlopen(req, timeout=40) as response:
                    data = response.read(32 * 1024 * 1024)
            if sha256(data).hexdigest() != expected:
                raise ValueError(f"Wrong SHA256: {name}")
            (staging / name).write_bytes(data)
            print("Verified", name, flush=True)
            return
        except (ValueError, OSError):
            if attempt == 2:
                raise
            time.sleep(2 + attempt)

def prepare(staging):
    OUT.mkdir(parents=True, exist_ok=True)
    for name in ("meadow", "meadow_n", "track", "track_n", "siding", "siding_n", "roof", "roof_n"):
        shutil.copyfile(staging / f"{name}.jpg", OUT / f"{name}.jpg")
    for name in ("day", "dusk"):
        with Image.open(staging / f"{name}.jpg") as im:
            assert im.width == im.height * 2
            im.resize((4096, 2048), Image.Resampling.LANCZOS).save(OUT / f"{name}.jpg", quality=93, subsampling=0)
    with Image.open(staging / "blades_alpha.png") as source:
        alpha = source.convert("L")
    with Image.open(staging / "blades_rgb.jpg") as source:
        rgba = source.convert("RGBA")
    assert alpha.size == rgba.size
    rgba.putalpha(alpha)
    cutouts = [(150, 580, 365, 678), (440, 577, 625, 659)]
    atlas = Image.new("RGBA", (1024, 512))
    for i, points in enumerate(cutouts):
        box = tuple(round(v / 760 * rgba.width) for v in points)
        crop = rgba.crop(box)
        crop.thumbnail((494, 492), Image.Resampling.LANCZOS)
        atlas.paste(crop, (i * 512 + (512 - crop.width) // 2, 472 - crop.height))
    atlas.save(OUT / "blades.png", optimize=True)

def main():
    lock = json.loads(LOCK.read_text())
    with TemporaryDirectory(prefix="backrooms-level94-") as d:
        staging = Path(d)
        with ThreadPoolExecutor(max_workers=6) as pool:
            list(pool.map(lambda record: fetch(record, staging), lock))
        prepare(staging)

if __name__ == "__main__":
    main()

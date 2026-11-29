"""Fetch the locked, original-size CC0 Poly Haven surfaces used by Last Ferry."""
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from pathlib import Path
import time
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
LOCK = ROOT / "tools/last_ferry_photomaps.sha256"
CDN = "https://dl.polyhaven.org/file/ph-assets/Textures/jpg"

def fetch(record):
    expected, rel = record.split()
    local = ROOT / rel
    asset, channel, size = local.stem.rsplit("_", 2)
    if channel == "gl":  # source calls the normal map nor_gl
        asset = asset.removesuffix("_nor")
    if local.is_file() and sha256(local.read_bytes()).hexdigest() == expected:
        print("Verified", rel, flush=True)
        return
    for attempt in range(3):
        try:
            with urlopen(Request(f"{CDN}/{size}/{asset}/{local.name}", headers={"User-Agent": "LastFerryAssetBuilder/1.0"}),timeout=45) as response:
                data = response.read(16 * 1024 * 1024)
            if sha256(data).hexdigest() != expected:
                raise ValueError(f"Checksum mismatch: {rel}")
            local.parent.mkdir(parents=True, exist_ok=True)
            local.write_bytes(data)
            print("Fetched", rel, flush=True)
            return
        except (OSError, ValueError):
            if attempt == 2:
                raise
            time.sleep(attempt + 1)

if __name__ == "__main__":
    with ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(fetch, LOCK.read_text().splitlines()))

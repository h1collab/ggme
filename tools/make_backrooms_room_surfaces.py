"""Pack the independently licensed OpenGameArt materials for the Level 0 shader."""
import sys
import tarfile
from hashlib import sha256
from io import BytesIO
from pathlib import Path
import numpy as np
from PIL import Image

SOURCE = {
    "wallpaper": ("69eaa896aa3f8ae6e447d1c1c66980e8e2dccfc9067701021d11257bc6d017d3",
                  "840d71f10326427a821c36f5052b8891c6f9d853e50b83d7af069810d4df3aeb",
                  "cecbaa56e17cfeef7af15bd3951bfd198c6e2a66165270e64ba6ee62b996fec2"),
    "ceiling_tiles_2": ("07d923408bec4203ac833cadabc67e5d82b2070f4730e21a0488d16e0219e4d6",
                        "4eb5c67e630dcfa7f10cefea31b58e8367fba950bdd846135cc6955e79624d38",
                        "4b4476549acd4553b80ca7d7d43f1c89f26eece435c96d549859440b5b27fb47"),
}
OUT = Path(__file__).resolve().parents[1] / "backrooms/lobby"
with tarfile.open(sys.argv[1]) as archive:
    for folder, pins in SOURCE.items():
        channels = []
        size = 768 if folder == "wallpaper" else 512
        for kind, pin in zip(("color", "normal", "rough"), pins, strict=True):
            raw = archive.extractfile(f"backrooms/{folder}/{folder}_{kind}.png").read()
            if sha256(raw).hexdigest() != pin:
                raise ValueError(f"{folder}/{kind}: unexpected upstream file")
            image = Image.open(BytesIO(raw)).convert("RGB" if kind == "normal" else "L")
            values = np.asarray(image.resize((size, size), Image.Resampling.LANCZOS)) / 255.
            channels.append(values)
        value, normal, rough = channels
        mid = np.median(value)
        # Preserve the pattern and pits but grade the Level 0 palette in shader.
        value = .54 + (value / mid - 1.) * (.92 if folder == "wallpaper" else .51)
        xy = .5 + (normal[:, :, :2] - .5) * (.44 + .35 * rough[:, :, None])
        packed = np.dstack((value, xy))
        output = "paper_relief.webp" if folder == "wallpaper" else "acoustic_tile.webp"
        Image.fromarray(np.uint8(np.round(np.clip(packed, 0, 1) * 255))).save(OUT / output, lossless=True, method=6)

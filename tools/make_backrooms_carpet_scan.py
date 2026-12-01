"""Pack the CC0 Poly Haven Dirty Carpet scan; pass the three pinned JPEGs."""
from hashlib import md5
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageFilter

def load(name, digest):
    source = Path(sys.argv[1]) / name
    assert md5(source.read_bytes()).hexdigest() == digest, f"Unexpected source: {name}"
    return Image.open(source).resize((512, 512), Image.Resampling.LANCZOS)

# Remove broad baked tint/stripes; only the real pile is tiled at short scale.
color = load("Diffuse.jpg", "97c0a4b94e5660c117cc511b240aa3b3").convert("L")
value = np.asarray(color) / 255.
blur = np.asarray(color.filter(ImageFilter.GaussianBlur(24))) / 255.
pile = .50 + (value / np.maximum(.11, blur) - 1.) * .55
normal = np.asarray(load("nor_gl.jpg", "f6835454628831b0d8feceba6202e7a1")) / 255.
rough = np.asarray(load("Rough.jpg", "c2862c2725bddaa3ad6bbf5eb0ccb9d8").convert("L")) / 255.
normal = .5 + (normal - .5) * np.clip(.55 + rough[:, :, None] * .58, .63, 1.12)
ny = normal[:, :, 1]
packed = np.stack((pile, normal[:, :, 0], ny), -1)
out_path = Path(__file__).resolve().parents[1] / "backrooms/lobby/scan.webp"
Image.fromarray(np.uint8(np.round(np.clip(packed, 0, 1) * 255)), "RGB").save(out_path, "WEBP", lossless=True, method=6)

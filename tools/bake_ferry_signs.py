"""Bake original, opaque print faces and a photographic metal normal map.
Usage: python tools/bake_ferry_signs.py [optional CC0 metal_nor_gl.jpg]
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import random
import sys

OUT = Path(__file__).resolve().parents[1] / "ferry/art"
OUT.mkdir(parents=True, exist_ok=True)
# 512×160 plates, with gutters between atlas cells for mipmaps.
W, H, STEP_X, STEP_Y = 496, 144, 512, 160
SPECS = [
    ("04", "TERMINAL", "NIGHT FERRY  /  PORT AUTHORITY", "teal"),
    ("", "03:17", "LOCAL TIME", "clock"),
    ("C", "PUMP ROOM", "FACILITIES  /  STAFF ONLY", "teal"),
    ("A", "FREIGHT", "CARGO HANDLING  /  BAY 01", "ochre"),
    ("B", "TICKETS", "PASSENGERS  /  WINDOW 02", "ochre"),
    ("04", "RADIO CONTROL", "VHF CH 16  /  AUTHORISED STAFF", "teal"),
    ("←", "FREIGHT  /  TICKETS  →", "PASSENGER CONCOURSE  /  LEVEL 01", "ochre"),
    ("←", "PUMP  /  CONTROL  →", "MAINTENANCE CORRIDOR  /  LEVEL 01", "teal"),
    ("04", "PIER GATE", "BOARD ONLY WHEN SIGNAL IS GREEN", "teal"),
    ("!", "SERVICE BAY", "KEEP CLEAR", "ochre"),
    ("18", "NO DEPARTURES", "SERVICE SUSPENDED UNTIL FURTHER NOTICE", "paper"),
    ("", "PIER 04", "GATE CONTROL  /  ACCESS", "panel"),
    ("!", "HIGH VOLTAGE", "ISOLATE SUPPLY BEFORE OPENING", "ochre"),
    ("", "PUSH TO EXIT", "EMERGENCY RELEASE", "teal"),
    ("", "FERRY TRANSIT", "PASSENGER CONCOURSE", "paper"),
    ("", "A", "ARCHIVE RECORDING", "ochre"),
]
PALETTES = {
    "teal": ((29, 58, 60), (213, 226, 211), (154, 195, 184)),
    "ochre": ((166, 122, 54), (21, 29, 29), (42, 45, 35)),
    "clock": ((18, 18, 15), (247, 145, 65), (150, 112, 71)),
    "paper": ((175, 170, 142), (57, 46, 32), (92, 71, 47)),
    "panel": ((37, 46, 46), (208, 220, 213), (109, 158, 153)),
}

def font(size, mono=False):
    family = "DejaVuSansMono-Bold.ttf" if mono else "DejaVuSansCondensed-Bold.ttf"
    return ImageFont.truetype(family, size)

atlas = Image.new("RGB", (STEP_X*4, STEP_Y*4))
for i, (badge, title, subtitle, theme) in enumerate(SPECS):
    r = random.Random(40812+i)
    bg, fg, accent = PALETTES[theme]
    base = Image.new("RGB", (W,H), bg)
    d = ImageDraw.Draw(base)
    d.rectangle((4,4,W-5,H-5), outline=tuple(int(c*.58) for c in bg),width=3)
    d.rectangle((10,10,W-11,H-11), outline=accent,width=2)
    d.line((18,108,W-18,108),fill=accent,width=2)
    if badge:
        d.rectangle((19,22,101,96),fill=fg)
        d.text((60,60),badge,font=font(48,True),fill=bg,anchor="mm")
    x = 117 if badge else 24
    size = 72 if theme=="clock" else 59
    while font(size, theme=="clock").getlength(title)>W-x-21:
        size -= 1
    d.text((W//2 if theme=="clock" else x,63),title, font=font(size,theme=="clock"),fill=fg,anchor="mm" if theme=="clock" else "lm")
    d.text((22,122), subtitle,font=font(14,True), fill=accent, anchor="lm")
    for _ in range(340):
        x1,y1=r.randrange(W),r.randrange(H)
        n=r.randrange(1,13)
        tone = tuple(max(0,c-r.randrange(15,43)) for c in bg)
        d.line((x1,y1,min(x1+n,W-1),min(y1+r.randrange(-3,4),H-1)),fill=tone,width=1)
    base.putdata([tuple(max(0,min(255,v+n)) for v in px) for px,n in zip(base.getdata(),(r.randrange(-8,9) for _ in range(W*H)))])
    tile=base.resize((STEP_X,STEP_Y))
    tile.paste(base,(8,8))
    atlas.paste(tile,((i%4)*STEP_X,(i//4)*STEP_Y))
atlas.save(OUT/"terminal-plates.webp", quality=83, method=6)
if len(sys.argv)>1:
    Image.open(sys.argv[1]).convert("RGB").resize((512,512),Image.Resampling.LANCZOS).save(OUT/"metal-normal.webp",quality=92,method=6)

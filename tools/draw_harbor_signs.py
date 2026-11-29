"""Generate portable outlined SVG shop textures. Imports contain no font dependencies."""
from pathlib import Path
import random
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen

ROOT = Path(__file__).resolve().parents[1] / "harbor/signs"
BASE = Path("/usr/share/fonts/truetype/dejavu")
FONT = {
    "heavy": TTFont(BASE/"DejaVuSansCondensed-Bold.ttf"),
    "italic": TTFont(BASE/"DejaVuSansCondensed-BoldOblique.ttf"),
    "serif": TTFont(BASE/"DejaVuSerif-Bold.ttf"),
    "serif-i": TTFont(BASE/"DejaVuSerifCondensed-Italic.ttf"),
    "mono": TTFont(BASE/"DejaVuSansMono-Bold.ttf"),
}
ART = [
    ("vesper","VESPER","OFFICINA MECCANICA   /   DAL 1987","wrench","17242a","f1d699","ba5132","heavy"),
    ("binario","Caffè Binario","BAR  •  TORREFAZIONE  •  PASTICCERIA","cup","173933","f2dbab","9f7840","serif-i"),
    ("vetro","VETRO","VETRERIA  /  INFISSI E SERRAMENTI","diamond","263d49","d5e9e3","5ea1ae","heavy"),
    ("luna","BAR LUNA","TABACCHI  •  APERTO FINO A TARDI","moon","5d2f37","ffe4c5","cc7772","serif"),
    ("stazione","STAZIONE","EDICOLA  /  BIGLIETTI","rail","254e53","f1e3bf","87a49c","heavy"),
    ("motori","MOTORI","RICAMBI  /  PNEUMATICI","wrench","e2c992","302621","b16339","italic"),
    ("notturno","NOTTURNO","RISTORANTE  •  CUCINA DEL PORTO","moon","182b36","d2e0d3","6a9f8b","serif"),
    ("vapore","VAPORE","LAVANDERIA  •  SELF SERVICE","steam","394552","f1ece0","73b4b2","heavy"),
    ("garage","AFTERSHIFT","GARAGE  /  SERVIZIO NOTTURNO","wrench","24363c","e5d6ae","bb8651","italic"),
    ("chiosco","LUNA 24H","CHIOSCO  /  PANINI E BIBITE","moon","b98d50","1d3034","f2d391","mono"),
    ("giardini","GIARDINI DEL LAGO","PARCO PUBBLICO  /  COMUNE DI NEON HARBOR","diamond","274338","ecdfb6","a29a60","serif"),
] + [(f"porto{i}",f"PORTO  /  0{i}","TERMINAL MERCI  •  AREA LOGISTICA","rail","233746","e4e8df","637990","heavy") for i in range(1,5)]
SYMBOLS = {
    "wrench": '<path d="M24 10A30 30 0 0 0 60 48l40 40a11 11 0 0 0 16-16L74 31l1-13-19 17-16-7-2-15z"/><circle cx="105" cy="77" r="4" fill="#151b20"/>',
    "cup": '<path d="M25 45h62v15q0 23-30 23t-32-23z M86 48h8a9 9 0 1 1 0 19h-10v-7h10a3 3 0 0 0 0-6h-8z M20 85h72v6H20z M48 11q10 10 0 22h-6q8-11 0-22z M65 9q10 12 0 24h-6q8-12 0-24z"/>',
    "diamond": '<path d="M21 45 38 26h41l18 19-38 47z M32 47l27 33 25-33z" fill-rule="evenodd"/>',
    "moon": '<path d="M81 24a35 35 0 1 0 12 60 39 39 0 0 1-12-60z M102 24l3 8 8 2-8 3-3 8-3-8-8-3 8-2z"/>',
    "rail": '<path d="M29 28h58v49H29z M35 34v20h46V34z M38 63v7h8v-7z M69 63v7h8v-7z M34 83h47v6H34z" fill-rule="evenodd"/>',
    "steam": '<path d="M30 83q-13-13 3-32 13-14 1-29h10q13 16-1 34-12 15 0 27z M53 83q-13-13 3-32 13-14 1-29h10q13 16-1 34-12 15 0 27z M76 83q-13-13 3-32 13-14 1-29h10q13 16-1 34-12 15 0 27z"/>',
}


def outline(txt, family, x, baseline, size, width, fill, tracking=0):
    f=FONT[family]; gs=f.getGlyphSet(); cmap=f.getBestCmap()
    units=f["head"].unitsPerEm
    glyphs=[gs[cmap[ord(c)]] for c in txt]
    total=sum(g.width+tracking for g in glyphs)-tracking
    scale=min(size/units,width/total)
    out=[]; penx=x
    for g in glyphs:
        pen=SVGPathPen(gs); g.draw(pen)
        d=pen.getCommands()
        if d: out.append(f'<path transform="translate({penx:.3f} {baseline}) scale({scale:.6f} {-scale:.6f})" d="{d}"/>')
        penx+=(g.width+tracking)*scale
    return f'<g fill="#{fill}">'+''.join(out)+'</g>'


def draw(row):
    slug,head,sub,icon,bg,fg,accent,typeface=row
    rg=random.Random(slug)
    grime=''.join(f'<path d="M{x} {y}h{w}" stroke="#191916" opacity="{a:.3f}"/>' for x,y,w,a in
                  ((rg.randint(22,1001),rg.randint(18,174),rg.randint(2,15),rg.uniform(.05,.19)) for _ in range(36)))
    trim = f'<path d="M166 117h821" stroke="#{accent}" stroke-width="2"/><path d="M166 126h74" stroke="#{accent}" stroke-width="4"/>'
    inner = ''.join(f'<circle cx="{x}" cy="{y}" r="5" fill="#202526"/><path d="M{x-2} {y-2}l4 4" stroke="#d4c9ad" opacity=".66"/>' for x in [17,1007] for y in [18,173])
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="192" viewBox="0 0 1024 192">
<defs><linearGradient id="metal" x2="0" y2="1"><stop stop-color="#c5ac76"/><stop offset=".46" stop-color="#5d5549"/><stop offset="1" stop-color="#2e3535"/></linearGradient><linearGradient id="shade" x2="0" y2="1"><stop stop-color="#fff1c6" stop-opacity=".16"/><stop offset=".44" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#09151c" stop-opacity=".31"/></linearGradient></defs>
<rect width="1024" height="192" rx="14" fill="#1e2426"/><rect x="4" y="4" width="1016" height="184" rx="10" fill="url(#metal)"/>
<rect x="10" y="9" width="1004" height="174" rx="9" fill="#{bg}"/><rect x="10" y="9" width="1004" height="174" rx="9" fill="url(#shade)"/>
<rect x="24" y="17" width="976" height="156" rx="7" fill="none" stroke="#{accent}" stroke-width="1.7" opacity=".7"/>
<rect x="36" y="36" width="115" height="120" rx="10" fill="#{accent}" opacity=".81"/><g transform="translate(37 46)" fill="#{fg}">{SYMBOLS[icon]}</g>
{trim}{outline(head,typeface,165,104,78,810,fg,28)}
{outline(sub,'mono',252,149,25,727,fg,68)}
{grime}{inner}</svg>
'''


if __name__ == "__main__":
    ROOT.mkdir(parents=True,exist_ok=True)
    for row in ART:
        (ROOT/(row[0]+".svg")).write_text(draw(row),encoding="utf-8")

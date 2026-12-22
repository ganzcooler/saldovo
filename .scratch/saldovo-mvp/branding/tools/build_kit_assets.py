#!/usr/bin/env python3
"""Build the Saldovo logo kit deliverables (Ticket 28, direction A · Zwei Hälften).

Uses the skill scripts in .agents/skills/logo-design/scripts for square_wrap/render.
Run from the branding/ folder with the Chrome wrapper on PATH.
"""
import os
import re
import sys
from pathlib import Path

BRAND = Path(__file__).resolve().parent.parent
KIT = BRAND / "kit"
SKILL = BRAND.parents[2] / ".agents" / "skills" / "logo-design" / "scripts"
sys.path.insert(0, str(SKILL))
import export_variants  # noqa: E402
import render_png  # noqa: E402
import svglib  # noqa: E402

PRIMARY = "#1E5B45"
PAPER = "#F5F2EB"
WHITE = "#FFFFFF"
INK = "#1C231F"
DARK_BG = "#121614"
DARK_INK = "#F1F4F1"
DARK_PRIMARY = "#9ED2B7"


def write(path: Path, text: str):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def render(svg: Path, png: Path, w: int, h: int):
    png.parent.mkdir(parents=True, exist_ok=True)
    used = render_png.render(str(svg), str(png), w, h)
    if not used:
        raise RuntimeError(f"render failed for {svg}")
    print("rendered", png, f"{w}x{h}", "via", used)


# ---------------------------------------------------------------------------
# 1. Coloured lockups (two-colour and dark-mode colour; one-colour handled by export_variants)
# ---------------------------------------------------------------------------
def colour_lockup(src_name: str, out_name: str, symbol_fill: str, word_fill: str):
    raw = (KIT / "source" / src_name).read_text(encoding="utf-8")

    def recolour_group(text: str, gid: str, colour: str) -> str:
        pat = re.compile(rf'(<g id="{gid}"[^>]*>)(.*?)(</g>)', re.S)

        def repl(m):
            inner = re.sub(r'fill="#[0-9A-Fa-f]{6}"', f'fill="{colour}"', m.group(2))
            return m.group(1) + inner + m.group(3)

        return pat.sub(repl, text, count=1)

    out = recolour_group(raw, "symbol", symbol_fill)
    out = recolour_group(out, "wordmark", word_fill)
    write(KIT / "logos" / out_name, out)


colour_lockup("saldovo-horizontal.svg", "horizontal/saldovo-horizontal-color.svg", PRIMARY, INK)
colour_lockup("saldovo-horizontal.svg", "horizontal/saldovo-horizontal-color-dark.svg", DARK_PRIMARY, DARK_INK)
colour_lockup("saldovo-stacked.svg", "stacked/saldovo-stacked-color.svg", PRIMARY, INK)
colour_lockup("saldovo-stacked.svg", "stacked/saldovo-stacked-color-dark.svg", DARK_PRIMARY, DARK_INK)

# ---------------------------------------------------------------------------
# 2. App icons (primary green tile + cream mark; light tile alternative)
# ---------------------------------------------------------------------------
small_raw, small_root = svglib.load_svg(str(KIT / "source" / "saldovo-symbol-small.svg"))

for name, bg, fg, title in (
    ("saldovo-app-icon", PRIMARY, PAPER, "Saldovo app icon"),
    ("saldovo-app-icon-light", PAPER, PRIMARY, "Saldovo app icon (light)"),
):
    svg = export_variants.square_wrap(
        small_raw, small_root, bg=bg, radius=0.225, fg=fg, symbol_scale=0.70,
        title=title,
    )
    svg_path = KIT / "app" / "icons" / f"{name}.svg"
    write(svg_path, svg)
    for size in (512, 1024):
        render(svg_path, KIT / "app" / "icons" / f"{name}-{size}.png", size, size)

# ---------------------------------------------------------------------------
# 3. Web favicons: rounded green tile with cream mark (overwrite export's transparent glyph
#    favicons so tabs stay legible on light and dark browser chrome)
# ---------------------------------------------------------------------------
fav_tile_svg = export_variants.square_wrap(
    small_raw, small_root, bg=PRIMARY, radius=0.225, fg=PAPER, symbol_scale=0.76,
    title="Saldovo",
)
web_dir = KIT / "app" / "icons" / "web"
fav_svg_path = web_dir / "favicon.svg"
write(fav_svg_path, fav_tile_svg)
for size in (16, 32, 48):
    render(fav_svg_path, web_dir / f"favicon-{size}.png", size, size)
render_png.write_ico([str(web_dir / f"favicon-{s}.png") for s in (16, 32, 48)], str(web_dir / "favicon.ico"))
print("wrote", web_dir / "favicon.ico")
# keep a transparent one-colour mark fallback as well
fav_mark = export_variants.square_wrap(
    small_raw, small_root, padding=0.02, fg=PRIMARY, title="Saldovo favicon mark",
)
write(web_dir / "favicon-mark.svg", fav_mark)

# ---------------------------------------------------------------------------
# 4. Social avatar (round green field, cream mark)
# ---------------------------------------------------------------------------
av_s = 164.0 / 194.0  # target visual mark width 164px on a 256px circle
av_t = 128.0 - 128.0 * av_s
av_svg = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256" role="img" aria-labelledby="title">
  <title id="title">Saldovo avatar</title>
  <circle cx="128" cy="128" r="128" fill="{PRIMARY}"/>
  <g transform="translate({av_t:.2f} {av_t:.2f}) scale({av_s:.5f})">
    <path fill="{PAPER}" d="M 31 112 A 71 71 0 0 1 173 112 Z"/>
    <path fill="{PAPER}" d="M 83 144 A 71 71 0 0 0 225 144 Z"/>
  </g>
</svg>
'''
av_path = KIT / "social" / "saldovo-avatar.svg"
write(av_path, av_svg)
render(av_path, KIT / "social" / "saldovo-avatar-512.png", 512, 512)

# ---------------------------------------------------------------------------
# 5. Android adaptive icon layers (108dp canvas, 66dp safe zone)
#    Small-size cut geometry (R=71, dx=26, gap=32; bbox 194x174) scaled to 60dp width
# ---------------------------------------------------------------------------
def scaled_symbol_paths(R, dx, gap, scale, tx, ty):
    yT = 128 - gap / 2
    xT = 128 - dx
    xB, yB = 256 - xT, 256 - yT
    r = R * scale
    p1 = (f'M {tx + (xT - R) * scale:.2f} {ty + yT * scale:.2f} '
          f'A {r:.2f} {r:.2f} 0 0 1 {tx + (xT + R) * scale:.2f} {ty + yT * scale:.2f} Z')
    p2 = (f'M {tx + (xB - R) * scale:.2f} {ty + yB * scale:.2f} '
          f'A {r:.2f} {r:.2f} 0 0 0 {tx + (xB + R) * scale:.2f} {ty + yB * scale:.2f} Z')
    return p1, p2


ADAPT_SCALE = 60.0 / 194.0
ADAPT_TX = 54.0 - 128.0 * ADAPT_SCALE
ADAPT_TY = 54.0 - 128.0 * ADAPT_SCALE
p1, p2 = scaled_symbol_paths(71, 26, 32, ADAPT_SCALE, ADAPT_TX, ADAPT_TY)

android = KIT / "app" / "android"
write(android / "ic_launcher_background.svg", f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108" width="108" height="108" role="img" aria-labelledby="title">
  <title id="title">Saldovo adaptive icon — background layer</title>
  <rect width="108" height="108" fill="{PRIMARY}"/>
</svg>
''')
write(android / "ic_launcher_foreground.svg", f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108" width="108" height="108" role="img" aria-labelledby="title">
  <title id="title">Saldovo adaptive icon — foreground layer</title>
  <path fill="{PAPER}" d="{p1}"/>
  <path fill="{PAPER}" d="{p2}"/>
</svg>
''')
write(android / "ic_launcher_monochrome.svg", f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108" width="108" height="108" role="img" aria-labelledby="title">
  <title id="title">Saldovo adaptive icon — monochrome layer</title>
  <path fill="#FFFFFF" d="{p1}"/>
  <path fill="#FFFFFF" d="{p2}"/>
</svg>
''')
# SVG composite with the full background layer beneath the foreground layer (for previews)
write(android / "ic_launcher_composite.svg", f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108" width="108" height="108" role="img" aria-labelledby="title">
  <title id="title">Saldovo adaptive icon — composite</title>
  <rect width="108" height="108" fill="{PRIMARY}"/>
  <path fill="{PAPER}" d="{p1}"/>
  <path fill="{PAPER}" d="{p2}"/>
</svg>
''')
# Vector drawables (handoff reference)
res = android / "res"
write(res / "drawable" / "ic_launcher_foreground.xml", f'''<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path android:fillColor="{PAPER}" android:pathData="{p1}"/>
    <path android:fillColor="{PAPER}" android:pathData="{p2}"/>
</vector>
''')
write(res / "drawable" / "ic_launcher_monochrome.xml", f'''<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path android:fillColor="#FFFFFFFF" android:pathData="{p1}"/>
    <path android:fillColor="#FFFFFFFF" android:pathData="{p2}"/>
</vector>
''')
write(res / "values" / "colors.xml", f'''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">{PRIMARY}</color>
</resources>
''')
for qual in ("v26", "v33"):
    mono = '\n    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />' if qual == "v33" else ""
    for fname in ("ic_launcher.xml", "ic_launcher_round.xml"):
        write(res / f"mipmap-anydpi-{qual}" / fname,
              f'''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />{mono}
</adaptive-icon>
''')

# Render single layers + composite preview PNGs (432 px = 4 px/dp)
for fname in ("ic_launcher_background.svg", "ic_launcher_foreground.svg", "ic_launcher_monochrome.svg", "ic_launcher_composite.svg"):
    render(android / fname, android / fname.replace(".svg", ".png"), 432, 432)

# Android preview HTML: composite in square, circle, squircle masks + monochrome themed preview
android_preview = f'''<!doctype html><html><head><meta charset="utf-8"><style>
body{{margin:0;padding:28px;background:#f4f2ed;font:13px system-ui,sans-serif;color:#1c231f}}
h2{{font-size:15px;margin:0 0 14px}} .row{{display:flex;gap:26px;align-items:flex-end}}
.item{{display:flex;flex-direction:column;align-items:center;gap:8px;font-size:11px;color:#666}}
.frame{{width:192px;height:192px;overflow:hidden;background:#1E5B45;display:flex;align-items:center;justify-content:center}}
.frame img{{width:100%;height:100%;display:block}}
.round{{border-radius:50%}} .squircle{{border-radius:56px}} .square{{border-radius:0}}
.mono{{background:#DDEAE2}} .mono img{{filter:brightness(0) saturate(100%) invert(27%) sepia(28%) saturate(941%) hue-rotate(108deg) brightness(87%) contrast(91%)}}
.small{{width:48px;height:48px}} .med{{width:96px;height:96px}}
</style></head><body>
<h2>Saldovo — Android Adaptive Icon (108 dp layer; 60 dp mark, safe zone 66 dp)</h2>
<div class="row">
  <div class="item"><div class="frame square"><img src="ic_launcher_composite.svg"></div><span>Full layer 108 dp</span></div>
  <div class="item"><div class="frame round"><img src="ic_launcher_composite.svg"></div><span>Circle mask</span></div>
  <div class="item"><div class="frame squircle"><img src="ic_launcher_composite.svg"></div><span>Rounded-square mask</span></div>
  <div class="item"><div class="frame round mono"><img src="ic_launcher_monochrome.svg"></div><span>Monochrome (themed, illustrative tint)</span></div>
  <div class="item"><div class="frame round small"><img src="ic_launcher_composite.svg"></div><span>48 px</span></div>
</div>
</body></html>'''
write(android / "preview.html", android_preview)
# render HTML via render_png.screenshot_html directly
render_png.screenshot_html(str(android / "preview.html"), str(android / "preview.png"), 1080, 320)
print("rendered", android / "preview.png")

print("done")

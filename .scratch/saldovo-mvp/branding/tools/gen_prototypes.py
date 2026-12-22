#!/usr/bin/env python3
"""Geometry experiments for Saldovo app-icon concepts (Ticket 28).

Outputs SVG prototypes into ../concepts/. All marks are black-on-transparent,
viewBox 0 0 256 256, no text, no raster.
"""
import math
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "concepts")
os.makedirs(OUT, exist_ok=True)


def write(name, title, body):
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256" role="img" aria-labelledby="title">
  <title id="title">{title}</title>
{body}
</svg>
'''
    with open(os.path.join(OUT, name), "w", encoding="utf-8") as fh:
        fh.write(svg)


def polar(cx, cy, r, deg):
    a = math.radians(deg)
    return cx + r * math.cos(a), cy + r * math.sin(a)


# ---------------------------------------------------------------------------
# A — Bilanz-S: geometric S, two equal circles, cut by a horizontal balance gap
# ---------------------------------------------------------------------------
def concept_a(gap=22, stroke=44, r=40, xscale=1.26, term=55):
    c1y, c2y = 128 - r, 128 + r
    sx, sy = polar(128, c1y, r, -term)
    ex, ey = polar(128, c2y, r, 180 - term + 360 - 360)  # symmetric: 180 - (-?) -> angle 180+term? compute below
    # bottom terminal is the 180-degree rotation of the top terminal about (128,128)
    tx, ty = polar(128, c1y, r, -term)
    bx, by = 256 - tx, 256 - ty
    gap_top = 128 - gap / 2
    gap_bot = 128 + gap / 2
    path = (f'M {tx:.2f} {ty:.2f} '
            f'A {r} {r} 0 1 0 128 {128 - r + r:.0f} '
            f'A {r} {r} 0 1 1 {bx:.2f} {by:.2f}')
    # note: first arc ends at bottom of top circle = (128,128); second starts there.
    body = f'''  <defs>
    <mask id="gap-a">
      <rect width="256" height="256" fill="#fff"/>
      <rect x="0" y="{gap_top:.1f}" width="256" height="{gap:.1f}" fill="#000"/>
    </mask>
  </defs>
  <g mask="url(#gap-a)">
    <g transform="translate(128 128) scale({xscale} 1) translate(-128 -128)">
      <path d="{path}" fill="none" stroke="#111111" stroke-width="{stroke}" stroke-linecap="round"/>
    </g>
  </g>'''
    write("a-bilanz-v1.svg", "Saldovo concept A — Bilanz-S", body)


# ---------------------------------------------------------------------------
# B — Zeilen-S: three ledger rows joined by quarter-circle turns
# ---------------------------------------------------------------------------
def concept_b(stroke=40, cap="butt", xL=72, xR=184, yT=66, yM=128, yB=190, rc=28, suffix="v1"):
    h = stroke / 2
    path = (
        f'M {xR} {yT} '
        f'H {xL + rc} '
        f'A {rc} {rc} 0 0 0 {xL} {yT + rc} '
        f'V {yM - rc} '
        f'A {rc} {rc} 0 0 0 {xL + rc} {yM} '
        f'H {xR - rc} '
        f'A {rc} {rc} 0 0 1 {xR} {yM + rc} '
        f'V {yB - rc} '
        f'A {rc} {rc} 0 0 1 {xR - rc} {yB} '
        f'H {xL}'
    )
    body = f'''  <path d="{path}" fill="none" stroke="#111111" stroke-width="{stroke}" stroke-linecap="{cap}"/>'''
    write(f"b-zeilen-{suffix}.svg", "Saldovo concept B — Zeilen-S", body)


# ---------------------------------------------------------------------------
# C — Saldo-Ring: solid roundel cut into two equal halves by an S channel
# ---------------------------------------------------------------------------
def concept_c(r=104, gapw=18, variant="yin"):
    if variant == "yin":
        # vertical yin-yang split: two equal comma halves
        d = "M 128 24 A 52 52 0 0 1 128 128 A 52 52 0 0 0 128 232"
    else:
        # horizontal S split
        d = "M 24 128 A 52 52 0 0 1 128 128 A 52 52 0 0 1 232 128"
    body = f'''  <defs>
    <mask id="cut-c">
      <rect width="256" height="256" fill="#fff"/>
      <path d="{d}" fill="none" stroke="#000" stroke-width="{gapw}"/>
    </mask>
  </defs>
  <g mask="url(#cut-c)">
    <circle cx="128" cy="128" r="{r}" fill="#111111"/>
  </g>'''
    write(f"c-saldoing-{variant}-v1.svg", "Saldovo concept C — Saldo-Ring", body)


if __name__ == "__main__":
    concept_a()
    concept_b()
    concept_b(cap="round", suffix="round-v1")
    concept_c(variant="yin")
    concept_c(variant="wave")
    print("written to", OUT)

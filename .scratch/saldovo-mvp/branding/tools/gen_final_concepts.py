#!/usr/bin/env python3
"""Final concept SVGs for the Saldovo checkpoint (Phase 6).

All three are pure black vector symbols on a 256×256 canvas, no text,
no masks, no strokes.
"""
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


def b_outline_d(xL=72, xR=184, yT=66, yM=128, yB=190, rc=28, h=20):
    """Filled outline of the three-row serpentine S with round caps."""
    ro, ri = rc + h, rc - h
    return (
        f'M {xR} {yT - h} '
        f'H {xL + rc} '
        f'A {ro} {ro} 0 0 0 {xL - h} {yT + rc} '
        f'V {yM - rc} '
        f'A {ro} {ro} 0 0 0 {xL + rc} {yM + h} '
        f'H {xR - rc} '
        f'A {ri} {ri} 0 0 1 {xR - h} {yM + rc} '
        f'V {yB - rc} '
        f'A {ri} {ri} 0 0 1 {xR - rc} {yB - h} '
        f'H {xL} '
        f'A {h} {h} 0 0 0 {xL} {yB + h} '
        f'H {xR - rc} '
        f'A {ro} {ro} 0 0 0 {xR + h} {yB - rc} '
        f'V {yM + rc} '
        f'A {ro} {ro} 0 0 0 {xR - rc} {yM - h} '
        f'H {xL + rc} '
        f'A {ri} {ri} 0 0 1 {xL + h} {yM - rc} '
        f'V {yT + rc} '
        f'A {ri} {ri} 0 0 1 {xL + rc} {yT + h} '
        f'H {xR} '
        f'A {h} {h} 0 0 0 {xR} {yT - h} Z'
    )


# A — Zwei Hälften: two equal half-discs, offset, flat faces across a level gap
R, dx, gap = 68, 26, 24
yT = 128 - gap / 2
xT = 128 - dx
xB, yB = 256 - xT, 256 - yT
a_top = f'M {xT - R} {yT:g} A {R} {R} 0 0 1 {xT + R} {yT:g} Z'
a_bot = f'M {xB - R} {yB:g} A {R} {R} 0 0 0 {xB + R} {yB:g} Z'
write("final-a-zwei-haelften.svg", "Saldovo concept A — Zwei Hälften",
      f'  <path fill="#111111" d="{a_top}"/>\n  <path fill="#111111" d="{a_bot}"/>')

# B — Zeilen-S: rounded S from three equal ledger rows
write("final-b-zeilen-s.svg", "Saldovo concept B — Zeilen-S",
      f'  <path fill="#111111" d="{b_outline_d()}"/>')

# C — Summen-S: small serpentine S over the accounting double rule
c_d = b_outline_d(xL=84, xR=172, yT=47, yM=100.3, yB=153.7, rc=21, h=15.5)
write("final-c-summen-s.svg", "Saldovo concept C — Summen-S",
      f'  <path fill="#111111" d="{c_d}"/>\n'
      '  <rect x="52" y="188" width="152" height="14" rx="7" fill="#111111"/>\n'
      '  <rect x="52" y="212" width="152" height="14" rx="7" fill="#111111"/>')

print("wrote final concepts to", OUT)

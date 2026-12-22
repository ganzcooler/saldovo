#!/usr/bin/env python3
"""Variant generator for the Saldovo symbol concepts (exploration only)."""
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


def a2(name, R=64, dx=22, gap=24, rounded=0):
    yT = 128 - gap / 2
    xT = 128 - dx
    xB, yB = 256 - xT, 256 - yT
    # two equal half-discs, point-symmetric, flat sides facing across a level gap
    if rounded == 0:
        top = f'M {xT - R} {yT} A {R} {R} 0 0 1 {xT + R} {yT} Z'
        bot = f'M {xB - R} {yB} A {R} {R} 0 0 0 {xB + R} {yB} Z'
    body = f'''  <path d="{top}" fill="#111111"/>
  <path d="{bot}" fill="#111111"/>'''
    write(name, "Saldovo concept A — Bilanz-Hälften", body)


def a2_rounded(name, R=64, dx=22, gap=24, corner=10):
    """Half-discs with softened corners at the two chord ends."""
    import math
    yT = 128 - gap / 2
    xT = 128 - dx

    def top_half(cx, cy, r, c):
        # chord along y=cy, arc above. Soften the two 90-degree chord corners with radius c.
        # Inner tangent corner circle of radius c sits at (cx - r + c, cy - c) on the left
        # and (cx + r - c, cy - c) on the right; the chord meets the arc with a fillet.
        # Left fillet: tangent to chord (y=cy) and to the big circle (radius r from centre).
        # Simpler: draw the half-disc with rounded chord ends by using a stroke-linejoin-like fillet:
        # inner offset of the chord (up by c) intersects the arc at x = cx +/- sqrt(r^2 - c^2).
        xl = cx - math.sqrt(r * r - c * c)
        xr = cx + math.sqrt(r * r - c * c)
        # arc from left intersection over top to right intersection; then quadratic fillets to chord ends
        return (f'M {cx - r} {cy} '
                f'Q {cx - r} {cy - c} {xl:.2f} {cy - c} '
                f'A {r} {r} 0 0 1 {xr:.2f} {cy - c} '
                f'Q {cx + r} {cy - c} {cx + r} {cy} Z')

    def bottom_half(cx, cy, r, c):
        xl = cx - math.sqrt(r * r - c * c)
        xr = cx + math.sqrt(r * r - c * c)
        return (f'M {cx - r} {cy} '
                f'Q {cx - r} {cy + c} {xl:.2f} {cy + c} '
                f'A {r} {r} 0 0 0 {xr:.2f} {cy + c} '
                f'Q {cx + r} {cy + c} {cx + r} {cy} Z')

    top = top_half(xT, yT, R, corner)
    bot = bottom_half(256 - xT, 256 - yT, R, corner)
    body = f'''  <path d="{top}" fill="#111111"/>
  <path d="{bot}" fill="#111111"/>'''
    write(name, "Saldovo concept A — Bilanz-Hälften", body)


if __name__ == "__main__":
    a2("a2-bilanz-halves-v1.svg")
    a2("a2-bilanz-halves-wide-v1.svg", R=68, dx=26, gap=24)
    a2_rounded("a2-bilanz-halves-soft-v1.svg", R=64, dx=22, gap=24, corner=12)
    print("ok")

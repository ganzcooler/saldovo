#!/usr/bin/env python3
"""A3 — Bilanz-S: a smooth geometric S split by a level gap (exploration)."""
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


def a3(name, gap=18, stroke=40, variant=1):
    if variant == 1:
        # upper: T(174,64) -> L(72,96) -> M(128,128), steep 55deg entry at M
        d = ("M 174 64 "
             "C 116 64 72 52 72 96 "
             "C 72 120 113.1 106.7 128 128 "
             "C 142.9 149.3 184 136 184 160 "
             "C 184 204 140 192 82 192")
    elif variant == 2:
        # slightly wider bowls, shallower centre (42deg)
        d = ("M 180 62 "
             "C 118 62 68 50 68 96 "
             "C 68 122 112 102 128 128 "
             "C 144 154 188 134 188 160 "
             "C 188 206 138 194 76 194")
    else:
        # steeper centre (65deg)
        d = ("M 170 66 "
             "C 118 66 78 54 78 96 "
             "C 78 122 116 106 128 128 "
             "C 140 150 178 134 178 160 "
             "C 178 202 138 190 86 190")
    g0, g1 = 128 - gap / 2, 128 + gap / 2
    body = f'''  <defs>
    <mask id="gap-{name[:-4]}">
      <rect width="256" height="256" fill="#fff"/>
      <rect x="0" y="{g0:.1f}" width="256" height="{gap:.1f}" fill="#000"/>
    </mask>
  </defs>
  <g mask="url(#gap-{name[:-4]})">
    <path d="{d}" fill="none" stroke="#111111" stroke-width="{stroke}" stroke-linecap="round"/>
  </g>'''
    write(name, "Saldovo concept A3 — Bilanz-S", body)


if __name__ == "__main__":
    a3("a3-bilanz-s-v1.svg", gap=18, variant=1)
    a3("a3-bilanz-s-v2.svg", gap=22, variant=2)
    a3("a3-bilanz-s-v3.svg", gap=16, variant=3)
    print("ok")

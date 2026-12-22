#!/usr/bin/env python3
"""Third-concept candidates for the Saldovo symbol (exploration only)."""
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


def s_block_path(xL, xR, yT, yM, yB, rc):
    return (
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


def c1_s_sum():
    # S over the accounting double rule ("Summenstrich")
    d = s_block_path(84, 172, 48, 100.7, 153.3, 21)
    body = f'''  <path d="{d}" fill="none" stroke="#111111" stroke-width="31" stroke-linecap="round"/>
  <rect x="52" y="188" width="152" height="14" rx="7" fill="#111111"/>
  <rect x="52" y="212" width="152" height="14" rx="7" fill="#111111"/>'''
    write("c1-summen-v1.svg", "Saldovo concept C1 — Summen-S", body)


def c2_stamp():
    # solid roundel with negative ledger S
    d = s_block_path(96, 160, 58, 106.7, 155.3, 17)
    body = f'''  <defs>
    <mask id="cut-s">
      <rect width="256" height="256" fill="#fff"/>
      <path d="{d}" fill="none" stroke="#000" stroke-width="25" stroke-linecap="round"/>
    </mask>
  </defs>
  <circle cx="128" cy="128" r="104" fill="#111111" mask="url(#cut-s)"/>'''
    write("c2-siegel-v1.svg", "Saldovo concept C2 — Siegel-S", body)


def c3_level():
    # abstract level/balance: two equal half-discs facing across a level beam with a pivot
    # top-left and bottom-right? Here: two equal pans on a level beam
    body = '''  <rect x="40" y="84" width="176" height="20" rx="10" fill="#111111"/>
  <circle cx="128" cy="126" r="18" fill="#111111"/>
  <path d="M 54 132 A 40 40 0 0 0 134 132 Z" fill="#111111"/>
  <path d="M 122 132 A 40 40 0 0 0 202 132 Z" fill="#111111"/>'''
    write("c3-waage-v1.svg", "Saldovo concept C3 — Waage", body)


if __name__ == "__main__":
    c1_s_sum()
    c2_stamp()
    c3_level()
    print("ok")

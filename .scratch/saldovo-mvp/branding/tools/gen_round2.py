#!/usr/bin/env python3
"""Round-2 concept builds: filled Zeilen-S variants + container candidate."""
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
    ro, ri = rc + h, rc - h
    d = (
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
        f'A {ri} {ri} 0 0 1 {xL + rc} {yT - h} '
        f'H {xR} '
        f'A {h} {h} 0 0 0 {xR} {yT - h} Z'
    )
    return d


def b_filled(name, **kw):
    d = b_outline_d(**kw)
    body = f'  <path fill="#111111" d="{d}"/>'
    write(name, "Saldovo concept B — Zeilen-S", body)


def c4_container(name, tile="square"):
    # App-icon container (cream tile) with a Zeilen-S knocked out (centerline stroke in a mask)
    d = ('M 164 74 H 110 A 18 18 0 0 0 92 92 V 110 A 18 18 0 0 0 110 128 '
         'H 146 A 18 18 0 0 1 164 146 V 164 A 18 18 0 0 1 146 182 H 92')
    if tile == "square":
        shape = '<rect x="16" y="16" width="224" height="224" rx="54" fill="#111111"/>'
    else:
        shape = '<circle cx="128" cy="128" r="112" fill="#111111"/>'
    body = f'''  <defs>
    <mask id="cut-c4">
      <rect width="256" height="256" fill="#fff"/>
      <path d="{d}" fill="none" stroke="#000" stroke-width="22" stroke-linecap="round"/>
    </mask>
  </defs>
  <g mask="url(#cut-c4)">
    {shape}
  </g>'''
    write(name, "Saldovo concept C4 — Gehäuse-S", body)


if __name__ == "__main__":
    b_filled("b-zeilen-filled-v2.svg", rc=31)
    b_filled("b-zeilen-filled-v1b.svg", rc=28)
    c4_container("c4-gehaeuse-rect-v1.svg", "square")
    c4_container("c4-gehaeuse-round-v1.svg", "round")
    print("ok")

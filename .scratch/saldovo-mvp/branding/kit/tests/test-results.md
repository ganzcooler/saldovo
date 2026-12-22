# Prüfprotokoll — Logo-Kit „Zwei Hälften“ (2026-12-22)

## 1. SVG-Audit (`svg_audit.py`)

| Gruppe | Ergebnis |
|---|---|
| `source/saldovo-symbol.svg`, `-small.svg`, `-reversed-optical.svg` | 100/100, keine Findings |
| `logos/symbol/*.svg` (black/white/mono/square/small/reversed) | 100/100, keine Findings |
| `app/icons/saldovo-app-icon.svg`, `-light.svg` | 100/100 |
| `app/android/ic_launcher_background.svg`, `ic_launcher_composite.svg` | 100/100 |
| `app/android/ic_launcher_foreground.svg`, `ic_launcher_monochrome.svg` | 99/100 (INFO: viel Rand = Safe Zone) |
| `app/icons/web/favicon.svg`, `favicon-mark.svg` | 100/100 |
| `social/saldovo-avatar.svg` | 99/100 (INFO Kleinformat/Rand) |
| `logos/horizontal/*.svg`, `logos/stacked/*.svg` | 99/100 (INFO: 226 Anker aus Text-Konturen; beabsichtigt) |

Keine FAIL- oder WARN-Findings in irgendeiner Datei.

## 2. Farbe & Kontrast (WCAG)

| Paar | Ratio |
|---|---|
| Paper `#F5F2EB` auf Primary `#1E5B45` | 7,12 : 1 |
| Weiß auf Primary `#1E5B45` | 7,96 : 1 |
| Primary auf Paper / Weiß | 7,12 : 1 / 7,96 : 1 |
| Ink `#1C231F` auf Paper `#F5F2EB` | 14,34 : 1 |
| Paper auf Dark BG `#121614` | 16,32 : 1 |
| Dark Primary `#9ED2B7` auf Dark BG `#121614` | 10,74 : 1 |
| Primary `#1E5B45` auf Dark BG `#121614` | 2,29 : 1 → unzulässig |
| Accent `#B4763B` auf Paper | 3,36 : 1 → nur große Grafik, kein Kleintext |

Empfohlene Rollen: Primary-Fläche `#1E5B45` + Paper-Symbol `#F5F2EB`
(7,12:1); helle Alternative umgekehrt; Dark-Lockup `#9ED2B7`/`#F1F4F1` auf
`#121614`.

## 3. Größentests

- **Small-Size-Cut-Vergleich** (`../../tests/small-size/preview-tiles.png`):
  Base (R 68, Spalt 24) vs. Kandidaten mit größerem Spalt bei 16/24/32/48 px
  und als Tile 48/96/192 px. Gewählt: **R 71, Versatz 26, Spalt 32**
  (`saldovo-symbol-small.svg`) — klarster Spalt bei 16 px.
- **Preview-Sheet Symbol** (`preview-symbol-color.png`): Größen 16–256 px,
  Pixel-Test 16/32/48 px auf Weiß/Schwarz, Hintergründe (Weiß, hell, Schwarz,
  Brand-Grün, Foto, Pattern), Graustufen, Ein-Farbe, Blur, Spiegelung, 180°-
  Drehung, Browser-Tab, App-Icon, Avatar, Website-Header, Visitenkarte.
  Shelf-Test gegen 11 Referenzen aus `payments-fintech`: eigene Marke bleibt
  durch runde, horizontale Zweiteilung klar unterscheidbar.
- **Reverse optisch:** R 68 → 66,5 (ca. 2,2 % Dünnung), Spalt/Versatz
  unverändert; als `saldovo-symbol-reversed-optical.svg` (Paper auf Dunkel/
  Primary) hinterlegt.
- **Lockup-Mindestgrößen** (`lockup-sizes.png`): horizontal 160 px / color
  auf Paper, 200 px reversed auf `#1E5B45`; gestapelt 112 px / 180 px; dark
  `color-dark` auf `#121614` — alles lesbar, Wortmarke klar.

## 4. Android-Adaptive-Icon (rechnerisch + visuell)

- Layer 108 × 108 dp; Safe Zone ⌀ 66 dp (Radius 33 dp).
- Foreground: Small-Size-Cut, Breite 60 dp, Höhe ca. 53,8 dp, zentriert auf
  (54,54) dp. Maximale radiale Ausdehnung ≈ **30,4 dp** < 33 dp.
- Vorschau (`app/android/preview.png`): Full Layer 108 dp, Kreis-Maske,
  Rounded-Square-Maske, Monochrome (illustrativer Tint), 48-px-Icon — alles
  lesbar/zentriert. Alle SVG-Layer sind wohlgeformt und geparst; die
  Vector-Drawable-/`mipmap-anydpi`-XMLs sind wohlgeformt, aber **nicht in
  einem Android-Build kompiliert** (es gibt noch kein App-Projekt; Ticket 28
  ist Doku).

## 5. Web-Icons / Favicon

- `favicon.svg` (grüne Tile, Small-Cut, Skalierung 0,76) gerendert als
  16/32/48 px und in `favicon.ico` gebündelt; bei 16 px sind beide Hälften
  und der Spalt noch erkennbar.
- `apple-touch-icon.png` 180, `icon-192.png`, `icon-512.png` (vollflächig
  Primary, Paper-Symbol 0,70), `maskable-512.png` (Symbol 0,50, sicher in
  Masken), `site.webmanifest` (`theme_color`/`background_color` `#1E5B45`),
  `head-snippet.html` vorhanden.

## 6. Noch offen

- Markenrecherche/Trademark-Clearance vor Veröffentlichung.
- CMYK/Pantone-Andruck bei Printbedarf (Werte sind Näherungen).
- Test auf physischen Launchern/OS-Varianten (Samsung, Pixel, Material You)
  und ggf. Parallax-Check.

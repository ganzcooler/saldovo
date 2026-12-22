# Saldovo Logo-Kit — „Zwei Hälften“ (Ticket 28)

Vollständiges Kit zur gewählten Richtung **A · Zwei Hälften** (Entscheidung
2026-12-22). Doku/Prototyp im Sinne von Ticket 28 — **keine Implementierung**.
Details und Regeln: [`guidelines/brand-guidelines.md`](guidelines/brand-guidelines.md).

## Auf einen Blick

- **Zeichen:** zwei gleiche Halbscheiben, horizontal versetzt, getrennt durch
  eine Waagerechte (R 68, Versatz 26, Spalt 24 auf 256er-Raster).
- **Small-Size-Cut:** R 71, Versatz 26, Spalt 32 — für Favicon/kleine Größen.
- **Primärfarbe App-Icon:** Primary `#1E5B45` als Fläche, Paper `#F5F2EB` als
  Symbol (Kontrast 7,12:1). Helle Alternative: Paper-Fläche, Primary-Symbol.
- **Typografie:** „Saldovo“ bleibt in der App Live-Text (System-Sans/Inter,
  Ticket 27); Lockup-SVGs enthalten die Wortmarke als Kontur aus Inter
  SemiBold (SIL OFL 1.1) für Präsentation/Handoff — kein Font-Asset, keine
  gezeichnete Ersatz-Wortmarke.
- **Android:** Adaptive Icon 108 dp, Safe Zone 66 dp; Foreground 60 dp breit
  (max. radiale Ausdehnung 30,4 dp < 33 dp); Background `#1E5B45`; Monochrome-
  Layer für Themed Icons; Vector Drawables + `mipmap-anydpi-v26`/`-v33` liegen
  bereit. Kein eigener Splash.
- **Lizenz:** projekt-eigenes Vektor-SVG unter **GPL-3.0**; Inter-Konturen
  SIL OFL 1.1; keine fremden Stock-/Font-Assets.

## Inhalt

```
kit/
├── README.md                     ← dieses Handover
├── guidelines/
│   └── brand-guidelines.md       ← kompakte Anwendungs-Guidelines (DE)
├── source/                       ← Master (SVG, schwarz): Symbol, Small-Cut,
│                                    Reverse-optisch, horizontales & gestapeltes Lockup
├── logos/
│   ├── symbol/                   ← black/white/mono-1e5b45/mono-f5f2eb, small-Cut,
│   │                               reversed-optical, square
│   ├── horizontal/               ← color, color-dark, black, white, mono, PNGs
│   └── stacked/                  ← color, color-dark, black, white, mono, PNGs
├── app/
│   ├── icons/                    ← App-Icon (Primary + Light) als SVG/PNG 512/1024
│   │   └── web/                  ← favicon.ico/svg/png, favicon-mark, apple-touch,
│   │                               icon-192/512, maskable-512, site.webmanifest,
│   │                               head-snippet, favicon-Small-Cut-Tile
│   └── android/                  ← 4 SVG-Layer + preview.png + README
│       └── res/                  ← Vector Drawables, colors.xml,
│                                   mipmap-anydpi-v26/ und -v33/
├── social/
│   └── saldovo-avatar.svg/.png   ← runder grüner Avatar mit Paper-Symbol
├── presentation/
│   ├── spec.json                 ← Board-Spec (final: true, farbig)
│   ├── saldovo-final-board.html  ← 5 Slides (HTML)
│   └── slides/slide-01…05.png    ← Slides als PNG
└── tests/
    ├── test-results.md           ← Prüfprotokoll
    ├── preview-symbol-color.*    ← Preview-Sheet (Größen, Pixel, BGs, Shelf)
    └── lockup-sizes.*            ← Mindestgrößen-/Reverse-Check der Lockups
```

## Kurz übernehmen

1. **App-Assets:** `source/` + benötigte Varianten aus `logos/` und
   `social/` in den späteren App-Asset-Ordner legen (z. B. `assets/branding/`).
2. **Android:** Inhalt von `app/android/res/` nach
   `android/app/src/main/res/` kopieren; siehe `app/android/README.md`.
3. **Web/PWA:** `app/icons/web/` samt `head-snippet.html` und
   `site.webmanifest` übernehmen.
4. **In-App-Regeln (Ticket 27):** Icon + „Saldovo“ als Text nur auf
   Onboarding-Willkommensbildschirm und „Über“; sonst kein Branding, kein
   eigener Splash.
5. **Pflicht vor Launch:** professionelle Markenrecherche/Trademark-Search;
   CMYK/Pantone-Andruck nur bei Printbedarf (Näherungen, siehe Guidelines).

## Prüfung & Reproduktion

- Audits: `svg_audit.py` — Symbolvarianten/App-Icons/Web **100/100**;
  Lockups **99/100** (nur INFO: 226 Anker durch Text-Konturen, gewollt);
  keine FAIL/WARN. Details: [`tests/test-results.md`](tests/test-results.md).
- Visuell geprüft: 16/24/32/64 px, Ein-Farbe, Grün auf hell/dunkel, Reverse,
  Android-Masken, Favicon, Lockup-Mindestgrößen, Shelf-Test gegen 37
  `payments-fintech`-Logos.
- Reproduktion: Master/Exports mit den Skill-Skripten unter
  `.agents/skills/logo-design/scripts/` und den Generator-Skripten in
  `../tools/` (`gen_final_concepts.py`, `make_lockups.js`,
  `build_kit_assets.py`); Board: `presentation_board.py presentation/spec.json`.

## Offene Punkte

- **Trademark-Clearance** (Markenrecherche, Reverse Image Search) — nicht
  Teil dieses Kits und nicht ersetzbar durch die Library-Prüfung.
- **Print:** CMYK/Pantone sind Näherungen; vor Druck gegen Profil/Farbfächer
  prüfen.
- **Implementierung:** Ticket 28 bleibt Doku; Übernahme in App/Android/Web
  und Spec-Konsolidierung (Ticket 18) sind Folgeschritte.
- **Evaluation am Gerät:** Adaptive Icon / Themed Icon auf echten Launchern
  (Samsung/Pixel/One UI/Material You) sowie Parallax kurz gegentesten.

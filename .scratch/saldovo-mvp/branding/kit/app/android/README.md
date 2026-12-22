# Android Adaptive Icon — Handoff

Alle Angaben sind aus dem Kit abgeleitet; **keine Implementierung**.

## Spezifikation

- **Layer:** 108 × 108 dp (`viewBox="0 0 108 108"`), sichtbarer Bereich 72 dp,
  Safe Zone zentraler Kreis ⌀ 66 dp.
- **Background:** `#1E5B45`, vollflächig (`@color/ic_launcher_background`).
- **Foreground:** Symbol im Small-Size-Cut, `#F5F2EB`, sichtbare Breite
  **60 dp**, Höhe ca. **53,8 dp**, zentriert auf (54, 54) dp; maximale
  Ausdehnung ab Mitte ca. **30,4 dp** (< 33 dp Safe-Zone-Radius).
- **Monochrome (Android 13+):** gleiche Geometrie, `#FFFFFF`, transparenter
  Hintergrund; System tintet die Ebene.
- **Kein Legacy-PNG-Satz nötig:** minSdk 26 unterstützt Adaptive Icons; das
  Icon übersteht Kreis-, Squircle- und Rounded-Square-Masken.
- **Kein eigener Splash:** Ab Android 12 nutzt der System-Splash automatisch
  das Launcher-Icon auf dem Theme-Hintergrund.

## Dateien

| Datei | Zweck |
|---|---|
| `ic_launcher_background.svg` | Background-Layer (108 dp, `#1E5B45`) |
| `ic_launcher_foreground.svg` | Foreground-Layer (108 dp, Paper-Symbol) |
| `ic_launcher_monochrome.svg` | Monochrome-Layer (108 dp, weiß) |
| `ic_launcher_composite.svg` | Nur Vorschau: Background + Foreground |
| `preview.png` | Masken-/Monochrome-/48-px-Vorschau |
| `res/drawable/ic_launcher_foreground.xml` | Vector Drawable (Kopie nach `android/app/src/main/res/drawable/`) |
| `res/drawable/ic_launcher_monochrome.xml` | Vector Drawable (API 33+ / Themed Icons) |
| `res/values/colors.xml` | `ic_launcher_background` = `#1E5B45` |
| `res/mipmap-anydpi-v26/ic_launcher.xml`, `ic_launcher_round.xml` | Adaptive Icon ohne Monochrome (API 26–32) |
| `res/mipmap-anydpi-v33/ic_launcher.xml`, `ic_launcher_round.xml` | Adaptive Icon inkl. `<monochrome>` (API 33+) |

Die XML-Dateien sind fertige Handoff-Vorlagen für `android/app/src/main/res/`.
Wenn das Projekt bereits ein eigenes `ic_launcher` besitzt, nur die Drawables/
Farben übernehmen und die `mipmap-anydpi-*`-Dateien entsprechend mergen.
`applicationId`/`namespace` bleiben `de.saldovo.app`, App-Label „Saldovo“
(Ticket 27).

## Regeln

- Keine anderen Farben, keine Verläufe/Schatten, keine zusätzlichen Icons.
- Kein eigener Splash Screen, kein separates Splash-Asset.
- Icon + „Saldovo“ als Live-Text nur auf Onboarding und „Über“.
- Details: `../guidelines/brand-guidelines.md`.

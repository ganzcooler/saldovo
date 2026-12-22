# Saldovo — Logo-Guidelines (kompakt)

> Für Entwicklung, Design und Kommunikation. Die App-Oberfläche bleibt ruhig und
> deutsch (Ticket 08/27); dieses Kit liefert nur das Zeichen, seine Varianten und
> die Regeln dafür.

## 1. Die Idee

**Zwei Hälften.** Zwei gleich große Halbscheiben sind horizontal versetzt und
durch eine Waagerechte getrennt. Sie lesen sich als **S** (Saldovo), als
**Balance** zweier gleich schwerer Seiten (Vermögen/Verbindlichkeiten,
Einnahmen/Ausgaben, Plus/Minus) und als ruhiges, warmes Zeichen gegen die
blaue Pfeil-und-Schild-Ästhetik der Fintech-Kategorie.

- Aufbau: Halbkreis-Radius **R = 68**, Versatz **26** nach links/rechts,
  Spalthöhe **24** (auf dem 256er-Raster; 180°-punktsymmetrisch um die Mitte).
- Small-Size-Cut (`*-small*`): **R = 71**, Versatz **26**, Spalt **32** — größerer
  Spalt und etwas vollere Form für Favicon/kleine UI-Größen.
- Der Spalt ist das Maß aller Dinge: **x = Spalthöhe** (im Master 24/256).

## 2. Dateien & Varianten

Alle Pfade relativ zu `kit/`.

| Zweck | Datei(en) |
|---|---|
| Master (Quelle, schwarz) | `source/saldovo-symbol.svg`, `source/saldovo-symbol-small.svg`, `source/saldovo-horizontal.svg`, `source/saldovo-stacked.svg` |
| Symbol einfarbig | `logos/symbol/saldovo-symbol-{black,white,mono-1e5b45,mono-f5f2eb}.svg` |
| Symbol optisch gedünnt (Reverse) | `logos/symbol/saldovo-symbol-reversed-optical.svg` (Paper `#F5F2EB`, R 66,5) |
| Symbol Small-Size-Cut | `logos/symbol/saldovo-symbol-small-{black,white,mono-1e5b45,mono-f5f2eb}.svg` |
| Symbol quadratisch (Avatar/Export) | `logos/symbol/saldovo-symbol-square.svg` |
| Horizontales Lockup | `logos/horizontal/saldovo-horizontal-{color,color-dark,black,white,mono-1e5b45,mono-f5f2eb}.svg` (+ PNG 1200/2400) |
| Gestapeltes Lockup | `logos/stacked/saldovo-stacked-{color,color-dark,black,white,mono-1e5b45,mono-f5f2eb}.svg` (+ PNG 1200) |
| App-Icon | `app/icons/saldovo-app-icon.svg` (Primary-Fläche) · `saldovo-app-icon-light.svg` (helle Variante) + PNG 512/1024 |
| Android Adaptive Icon | `app/android/ic_launcher_{background,foreground,monochrome,composite}.svg` + `res/` (Vector Drawables, `colors.xml`, `mipmap-anydpi-v26` & `-v33`) |
| Web/PWA | `app/icons/web/`: `favicon.svg`, `favicon.ico`, `favicon-16/32/48.png`, `favicon-mark.svg`, `apple-touch-icon.png`, `icon-192.png`, `icon-512.png`, `maskable-512.png`, `site.webmanifest`, `head-snippet.html` |
| Social | `social/saldovo-avatar.svg`, `saldovo-avatar-512.png` |

**Farbvarianten richtig wählen**

- **color**: Symbol Primary `#1E5B45`, Wortmarke Ink `#1C231F` — für Paper/Weiß.
- **color-dark**: Symbol Dark-Primary `#9ED2B7`, Wortmarke Dark-Ink `#F1F4F1` — für Dark-BG `#121614`.
- **mono-1e5b45**: alles Primary-Grün — für helle Flächen, Stempel, Ein-Farb-Druck.
- **mono-f5f2eb** / **white**: alles Paper/Creme bzw. Weiß — für Primary-Grün, dunkle Flächen, Fotos mit ruhigem Hintergrund.
- **black**: reines Schwarz — für Formulare, Fax, Stempel, Ein-Farb-Druck.
- **reversed-optical**: Reverse auf dunklem Grund optisch leicht gedünnt (2 %), damit die helle Form nicht größer wirkt.
- **Small-Size-Cut**: nur für Favicon, 16–32 px, Social-Avatar; nicht für große Darstellungen.

## 3. Schutzzone & Mindestgrößen

**Schutzzone:** Rund um Symbol oder Lockup mindestens **1 × x** frei halten,
wobei **x = Spalthöhe** des Symbols in der jeweiligen Größe ist (im Master
24 von 256 Einheiten, also ca. 12,8 % der sichtbaren Symbolbreite). Auf
Präsentationsflächen großzügiger: 2 × x. In der Schutzzone stehen keine Texte,
Icons, Rahmen oder andere Marken.

**Mindestgrößen** (geprüft):

| Version | Screen | Print (ca.) |
|---|---|---|
| Symbol regulär | 24 px | 8 mm Breite |
| Symbol Small-Size-Cut | 16 px (Favicon/UI) | 6 mm |
| Horizontales Lockup | 160 px Breite | 40 mm Breite |
| Gestapeltes Lockup | 112 px Breite | 30 mm Breite |

App-Icon: Android Adaptive Icon übernimmt Skalierung/Schutz; Web-Icon-Set
enthält 16–512 px. Unter den Mindestgrößen bitte Small-Size-Cut bzw. das
passende PNG/Favicon verwenden.

## 4. Farbe

### Kernpalette (aus Ticket 08, keine neuen Brand-Farben)

| Name | HEX | RGB | CMYK (Näherung*) | Pantone (ca.) | Rolle |
|---|---|---|---|---|---|
| Primary Green | `#1E5B45` | 30 91 69 | 67 / 0 / 24 / 64 | 554 C | Icon-Fläche, Symbol auf hell, UI-Primary Light |
| Paper | `#F5F2EB` | 245 242 235 | 0 / 1 / 4 / 4 | 9224 C | Symbol auf Primary, Light-Hintergrund |
| Ink | `#1C231F` | 28 35 31 | 20 / 0 / 11 / 86 | 419 C | Wortmarke auf hell, Text Light |
| Accent Copper | `#B4763B` | 180 118 59 | 0 / 34 / 67 / 29 | 7572 C | nur UI-Akzent (z. B. Über-Budget), **nicht** im Logo |
| Dark BG | `#121614` | 18 22 20 | 18 / 0 / 9 / 91 | — | Dark-Hintergrund |
| Dark Surface | `#1B211E` | 27 33 30 | 18 / 0 / 9 / 87 | — | Dark-Karten |
| Dark Ink | `#F1F4F1` | 241 244 241 | 1 / 0 / 1 / 4 | — | Text/Wortmarke Dark |
| Dark Primary Mint | `#9ED2B7` | 158 210 183 | 25 / 0 / 13 / 18 | — | Symbol/Wortmarke Dark-Akzent |

\* CMYK-Werte sind rechnerische Näherungen ohne ICC-Profil; vor Druck gegen
Papier/Profil und Pantone-Fächer prüfen. Für Web/Screen gelten HEX/RGB exakt.

### Kontraste (WCAG, geprüft)

| Kombination | Verhältnis |
|---|---|
| Paper `#F5F2EB` auf Primary `#1E5B45` | **7,12 : 1** |
| Weiß auf Primary `#1E5B45` | **7,96 : 1** |
| Primary `#1E5B45` auf Paper `#F5F2EB` / Weiß | **7,12 : 1** / **7,96 : 1** |
| Ink `#1C231F` auf Paper `#F5F2EB` | **14,34 : 1** |
| Paper `#F5F2EB` auf Dark BG `#121614` | **16,32 : 1** |
| Dark Primary `#9ED2B7` auf Dark BG `#121614` | **10,74 : 1** |
| Primary `#1E5B45` auf Dark BG `#121614` | 2,29 : 1 — **nicht verwenden** |
| Accent `#B4763B` auf Paper `#F5F2EB` | 3,36 : 1 — nur große Grafik, kein Kleintext |

**Empfohlene Rollen (Ticket 28):** Primär-Icon = **Primary-Grün `#1E5B45` als
Fläche mit Paper `#F5F2EB` als Symbol**. Die **helle Alternative** dreht die
Rollen (Paper-Fläche, Primary-Symbol) und ist für helle Präsentationsflächen,
Dokumentation und Print gedacht — nicht der Standard-Launcher. Dunkle Flächen
nutzen Paper/Weiß oder Dark-Primary `#9ED2B7`; nie Primary-Grün auf Dark BG.

**Erlaubte Paare:** Primary-Symbol auf Paper/Weiß · Paper/Weiß-Symbol auf
Primary/Dark · Ink-Wortmarke auf Paper/Weiß · Schwarz auf Weiß · Color-lockups
auf Paper (`color`) bzw. Dark BG (`color-dark`). Keine Verläufe, Schatten,
Leuchteffekte oder zusätzlichen Farben.

## 5. Typografie & Wortmarke

- **Produkt-Typografie (unverändert Ticket 08/27):** Inter bzw. System-Sans
  (`Inter, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Arial,
  sans-serif`); Beträge mit tabellarischen Ziffern; UI-Größen bleiben wie in
  Ticket 08. Kein eigenes Font-Asset im Produkt, keine gezeichnete Wortmarke
  als Text-Ersatz.
- **In der App** wird „Saldovo“ als **Live-Text** in den bestehenden
  Typografie-Stilen gesetzt (Onboarding-Willkommensbildschirm und „Über“).
- **Lockup-SVGs** (für Präsentation, Dokumentation, ggf. spätere Außenflächen)
  enthalten „Saldovo“ als **Kontur** aus **Inter SemiBold** (SIL Open Font
  License 1.1); das ist eine reine Text-Kontur, keine eigene Zeichnung und kein
  neues Font-Asset im Produkt. Nicht in anderen Schriften nachbauen, nicht
  verzerren, nicht neu setzen.
- Wortmarke immer aus den mitgelieferten Lockup-Dateien verwenden; Abstände
  zwischen Symbol und Wort sind fix (horizontal: 76 Einheiten; gestapelt:
  40 Einheiten im Master).
- Keine Tagline im Logo (für v1 nicht definiert).

## 6. Android Adaptive Icon & Web

**Android (minSdk 26, Flutter — ADR 0005):**

- Layer: **108 × 108 dp**; sichtbarer Bereich 72 dp; **Safe Zone** zentraler
  Kreis **66 dp** Durchmesser; 18 dp Rand je Seite für Parallax.
- **Background:** vollflächig `#1E5B45`.
- **Foreground:** Small-Size-Cut-Symbol in `#F5F2EB`, sichtbare Breite
  **60 dp** × Höhe ca. **53,8 dp**, zentriert auf (54, 54) dp; maximale
  Ausdehnung ab Mitte ca. **30,4 dp** < 33 dp Safe-Zone-Radius. Dadurch
  überstehen Kreis-, Squircle- und Rounded-Square-Masken.
- **Monochrome (Android 13+ / Themed Icons):** gleiche Geometrie, `#FFFFFF`,
  transparenter Hintergrund; das System tintet die Ebene.
- **Dateien:** `app/android/ic_launcher_{background,foreground,monochrome}.svg`
  (108er-viewBox) und `app/android/res/` mit fertigen Vector-Drawables,
  `values/colors.xml` sowie `mipmap-anydpi-v26/` und `-v33/` (mit
  `<monochrome>`). Einfach in den Android-`res`-Ordner übernehmen; Pfade/IDs
  sind `ic_launcher`, `ic_launcher_round`, `ic_launcher_background`,
  `ic_launcher_foreground`, `ic_launcher_monochrome`.
- **Kein Legacy-PNG-Satz nötig:** minSdk 26 unterstützt Adaptive Icons; für
  Launcher genügt das Adaptive Icon (inkl. runder Maske).
- **Kein eigener Splash Screen:** Ab Android 12 zeigt das System automatisch
  das Launcher-Icon auf dem Theme-Hintergrund; kein zusätzliches Splash-Asset.
- **App-Label:** „Saldovo“ (Title Case), `applicationId`/`namespace`
  `de.saldovo.app` — unverändert laut Ticket 27.

**Web/PWA:** `app/icons/web/` enthält Favicon (SVG/ICO/PNG), Apple-Touch-Icon
(180), 192/512-Icons, Maskable 512 (Symbol auf 50 % skaliert, sicher für
Masken), `site.webmanifest` (`theme_color`/`background_color` `#1E5B45`) und
`head-snippet.html`. Favicons nutzen die Small-Size-Cut-Tile.

## 7. Einsatz im Produkt

Laut Ticket 27/28:

- **Erlaubt:** App-Icon im Launcher/System; **Icon + „Saldovo“ als Text** auf
  dem Onboarding-Willkommensbildschirm und im „Über“-Screen (jeweils mit
  ausreichend Schutzzone).
- **Nicht erlaubt:** Branding in Headern, Sheets, Snackbars oder anderen
  Screens; eigener Splash Screen; Werbe-/Marketingflächen in der App;
  wiederkehrende Icon-Deko. Die ruhige Design-Sprache aus Ticket 08 bleibt
  unverändert.
- **Dark Mode:** In der App wird das Icon auf dunklen Flächen mit Paper-Symbol
  auf Primary-Fläche oder Dark-Primary verwendet; der Launcher zeigt das
  normale Adaptive Icon. Für dunkle Außenflächen `color-dark` bzw.
  `mono-f5f2eb`/`white` nehmen.

## 8. Don'ts

- Nicht verzerren, stauchen, drehen oder spiegeln; nicht die Hälften einzeln
  verschieben oder den Spalt verkleinern.
- Nicht die beiden Hälften unterschiedlich färben oder eine Hälfte aussparen —
  beide Hälften sind gleich gewichtig und gleichfarbig.
- Keine Kontur, keinen Schatten, Verlauf, Glow oder 3D-Effekt hinzufügen.
- Keine anderen Farben als die freigegebenen Paare; kein Primary-Grün auf
  dunklem Grund (Kontrast 2,29:1).
- Nicht in einen grünen Kreis oder fremde Container setzen (S-Bahn-Assoziation
  im DACH-Raum!); erlaubte Container sind nur die App-Icon-/Avatar-Flächen aus
  diesem Kit.
- Nicht auf unruhige Fotos/Patterns ohne ruhige Fläche oder Container legen.
- Symbol optisch gedünnt nur als Reverse-Variante verwenden; Small-Size-Cut
  nicht für große Darstellungen missbrauchen.
- Wortmarke nicht in anderen Schriften/Stilen nachbauen oder mit Tagline
  ergänzen.
- Keine fremden Stock-/Font-Assets einsetzen; keine Verbindung zu bestehenden
  Marken suggerieren.

## 9. Lizenz, Herkunft & offene Punkte

- **Quelle/Lizenz:** projekt-eigenes Vektor-SVG, **GPL-3.0** (Ticket 27/28,
  ADR 0005). Keine fremden Stock-Assets; die Wortmarken-Konturen stammen aus
  **Inter SemiBold** (SIL Open Font License 1.1). Aktueller Ablageort:
  `.scratch/saldovo-mvp/branding/kit/`; bei der Umsetzung in die App nach
  `assets/branding/` bzw. Android-`res/` übernehmen.
- **Getestet:** `svg_audit.py` 100/100 für Symbolvarianten/App-Icons/Web;
  Lockups 99/100 (nur INFO: 226 Anker durch Text-Konturen, beabsichtigt);
  16/24/32/64 px, Ein-Farbe, Grün auf hell/dunkel, Shelf-Test gegen
  `payments-fintech`, Android-Safe-Zone rechnerisch geprüft.
- **Offen vor Launch:** professionelle Markenrecherche/Trademark-Clearance
  (kann hier nicht geleistet werden), CMYK/Pantone-Andruck bei Printbedarf.
  Dieses Kit ist Doku/Prototyp im Sinne von Ticket 28 — **keine
  Implementierung**.

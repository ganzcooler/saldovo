# App-Icon & Logo

Type: prototype
Status: resolved
Blocked by:

## Question

Welche visuelle Richtung und technische Ausgestaltung haben App-Icon und ggf. Logo für Saldovo v1 – Konzept/Marke, Farbrolle, Quelle/Lizenzpfad und Android-Adaptive-Aufbau inklusive Themed-Icon?

## Notes

- **Ausgelagert aus [Produktname, Branding & technische Bezeichner](27-branding-identifiers.md):** In der Session zu Ticket 27 wurde das Icon/Logo bewusst in eine separate Session verschoben. Der Rest des Brandings und die technischen Bezeichner sind dort bereits entschieden.
- **Festgelegt (nicht erneut öffnen):**
  - Produktname **Saldovo**, App-Label **Saldovo**, technischer Slug `saldovo`.
  - `applicationId`/`namespace` **`de.saldovo.app`**; Dart-Paket `saldovo`.
  - Design-Tokens aus [Ticket 08](08-design-system-navigation.md) sind der vollständige Brand (Primary `#1E5B45`, Accent `#B4763B`, Warm-Neutral Light/Dark, System-Sans); **keine** Brand-Abweichung, kein eigenes Font-Asset, keine separate Wortmarke als Text-Ersatz. „Saldovo“ läuft in der UI als Text in den bestehenden Typografie-Stilen.
  - **Kein eigener Splash Screen** (Performance); ab Android 12 nutzt der nicht abschaltbare System-Splash automatisch das Launcher-Icon auf dem Theme-Hintergrund, API 26–30 zeigen bis zum ersten Frame den Theme-Hintergrund.
  - In-App-Einsatz: Icon + „Saldovo“ als Text auf Onboarding-Willkommensbildschirm und „Über“; sonst keine Brand-Elemente. Onboarding-Inhalt siehe [Ticket 25](25-onboarding-default-data.md), „Über“/Accessibility siehe [Ticket 26](26-empty-states-accessibility.md).
  - Lizenz **GPL-3.0**, keine Telemetrie ([ADR 0004](../../../docs/adr/0004-no-telemetry-ever.md)); Android minSdk 26, Flutter ([ADR 0005](../../../docs/adr/0005-flutter-for-the-android-mvp.md)).
- **Zu entscheiden (Fragen dieser Session):**
  - Icon-/Logo-Konzept und -Richtung (visuelle Idee, Wiederkennbarkeit bei Launcher-Größe, kein Text im Icon).
  - Farbrolle (z. B. Primary-Grün mit Creme-Symbol vs. Creme-Fläche mit grünem Symbol), Kontrast auch klein und monochrom.
  - Quelle/Lizenzpfad (z. B. projekt-eigenes Vektor-SVG unter GPL-3.0 im Repo vs. andere Herstellung; keine fremden Stock-/Font-Assets).
  - Android-Umsetzung: Adaptive Icon (108-dp-Layer, 66-dp-Safe-Zone, Vordergrund/Hintergrund), Monochrome-Layer für Themed Icons (Android 13+), Round/Launcher-Varianten; da minSdk 26 ggf. kein Legacy-PNG-Satz nötig.
  - Ggf. Logo-Lockup für Onboarding/„Über“ (Icon + Wortmarke als Text) und Umgang mit Light/Dark.
- **Methode:** Typ `prototype` – visuelle Exploration mit dem `prototype`-Skill; Ergebnis ist ein gewähltes Konzept/Asset, das die Spec ([Ticket 18](18-spec-consolidation.md)) übernimmt. Keine Implementierung.
- **Leitplanken:** [Design-System, Navigation & App-Shell](08-design-system-navigation.md) (ruhig, kontrastreich, keine verspielten Effekte; Material 3; Light/Dark), Ticket 26 (Kontrast-/Accessibility-Regeln), Lizenz GPL-3.0, keine Telemetrie, keine Cloud-/Marken-Zwänge.
- **Output:** Gewähltes Icon-/Logo-Konzept, Farb-/Layer-Spezifikation, Quelle/Lizenz und Konsequenzen für Spec ([Ticket 18](18-spec-consolidation.md)) und ggf. bestehende Tickets.

## Answer

**Ergebnis:** Gewählt ist **A · Zwei Hälften** (Entscheidung 2026-12-22). Das vollständige Icon-/Logo-Kit mit Guidelines, Varianten, App-/Web-Icons, Android-Adaptive-Layern, Präsentationsboard und Prüfprotokoll liegt unter [`../branding/kit/`](../branding/kit/README.md); die Exploration davor unter [`../branding/`](../branding/brief.md). Das Kit ist Doku/Prototyp – **keine Implementierung**.

### 1. Konzept & Richtung

- **Zeichen:** Zwei identische Halbscheiben (R 68), 26 Einheiten horizontal versetzt, getrennt durch eine 24er-Waagerechte auf dem 256er-Raster; 180°-punktsymmetrisch um die Mitte. Es liest sich als **S** (Saldovo), als **Balance** zweier gleich schwerer Seiten (Vermögen/Verbindlichkeiten, Einnahmen/Ausgaben) und als ruhiges, warmes Zeichen gegen die blaue Fintech-Kategorie.
- **Small-Size-Cut:** R 71, Versatz 26, Spalt 32 – für Favicon, 16–32 px, Social-Avatar und Android-Foreground; nicht für große Darstellungen.
- **Kein Text im Icon**, keine Wortmarke als Ersatz, keine Tagline. Finalisten B (Zeilen-S) und C (Summen-S) wurden verworfen; Details und Begründung im [Brief](../branding/brief.md).
- **Schutzzone:** mindestens 1 × Spalthöhe (`x`) um Symbol/Lockup (im Master 24/256), auf Präsentationsflächen 2 × x. **Mindestgrößen:** Symbol 24 px, Small-Size-Cut 16 px, horizontales Lockup 160 px, gestapeltes Lockup 112 px.
- **Regeln:** nicht verzerren/spiegeln/drehen, Hälften nicht einzeln verschieben oder unterschiedlich färben, keine Kontur/Schatten/Verlauf/Glow, keine fremden Container (u. a. kein grüner Kreis wegen S-Bahn-Assoziation), keine weiteren Farben. Details: [Logo-Guidelines](../branding/kit/guidelines/brand-guidelines.md).

### 2. Farbrolle

- **Standard-App-Icon:** Primary `#1E5B45` als Fläche, Paper `#F5F2EB` als Symbol – Kontrast **7,12:1**. **Helle Alternative:** Paper-Fläche mit Primary-Symbol (für helle Präsentationsflächen, Doku, Print; nicht der Standard-Launcher).
- **Dark-Kontexte:** Paper/Weiß oder Dark-Primary `#9ED2B7` auf Dark BG `#121614` (10,74:1). **Primary `#1E5B45` auf Dark BG ist unzulässig** (2,29:1).
- **Accent `#B4763B`** bleibt reiner UI-Akzent (z. B. Über-Budget) und ist **nicht** Teil des Logos. Keine neuen Brand-Farben oder Tokens; Palette unverändert aus [Ticket 08](08-design-system-navigation.md).
- **Erlaubte Paare:** Primary-Symbol auf Paper/Weiß; Paper/Weiß-Symbol auf Primary/Dark; Ink-Wortmarke auf Paper/Weiß; Schwarz auf Weiß; `color`-Lockups auf Paper, `color-dark` auf Dark BG. Keine Verläufe, Schatten oder Leuchteffekte.

### 3. Quelle, Lizenz & Dateien

- **Quelle/Lizenz:** projekt-eigenes Vektor-SVG unter **GPL-3.0**, keine fremden Stock-/Font-Assets. Aktueller Ablageort: [`../branding/kit/`](../branding/kit/README.md); bei der späteren Umsetzung nach `assets/branding/` bzw. Android-`res/` übernehmen.
- **Master:** [`source/saldovo-symbol.svg`](../branding/kit/source/saldovo-symbol.svg), [`saldovo-symbol-small.svg`](../branding/kit/source/saldovo-symbol-small.svg), [`saldovo-horizontal.svg`](../branding/kit/source/saldovo-horizontal.svg), [`saldovo-stacked.svg`](../branding/kit/source/saldovo-stacked.svg) sowie `saldovo-symbol-reversed-optical.svg`.
- **Varianten:** `logos/symbol/` (black/white/mono-1e5b45/mono-f5f2eb, small, reversed-optical, square), `logos/horizontal/` und `logos/stacked/` (color/color-dark/black/white/mono + PNGs), `app/icons/` (App-Icon Primary/Light als SVG/PNG 512/1024 + Web/PWA-Set), `social/` (Avatar), `presentation/` (Board/Slides).
- **Wortmarke:** In der App bleibt „Saldovo“ **Live-Text** in den bestehenden Typografie-Stilen (Ticket 27), kein Font-Asset. Die Lockup-SVGs enthalten die Wortmarke als Kontur aus **Inter SemiBold (SIL OFL 1.1)** ausschließlich für Präsentation/Dokumentation/Handoff – keine gezeichnete Ersatz-Wortmarke und kein Produkt-Font-Asset.

### 4. Android-Umsetzung

- **Adaptive Icon:** Layer **108 × 108 dp**, sichtbarer Bereich 72 dp, **Safe Zone** zentraler Kreis ⌀ 66 dp (Radius 33 dp), 18 dp Rand je Seite für Parallax.
- **Background:** vollflächig `#1E5B45` (`@color/ic_launcher_background`). **Foreground:** Small-Size-Cut in `#F5F2EB`, Breite **60 dp**, Höhe ca. **53,8 dp**, zentriert auf (54, 54) dp; maximale radiale Ausdehnung ca. **30,4 dp < 33 dp** – übersteht Kreis-, Squircle- und Rounded-Square-Masken.
- **Monochrome-Layer (Android 13+ / Themed Icons):** gleiche Geometrie, `#FFFFFF`, transparenter Hintergrund; das System tintet die Ebene.
- **Fertige Handoff-Dateien:** `app/android/res/` mit Vector Drawables (`ic_launcher_foreground.xml`, `ic_launcher_monochrome.xml`), `values/colors.xml` (`ic_launcher_background = #1E5B45`) sowie `mipmap-anydpi-v26/` (ohne `<monochrome>`) und `mipmap-anydpi-v33/` (mit `<monochrome>`), jeweils inkl. `ic_launcher_round.xml`. IDs: `ic_launcher`, `ic_launcher_round`, `ic_launcher_background`, `ic_launcher_foreground`, `ic_launcher_monochrome`. Siehe [Android-Handoff](../branding/kit/app/android/README.md).
- **Kein Legacy-PNG-Satz nötig:** minSdk 26 unterstützt Adaptive Icons; für Launcher genügt das Adaptive Icon inkl. runder Maske.
- **Kein eigener Splash Screen:** Ab Android 12 zeigt das System automatisch das Launcher-Icon auf dem Theme-Hintergrund; API 26–30 zeigen bis zum ersten Frame den Theme-Hintergrund. Keine zusätzlichen Splash-Assets.
- Die XMLs sind wohlgeformt, aber **noch nicht in einem Android-Build kompiliert** (es gibt noch kein App-Projekt); Übernahme ist Implementierung, nicht Teil dieses Tickets.

### 5. Logo-Lockups & In-App-Einsatz

- **Lockups:** horizontales (`logos/horizontal/`) und gestapeltes (`logos/stacked/`) Lockup mit Symbol + „Saldovo“ als Text-Kontur für Präsentation/Dokumentation/ggf. spätere Außenflächen; `color` für helle Flächen, `color-dark` für Dark BG, `mono-*`/`black`/`white` für Ein-Farb- und Sonderflächen. Keine Tagline im Logo.
- **In-App (unverändert Ticket 27):** **Icon + „Saldovo“ als Live-Text** nur auf dem Onboarding-Willkommensbildschirm und im „Über“-Screen, jeweils mit Schutzzone; sonst keine Brand-Elemente in Headern, Sheets, Snackbars oder anderen Screens. Kein eigener Splash, keine Icon-Deko, keine Marketingflächen.
- **Dark Mode in der App:** Icon auf dunklen Flächen mit Paper-Symbol auf Primary-Fläche oder Dark-Primary `#9ED2B7`; der Launcher zeigt das normale Adaptive Icon.

### 6. Prüfung, Grenzen & offene Punkte

- **Geprüft:** `svg_audit.py` 100/100 für Symbolvarianten/App-Icons/Web; Foreground/Monochrome 99/100 (nur INFO: Safe-Zone-Rand); Lockups 99/100 (nur INFO: 226 Anker durch beabsichtigte Text-Konturen); keine FAIL/WARN-Findings. Kontraste rechnerisch bestätigt (7,12:1; 7,96:1; 14,34:1; 16,32:1; 10,74:1; Primary auf Dark 2,29:1 unzulässig). Größentests 16/24/32/64 px, Ein-Farbe, Grün auf hell/dunkel, Reverse, Android-Masken, Favicon, Lockup-Mindestgrößen und Shelf-Test gegen 37 `payments-fintech`-Referenzen; Details im [Prüfprotokoll](../branding/kit/tests/test-results.md).
- **Offen vor Launch:** professionelle Markenrecherche/Trademark-Clearance (nicht durch die Library-Prüfung ersetzbar); Test auf physischen Launchern/OS-Varianten (Samsung/Pixel/One UI/Material You) inkl. Parallax; CMYK/Pantone-Andruck nur bei Printbedarf (Näherungen ohne ICC-Profil).
- **Keine Änderung an bestehenden Tickets:** Ticket 27 (Name/Bezeichner/Branding-Grundsätze), 08 (Tokens), 04/16/20 und ADRs 0004/0005 bleiben gültig; keine neuen Farben/Tokens, keine Format- oder Krypto-Änderungen.

### 7. Konsequenzen

- **Spec ([Ticket 18](18-spec-consolidation.md)):** Icon-/Logo-Kapitel mit gewähltem Konzept **A · Zwei Hälften**, Farbrollen/Kontrastregeln, Quelle/Lizenz (GPL-3.0, Kit-Pfad), Wortmarken-Regel (Live-Text in der App, Lockup-Konturen nur Handoff), Android-Adaptive-Aufbau (108 dp/66 dp Safe Zone, Foreground/Monochrome, v26/v33, kein Legacy-PNG, kein eigener Splash) und In-App-Einsatz (nur Onboarding + „Über“) aufnehmen. Kit-Links und offene Launch-Punkte (Trademark, Gerätetest) mitführen.
- **Umsetzung:** Übernahme der Kit-Assets in App-Assets/Android-`res/` und Web-Icons ist ein späterer Implementierungsschritt; dieses Ticket endet mit dem gewählten Konzept und Kit.

## Comments

- 2026-12-21: Aus [Produktname, Branding & technische Bezeichner](27-branding-identifiers.md) abgespalten; in separater Session zu bearbeiten.
- 2026-12-22: Bestehendes Kit unter [`../branding/kit/`](../branding/kit/README.md) geprüft und als Entscheidung **A · Zwei Hälften** übernommen; Ticket aufgelöst. Kit-Referenzen im Prüfprotokoll korrigiert (Layer-Pfade). Damit ist [Build-ready Spec konsolidieren](18-spec-consolidation.md) unblocked.

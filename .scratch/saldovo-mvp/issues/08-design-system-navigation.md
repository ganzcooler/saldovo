# Design-System, Navigation & App-Shell

Type: prototype
Status: resolved
Blocked by:

## Question

Wie sieht die App-Shell aus – Navigation, visuelle Sprache, zentrale Komponenten und Settings-Einstieg –, damit die vier Haupt-UIs ruhig, schnell und einhändig bedienbar sind?

## Prototype brief

- 3 Bottom-Tabs: Start, Buchungen, Auswertungen; zentraler FAB „+“ öffnet die Erfassung als Vollbild-Modal.
- Visuelle Sprache: ruhig, kontrastreich, Material 3; Light/Dark; Typografie für Beträge (tabellarische Ziffern); Kategorie-Farben/Icons; keine verspielten Effekte.
- Zentrale Komponenten: Betrag, Kategorie-Zeile, Konto-Zeile, Budget-Zeile, Filter-Chip, Empty State, Snackbar/Undo.
- Settings-Einstieg: Konten, Kategorien, Budgets, Sicherheit/Backup, Darstellung, Über/Open Source, Daten löschen (IA-Skizze; Details folgen in Feature-Tickets).
- Accessibility: Touch-Ziele, Kontrast, TalkBack-Labels, Dynamic Type.
- Architektur-Leitplanken aus [Ticket 07](07-architecture-testing.md): Material 3, Light/Dark nach System, fester Seed statt Dynamic Color, Design-Tokens in `core/theme`; nach diesem Ticket kleine Golden-Suite für Komponenten + Start/Erfassung/Monatsbericht.
- Output: klickbarer Prototyp (HTML/Figma-ähnlich) + kurze Design-Token-Liste; Link im Ticket.

## Prototype

Klickbarer Prototyp: [`prototype/08-app-shell.html`](../prototype/08-app-shell.html)  
Lokal öffnen: `python3 -m http.server 8765` in `.scratch/saldovo-mvp/prototype/`, dann <http://localhost:8765/08-app-shell.html>.

**Gewählt:** **D · Gewählt** (Default) — B-Layout mit A-Farben und A-Typografie; Details im Answer.

Die drei Explorationsrichtungen bleiben im selben Prototyp, umschaltbar über die schwebende Leiste, `←`/`→` oder `?variant=A|B|C`:

- **A · Ruhiges Konto** — warme Material-3-Karten, 3 Bottom-Tabs, zentraler FAB in einer eigenen Dock-Zeile; Settings über das Zahnrad.
- **B · Fokus** — dunkel und dichter, 5-Slot-Dock (Start, Buchungen, Erfassen, Auswertungen, Mehr) mit zentralem FAB; Settings über „Mehr“.
- **C · Kassenbuch** — Papier-Ledger mit Serif-Typografie, Text-Index-Navigation und rundem FAB; Settings über den Textlink.

Jede Richtung enthält Start, Buchungen, Auswertungen, den Vollbild-Erfassungsmodus und Einstellungen. „Bausteine“ in der Prototyp-Leiste zeigt Komponenten und Tokens. Light/Dark und Textgröße (Standard/Groß/Sehr groß) sind live umschaltbar; Deep Links z. B. `?variant=D&screen=reports&theme=dark`.

## Answer

**Gewählt:** **D · Gewählt** — die dichte B-Shell mit den Farben und der Typografie von A. Der Prototyp ist unter `?variant=D` (Default) nachvollziehbar; die Varianten A–C bleiben als Explorationsstand erhalten.

### 1. Shell & Navigation

- **5-Slot-Bottom-Bar:** Start · Buchungen · **Erfassen (FAB, mittig in der Leiste)** · Auswertungen · Mehr.
- Der FAB sitzt **in** der Navigationsleiste, nicht frei über dem Inhalt; dadurch verdeckt er keine Listen oder Karten.
- **Settings über „Mehr“**, nicht über ein Zahnrad im Header. Der Settings-Screen übernimmt die ruhige A-Anmutung (Karten, Icons, Gruppierung), wird aber über den Mehr-Tab geöffnet.
- Settings-IA bleibt: **Verwalten** (Konten, Kategorien, Budgets, Wiederkehrende Buchungen), **Sicherheit** (App-Sperre, Backup erstellen/wiederherstellen, Android Auto-Backup), **Daten** (CSV-Import, Alle Daten löschen), **Darstellung** (Design, Textgröße, festes Farbschema), **Über** (Version, Lizenz, Open Source, Datenschutz).

### 2. Visuelle Sprache

- **Farben/Fonts von A:** warme neutrale Flächen (`#F5F2EB` / `#FFFFFF`), Ink `#1C231F`, Primary `#1E5B45`, warmes Accent `#B4763B`, Positive/Negative aus A; System-Sans mit tabellarischen Ziffern. Die Schriftfamilie und die ruhige Settings-/Betrags-Typografie kommen aus A, die dichten Größen und Weiten aus B. Light/Dark bleiben beide erhalten (A-Dark-Palette).
- **Dichte/Layout von B:** 2-spaltige Kontenkarten (alle aktiven Konten auf einen Blick), verdichtete Statistiken, Budget- und Kategorienlisten, 5-Slot-Dock, kompakte Sektionen. Kein horizontaler Konten-Scroll.
- **Über-Budget:** der warme A-Akzent (`#B4763B`) für Prozent, Betrag und Balken; normale Budgets bleiben Primary-Grün. Bewusst **keine Ampel** und kein Rollover.

### 3. Erfassung

- **Kein eigenes Numpad.** Das Betragsfeld ist beim Öffnen **autofokussiert**; Android öffnet das **System-Numpad** (`inputmode="decimal"` im Prototyp, `keyboardType: TextInputType.numberWithOptions(decimal: true)` in Flutter).
- Der Betrag ist die erste Eingabe; die übrigen Felder (Bezeichnung, Kategorie, Konto, Datum) bleiben sichtbar. Dezimalkomma ist erlaubt; Validierung bei 0/leer.
- Die Detailregeln des Flows (Vorschläge, Last-Used-Defaults, Speichern & Neu, Undo, Umbuchung) bleiben Ticket 09; das Design-System liefert nur den Rahmen und das Betragsfeld.

### 4. Kurze Token-Liste (D · Gewählt)

- **Farbe Light:** BG `#F5F2EB`, Surface `#FFFFFF`, Surface-2 `#ECE7DD`, Ink `#1C231F`, Primary `#1E5B45`, Accent `#B4763B`, Positive `#1F6B4A`, Negative `#A23C2C`.
- **Farbe Dark:** BG `#121614`, Surface `#1B211E`, Ink `#F1F4F1`, Primary `#9ED2B7`, Accent `#D7A46E`, Positive `#8FD2AC`, Negative `#F0A091`.
- **Typografie:** System Sans; Beträge mit tabellarischen Ziffern; Hero 45/600, Sektionen 11/650 uppercase, Zeilen 13–14, Labels 9–10; Textskala 1,0 / 1,12 / 1,24.
- **Radien:** Karten 16, Felder 10–12, Dock 22, Chips/Buttons 999.
- **Abstände:** 4 / 8 / 12 / 16 / 20 / 24 / 32; Touch-Ziele min. 48 dp; FAB 50–60 dp.
- **Icons:** 24-px-Raster, Kategorie-Farben aus fester Palette, keine verspielten Effekte.

### 5. Offene Punkte für die Spec

- Exakte Token-Namen/Werte (Spacing-Skala, Typografie-Stufen, Radien) beim Aufbau von `core/theme` festziehen.
- Erfassungsdetails in Ticket 09; Settings-Detailformulare in 10/11/15/16/19.
- Golden-Suite nach Ticket 07: Komponenten + Start/Erfassung/Monatsbericht mit der gewählten D-Richtung.

## Comments

- 2026-12-09: Visuelle Sprache, Tokens, Shell und Navigation bleiben gültig. Die Material-3-/Flutter-Umsetzung wird bei einem React-Native-Wechsel nach [Ticket 21](21-stack-decision-react-native.md) auf RN-Komponenten und -Navigation gemappt.
- 2026-12-09: Revision abgeschlossen. **Flutter bleibt** ([Ticket 21](21-stack-decision-react-native.md)); die Material-3-/Flutter-Umsetzung, Tokens und Navigation gelten unverändert.
- 2026-12-19: Accessibility-Präzisierung durch [Ticket 26](26-empty-states-accessibility.md): neuer Token `accent-text` für kleinen Über-Budget-Text, Light-`Muted` abdunkeln, `Faint` nur dekorativ; Textskalierung = System × App-Preset (Cap 200 %); Darstellungsoptionen (Design/Textgröße/Farbschema-Info) aus dem D-Prototyp sind verbindlich; Kontrastregel ≥ 4,5:1 bzw. 3:1.

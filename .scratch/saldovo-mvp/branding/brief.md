# Saldovo — Icon-/Logo-Brief & Konzeptstand (Ticket 28)

Dieser Ordner ist die visuelle Exploration zu
[App-Icon & Logo](../../issues/28-app-icon-logo.md) und nutzt den
`logo-design`-Skill. Alle Vorgaben sind aus dem Repo abgeleitet; nichts davon
ist implementiert.

## Quellen aus dem Repo

- [Ticket 28 — App-Icon & Logo](../../issues/28-app-icon-logo.md): Auftrag, offene Fragen, Leitplanken, keine Implementierung.
- [Ticket 27 — Branding & Bezeichner](../../issues/27-branding-identifiers.md): App-Label **Saldovo**, `de.saldovo.app`, keine Brand-Abweichung, kein Font-Asset, **keineseparate gezeichnete Wortmarke** („Saldovo“ bleibt Text in den bestehenden Typografie-Stilen), kein eigener Splash Screen, Icon + Text nur auf Onboarding und „Über“.
- [Ticket 08 — Design-System](../../issues/08-design-system-navigation.md): Tokens Light `#F5F2EB` / `#FFFFFF` / `#ECE7DD` / `#1C231F` / Primary `#1E5B45` / Accent `#B4763B`; Dark `#121614` / `#1B211E` / `#F1F4F1` / Primary `#9ED2B7` / Accent `#D7A46E`; ruhig, kontrastreich, Material 3, keine verspielten Effekte.
- [GLOSSARY.md](../../../GLOSSARY.md): Ledger-only-Balances, Konten (Vermögens-/Verbindlichkeitskonto), Umbuchungen, untypisierte Kategorien, stehende Budgets, Monatsbericht, Prognose, verschlüsseltes Backup.
- ADRs: [0001](../../../docs/adr/0001-ledger-only-balances.md) (Saldo = Summe des Ledgers), [0004](../../../docs/adr/0004-no-telemetry-ever.md) (keine Telemetrie, lokal), [0005](../../../docs/adr/0005-flutter-for-the-android-mvp.md) (GPL-3.0, Android minSdk 26).
- [Ticket 25 — Onboarding](../../issues/25-onboarding-default-data.md): Willkommensbildschirm mit App-Name und einem Satz zur Lokalität („alle Daten bleiben auf diesem Gerät“).
- [Ticket 02 — Bluecoins-Teardown](../../issues/02-bluecoins-teardown.md): Gegenposition zu unruhigen, überladenen Finanz-Apps; Betrag-first, ruhig, schnell.

## Design Brief — Saldovo

**Summary:** Saldovo ist eine lokale, deutsche Android-Finanz-App für Menschen,
die ihre Buchhaltung selbst in der Hand haben wollen: Betrag-first, ruhig,
schnell, ohne Cloud, Konto, Telemetrie oder Abos.

**Audience:** Deutschsprachige Android-Nutzer:innen (DACH), pragmatisch,
datenschutzbewusst, design-affin, genervt von überladenen oder Cloud-gebundenen
Finanz-Apps. Berührungspunkte: Launcher-Icon (auch Themed/Monochrom),
Onboarding-Willkommensbildschirm, „Über“-Screen, App-Listen.

**Brand adjectives:** ruhig · klar · lokal/privat · warm · solide · präzise

**Avoid feeling:** verspielt, laut, „fintech-bla“, kalt/bankig, alarmistisch,
nach Cloud/Sync/Social.

**Promise / big idea:** „Dein Geld bleibt bei dir — ruhig, klar, im
Gleichgewicht.“ / „Own your ledger.“

**Competitive landscape (Auszug `search_library.py --industry payments-fintech`):**
37 Referenzen, 30 % blau, 22 % abstrakt, 22 % Wortmarken, 22 % Kombination;
dominante Zeichen sind Kreise, Aufwärtspfeile, Schilde, Münzen, Karten,
geometrische Sans-Wortmarken. Grün kommt nur bei ~8 % vor, warme Papier-/Creme-
Töne praktisch nicht. **Meiden:** Blau, Pfeil/Chart, Schild/Lock, Münze/Sparschwein,
Globus, Karte, generisches Fintech-Geometrie-Sans. **Offenes Territorium:**
warme, ruhige, ledger-/papierhafte Formen in Waldgrün + Creme.

**Mark type hypothesis:** Kompaktes Symbol/Letterform als App-Icon (kein Text
im Icon), das ohne Wortmarke funktioniert; „Saldovo“ läuft in der UI als Text
(System-Sans). Kein eigenes Font-Asset, keine gezeichnete Wortmarke.

**Must work on:** Android-Adaptive-Icon (108-dp-Layer, 66-dp-Safe-Zone),
Monochrome-Layer/Themed Icons (Android 13+), runde Launcher-Maske, 16/24/32 px;
Primary-Grün mit Creme-Symbol oder Creme-Fläche mit grünem Symbol; Light/Dark;
Ein-Farb-Version; ohne Verlauf/Schatten/Filter; reines Vektor-SVG (GPL-3.0,
projekteigen, keine fremden Stock-/Font-Assets).

**Constraints:** Keine neuen Brand-Farben oder Tokens; keine Abweichung von
Ticket 08/27; kein eigener Splash; In-App nur Onboarding + „Über“; GPL-3.0;
keine Telemetrie/Cloud; UI Deutsch.

**Success criteria:** Bei 16 px lesbar; eigenständig gegen die 37
payments-fintech-Referenzen; ruhig, warm, präzise; erklärt sich in einem Satz;
funktioniert in einer Farbe; keine ungewollten Lesarten (Spiegelung, 180°);
keine fremden Marken.

**Decision-maker:** Repo-Owner (User). **Deliverables:** Konzeptentscheid,
danach Kit (Farbrollen, Varianten, Adaptive-Layer, Guidelines).

**Annahmen:** (1) Zeichen steht im Vordergrund, „Saldovo“ bleibt UI-Text laut
Ticket 27. (2) Vorschlagsfarbe später: Primary `#1E5B45` als Fläche, Creme
`#F5F2EB` als Symbol (oder umgekehrt; Kontrast wird geprüft). (3) Keine
Trademark-Recherche möglich — vor Launch empfehlen.

## Wortkarte (Word map)

- **Saldovo** → Saldo (Restbetrag, Ausgleich, ital. *saldo* = ausgeglichen,
  bezahlt), Klang SAL-do-vo, Buchstaben S · a · l · d · o · v · o; runde Formen
  (S, d, o, o), zwei O's am Ende.
- **Saldo / Balance** → Waage, Waagschalen, Gleichgewicht, Waagerechte,
  Gleichheitszeichen, Nullpunkt, zwei Seiten (Aktiva/Passiva, Einnahmen/Ausgaben,
  Soll/Haben), Ausgleich.
- **Ledger (ADR 0001)** → Zeilen, Spalten, Buchungszeilen, laufender Saldo,
  Summenstrich (doppelte Unterstreichung), Kassenbuch, Papier.
- **Lokal / privat (ADR 0004)** → geschlossener Rahmen, Gehäuse, Insel,
  „alles bleibt drin“; **meiden:** Schloss, Schild (Fintech-Klischee).
- **Ruhig** → Waagerechte, ein ruhiger Rhythmus, weiche Rundungen, viel Luft,
  keine Spitzen, warme Neutraltöne.
- **Klar / präzise** → exakte Kreisbögen, gleiche Gewichte, klare Kanten,
  tabellarische Strenge.
- **Betrag-first** → Dezimaltrenner/Punkt, ein prägnanter Punkt.

**Schnittstellen:** (a) S aus zwei gleich schweren Hälften an der Waagerechten;
(b) S aus drei gleich schweren Buchungszeilen; (c) S über dem Summenstrich;
(d) zwei Waagschalen-Hälften, die zusammen ein S andeuten; (e) Gehäuse mit S
als Negativform; (f) Siegel/Ring mit S.

## Longlist (8–12 Einzeiler) & Kurzbewertung

| # | Name | Einzeiler | Typ | Score (Idee/Distinktion/Einfach/Relevanz/Klein) |
|---|---|---|---|---|
| 1 | **Zwei Hälften** | Zwei gleiche Halbscheiben, versetzt über einer Waagerechten: Balance + verstecktes S. | Abstrakt | 5/5/5/5/4 → **Finalist A** |
| 2 | **Zeilen-S** | Drei gleich schwere Buchungszeilen laufen als gerundetes S zum Saldo. | Letterform | 5/4/5/5/5 → **Finalist B** |
| 3 | **Summen-S** | S über dem doppelten Summenstrich: saldierter Abschluss, wie gestempelt. | Emblem/Monogramm | 4/4/4/4/4 → **Finalist C** |
| 4 | Gespaltenes S | S mit horizontaler Schnittfuge (Balance-Linie). | Letterform | 3/4/3/4/2 — Schnitt erzeugt unruhige Spitzen (verworfen) |
| 5 | Saldo-Ring | Scheibe mit S-Kanal in zwei Hälften geteilt. | Negativraum | 3/3/4/3/3 — zu nah an Yin-Yang/Tennisball (verworfen) |
| 6 | Siegel-S | Runde Scheibe mit negativem S. | Emblem | 3/3/4/4/3 — S-Bahn-Assoziation in Grün (verworfen) |
| 7 | Gehäuse-S | Runde Ecke/Kachel mit negativem S. | Emblem | 3/3/4/4/3 — nur Kachel-Variante von B, kein eigener Gedanke |
| 8 | Waage | Waagbalken mit zwei Halbschalen und Drehpunkt. | Pictorial | 2/2/3/4/2 — zu illustrativ/klischeehaft (verworfen) |
| 9 | Summenstrich | S auf doppelter Linie. | — | in Summen-S aufgegangen |
| 10 | Kassenbuch | Geschlossenes Ledger mit S-Kante. | Pictorial | 2/2/2/3/2 — Buch-Klischee, klein schwach (verworfen) |

## Finalisten

Alle drei SVGs sind schwarz/weiß, 256×256, reine Vektorpfade, ohne Text,
Masken, Filter oder Raster. Audits: **100/100, keine Findings**
(`svg_audit.py`). Getestet mit `preview_sheet.py` (Größenleiter bis 16 px,
Ein-Farb-Version/en, Spiegelung, 180°-Drehung, Brand-Grün `#1E5B45`,
Shelf-Test gegen `payments-fintech`).

- **A · Zwei Hälften** — `concepts/final-a-zwei-haelften.svg`
  Zwei identische Halbscheiben (R 68), 26 Einheiten horizontal versetzt,
  getrennt durch eine 24er-Waagerechte. Liest sich als S-Bewegung, Balance und
  zwei gleich gewichtige Seiten. Sehr eigenständig, ruhig, kompakt (188×160).
  Risiko: abstrakter als ein S, braucht etwas Wiederholung als Marke.
- **B · Zeilen-S (Empfehlung)** — `concepts/final-b-zeilen-s.svg`
  Drei gleich hohe Zeilen (Stärke 40, Abstand 22) mit 28er-Mittellinienradius
  und runden Enden (20) als ein durchgehender Weg. Sofort als S lesbar, trägt
  die Ledger-Geschichte glaubwürdig, sehr robust bei 16 px und in einer Farbe.
  Risiko: als Buchstabe näher an bekannten S-Formen; Eigenständigkeit kommt aus
  der exakten Zeilen-/Kurvenlogik.
- **C · Summen-S** — `concepts/final-c-summen-s.svg`
  Kompaktes gerundetes S (Stärke 31, Mittelradius 21) über dem doppelten
  Summenstrich (zwei 14er-Balken, 10 Abstand, Breite 152). Der „saldierte
  Abschluss“ als Stempel/Zeichen; wärmer und erzählerischer. Risiko: bei 16 px
  verschmelzen die beiden Linien leicht zu einem dicken Strich; wirkt stärker
  als volles Logo/Onboarding-Zeichen denn als reines Launcher-Icon.

## Lockups & Dateien

- Lockups (`lockups/lockup-{a,b,c}.svg`) zeigen Symbol + „Saldovo“ als
  **System-Sans-Text** (Exploration; Ticket 27: Wortmarke bleibt UI-Text, kein
  Font-Asset). Keine finalen `<text>`-Logos.
- `concepts/` = die drei Finalisten; `explorations/` = verworfene Iterationen;
  `renders/concepts-sheet.png` = Checkpoint-Übersicht (Graustufen);
  `renders-white/` = Einzelrenders; `tools/` = Geometrie-Generatoren.

## Entscheidung & Umsetzung (2026-12-22)

- **Gewählt:** **A · Zwei Hälften**; vollständiges Kit unter [`kit/`](kit/)
  (Master, Varianten, Lockups, App-Icons, Web-Icons, Android-Adaptive-Layer,
  Social-Avatar, Guidelines, Präsentationsboard, Tests).
- **Farbrolle:** Primary `#1E5B45` als Icon-Fläche mit Paper `#F5F2EB` als
  Symbol (7,12:1); helle Alternative umgekehrt.
- **Nächster Schritt:** Übergabe/Übernahme in App-Assets und Android-`res`
  (Ticket 28 bleibt Doku; Spec-Konsolidierung Ticket 18 übernimmt das Kit),
  vor Launch Markenrecherche/Trademark-Search.

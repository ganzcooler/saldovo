# Monatsrückblick & automatische Vermögensprognose

Type: prototype
Status: resolved
Blocked by: 06, 10, 11

## Question

Wie ist der Monatsrückblick aufgebaut, welche Kennzahlen zeigt er, und wie entsteht die automatische Vermögensprognose ohne manuellen Nutzer-Input?

## Notes

**Budgetmodell (revidiert 2026-12-12):** Die Budgetsektion zeigt das für den gewählten Monat gültige Budget (stehender Betrag mit effektiver Historie) vs. Ist; „Vormonat“ ist der Ist des Vormonats. Maßgeblich: [Ticket 11](11-budget-model.md).

**Abgrenzung zu Ticket 12 (2026-12-13):** Der Monatsbericht ist für **abgeschlossene** Monate und vergleicht volle Monate. Die Startseite vergleicht den laufenden Monat mit dem **gleichen Zeitraum** des Vormonats und zeigt die Sparquote nur bei Einnahmen > 0; im Monatsbericht gilt die Sparquote für den abgeschlossenen Monat. Kein Phasen-Hero im Bericht.

**Prognose (2026-12-12, Ticket 06):** Der Algorithmus ist bereits entschieden und nicht mehr Teil der offenen Frage: Median des monatlichen Cashflows der letzten 6 abgeschlossenen Monate bis einschließlich des gewählten Monats; Anker = Nettovermögen am Monatsende; 12 Monate fortgeschrieben; unter 3 Monaten keine Prognose, bei 3–5 Monaten vorläufig; Transfers und Saldenkorrekturen ausgeschlossen. Der Prototyp prüft nur die **Darstellung und Erklärung** dieser Regel.

## Prototype brief

- Standard: letzter abgeschlossener Kalendermonat; Monatswechsel per Chevron/Date-Picker; ein scrollbarer Screen, keine Unter-Tabs.
- Sections:
  - Cashflow: Einnahmen, Ausgaben, Sparquote; Vergleich Vormonat.
  - Ausgaben nach Kategorie: Donut/Balken, Top-Kategorien, Vergleich Vormonat.
  - Budget vs. Ist: nur budgetierte Kategorien; neutral.
  - Vermögensentwicklung: Anfang/Ende/Delta; 12-Monats-Trend; Prognose als gestrichelte Linie.
  - Optional: größte Einzelausgaben, Top-Bezeichnungen.
- Prognose: automatisch, ohne Eingabe; Algorithmus im Ticket festlegen (z. B. Ø Netto-Cashflow der letzten 3 abgeschlossenen Monate, 6 Monate fortgeschrieben; Fallback bei zu wenig Daten).
- Edge Cases: erster Monat, negatives Nettovermögen, Verbindlichkeiten, fehlende Budgets, archivierte Konten.
- Performance: 50k Buchungen; Aggregat-Queries/Cache.
- Output: klickbarer Prototyp + Rechenregeln; Link im Ticket.

## Prototype

Klickbarer Prototyp: [`prototype/13-monthly-report.html`](../prototype/13-monthly-report.html)  
Lokal öffnen: `python3 -m http.server 8765` in `.scratch/saldovo-mvp/prototype/`, dann <http://localhost:8765/13-monthly-report.html>.

Drei Strukturen auf denselben November-Daten, umschaltbar über die schwebende Leiste, `←`/`→` oder `?variant=A|B|C`:

- **A · Erzählung** — Cashflow-Hero, alle Kategorien mit Vormonatsvergleich, Budgets, Vermögen mit 12-Monats-Trend + Prognose, größte Einzelausgaben. Am nächsten an der Startseite; die längste Seite.
- **B · Cockpit** — Vermögen zuerst mit Chart, KPI-Raster, Kategorien als Donut + Netto-Liste, kompakte Budgets. Dichter; der Monatsfluss wird zum Raster.
- **C · Kontoauszug** — Dokument-/Tabellenform mit vollen Monatsvergleichen, Budget-Statement und Vermögensrechnung; Prognose als Fußnote. Am vergleichbarsten, aber kleiner und weniger narrativ.

Das **Prüf-Labor** rechts schaltet Monat, Szenarien (Erster Monat, Wenig Historie, Ohne Budgets, Negatives Vermögen, Saldenkorrektur, Leerer Monat), Light/Dark, Textgröße und einzelne Sektionen. Die Prognose-Methode öffnet sich über das Info-Icon bzw. „Methode“ und zeigt die verwendeten Monate, den Median und den Anker.

**Gewählt (2026-12-16):** **A · Erzählung**; Einnahmen als eigener Block unter den Ausgabenkategorien; Anhang „Größte Einzelausgaben“ bleibt in v1. B und C bleiben als Explorationsstand im Artefakt. Details im Answer.

**Nicht offen:** Der Einstieg folgt Ticket 06 (Button „Monatsbericht“ im Tab „Auswertungen“); der Prototyp zeigt den Zielscreen selbst. Kein Unter-Tab innerhalb des Berichts.

## Answer

**Gewählt:** **A · Erzählung** (2026-12-16). Der Monatsbericht ist ein ruhiger, vollständiger Rückblick auf einen **abgeschlossenen Kalendermonat**. Er erzählt von oben nach unten: Cashflow → Kategorien → Budgets → Vermögen mit Prognose → größte Einzelausgaben. Kein Phasen-Hero, keine Ampel, kein manueller Prognose-Input.

**Menschliche Entscheidungen:**
- Struktur: **A · Erzählung** (nicht B · Cockpit, nicht C · Kontoauszug).
- Anhang **„Größte Einzelausgaben“** bleibt in v1.
- Einnahmen erscheinen im Kategorieblock als **eigener Einnahmen-Block** unter den Ausgabenkategorien.

**Prototyp:** [`prototype/13-monthly-report.html`](../prototype/13-monthly-report.html), Default `?variant=A`; B und C bleiben als Explorationsstand im Artefakt. Die hier beschriebene Struktur A ist verbindlich; die Regeln aus [Ticket 06](06-domain-model.md), [Ticket 10](10-accounts-reconciliation.md) und [Ticket 11](11-budget-model.md) bleiben unverändert.

**Leitentscheidung:** Der Monatsbericht ist die **abgeschlossene, vollständige Monatsgeschichte** – Gegenstück zur Startseite, die den laufenden Monat als Momentaufnahme zeigt. Deshalb vergleicht der Bericht **volle Kalendermonate** (nicht gleiche Zeiträume), zeigt die Sparquote für den abgeschlossenen Monat und enthält keine „bisher“-/Phasen-Logik.

### 1. Aufbau & Navigation

| Reihenfolge | Sektion | Inhalt |
|---|---|---|
| 1 | **Kopf / Monatswahl** | „Monatsbericht · abgeschlossen“, Monatstitel (z. B. „November 2026“), Chevrons, Monatspicker; lokaler Badge. |
| 2 | **Cashflow** | Cashflow-Hero, Sparquote, Vergleich zum vollen Vormonat; Zeilen Einnahmen, Ausgaben, Cashflow. |
| 3 | **Kategorien** | Netto je Kategorie, alle Kategorien mit Aktivität, Vergleich zum vollen Vormonat; eigener Einnahmen-Block. |
| 4 | **Budgets** | Nur effektive Budgets des Monats; Budget, Ist, Rest, Prozent, Vormonat; neutral. |
| 5 | **Vermögen** | Nettovermögen Anfang/Ende, Delta, Saldenkorrekturen (falls vorhanden), 12-Monats-Trend, Prognose als gestrichelte Linie. |
| 6 | **Größte Ausgaben** | Top 5 Einzelausgaben des Monats (Anhang, gewählt). |

- **Einstieg:** Button **„Monatsbericht“** im Tab **„Auswertungen“** (Ticket 06); der Screen selbst hat **keine Unter-Tabs** und ist ein scrollbarer Screen.
- **Standardmonat:** letzter abgeschlossener Kalendermonat (nie der laufende Monat).
- **Monatswechsel:** Chevron links/rechts (ein Monat), Tap auf den Monatstitel öffnet ein Monatspicker-Sheet mit Monatsraster. Der laufende Monat ist als **„laufend“** deaktiviert und nicht auswählbar; zukünftige Monate werden nicht angeboten.
- **Verfügbarer Bereich:** vom ersten Monat mit einem Ledger-Eintrag (inkl. Anfangsbestand/Adjustment) bis zum letzten abgeschlossenen Monat. Lücken innerhalb des Bereichs bleiben als leere Monate auswählbar. Gibt es noch keinen Eintrag, öffnet der Bericht den letzten abgeschlossenen Monat mit leeren Zuständen; der Picker bietet dann nur diesen Monat an.
- **Monatswechsel** setzt den Scroll an den Anfang; der Bericht wird für den gewählten Monat neu berechnet.
- **Titel:** Screen-Titel = Monat; UI verwendet durchgängig **Monatsbericht**, nicht „Monatsrückblick“ (Glossar/Ticket 06).

### 2. Cashflow

- **Periode:** lokaler Kalendermonat `[Monatsanfang 00:00, Folgemonat 00:00)` auf Basis von `occurred_at`; gelöschte Buchungen ausgeschlossen.
- **Formeln (Ticket 06):**
  - `Cashflow = Einnahmen − Ausgaben` (brutto nach Buchungstyp; Erstattungen zählen als Einnahmen; Transfers und Adjustments ausgeschlossen).
  - `Sparquote = Cashflow / Einnahmen × 100`, eine Nachkommastelle, deutsches Komma; **nur bei Einnahmen > 0**, sonst „—“ mit Hinweis „Sparquote —“; eine negative Sparquote ist erlaubt, wenn Einnahmen > 0 und Cashflow < 0.
- **Vergleich:** immer gegen den **vollen Vormonat** (nicht gleicher Zeitraum). Prozent = `(Ist − Vormonat) / |Vormonat| × 100`, eine Nachkommastelle; bei Vormonat 0: „neu“ (wenn Ist ≠ 0) bzw. „0 %“; ohne Vormonat: „—“ und „Kein Vormonat“. Bei einem leeren Monat werden keine „−100 %“-Werte gezeigt, sondern „—“.
- **Darstellung:** großer Cashflow (positiv Primary, negativ Negative, 0 neutral), Sparquote-Pill inkl. Veränderung in Prozentpunkten zum Vormonat (wenn beide Quoten definiert sind), Vergleich vs. Vormonat; darunter Zeilen **Einnahmen**, **Ausgaben**, **Cashflow** mit Vorzeichen und Vergleich.
- **Kein Phasen-Hero:** Auch ohne Einnahmen wird der Cashflow des abgeschlossenen Monats direkt gezeigt (negativ erlaubt); die Startseiten-Phasenlogik gilt hier nicht.

### 3. Kategorien

- **Netto je Kategorie** = Ausgaben − Einnahmen der Kategorie im Monat; Transfers, Adjustments und gelöschte Buchungen ausgeschlossen. Kategorien sind untypisiert; eine Kategorie kann Ausgaben und Einnahmen enthalten.
- **Umfang:** **alle** Kategorien mit Aktivität im Monat (Ausgaben > 0 oder Einnahmen > 0), inklusive **„Ohne Kategorie“** für Buchungen mit `category_id = null`. **Kein Top-N-Cutoff**, kein 3-Monats-Durchschnitt, keine Ausblendung kleiner Kategorien.
- **Reihenfolge:** nach Netto-Ausgaben absteigend; bei Gleichstand Kategoriename aufsteigend (deutsch).
- **Einnahmen-Block:** Kategorien mit Netto **< 0** (Einnahmenüberschuss, z. B. Gehalt oder Erstattungen) stehen nach den Ausgabenkategorien in einem eigenen, abgesetzten Block **„Einnahmen“**. Netto = 0 bleibt in der Ausgabenliste. Negative Beträge werden mit Minus in Grün dargestellt.
- **Zeile:** Kategorie-Icon/-Farbe, Name, Netto-Betrag, horizontaler Balken relativ zur größten positiven Netto-Kategorie des Monats, darunter Vormonats-Netto und Veränderung. Bei Kategorien mit Einnahmen wird die Aufteilung zusätzlich ausgewiesen (z. B. „84,00 € Ausgaben · 112,50 € Einnahmen“).
- **Vormonatsvergleich:** voller Vormonat; bei beiden Seiten positiv: relative Veränderung; sonst nur der Vormonatsbetrag; ohne Vormonat „—“; war die Kategorie im Vormonat nicht aktiv, „Okt. —“ ohne Delta.
- **Archivierte Kategorien:** erscheinen mit Aktivität im Monat unter ihrem aktuellen Namen; ein „Archiviert“-Badge gibt es in der Budgetzeile, nicht in der Kategoriezeile.
- **Tap auf eine Zeile:** öffnet die gefilterte Buchungsliste (Kategorie + gewählter Monat, Ticket 14); „Ohne Kategorie“ filtert auf `category_id = null`.
- **Leer:** Hinweis „Keine Kategorien mit Aktivität“; die Sektion bleibt sichtbar.

### 4. Budgets

- **Render-Bedingung:** Die Sektion erscheint nur, wenn für den gewählten Monat mindestens eine aktive Budgetversion effektiv ist (`effective_month <= Monat`, nicht gelöscht). Gibt es keine, wird die Sektion vollständig weggelassen.
- **Zeilen:** alle Kategorien mit einer in diesem Monat effektiven Version – auch mit Ist = 0 und auch archivierte Kategorien (Badge **„Archiviert“**). Ein in genau diesem Monat neu wirksames Budget trägt das Badge **„neu“**.
- **Werte (Ticket 11):**
  - `Budget` = jüngste aktive Version mit `effective_month <= Monat`.
  - `Ist` = Netto-Verbrauch der Kategorie im Monat (Ausgaben − Einnahmen; Transfers/Adjustments ausgeschlossen; negativ erlaubt).
  - `Rest = Budget − Ist`; negativ = über Budget.
  - `Prozent = kaufmännisch gerundet( Ist / Budget × 100 )`, ganzzahlig, von der Null weg bei ,5; negativ erlaubt; kein Clamping.
  - `Vormonat` = **Ist des Vormonats**, nicht dessen Budget; ohne Vormonat „—“.
- **Sortierung:** nach Ist absteigend, bei Gleichstand Kategoriename aufsteigend (Ticket 11). Die Werte sind unabhängig von der Kategorien-Reihenfolge.
- **Darstellung:** Budget, Ist/Budget, Balken (0–100 %, bei Über-Budget voll und im warmen Akzent), Prozent, „übrig“/„über“, Vormonat. Über-Budget ausschließlich im warmen Akzent (Text, Prozent, Balken); normale Budgets Primary-Grün; **keine Ampel**, kein Rollover, keine Hochrechnung. Bei negativem Ist (Erstattungsüberschuss) ist der Balken leer, Prozent negativ und „übrig“ größer als das Budget.
- **Tap auf eine Zeile:** öffnet die gefilterte Buchungsliste (Kategorie + Monat, Ticket 14).
- **Leerer Monat:** Budgets bleiben sichtbar (Ist 0), da die Version effektiv ist.

### 5. Vermögen & automatische Prognose

- **Nettovermögen:** Summe aller Kontostände inkl. archivierter Konten; Verpflichtungen negativ, Vermögenswerte positiv; Vorzeichen wie im Ledger (Ticket 06/10). Kein eigenes Konto-Detail im Bericht.
- **Werte:**
  - `Anfang` = Nettovermögen am Monatsanfang (`occurred_at < Monatsanfang`).
  - `Ende` = Nettovermögen am Monatsende (`occurred_at < Folgemonat`); da v1 keine Zukunftsbuchungen kennt, ist das der Stand inkl. aller Buchungen bis Monatsende.
  - `Vermögensdelta = Ende − Anfang`.
  - `Saldenkorrekturen` = Summe aller `adjustment`-Buchungen im Monat (signiert; Anfangsbestand ist eine Adjustment-Buchung und zählt hier hinein). Es gilt `Vermögensdelta = Cashflow + Saldenkorrekturen`.
- **Darstellung Saldenkorrekturen:** nur wenn die Summe im Monat nicht 0 ist, wird sie separat ausgewiesen (inkl. Zeile/Rechnung `Cashflow + Saldenkorrekturen = Vermögensdelta`); bei 0 wird sie weggelassen. Ticket 06 nennt „> 0“; negative Saldenkorrekturen werden analog gezeigt, damit die Rechnung sichtbar aufgeht. Transfers sind für das Nettovermögen neutral.
- **12-Monats-Trend:** Nettovermögen am Monatsende der letzten 12 abgeschlossenen Monate bis einschließlich des gewählten Monats als Linie; bei kürzerer Historie entsprechend weniger Punkte. Die Y-Achse schließt 0 ein, wenn das Vermögen negativ ist; negatives Nettovermögen und Verbindlichkeiten sind normale, signierte Werte.
- **Prognose (unverändert Ticket 06):**
  - Grundlage: die letzten **bis zu 6** abgeschlossenen Monate bis einschließlich des gewählten Monats. Monate ohne Buchungen innerhalb des Verlaufs zählen mit Cashflow 0; Monate vor dem ersten Ledger-Eintrag nicht.
  - `Prognose-Cashflow = Median der monatlichen Cashflows` dieser Monate; bei gerader Anzahl das arithmetische Mittel der beiden mittleren Werte, auf Cent gerundet. Transfers und Saldenkorrekturen zählen nicht in den Cashflow; Erstattungen zählen als Einnahmen.
  - `Anker = Nettovermögen am Ende des gewählten Monats` (inkl. Saldenkorrekturen).
  - `Prognosepunkt n = Anker + Median × n` für `n = 1..12` (12 Monate fortgeschrieben, Punktwert, keine Zinseszins-/Wachstumsannahme, kein manueller Input).
  - **Zu wenig Daten:** unter 3 abgeschlossenen Monaten keine Prognose; bei 3–5 Monaten wird gerechnet, aber als **„vorläufig“** gekennzeichnet.
- **Darstellung:** gestrichelte Linie im warmen Akzent als Fortsetzung ab dem Anker (Legende „Verlauf“ / „Prognose“), Markierung des gewählten Monats, Endwert mit Monat + Wert (z. B. „Nov 27: 29.660,42 €“). Unter dem Chart: Prognose-Hinweis mit Median, Anzahl der Monate und „vorläufig“ bzw. konkretem Grund bei zu wenig Daten. Info-Button öffnet ein Sheet mit Methode, verwendeten Monaten und ihren Cashflows, Median, Anker, Ausschlüssen und Status (verfügbar/vorläufig/keine Prognose).
- **Berechnung:** nicht gespeichert; bei jedem Berichtsaufruf/Monatswechsel neu berechnet. Änderungen an Buchungen/Adjustments wirken sofort; die Prognose ist eine reine Leseberechnung.
- **Beispiel aus dem Prototyp (Demo November 2026):** Monate Jun–Nov 2026: +420, +310, −240, +380, +490, +772,25 € → Median +400,00 €/Monat; Anker 24.860,42 €; Nov 2027 = 29.660,42 €.

### 6. Größte Einzelausgaben (Anhang, gewählt)

- **Inhalt:** bis zu 5 einzelne Ausgaben-Buchungen (`type = expense`) des gewählten Monats, nicht gelöscht; auch Buchungen auf archivierten Konten/Kategorien sind enthalten. Keine Einnahmen, Transfers oder Adjustments.
- **Sortierung:** `amount_cents` absteigend, bei Gleichstand `occurred_at` absteigend, dann `id` absteigend (stabile, deterministische Reihenfolge).
- **Zeile:** Datum (Tag.Monat.), Titel, Kategorie (oder „Ohne Kategorie“), negativer Betrag. **Kein** eigenes Payee-/Top-Bezeichnungen-Modul in v1.
- **Tap:** öffnet Detail/Bearbeiten der Buchung (Ticket 14).
- **Leer:** Hinweis „Keine Einzelbuchungen“ (bzw. Sektion mit Hinweis), kein Absturz.

### 7. Edge Cases & Empty States

| Fall | Verhalten |
|---|---|
| Erster Monat / kein Vormonat | Vergleiche „—“ und „Kein Vormonat“; Kategorien-Vormonat „—“; Budget-Vormonat „—“; Prognose noch nicht verfügbar (konkreter Grund im Sheet); Chart mit einem Punkt/Hinweis „Erster Monat · noch kein Verlauf“. |
| 3–5 Monate Historie | Prognose vorhanden, aber überall als **„vorläufig“** markiert (Hinweis + Sheet); Chart zeigt die vorhandenen Monate. |
| Unter 3 Monaten | Keine Prognose, keine gestrichelte Linie; Hinweis „Noch keine Prognose · X von mindestens 3 abgeschlossenen Monaten“. |
| Keine Budgets | Budgetsektion wird nicht gerendert. |
| Budgets, aber kein Verbrauch | Zeilen mit Ist 0, 0 %, Rest = Budget; Sektion bleibt sichtbar. |
| Leerer Monat (keine Buchungen) | Cashflow 0, Sparquote „—“ sofern keine Einnahmen; Kategorien-Leerhinweis; Budgets bleiben (Ist 0); Nettovermögen Ende = Anfang, Delta 0; größte Ausgaben leer; Vergleiche „—“ statt „−100 %“; Monat zählt für die Prognose mit Cashflow 0. |
| Negatives Nettovermögen | Normaler signierter Wert; Chart unter 0 mit Nulllinie; Prognose ab negativem Anker. |
| Verbindlichkeiten | Im Nettovermögen negativ enthalten; keine Sonderlogik, keine Kontenliste im Bericht. |
| Archivierte Konten | Zählen in Nettovermögen und Historie mit; keine eigene Anzeige im Bericht. |
| Archivierte Kategorien | Mit Aktivität im Kategorieblock unter aktuellem Namen; in der Budgetzeile mit Badge „Archiviert“; keine Neuanlage. |
| Saldenkorrekturen ≠ 0 | Separat ausgewiesen; Delta ≠ Cashflow; Rechnung geht auf. Im Prognose-Median nicht enthalten, im Anker enthalten. |
| Negatives Budget-Ist | Prozent negativ, Rest > Budget, Balken leer; kein Clamping. |
| Keine Daten/keine Konten | 0,00 €-Werte, leere Sektionen/Hinweise, kein Crash; keine Prognose ohne ausreichende Historie. |
| Einnahmen = 0 im abgeschlossenen Monat | Cashflow negativ (falls Ausgaben), Sparquote „—“ (nie geschätzt); kein Phasen-Hero. |
| Erstattung | Zählt als Einnahme; kann Kategorie-Netto negativ machen → Einnahmen-Block; Cashflow-Minderung. |
| Zahlreiche/überlange Kategorien oder Titel | Zeilen mit Ellipsis; alle Kategorien bleiben erreichbar (Scroll), kein Top-N-Cutoff. |

### 8. Rechenregeln (Kurzreferenz)

- `Periode`: lokaler Kalendermonat, halboffen auf `occurred_at`.
- `Cashflow`: `income − expenses` (brutto; Erstattungen = income; transfers/adjustments ausgeschlossen).
- `Sparquote`: `Cashflow / Einnahmen × 100` nur bei Einnahmen > 0; sonst „—“.
- `Kategorie-Netto`: `Ausgaben − Einnahmen` der Kategorie im Monat; Transfers/Adjustments ausgeschlossen.
- `Budget-Ist`: `Kategorie-Netto`; `Rest = Budget − Ist`; `Prozent = round_half_away( Ist / Budget × 100 )`.
- `Nettovermögen(t)`: Summe aller nicht gelöschten Buchungen mit `occurred_at <= t` über alle Konten (inkl. archivierter); Verbindlichkeiten negativ.
- `Vermögensdelta`: `Nettovermögen(Ende) − Nettovermögen(Anfang) = Cashflow + Saldenkorrekturen`.
- `Prognose`: Median der letzten bis zu 6 Cashflows, 12 Monate ab Anker; unter 3 keine, 3–5 vorläufig.
- `Vormonatsvergleich`: immer voller Vormonat; Prozent auf Basis des Absolutwerts des Vormonats; Sonderfälle „neu“, „0 %“, „—“.

### 9. Performance & Daten

- **Budget:** 50k Buchungen / 10 Jahre; Ziel **< 300 ms** für den Monatsbericht (Map); kein Voll-Load der Historie, keine gespeicherte Summary-Tabelle in v1.
- **Queries (alle über vorhandene Tabellen/Indizes aus Ticket 03/17):**
  - Cashflow und Einnahmen/Ausgaben für gewählten + Vormonat (Range auf `occurred_at`, partielle Soft-Delete-Indizes).
  - Kategorie-Aggregate (Gruppe `category_id`, Typ) für gewählten + Vormonat; „Ohne Kategorie“ = `category_id IS NULL`.
  - Effektive Budgetversionen für den Monat (Filter `effective_month <= Monat`, aktiv; jüngste Version je Kategorie) plus Ist aus den Kategorie-Aggregaten; Vormonats-Ist aus dem Vormonats-Aggregat.
  - Nettovermögens-Snapshots: Summen bis Monatsanfang und bis zu den 12 Monatsenden (eine kumulative Query oder wenige indizierte Range-Summen; kein Voll-Load). 
  - Prognose: monatliche Cashflows der letzten bis zu 6 Monate (aus den Monatsaggregaten); Median; 12 Punkte in Dart.
  - Top 5 Ausgaben: Range auf Monat + `type = expense`, Sortierung `amount_cents DESC`, `LIMIT 5`; durch Monatsvolumen begrenzt. Optional in Ticket 17 einen Index `(occurred_at, type)` prüfen; kein neuer Pflicht-Index.
- **Ausführung:** Aggregat-Queries im Repository; bei Bedarf vorhandener Background-Isolate aus Ticket 03; Ergebnis pro Monat im Speicher cachen und bei Datenänderungen invalidieren. Keine gespeicherte Prognose, keine neue Tabelle, keine Schema-Änderung.
- **Telemetrie:** keine (ADR 0004); keine Logs mit Finanzdaten.

### 10. Accessibility & Darstellung

- D-Tokens aus [Ticket 08](08-design-system-navigation.md); Light/Dark; Systemschrift; Beträge mit tabellarischen Ziffern; Textskala 1,0/1,12/1,24.
- Touch-Ziele ≥ 48 dp; Chevrons, Monatspicker, Info-Buttons und Zeilen mit klaren Accessibility-Labels.
- Informationen nicht nur über Farbe: Vorzeichen, „übrig“/„über“, Prozent, Badges und Legenden; Über-Budget im warmen Akzent, sonst Primary.
- Chart mit zugänglicher Zusammenfassung (ARIA-Label/Beschreibung mit Anfang, Ende, Delta, Prognose); die Zahlen stehen zusätzlich als Text im Screen, sodass der Chart nicht die einzige Informationsquelle ist.
- Prognose-Methode als Bottom-Sheet mit Fokusführung und schließbar per Button/Backdrop/Escape.
- Keine Animationen nötig; `prefers-reduced-motion` respektieren.

### 11. Konsequenzen für andere Tickets

- **06 Domänenmodell:** Prognose unverändert; Ergänzung: eigener Einnahmen-Block im Kategorieblock und Anhang „Größte Einzelausgaben“ (per Kommentar verlinkt).
- **14 Buchungsliste:** Drill-down-Ziele aus Kategoriezeile (Kategorie + Monat, „Ohne Kategorie“ = null), Budgetzeile (Kategorie + Monat) und größter Ausgabe (Detail/Bearbeiten); archivierte Konten/Kategorien kennzeichnen.
- **17 SQLite-Schema:** keine neuen Spalten/Tabellen; `effective_month`-Abfrage für Budgets; optionalen Index `(occurred_at, type)` für Top-5-Ausgaben prüfen.
- **18 Spec-Konsolidierung:** gewählte Struktur A, Reihenfolge, Rechenregeln und Edge Cases als Kapitel „Monatsbericht“ übernehmen; „Monatsrückblick“ durch „Monatsbericht“ ersetzen; Prognose aus Ticket 06 referenzieren, nicht neu definieren.
- **07 Architektur/Teststrategie:** Golden/E2E für den Monatsbericht mit A; Szenarien erster Monat, vorläufige Prognose, keine Prognose, Korrekturen, negatives Vermögen, leere Budgets/leerer Monat; Drill-down in Ticket 14.
- **08/12:** unverändert; Bericht nutzt dieselben D-Tokens; Startseite bleibt laufender Monat ohne Prognose.
- **15/19:** CSV- und wiederkehrende Buchungen sind normale Buchungen und erscheinen automatisch im Bericht; keine Sonderlogik.
- **16 Backup:** Prognose wird nicht gespeichert; keine Backup-Änderung.
- **Glossar:** Begriffe (Cashflow, Sparquote, Budgetverbrauch, Nettovermögen, Vermögensdelta, Prognose) sind bereits definiert; keine neuen Begriffe nötig.

### 12. Nicht in v1

- Kein manueller Prognose-Input, kein Überschreiben/Anpassen der Prognose, keine gespeicherte Prognose, keine Prognose-Range/Konfidenzband.
- Kein Unter-Tab, kein eigener Report-Filter, kein Konto-Detail im Bericht, kein Kategorie-3-Monats-Durchschnitt, kein Top-N-Cutoff.
- Kein Rollover, keine Ampel, keine Hochrechnung in der Budgetsektion.
- Keine Top-Bezeichnungen/Payee-Auswertung (nur Top 5 Einzelausgaben).
- Kein PDF-/CSV-Export, kein Teilen (Map Out of Scope).

### 13. Offen

- Exakte Token-Werte/Abstände für die neue Berichtssektion werden beim Aufbau von `core/theme` festgezogen (Ticket 08).
- Onboarding, Standardkategorien, Demo-Set, Datenlöschung/Backup-Erinnerungen bleiben im Map-Abschnitt **Not yet specified**.
- Keine offenen fachlichen Entscheidungen dieses Tickets mehr.

## Comments

- 2026-12-14: Prototyp mit drei Strukturen erstellt und geprüft (A/B/C, 12 Monate Historie, Prognose-Sheet, Edge-Case-Szenarien). Wartet auf die Auswahl bzw. Kombination durch den Menschen; Ticket bleibt bis dahin `claimed`.
- 2026-12-16: Aufgelöst: **A · Erzählung** gewählt; eigener Einnahmen-Block beibehalten; Anhang „Größte Einzelausgaben“ bleibt in v1. Details im Answer.

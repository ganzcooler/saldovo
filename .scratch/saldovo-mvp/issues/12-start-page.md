# Startseite: laufender Monat

Type: prototype
Status: resolved
Blocked by: 06, 10, 11

## Question

Wie sieht die Startseite aus, die den laufenden Monat auf einen Blick zeigt – mit prominenten Kontoständen, einfachen Budgets, Kategorienausgaben und ohne Ampel/Hochrechnung?

## Notes

**Budgetmodell (revidiert 2026-12-12):** Budgets sind stehende Beträge pro Kategorie; der Verbrauch wird monatlich neu berechnet. Keine Monatsauswahl und kein Monatswechsel-CTA; die Startseite zeigt den laufenden Monat. Maßgeblich: [Ticket 11](11-budget-model.md).

## Prototype brief

- Header: aktueller Monat; Nettovermögen + Delta; Kontostände aller aktiven Konten (schneller Abgleich mit realen Konten).
- Monatszahlen: Einnahmen, Ausgaben, Cashflow (Momentaufnahme, keine Prognose); Vergleich zum Vormonat.
- Budgets: nur wenn vorhanden; pro Kategorie Ist/Budget/Differenz; neutral, keine Ampel, keine Hochrechnung; Top 3 + „Alle“.
- Kategorienausgaben: auch ohne Budgets; Top-Kategorien mit Vormonatsvergleich; Tap → gefilterte Buchungsliste.
- Letzte Buchungen: 5–10; Tap → Detail/Edit.
- Empty States: keine Buchungen, keine Budgets, keine Konten.
- Keine Prognose auf der Startseite; die lebt im Monatsrückblick.
- Performance: Aggregat-Queries, kein Voll-Load; 50k Buchungen.
- Output: klickbarer Prototyp + Content-Priorisierung; Link im Ticket.

## Prototype

**Gewählt:** **D · Gewählt** (Default) — Phasen-Hero aus B, Nettovermögen-Kachel zuletzt, Budgets in den Kategorien, größere Kontosalden. Details im Answer.

Klickbarer Prototyp: [`prototype/12-start-page.html`](../prototype/12-start-page.html)  
Lokal öffnen: `python3 -m http.server 8765` in `.scratch/saldovo-mvp/prototype/`, dann <http://localhost:8765/12-start-page.html>.

Drei Explorationsrichtungen (A–C) plus der gewählte Stand D, umschaltbar über die schwebende Leiste, `←`/`→` oder `?variant=A|B|C|D`:

- **A · Bestand** — Nettovermögen und alle aktiven Konten zuerst; Monatszahlen, Budgets, Kategorien und letzte Buchungen folgen.
- **B · Monatsfluss** — Einnahmen/Ausgaben und Kategorien führen den Monat; Konten bleiben vollständig, aber als kompakte Leiste. Drei Hero-Varianten im Labor:
  - **Phasen-Hero** — vor Einnahmen „Ausgaben bisher“, danach „Cashflow bisher“.
  - **Split-Hero** — Einnahmen und Ausgaben gleichrangig, Saldo darunter.
  - **Ausgaben-Hero** — Ausgaben bleiben der Hero, Cashflow und Sparquote sind sekundär.
- **C · Kompakt-Mosaik** — Nettovermögen und Cashflow geteilt oben, danach ein dichtes Kachelraster mit Monat, Budgets, Konten, Kategorien und Buchungen.
- **D · Gewählt (Default)** — Phasen-Hero aus B, Nettovermögen-Kachel zuletzt, Budgets inline in den Kategorien, größere Kontosalden.

Das **Prüf-Labor** rechts schaltet Szenarien (u. a. „Gehalt fehlt“, ohne Buchungen, ohne Budgets, ohne Konten), einzelne Sektionen, die Anzahl der letzten Buchungen (5/10), Light/Dark und die Textgröße. Direktlinks z. B. `?variant=B&theme=dark`, `?variant=B&scenario=late-income&bmode=split` oder `?variant=C&scenario=no-budgets`.

### B-Frage: Einnahmen kommen später (entschieden: Phasen-Hero)

Problem: Wenn das Gehalt nicht am Monatsanfang kommt, ist ein Cashflow-Hero den größten Teil des Monats negativ; die Sparquote ist ohne Einnahmen nicht definiert. Der Prototyp enthält dafür das Szenario **„Gehalt fehlt“** (Einnahmen 0, Ausgaben und Budgets laufen weiter, Kontostände entsprechend niedriger).

**Entschieden (2026-12-13):** Phasen-Hero. Vor Einnahmen zeigt der Hero die Ausgaben, danach den Cashflow; die Sparquote erscheint nur bei Einnahmen > 0. Details im Answer.

- **Hero:** vor den Einnahmen Ausgaben zeigen, danach Cashflow (Phasen-Hero).
- **Sparquote:** nur bei Einnahmen > 0 berechnen, sonst „—“; niemals aus Vormonaten schätzen.
- **Vergleich:** immer gleicher Zeitraum (1.–12. November), nicht der volle Vormonat; der Monatsbericht vergleicht abgeschlossene Monate.
- **Label:** „bisher“ / „Stand 12. Dezember“; keine Prognose, keine Hochrechnung.

## Answer

**Gewählt:** **D · Gewählt** — der **Phasen-Hero aus B**, mit den besprochenen Anpassungen: Nettovermögen als eigene Kachel ganz am Ende der Startseite, „Kategorien“ statt „Wohin das Geld ging“, Budgets inline in der Kategorienübersicht und etwas größere Kontosalden.

**Prototyp:** [`prototype/12-start-page.html`](../prototype/12-start-page.html), Default `?variant=D`. Die Explorationsvarianten A–C bleiben im selben Artefakt; D ist der verbindliche Stand.

**Leitentscheidung:** Die Startseite ist eine **ehrliche Momentaufnahme des laufenden Monats**. Sie zeigt keinen Monatsendstand, keine Prognose und keine Ampel. Solange Einnahmen fehlen, stellt sie die Ausgaben in den Vordergrund; sobald Einnahmen existieren, den Cashflow. Alles ist mit „bisher“ und dem Stand-Datum gelabelt.

### 1. Aufbau von oben nach unten

| Reihenfolge | Inhalt | Verhalten |
|---|---|---|
| 1 | **Kopf** | „Laufender Monat“, „Dezember 2026“, lokal-Badge. Kein Monatswechsler. |
| 2 | **Phasen-Hero** | Vor Einnahmen: Ausgaben. Mit Einnahmen: Cashflow. Inkl. Einnahmen-/Ausgabenzeilen und Vergleich. |
| 3 | **Konten** | Alle aktiven Konten, 2-spaltig, signierte Salden, etwas größere Beträge; Tap → Kontodetail (Ticket 10). |
| 4 | **Kategorien** | Ausgaben pro Kategorie; Budgets erscheinen inline, falls eingerichtet. Tap → gefilterte Buchungsliste; „Alle“ → alle Kategorien. |
| 5 | **Letzte Buchungen** | 5 sichtbar; „Alle“ → Buchungsliste (Ticket 14); Tap → Detail/Bearbeiten. |
| 6 | **Nettovermögen (zuletzt)** | Eigene Kachel am unteren Ende der Startseite, nach den letzten Buchungen; Betrag + Vermögensdelta im Dezember. Inkl. archivierter Konten. |

Keine Prognose, keine Ampel, keine Hochrechnung. Über-Budget nutzt ausschließlich den warmen Akzent; normale Budgets bleiben im Primary-Grün.

### 2. Phasen-Hero im Detail

Der Hero wird datengetrieben umgeschaltet; es gibt keinen manuellen Schalter und keine Schätzung.

**Phase A — noch keine Einnahmen im laufenden Monat:**

- Label: **„Im Dezember bisher“**.
- Große Zahl: **Ausgaben** (positiv dargestellt), Badge **„Ausgaben“**.
- Unterzeile: **„Einnahmen noch nicht erfasst · Stand 12. Dezember“**.
- Einnahmenzeile: `0,00 €` mit Hinweis „noch keine Einnahmen“; Ausgabenzeile mit Ist und Vergleich.
- **Keine Sparquote**, kein Cashflow-Hero, kein negativer „übrig“-Wert.
- Die Ausgaben- und Budgetlogik läuft normal weiter.

**Phase B — mindestens eine Einnahme im laufenden Monat:**

- Label: **„Im Dezember bisher“**.
- Große Zahl: **Cashflow bisher**, Badge **„Cashflow“**.
- Unterzeile: Vergleich zum gleichen Zeitraum des Vormonats (z. B. „−60,5 % vs. 1.–12. November“) und **Sparquote** (z. B. „7,3 % Sparquote“).
- Einnahmen- und Ausgabenzeile mit Ist und Vergleich.

**Umschaltregel:** Sobald im laufenden Monat mindestens eine nicht gelöschte **Income**-Buchung existiert (`income > 0`), gilt Phase B; sonst Phase A. Das gilt bewusst auch für eine Erstattung (Income in der ursprünglichen Kategorie). Es gibt keine Heuristik, keinen Schwellenwert und keine Prognose. Der Nutzer sieht über „bisher“ und das Stand-Datum, dass die Zahl vorläufig ist.

**Keine Konten:** Hero zeigt `0,00 €` und „Noch keine Konten“; darunter der Konto-Empty-State mit CTA. Keine Kategorien-/Buchungssektionen.

**Keine Buchungen im Monat:** Hero zeigt `0,00 €` mit „Noch keine Buchungen im Dezember“; Konten und Nettovermögen bleiben sichtbar, Kategorien und letzte Buchungen zeigen ihre Empty States.

### 3. Sparquote

- **Formel:** `Cashflow / Einnahmen × 100`, auf eine Nachkommastelle, deutsches Komma.
- **Nur bei Einnahmen > 0.** Sonst zeigt die UI **„Sparquote —“** mit dem Hinweis „Einnahmen noch nicht erfasst“. Es wird niemals aus Vormonaten geschätzt oder ein Ersatzwert eingesetzt.
- Eine negative Sparquote ist erlaubt, wenn Einnahmen vorhanden sind und der Cashflow negativ ist; sie wird dann korrekt negativ angezeigt.
- Der Begriff ist in [GLOSSARY.md](../../../GLOSSARY.md) als **Savings Rate** definiert.

### 4. Vergleich zum Vormonat

- Die Startseite vergleicht **gleicher Zeitraum gegen gleicher Zeitraum**: laufender Monat Tag 1 bis heute gegen Vormonat Tag 1 bis `min(heute, letzter Tag des Vormonats)`. Label z. B. „vs. 1.–12. November“.
- Kein Vergleich eines angebrochenen Monats gegen einen vollen Vormonat. Der Monatsbericht (Ticket 13) vergleicht abgeschlossene Monate vollständig.
- Bei Einnahmen = 0 wird kein „−100 %“-Vergleich gezeigt, sondern „noch keine Einnahmen“; der Ausgabenvergleich bleibt gültig.
- Bei fehlendem Vormonatswert: „neu“ (oder „0 %“, wenn beide Seiten 0 sind).
- Die Kategorien nutzen denselben Zeitraumvergleich; das Kategorien-Sheet zeigt den Zeitraum ebenfalls an.

### 5. Konten & Nettovermögen

- **Konten:** alle aktiven Konten, 2-spaltig, mit Icon, Name und signiertem Kontostand. Verbindlichkeiten typischerweise negativ, Guthaben positiv; keine Sonderlogik. Archivierte Konten erscheinen nicht in der aktiven Liste (Ticket 10).
- **Kontosalden:** eine Typostufe größer als die bisherige D-Dichte (im Prototyp 12,5 statt 10,5), Namen unverändert. Keine neue Farblogik.
- **Nettovermögen:** eigene Kachel **ganz am Ende der Startseite, nach den letzten Buchungen**; nicht mehr in der Kontenkachel und nicht direkt unter den Konten. Großer Betrag, darunter das Vermögensdelta im Dezember. Inklusive archivierter Konten. In v1 nicht interaktiv; die Kontenzeilen darüber öffnen das Kontodetail.
- **Tap auf ein Konto:** Kontodetail mit Saldenabgleich (Ticket 10).

### 6. Kategorien & Budgets

Die Sektion heißt **„Kategorien“** (Unterzeile „Ausgaben pro Kategorie · Vergleich: …“). Es gibt **keine separate Budgetsektion** auf der Startseite mehr.

- **Ist:** Netto-Ausgaben der Kategorie im laufenden Monat = Ausgaben − Einnahmen; Transfers und Saldenkorrekturen ausgeschlossen (Ticket 11/Glossar).
- **Reihenfolge:** nach Ist absteigend.
- **Umfang:** Top 6 nach Ist **plus alle Kategorien mit aktivem Budget außerhalb der Top 6**, dedupliziert, maximal 10 Zeilen; der Rest über „Alle“. So sind Budgets immer sichtbar, auch wenn die Kategorie gerade wenig Umsatz hat. Archivierte Kategorien mit aktivem Budget erscheinen mit Badge „Archiviert“, auch bei 0,00 € Ist.
- **Zeile ohne Budget:** Kategorie, Ist, Vergleich zum gleichen Zeitraum, relativer Ausgabenbalken.
- **Zeile mit Budget:** zusätzlich `Budget <Betrag>`, Prozent, „übrig“/„über“ und ein Budgetbalken (Ist/Budget). Über Budget im warmen Akzent, sonst Primary-Grün. Kein Rollover, keine Hochrechnung.
- **Tap auf eine Zeile:** gefilterte Buchungsliste (Kategorie + laufender Monat, Ticket 14). **„Alle“**: alle Kategorien inkl. Budgetstatus; die Budgetverwaltung bleibt unter **Mehr → Verwalten → Budgets** (Ticket 11).
- **Keine Budgets:** kein eigener Empty State auf der Startseite; die Kategorien zeigen dann nur Ist und Vergleich. Budgets werden nicht monatlich kopiert und nicht vorgeschlagen.
- **Budgetmodell unverändert:** stehender Betrag pro Kategorie mit `effective_month`, Verbrauch pro Kalendermonat, Löschen entfernt das Budget überall (Ticket 11).

### 7. Letzte Buchungen

- **5** sichtbar (Default); „Alle“ öffnet die vollständige Buchungsliste (Ticket 14).
- Jede Zeile: Tag, Bezeichnung, Kategorie/Konto (bei Umbuchung Quelle → Ziel), Betrag. Einnahmen positiv, Ausgaben negativ, Umbuchungen neutral; Adjustments mit Badge (Ticket 10).
- Tap öffnet Detail/Bearbeiten (Ticket 14).
- Bei weniger als 5 Buchungen wird der vorhandene Rest gezeigt; ohne Buchungen der Empty State mit CTA „Erste Buchung erfassen“.

### 8. Empty States & Sonderfälle

| Fall | Startseite |
|---|---|
| Keine Konten | Hero `0,00 €` + „Noch keine Konten“; Konto-Empty-State mit „Konto anlegen“; keine Kategorien/Buchungen; Onboarding bleibt offen. |
| Keine Buchungen | Hero „Noch keine Buchungen im Dezember“; Konten + Nettovermögen sichtbar; Kategorien/Buchungen mit Empty State. |
| Keine Budgets | Keine separate Budgetsektion; Kategorien zeigen nur Ist + Vergleich; Verwaltung unter Mehr. |
| Noch keine Einnahmen | Phase A: Ausgaben-Hero, keine Sparquote; Ausgabenvergleich bleibt. |
| Gehalt kommt später | Bleibt Phase A bis zur ersten Einnahme; danach Phase B. Kein negativer „übrig“-Hero, keine Notification. |
| Erstattung als erste Einnahme | Schaltet auf Phase B (Income ist Income); „bisher“ macht die Vorläufigkeit sichtbar. Bewusste v1-Vereinfachung. |
| Archivierte Konten | Nicht in der aktiven Kontenliste, aber im Nettovermögen enthalten (Ticket 10). |
| Archivierte Kategorien mit Budget | In der Kategorienliste mit Badge „Archiviert“ sichtbar; Budget editierbar/löschbar (Ticket 11). |

### 9. Performance & Daten

- Nur Aggregat-Queries und Top-N: Kontostände/Nettovermögen, Monats-Ist, Kategorien-Ist (laufender + gleicher Vormonatszeitraum), Budgets, letzte 5 Buchungen. Kein Voll-Load der Historie.
- Der Zeitraumvergleich ist eine zweite indizierte Range-Query (`occurred_at`, `category_id`); keine Schema-Änderung. Es gelten die Indizes und Keyset-Regeln aus Ticket 03/17.
- 50k Buchungen/10 Jahre; Startseiten-Ziele bleiben die der Map (Cold Start <2 s, Speichern <100 ms; Monatsbericht <300 ms). Keine neue Telemetrie.

### 10. Konsequenzen für andere Tickets

- **11 Budgetmodell:** Die Startseiten-Konsequenz „Top 3 + Alle als eigene Sektion“ ist hiermit revidiert: Budgets erscheinen inline in den Kategorien. Budgetverwaltung, `effective_month`, Verbrauch und Löschen bleiben unverändert. Archivierte Kategorien mit Budget bleiben sichtbar.
- **13 Monatsbericht:** bleibt der Bericht für **abgeschlossene** Monate; voller Monatsvergleich und Sparquote für den abgeschlossenen Monat. Kein Phasen-Hero, keine „bisher“-Logik.
- **10 Konten:** Kontenzeilen; Nettovermögen-Kachel zuletzt am Seitenende; archivierte Konten nur im Nettovermögen.
- **14 Buchungsliste:** Drill-down aus Kategorien und letzten Buchungen; „Alle“-Ziele.
- **17 Schema:** keine neuen Felder; nur Queries für gleichen Zeitraum und Budget-Join.
- **18 Spec:** D als Startseiten-Kapitel konsolidieren.
- **Glossar:** **Savings Rate / Sparquote** ergänzt.

### 11. Offen / nicht in v1

- Onboarding, Standardkategorien und Demo-Set bleiben im Map-Abschnitt **Not yet specified**.
- Exakte Token-Werte (Kontosalden-Typostufe, Nettovermögen-Kachel) beim Aufbau von `core/theme` festziehen.
- Keine Prognose, keine Hochrechnung, kein Budget-Rollover, keine Ampel.
- Keine Benachrichtigung bei Gehaltseingang; der Wechsel passiert beim nächsten Rendern der Startseite.
- Keine manuelle Monatswahl auf der Startseite; abgeschlossene Monate leben im Monatsbericht.
- Accessibility-Details und Empty States der übrigen Screens bleiben im Map-Abschnitt **Not yet specified**.

## Comments

- 2026-12-14: Nettovermögen-Kachel ans Ende der Startseite verschoben (nach den letzten Buchungen); sonst bleibt D · Gewählt unverändert.

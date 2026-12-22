# Bluecoins-Teardown

Type: research
Status: resolved
Blocked by:

## Question

Was macht Bluecoins in Erfassung, Navigation, Reports, Budgets, Konten und Datenimport stark bzw. schwach, und welche konkreten Differenzierungs-Chancen ergeben sich für Saldovo?

## Research brief

- Quellen: Bluecoins-Website, Play-Store-Listing und Reviews, Help-Docs, Reddit/Forum-Threads, YouTube-Reviews, Vergleichsartikel.
- Fokus:
  - Add-Transaction-Flow: Schritte, Defaults, Autocomplete, NumPad, Speichern/Undo.
  - Navigation/Tabs und Informationsarchitektur.
  - Reports/Auswertungen: welche, wie verständlich, wie performant.
  - Budgets, Konten/Kontotypen, Umbuchungen, CSV-Import.
  - Häufige Beschwerden (UX, Performance, Bugs, Sync, Premium).
- Output: `.scratch/saldovo-mvp/research/02-bluecoins-teardown.md` mit Findings, Quellenlinks und 5–10 konkreten Implikationen für Saldovo.
- Keine Code-Änderungen, keine Implementierung.

## Answer

**Research-File:** [02-bluecoins-teardown.md](../research/02-bluecoins-teardown.md)

1. **Bluecoins ist der Benchmark für Tiefe, nicht für Geschwindigkeit.** Stärken: Datenmodell, CSV-Import, Bilanz- und Reporttiefe. Schwäche: Der Alltag (Erfassen, Navigieren, Korrigieren) ist schwerfälliger als die Marketing-Sprache „incredibly simple“ verspricht.
2. **Add-Flow:** Betragszentriertes Vollformular mit vielen optionalen Feldern (Split, Status, Labels, Notiz, Anhang, Währung, Schedule). Die offizielle „Zwei-Tap“-Behauptung gilt erst nach Konfiguration unter Settings → Transaction Setup. Nach v13 berichten Nutzer von mehr Taps, verlorenen halbfertigen Eingaben und Read-only-Zwischenschritten; ein sofortiges Undo nach dem Speichern ist nicht dokumentiert.
3. **Navigation:** Bis zu acht horizontal scrollende Home-Tabs, ein App-Drawer und eine konfigurierbare Card-Wall. Mächtig für Power-User, aber ohne stabiles mentales Modell; Saldovos 3 feste Tabs + FAB sind eine bewusste Gegenposition.
4. **Reports:** Tief, konsistent drill-down-fähig und mit Vergleichsperioden, aber ein accounting-lastiger Report-Katalog ohne geführten Monatsrückblick. Performance ist bei 30k+ Buchungen dokumentiert problematisch (15–20 s Add, bis 1 min Edit); schon 2017 war 20k ein Thema.
5. **Budgets/Konten:** Elf Budget-Zyklen, Custom-Monate und kein Rollover; neun Asset- und sechs Liability-Typen plus vorangelegte Konten (inkl. „House Mortgage“). Für Saldovo ist die Reduktion auf Monatsbudgets und Asset/Liability eine echte Vereinfachung, keine bloße Scope-Kürzung.
6. **CSV-Import ist Bluecoins’ unterschätzte Stärke und der Migrationskanal.** Templates, Per-Zeilen-Fehler, Transfer-Paare und Split-Gruppierung setzen einen hohen Standard. Saldovo sollte Import als Acquisition-Funnel für Nutzer mit Historie behandeln, nicht als Checkbox.
7. **Häufige Beschwerden:** v13-UX (viele Taps, Muskelgedächtnis-Bruch), Performance bei großen Historien, Balance-Drift/Vorzeichenfehler, Backup-Sync mit Last-write-wins statt Merge, Ads und Premium-Paywalls (Export, Projektion, Sync), Lizenz an Google-Konto gebunden. Play „No data collected“ steht im Widerspruch zur Datenschutzseite (Firebase Analytics/Crashlytics).
8. **Die zehn Implikationen für Saldovo:** (1) Betrag-first radikal, (2) Defaults ohne Setup, (3) Undo statt Trash und kein Read-only-Zwang, (4) 3 Tabs + FAB verteidigen, (5) Monatsrückblick als eine Geschichte, (6) Budgets bewusst einfach, (7) Konten auf Asset/Liability reduzieren, (8) CSV-Import als Migrationsprodukt, (9) Datenintegrität und 50k-Performance als Release-Gates, (10) Trust-Positionierung ohne Ads/Telemetrie/Premium und ohne vorgetäuschten Sync.
9. **Wichtigste strategische Lücke:** Bluecoins’ treueste Nutzer mit großer Historie sind zugleich die von Performance und v13-Brüchen am stärksten Betroffenen. Saldovo kann sie nur gewinnen, wenn der CSV-Import robust ist und die App bei 50k Buchungen nachweislich schnell bleibt. Die Feature-Breite von Bluecoins (Splits, Labels, Multi-Währung, Kreditkarten, Auto-Log, Widgets) ist dafür nicht nötig — im Gegenteil: Sie ist der Ballast, den Saldovo bewusst nicht trägt.

# CSV-Import: Formate, Mapping & Validierung

Type: research
Status: resolved
Blocked by:

## Question

Welche CSV-Formate und Mapping-Herausforderungen sind für Bankexporte im DACH-Raum relevant, und welche UX-/Validierungsmuster machen den Import robust?

## Research brief

- Quellen: Export-Dokumentation/Beispiel-CSVs deutscher Banken (Sparkasse, ING, DKB, Commerzbank, N26, Revolut, Volksbank), CSV-Standards, Erfahrungen aus Open-Source-Importern (z.B. MoneyManagerEx, Firefly III, Actual Budget).
- Prüfen:
  - Delimiter (Semikolon/Komma/Tab), Encoding (UTF-8, ISO-8859-1, Windows-1252), Quoting, Header-Erkennung.
  - Datumsformate (dd.MM.yyyy, yyyy-MM-dd), Dezimalkomma, Tausenderpunkte, Währungssymbole.
  - Spalten: Betrag, Soll/Haben, Datum, Beschreibung, Empfänger/Auftraggeber, Kategorie, Verwendungszweck.
  - Vorzeichen-Logik und getrennte Ein-/Ausgabespalten.
  - Duplikaterkennung (Hash aus Datum+Betrag+Beschreibung+Konto), Import-Batches, Undo.
  - Konto-/Kategorie-Zuordnung, Auto-Matching über Last-Used-Beschreibungen.
  - Fehlerbehandlung: ungültige Zeilen, Teilimport, Vorschau, Zusammenfassung.
- Output: `.scratch/saldovo-mvp/research/05-csv-import-formats.md` mit Format-Matrix, empfohlenem Mapping-Flow, Validierungsregeln und Testfällen.

## Answer

- **Kein einheitliches Bank-CSV:** Die sieben untersuchten Formate unterscheiden sich bei Trenner, Encoding, Vorspann, Datum, Betrag und Spalten. Presets sind Komfort, die Import-Engine muss generisch mappen und validieren.
- **Format-Matrix:** Sparkasse (17 Spalten, `;`, Windows-1252, `TT.MM.JJ`, kein Tausenderpunkt, vorgemerkte Umsätze), ING (12–13 Zeilen Vorspann, doppelte `Währung`-Spalte), DKB (4 Zeilen Vorspann, UTF-8, `TT.MM.JJ`, Semikolon oder Komma), Commerzbank (8→11 Spalten, UTF-8 BOM), N26/Revolut (Komma, ISO-Daten, Punkt-Dezimal, keine eigene IBAN), Volksbank (18 Spalten, UTF-8 BOM, eigene IBAN je Zeile), Postbank als Soll/Haben-Muster.
- **Encoding:** BOM prüfen, strikt UTF-8 versuchen, sonst Windows-1252. `ISO-8859-1` ist laut WHATWG ein Windows-1252-Label; `0x80` ist `€`. Ein strikter Latin-1-Decoder ist für Bank-CSVs falsch.
- **Header/Parsing:** Vorspannzeilen nicht als Daten interpretieren; Header über Synonyme, Spaltenkonsistenz und parsebare Datums-/Betragswerte erkennen. Quote-aware parsen (Semikolon/Komma/Tab, eingebettete Zeilenumbrüche, `""`), fehlerhafte Zeilen mit Zeilennummer melden statt den Import abzubrechen.
- **Beträge/Vorzeichen:** Drei Muster abbilden: vorzeichenbehaftete Betragsspalte, getrennte Soll-/Haben-Spalten, Betrag plus Richtungsspalte. Dezimalkomma/Tausenderpunkt, 1–2 Nachkommastellen, Klammern/trailing minus, EUR-only; mehrdeutige Zahlen nicht raten.
- **Duplikate:** Normalisierter SHA-256-Hash aus Konto + Buchungstag + Betrag in Cent + Währung + Empfänger + Verwendungszweck, plus Occurrence-Slot. So bleiben echte identische Buchungen am selben Tag importierbar, während Re-Importe und überlappende Exporte übersprungen werden.
- **Batches/Undo:** Jeder Import erzeugt einen Batch mit Datei-Hash, Mapping-Snapshot, Zählern und Problemliste. Undo löscht den Batch per Soft Delete; Salden, Budgets und Reports werden neu berechnet.
- **Konto/Kategorie:** Eigenes Konto über IBAN aus Spalte/Vorspann (Sparkasse, ING, DKB, Commerzbank, Volksbank); N26/Revolut brauchen eine manuelle Kontoauswahl. Kategorie nur als Vorschlag über normalisierten Empfänger → zuletzt verwendete Kategorie, sonst Default; CSV-Kategorien nur bei existierenden Namen übernehmen. Umbuchungen in v1 überspringen und melden.
- **UX/Fehler:** Flow Datei → Erkennen → Konto → Mapping → Prüfen → Import → Zusammenfassung/Undo; Vorschau mit gültig/duplikat/Warnung/Fehler, kein stiller Teilimport, atomarer Commit, Encoding-Override.

Research-Datei: [05-csv-import-formats.md](../research/05-csv-import-formats.md)

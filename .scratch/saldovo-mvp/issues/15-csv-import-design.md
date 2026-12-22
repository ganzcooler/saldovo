# CSV-Import: Design & Verhalten

Type: grilling
Status: resolved
Blocked by: 05, 06

## Question

Wie funktioniert der CSV-Import im v1 – Dateiauswahl, Spalten-Mapping, Konto-/Kategorie-Zuordnung, Duplikaterkennung, Fehlerbehandlung und Undo?

## Decision areas

- Einstieg: Settings → Daten importieren; Datei-Picker; Encoding/Delimiter-Erkennung; Vorschau.
- Mapping: Betrag (eine Spalte oder Soll/Haben), Datum, Bezeichnung, Empfänger, Kategorie; Zielkonto.
- Normalisierung: Dezimalkomma, Tausenderpunkte, Datumsformate, Währungssymbole.
- Typ: nur Ausgabe/Einnahme in v1; Umbuchungen aus CSV später.
- Kategorie: Last-Used-Matching über Bezeichnung; sonst Default-Kategorie; manuelle Nachbearbeitung.
- Duplikate: Hash + Import-Batch; Vorschau „X neu, Y Duplikate“; Skip.
- Fehler: ungültige Zeilen überspringen und reporten; kein stiller Teilimport.
- Undo: Import-Batch löschen/rückgängig; Auswirkungen auf Budgets/Reports.
- Performance: 10k Zeilen in einer Transaktion; Fortschritt.
- Output: Flow + Regeln für die Spec; ggf. Wireframe.

## Answer

**Ergebnis:** Verbindliche CSV-Import-Spezifikation für das v1. Der Import ist eine rein lokale, generische Engine ohne bank-spezifische Presets oder Parser: Header-Synonyme und Datenheuristik füllen die Zuordnung vor, der Nutzer passt sie an, und die App merkt sich die Zuordnung als generische Vorlage pro Header-Signatur. Der Flow ist ein 5-Schritt-Wizard mit vollständiger Validierung vor einem atomaren Commit, SHA-256-Duplikaterkennung mit Occurrence-Slots, persistentem Import-Batch und Undo. Grundlage ist die [Research zu CSV-Import-Formaten](../research/05-csv-import-formats.md); Änderungen gegenüber deren Empfehlungen sind unten ausdrücklich benannt.

**Artefakte / Konsequenzen:**
- **[Konten & Saldenabgleich](10-accounts-reconciliation.md) revidiert:** `Account` bekommt ein optionales `iban`-Feld (Import-Matching und Umbuchungsskip).
- **Schema (Ticket 17):** `accounts.iban`, `import_batches`, `import_problems`, `import_mapping_templates`; Transaktionen nutzen die bereits reservierten Felder `import_batch_id`, `import_hash`, `import_occurrence`.
- **Backup (Ticket 16):** `accounts.iban`, Import-Batches inkl. Problemliste und Mapping-Vorlagen werden mitgesichert und wiederhergestellt.
- **Glossar:** Begriffe `IBAN`, `Import Batch` und `Import Problem` ergänzt.

### 1. Grundsätze & Einstieg

- **Einstieg:** **Mehr → Daten → CSV-Import**. Dort liegen Datei-Auswahl/Import-Start und der **Importverlauf** (§9).
- **Nur Buchungen:** v1 importiert ausschließlich **Ausgaben** und **Einnahmen**. Umbuchungen werden nie aus CSV erzeugt, Saldenkorrekturen nie importiert.
- **Lokal:** Datei über Android SAF (Storage Access Framework); keine Kopie in die Cloud, kein Upload, keine Telemetrie. Temporäre Arbeitskopien werden nach Abschluss/Abbruch gelöscht; es bleiben nur Batch-Metadaten und Buchungen in der lokalen DB.
- **Eine Datei pro Import:** kein Mehrfach-Import, kein Zusammenführen mehrerer Dateien. Dateien mit mehreren unterschiedlichen eigenen IBANs werden blockiert („Bitte je Konto exportieren“).
- **Keine Bank-Presets:** keine eingebauten Banknamen, keine bank-spezifischen Parser oder Sonderregeln. Header-Synonyme, Encoding-/Trenner-/Header-Erkennung und Datenheuristik sind generisch; Zuordnungen werden als generische Vorlagen gespeichert (§8).
- **Ein Import pro Wizard-Lauf:** Der Wizard ist linear mit Zurück-Navigation; Abbruch verwirft den Entwurf nach Bestätigung.

### 2. Konto-IBAN (Revision von [Konten & Saldenabgleich](10-accounts-reconciliation.md))

**Account-Feld `iban`:**
- Nullable TEXT, optional im Konto-anlegen/bearbeiten-Formular; leer = `null`. Bestehende Konten starten mit `null`.
- Normalisierung: Leerzeichen entfernen, Großbuchstaben.
- Validierung: Format `^[A-Z]{2}[0-9]{2}[A-Z0-9]{11,30}$` (Länge 15–34) und Mod-97-Prüfsumme = 1.
- Eindeutig über **alle** Konten inkl. archivierter, soweit gesetzt; Duplikat ist ein Inline-Validierungsfehler.
- Sichtbar im Kontodetail (gruppiert dargestellt), editierbar; wird in Backup/Restore mitgesichert.

**Erkennung und Zielkonto im Import:**
- Optionales Mapping-Feld **„Eigene IBAN“**; zusätzlich erkennt die Engine eine eigene IBAN heuristisch aus Header-Synonymen (`Auftragskonto`, `IBAN Auftragskonto`, `IBAN Kontoinhaber`) und aus Vorspannzeilen (gültige Mod-97-IBAN). Das Konto-Schritt zeigt die erkannte IBAN; Änderungen der IBAN-Zuordnung in der Zuordnung werden live neu validiert.
- Mehrere unterschiedliche gültige eigene IBANs in einer Datei → Import blockiert.
- Eigene IBAN matcht genau ein **aktives** Konto → Konto ist vorausgewählt.
- Eigene IBAN matcht nur ein **archiviertes** Konto → blockiert mit Hinweis „Konto wiederherstellen“ (archivierte Konten bleiben als Ziel ausgeschlossen).
- Kein Treffer oder keine eigene IBAN in der Datei → aktive Kontoauswahl ist Pflicht; „Neues Konto anlegen“ öffnet das Kontoformular aus [Ticket 10](10-accounts-reconciliation.md) (IBAN, falls erkannt, vorbefüllt) und kehrt mit dem neuen Konto in den Wizard zurück. Konten werden nie automatisch angelegt.
- Gewähltes Konto hat eine andere gespeicherte IBAN als die Datei → blockiert. Gewähltes Konto hat noch keine IBAN und die Datei genau eine gültige eigene IBAN → Hinweis mit Toggle **„IBAN am Konto speichern“** (Default an); Speichern erfolgt atomar mit dem Import-Commit.

**Umbuchungsskip:**
- Optionales Mapping-Feld **„Gegen-IBAN“**.
- Matcht die normalisierte Gegen-IBAN die gespeicherte IBAN **irgendeines** eigenen Kontos (aktiv oder archiviert), wird die Zeile als `skipped` mit Grund „Umbuchung zwischen eigenen Konten – in v1 manuell erfassen“ übersprungen und gemeldet.
- Ohne IBAN-Treffer gibt es **keine** Vermutung über Buchungstext o. Ä.; die Zeile wird normal als Ausgabe/Einnahme verarbeitet. Umbuchungen werden in v1 nicht aus CSV erzeugt.

### 3. Flow & Screens

1. **Datei & Erkennung** – Datei-Picker; Anzeige der erkannten Metadaten (z. B. „17 Spalten · 142 Zeilen · Windows-1252 · Semikolon · Header Zeile 1“), Rohvorschau der ersten 10–20 Zeilen, aufklappbarer Bereich **„Erweitert“** mit Encoding, Trenner, Header-Zeile/„keine Kopfzeile“, Datumsformat, Zahlenformat. Jede Änderung rendert Vorschau und Erkennung neu.
2. **Konto** – erkannte eigene IBAN, Zielkonto (nur aktive Konten), ggf. „Neues Konto anlegen“ und IBAN-speichern-Toggle (§2); blockierende Konflikte.
3. **Zuordnung** – Zielfelder als Dropdowns mit Spaltennamen und Beispielwerten; Live-Vorschau der ersten 10 interpretierten Zeilen (Datum, Betrag, Typ, Bezeichnung, Empfänger, Kategorie-Vorschlag); Fallback-Kategorie; erweiterte Optionen (Vorzeichen umkehren, Bestätigung von Datums-/Zahlenformat, Status-/IBAN-/Gegen-IBAN-/Richtungszuordnung); Hinweis auf angewendete/aktualisierte Vorlage.
4. **Prüfen** – Vollvalidierung **aller** Zeilen; Zusammenfassung (gültig / Duplikate / Warnungen / Fehler / übersprungen, Datumsbereich, Summen), Filter-Tabs **Alle · Gültig · Duplikate · Warnungen · Fehler · Übersprungen**; Zeilen mit Zeilennummer, gekürztem Rohausschnitt und Grund; Kategorie-Korrekturen (§6); Button **„X Buchungen importieren“**; sekundär Abbrechen/Zurück.
5. **Import & Ergebnis** – Fortschritt „X von Y Zeilen“; atomarer Commit; Ergebniszusammenfassung mit Zählern, Summen, Datumsbereich, **„Rückgängig“** und **„Importdetails“**.

Das finale Ergebnis zeigt zusätzlich „Duplikate übersprungen“, „Fehler“, „Warnungen“, „übersprungen (vorgemerkt/Nicht-EUR/Umbuchung/0 €)“ und verlinkt die Batch-Details. Danach ist kein Modal-Zwang; der Nutzer kann in der Buchungsliste, Startseite oder im Importverlauf bleiben. Ein Wireframe wird nicht separat angelegt; die Screens sind durch den Wizard-Flow und §10 abgedeckt.

### 4. Parsing, Encoding, Trenner & Header

Es gelten die Research-Regeln mit folgenden verbindlichen Details:
- **Encoding:** BOM prüfen (`EF BB BF` UTF-8, `FE FF` UTF-16 BE, `FF FE` UTF-16 LE) und entfernen; sonst strikt UTF-8 versuchen; sonst **echtes Windows-1252** (nicht Latin-1; `0x80` = `€`). Erkannte Kodierung immer anzeigen und overriden lassen (UTF-8, Windows-1252, UTF-16). UTF-16 ohne BOM oder Ersatzzeichen `�` nach dem Dekodieren → nicht raten, sondern Encoding-Auswahl verlangen. Mojibake (`Ã¤`, `â‚¬`) nur per Encoding-Override beheben, nie automatisch „reparieren“.
- **Trenner:** Kandidaten `;`, `,`, Tab, `|`; quote-aware nach RFC 4180 (eingebettete Trennzeichen, `""`, `CR`/`LF`/`CRLF`, letzte Zeile ohne Umbruch). Bewertung über modale Spaltenzahl, Konsistenz, Header-Synonyme und parsebare Datums-/Betragswerte; Gleichstand bevorzugt `;`.
- **Vorspann/Header:** erste 30 Zeilen scannen; Header-Zeile über Synonym-Score + folgende 3–5 Zeilen mit konsistenter Spaltenzahl und parsebaren Datums-/Betragswerten; bei Gleichstand frühere Zeile. Kein Schwellenwert → erste volle Zeile vorschlagen und im Wizard bestätigen lassen. Headerlose Dateien über Schalter „keine Kopfzeile“ mit Spaltenlabels `Spalte 1…n`.
- **Spaltenzahl:** Abweichung von der Header-Spaltenzahl = Zeilenfehler (nicht raten); ein nachgestelltes Trennzeichen darf eine leere Zusatzspalte erzeugen und wird toleriert. Doppelte Header-Namen werden eindeutig gemacht (`Währung`, `Währung (2)`), intern per Index gemappt.
- **Kaputte Quoten/Felder:** betroffene Zeile als Fehler mit Zeilennummer und Rohausschnitt melden; übrige Zeilen bleiben prüfbar.
- **Header-Synonyme:** die Synonymtabelle aus der [Research](../research/05-csv-import-formats.md) ist Startpunkt für die automatische Vorbelegung; jede Zuordnung bleibt änderbar.
- **Grenzen:** max. **20 MB** Dateigröße und **50.000** Datenzeilen; Überschreitung ist eine blockierende Meldung, kein stilles Abschneiden.
- **Verarbeitung:** Parsen und Validieren laufen im Background-Isolate; Vorschau nur als Fenster (10 Zeilen), vollständige Validierung über alle Zeilen.

### 5. Zuordnung, Normalisierung & Typ

**Zielfelder:**

| Zielfeld | Pflicht | Regeln |
|---|---|---|
| Datum | ja | §5.1 |
| Betrag | ja | Einzelspalte mit Vorzeichen **oder** getrennte `Soll`/`Haben`-Spalten; optional Zusatzbetrag (§5.2) |
| Bezeichnung (`title`) | ja | Quellspalte; optional richtungsabhängig (§5.4); Fallback-Kette |
| Empfänger (`payee`) | nein | Quellspalte; optional richtungsabhängig; darf dieselbe Quelle wie `title` sein |
| Notiz (`note`) | nein | z. B. Verwendungszweck |
| Kategorie | nein | CSV-Kategorie nur bei existierender aktiver Kategorie (§6) |
| Währung | nein | Leer/fehlend = EUR; Nicht-EUR wird übersprungen |
| Status | nein | generische Statuslogik (§5.5) |
| Richtung | nein | Typbestimmung/Zusatzlogik (§5.2, §5.4) |
| Eigene IBAN | nein | §2 |
| Gegen-IBAN | nein | §2 |
| Zusatzbetrag | nein | signierte zweite Betragsspalte, wird addiert (§5.2) |

- **Optionen:** Vorzeichen umkehren (Default aus); Fallback-Kategorie (Default „Ohne Kategorie“); Datums-/Zahlenformat-Override; Header-Zeile/keine Kopfzeile; Encoding/Trenner.
- **Bezeichnung-Fallback:** Ist die gemappte `title`-Zelle leer: gemappte `payee` → gemappte `note` → Zeilenfehler („Bezeichnung fehlt“). Keine erfundene Bezeichnung. Bei Formaten ohne Gegenpartei-Spalte (z. B. Commerzbank Basis) kann der Nutzer `Buchungstext` als Bezeichnung mappen; das Preset gibt es nicht mehr, aber die Header-Synonyme schlagen es vor.
- **`title` und `payee`:** Standardmäßig darf die Gegenpartei-Spalte beide füllen (derselbe Text); `payee` bleibt separat durchsuchbar und für Last-Used nutzbar.

#### 5.1 Datum und Uhrzeit

- Formate: `dd.MM.yyyy`, `dd.MM.yy`, `d.M.yyyy`, `yyyy-MM-dd`, `yyyy-MM-dd HH:mm:ss`.
- Zweistellige Jahre `00–99` → `2000–2099`.
- `.` als Trenner ist standardmäßig `dd.MM.`; `/`-Formate (`dd/MM` vs. `MM/dd`) verlangen explizite Formatwahl, außer die Datei ist eindeutig (z. B. Tag > 12).
- `Buchungstag` hat Vorrang vor `Wertstellung`; nur Wertstellung → verwenden mit Warnung.
- Alle importierten Buchungen erhalten lokale Wanduhrzeit **00:00** (`YYYY-MM-DDT00:00`); Zeitanteile von Zeitstempeln werden auf das lokale Datum gekürzt und ignoriert.
- Ungültige Daten (`31.02.2026`, fehlende Tage) = Zeilenfehler. **Datum > heute lokal = Zeilenfehler** (keine zukünftigen `occurred_at`; bewusste Abweichung von der Research-Empfehlung „Warnung + importieren“).

#### 5.2 Betrag, Vorzeichen und Währung

- **Drei Muster:** (1) eine vorzeichenbehaftete Betragsspalte; (2) getrennte `Soll`/`Haben`-Spalten (`Soll` = Ausgabe, `Haben` = Einnahme, unabhängig vom gedruckten Vorzeichen); (3) Betragsspalte + optionale Richtungsspalte.
- **Richtungsspalte:** normalisiert (trimmen, lowercase), Marker für Ausgabe: `ausgang`, `ausgabe`, `debit`, `soll`, `outgoing`, `expense`, `withdrawal`, `money out`; Marker für Einnahme: `eingang`, `einnahme`, `credit`, `haben`, `incoming`, `income`, `deposit`, `money in`. Widerspruch zum Vorzeichen → Warnung, Richtung gilt. Unbekannter Wert → Warnung, Vorzeichen entscheidet.
- **Zusatzbetrag:** optionale signierte zweite Betragsspalte (leer = 0), wird vor Vorzeichen-/Typ-Logik zum Hauptbetrag addiert (auch bei `Soll`/`Haben` auf den befüllten Wert). Summe muss ≠ 0 sein und die Nachkommastellen-Regel einhalten.
- **Grammatik:** optionales `+`/`-`, Klammern für negativ, nachgestelltes Minus, Dezimalkomma/-punkt, Tausenderpunkte/-kommas/Leerzeichen/NBSP/NNBSP/Apostroph, `€`/`EUR` entfernbar; keine anderen Buchstaben. Rechtsstehendes Zeichen bei gemischtem Vorkommen ist Dezimaltrenner; sonst Spaltenkontext; mehrdeutige Werte/Spalten (z. B. isoliertes `1.234`) verlangen explizite Zahlenformat-Wahl, kein Raten.
- Maximal **2 Nachkommastellen**; mehr = Zeilenfehler (nicht runden). Inkonsistente Gruppierung = Fehler.
- `0,00` = überspringen und melden („kein Umsatz“). Leerer Betrag oder beide `Soll`/`Haben` gefüllt (außer einer ist 0) = Fehler.
- **Nur EUR:** Währung aus gemappter Spalte oder `EUR`-Betragsspalte; fehlende Währung = EUR; `€`/`EUR` toleriert; jede andere Währung wird übersprungen und gemeldet (keine Umrechnung).
- **Vorzeichen umkehren:** Toggle pro Import (Kreditkartenexporte); invertiert die Vorzeichenlogik der Einzelbetragsspalte vor der Typbestimmung.
- Typ: Ausgabe/Einnahme gemäß Vorzeichen/Richtung/`Soll`/`Haben`; `amount_cents > 0`, gespeichert wird der positive Betrag plus Typ.

#### 5.3 Bezeichnung, Empfänger, Notiz

- Getrennte Zielfelder; `title` Pflicht (Wert nach Fallback-Kette nicht leer), `payee` und `note` optional.
- Standardquelle für Gegenpartei ist die Gegenpartei-Spalte; `Verwendungszweck`/`Payment Reference`/`Description` → `note`; `Buchungstext`/`Umsatzart` ist kein Betrag und keine Notiz, sondern nur Fallback für `title`.

#### 5.4 Richtungsabhängige Quellspalten

- Für `Bezeichnung` und `Empfänger` kann statt einer Spalte der Modus **„je Richtung“** gewählt werden: Richtungsspalte + Quellspalte Eingang + Quellspalte Ausgang (optional zusätzlich eine Fallback-Einzelspalte).
- Bei bekannter Richtung gewinnt die Richtungsspalte; bei unbekannter/leerer Richtung greift die Fallback-Einzelspalte, sonst bleibt die Zelle leer (bestehende `title`-Fallbackkette bzw. Zeilenfehler) und es gibt eine Warnung. Dies bildet z. B. DKB (`Umsatztyp` + zwei Gegenpartei-Spalten) ohne Bank-Sonderlogik ab.

#### 5.5 Status-Spalte

- Optionales Mapping `Status`. Normalisiert (trimmen, lowercase), Teilstring-Match.
- Nicht gebucht → Zeile `skipped` mit Grund „vorgemerkt, nicht importiert“: `vorgemerkt`, `pending`, `reverted`, `declined`, `cancelled`, `canceled`, `failed`, `storniert`.
- Gebucht oder leer → importieren: `gebucht`, `booked`, `completed`, `settled`, `ausgeführt`. Keine Statusspalte → alle Zeilen gelten als gebucht.
- Unbekannter, nicht leerer Status → Zeile mit **Warnung** „Status unbekannt – wird importiert“ und wird importiert.

### 6. Kategorie-Zuordnung

- **Quellenreihenfolge:** (1) gemappte CSV-Kategorie, nur wenn sie exakt (getrimmt, case-insensitiv) einer **aktiven** Kategorie entspricht; sonst ignorieren und im Problembericht vermerken; (2) Last-Used; (3) im Mapping gewählte **Fallback-Kategorie**, Default **„Ohne Kategorie“ (`null`)**. Kein eingebautes „Sonstiges“ (Standardkategorien sind Onboarding-Fog). Archivierte Kategorien werden nicht vorgeschlagen.
- **Last-Used:** Schlüssel ist normalisierter Empfänger (`payee`), falls vorhanden, sonst normalisierte Bezeichnung (`title`). Normalisierung: NFC, trimmen, lowercase, Whitespace kollabieren, Satzzeichen entfernen, keine Transliteration. Gesucht wird in aktiven, nicht gelöschten Buchungen nach `occurred_at DESC, id DESC`; die Kategorie der jüngsten Buchung mit gleichem Schlüssel wird vorgeschlagen, sofern sie aktiv ist. Es gibt keine separate Lernregel-Tabelle; die Historie ist die Quelle.
- **Korrektur im Prüf-Schritt:** Zeile antippen öffnet Kategorie-Picker (aktive Kategorien + „Ohne Kategorie“); nach Änderung Aktion **„Für alle Zeilen mit diesem Empfänger übernehmen“** für denselben normalisierten Schlüssel. Änderungen gelten nur für diesen Importentwurf. Nach dem Import normale Bearbeitung über die Buchungsliste.

### 7. Duplikaterkennung

**`import_hash`:**
```
SHA-256(
  "v1" ‖ account_id ‖ date(ISO) ‖ amount_cents(signed) ‖ "EUR"
  ‖ norm(title) ‖ norm(payee) ‖ norm(note)
)
```
Felder mit eindeutigen Trennern (z. B. NUL/Längenpräfix) verbinden. `norm` = Unicode NFC, trimmen, Whitespace-Folgen inkl. NBSP/NNBSP zu einem Leerzeichen, lowercase, Steuerzeichen entfernen, Umlaute erhalten, keine Transliteration. `title` ist zusätzlich zu `payee`/`note` im Hash, damit Formate ohne Gegenpartei-Spalte (nur `Buchungstext`) unterscheidbar bleiben. Kategorie, Batch-ID, Zeilennummer, Wertstellung und Salden sind nicht im Hash.

**Occurrence-Slots:** Zeilen mit gleichem `import_hash` werden in Dateireihenfolge mit `0…n−1` nummeriert. Für jede Zeile wird geprüft, ob im Konto bereits eine **aktive** Buchung mit `(account_id, import_hash, occurrence)` existiert:
- Ja → Zeile ist Duplikat und wird übersprungen.
- Nein → Zeile wird mit dieser Occurrence importiert.
- Soft-deleted Zeilen blockieren nicht; ein späterer Re-Import nach Löschen/Undo legt eine neue aktive Buchung an. Unique gilt nur für aktive Buchungen: partieller Unique-Index über `(account_id, import_hash, import_occurrence)` mit `deleted_at IS NULL`.

**Datei-Hash:** SHA-256 der Rohbytes im Batch. Gleiche Datei wie ein `committed`-Batch → Warnhinweis beim Erkennen („Diese Datei wurde am … bereits importiert“), aber kein hartes Blockieren; nach Undo ist Re-Import erlaubt. Die Zeilen-Hashes bleiben der eigentliche Schutz.

**Grenzen/Nicht in v1:** keine externen Bankreferenzfelder im Schema, keine Fuzzy-Duplikatwarnung, kein manuelles „trotzdem importieren“ pro Duplikatzeile. Bekannte Grenze: Eine spätere Datei mit nur einer weiteren echten identischen Buchung ohne Bankreferenz trifft auf einen aktiven Slot und gilt als Duplikat; das wird in den Batch-Problemen als Duplikat geführt. Bei geänderter Zuordnung warnt die UI, dass sich der Text-Hash ändert und frühere Importe ggf. nicht mehr als Duplikate erkannt werden.

### 8. Mapping-Vorlagen (generisches Gedächtnis)

- Nach jedem **erfolgreich committeten** Import wird die Zuordnung automatisch als Vorlage gespeichert (kein separater Speichern-Schritt; fehlgeschlagene/abgebrochene Importe speichern nichts).
- Inhalt: Spaltenzuordnung (inkl. Richtung, Status, Währung, eigene/ Gegen-IBAN, Kategorie), Header-Zeile, Datums-/Zahlenformat, Vorzeichen-Toggle, Fallback-Kategorie. Encoding und Trenner werden pro Datei frisch erkannt und bleiben override-bar.
- Schlüssel: **normalisierte Header-Signatur** (Header-Namen normalisiert wie bei den Synonymen, in Originalreihenfolge). Exakter Treffer wird angewendet. Alternativ greift die längste Vorlage, deren normalisierte Header-Liste ein Präfix der neuen Header-Liste ist (nur hinten angehängte Spalten; diese bleiben ungemappt). Gespeichert/aktualisiert wird unter der vollen aktuellen Header-Signatur; eine kürzere Präfix-Vorlage bleibt erhalten.
- Vorlage füllt nur vor, nie erzwungen; alle Felder bleiben änderbar. Bei späterem erfolgreichem Import mit geänderter Zuordnung wird die Vorlage aktualisiert – sichtbar im Mapping-Schritt, nicht still. Archivierte Fallback-/Kategorie-IDs werden beim Anwenden ignoriert („Ohne Kategorie“).
- Headerlose Dateien speichern keine Vorlage. Kein eigener Vorlagen-Verwaltungs-Screen in v1 (keine Umbenennen-/Löschen-UI; Reset nur über vollständigen Datenreset). Vorlagen werden in Backup/Restore mitgesichert.

### 9. Import-Batch, Importverlauf und Undo

**ImportBatch (persistent):** `id` (UUIDv7), `account_id`, `file_name`, `file_sha256`, `file_size`, `imported_at` (UTC-Zeitstempel, UI lokal), `status` (`committed`/`undone`/`failed`), Mapping-Snapshot (Encoding, Trenner, Header-Zeile, Formate, Zuordnung, Optionen), Zähler (`rows_total`, `rows_imported`, `rows_duplicate`, `rows_skipped`, `rows_warning`, `rows_error`), `date_min`, `date_max`, `sum_expense_cents`, `sum_income_cents`, `undone_at` nullable. Zusätzlich **ImportProblems** pro Batch: `row_number` (nullable), Schweregrad/Code, Meldung, gekürzter Rohausschnitt. Der Mapping-Snapshot bleibt auch nach Undo für Audit/Fehleranalyse erhalten.

**Transaktionen:** Importierte Buchungen sind normale Buchungen mit `import_batch_id`, `import_hash`, `import_occurrence`; sie erscheinen in Liste, Suche, Filtern, Reports, Budgets und laufenden Kontoständen. Sie bleiben einzeln bearbeitbar/löschbar; die Batch-Zugehörigkeit bleibt bestehen. `failed`-Batches entstehen, wenn ein Commit unerwartet scheitert: Transaktion rollt komplett zurück, danach wird der Batch in separater Transaktion als `failed` protokolliert.

**Importverlauf (UI):** unter **Mehr → Daten → CSV-Import**; Liste der Batches (Datei, Zeit, Konto, Zähler, Status), Details mit Mapping-Snapshot und Problemliste. Nur `committed`-Batches bieten **Undo**; `failed`/`undone` sind nur lesbar.

**Undo:**
- Soft-deleted alle noch aktiven Buchungen des Batches (`deleted_at` setzen), auch nachträglich bearbeitete – eine Warnung „bearbeitet seit Import“ ist mangels `updated_at` nicht möglich. Manuell bereits gelöschte Buchungen werden übersprungen.
- Setzt Batch auf `undone` und `undone_at`; Batch, Mapping-Snapshot und Problemliste bleiben als Audit-Datensatz erhalten.
- Kontostände, laufende Salden, Budgets, Reports und Prognose werden aus den aktiven Buchungen neu berechnet; es gibt keine gespeicherten Aggregate oder Salden, die separat zurückgesetzt werden müssten.
- **Kein Restore/Redo** eines `undone`-Batches in v1. Re-Import derselben Datei nach Undo ist erlaubt und erzeugt einen neuen Batch (alte Buchungen sind soft-deleted und blockieren die Slots nicht). Der Batch trägt Bestätigungshinweis mit Anzahl betroffener Buchungen und Hinweis auf Auswirkung auf Auswertungen.
- Rücksetzbar ist nur die Undo-Aktion selbst (Soft-Delete); Last-Used/Kategorievorschläge ergeben sich automatisch aus den aktiven Buchungen.

### 10. Validierung, Fehlerbehandlung und Commit

**Zeilenzustände:**
- `valid` → wird importiert.
- `warning` → wird importiert und gemeldet (z. B. Status unbekannt, Richtung widerspricht Vorzeichen, Wertstellung statt Buchungstag, Bezeichnung aus Fallback).
- `duplicate` → wird standardmäßig übersprungen und als Duplikat gemeldet.
- `skipped` → kein Umsatz / nicht importierbar: Betrag 0, vorgemerkt, Nicht-EUR, erkannte eigene Umbuchung; mit Grund gemeldet.
- `error` → wird nicht geschrieben; mit Zeilennummer, gekürztem Rohausschnitt und Grund gemeldet.

**Blockierende Fehler (vor dem Commit):** kein aktives Zielkonto / IBAN-Konflikt / mehrere eigene IBANs; Pflichtspalten Datum+Betrag oder Titelquelle fehlen; unauflösbare Formatmehrdeutigkeit (Zahlen-/Datumsformat muss gewählt werden); Encoding nicht bestimmbar (`�`/UTF-16 ohne BOM); Datei > 20 MB oder > 50.000 Zeilen.

**Zeilenfehler:** ungültiges/fehlendes Datum, Zukunftsdatum, ungültiger/fehlender/mehrdeutiger Betrag ohne Formatwahl, > 2 Nachkommastellen, inkonsistente Gruppierung, `Soll` und `Haben` beide gefüllt (außer einer 0), Spaltenzahl weicht ab, kaputte Quote, Bezeichnung nach Fallback leer, Nicht-EUR (als skip gemeldet), Status vorgemerkt (skip), eigene Umbuchung (skip).

**Kein stiller Teilimport:** Der Nutzer sieht die vollständige Zusammenfassung und bestätigt explizit „X Buchungen importieren“ (gültige + bestätigte Warnungen). Es gibt in v1 keinen zusätzlichen „bei Fehlern komplett abbrechen“-Schalter; Abbrechen erfolgt über Zurück/Abbruch. Fehler und Überspringungen werden immer im Batch gespeichert und in der Ergebnis-/Detailansicht angezeigt. Ein Export/Share des Fehlerberichts ist nicht in v1.

**Atomarer Commit & Performance:** Alle zu importierenden Zeilen werden in **einer** SQLite-Transaktion geschrieben (gebatcht/chunked für Fortschritt, z. B. 500 Zeilen pro Chunk innerhalb derselben Transaktion); bei unerwartetem Fehler Rollback des gesamten Batches. Fortschritt „X von Y Zeilen“; Abbruch ist während Parsen/Validieren und vor Beginn des Commits möglich, während des Commits nicht mehr. UI bleibt bei 10.000 Zeilen responsiv (Background-Isolate; Vorschau nur als Fenster).

### 11. Nicht in v1

- Bank-spezifische Presets/Parser oder Erkennung über Banknamen.
- CSV-Umbuchungen erzeugen (nur erkennen/skip), Import von Saldenkorrekturen, Splits, Fremdwährungen, Kreditkarten-Sonderlogik, externe Bankreferenzfelder, Fuzzy-Duplikate, manuelles Duplikat-Override, Restore/Redo eines Batches, Vorlagen-Verwaltungs-UI, Fehlerbericht-Export/Share, Mehrfachdatei-Import, Cloud-Upload/Telemetrie.

### 12. Konsequenzen für andere Tickets

- **Ticket 10:** `Account.iban` optional ergänzt; übrige Kontoregeln bleiben.
- **Ticket 16 / Backup:** `accounts.iban`, `import_batches`, `import_problems`, `import_mapping_templates` mitsichern; Restore ersetzt sie mit; keine Telemetrie/Upload.
- **Ticket 17 / Schema:** Tabellen/Spalten wie in §9; partieller Unique-Index auf aktiven Buchungen `(account_id, import_hash, import_occurrence)`; `import_batch_id`/`import_hash`/`import_occurrence` nullable auf Transaction; Indizes für Batch-/Problem-Abfragen.
- **Ticket 18 / Spec:** dieses Kapitel als CSV-Import-Kapitel übernehmen; Research-Testfälle T01–T30 bleiben Grundlage, mit den Abweichungen: keine Bank-Presets (Formatfälle über generisches Mapping/Vorlagen konfiguriert), DKB über richtungsabhängige Quellspalten (§5.4), Revolut über Zusatzbetrag (§5.2), Zukunftszeilen Fehler statt Warnung, IBAN am Konto.

## Comments

- 2026-12-19: Zustände/Accessibility durch [Ticket 26](26-empty-states-accessibility.md) ergänzt: Verlauf-Empty-State ohne eigene CTA bei sichtbarer Kopfaktion; Batch-Detail-Fehler/NotFound; 0 importierbare Zeilen → deaktivierter/ausgeblendeter Importbutton mit Hinweis; Validierungs-/Commit-Fehlerpfade inkl. „Erneut versuchen“ mit demselben Entwurf; Problem-Tabs/Preview-Semantik.

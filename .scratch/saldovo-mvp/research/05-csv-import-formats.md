# CSV-Bankexporte im DACH-Raum: Formate, Mapping und robuste Import-Muster

**Ticket:** `.scratch/saldovo-mvp/issues/05-csv-import-formats.md`
**Datum:** 6. Dezember 2026
**Status:** abgeschlossen
**Scope:** Öffentlich dokumentierte bzw. öffentlich einsehbare CSV-Exporte deutscher Banken (Sparkasse, ING, DKB, Commerzbank, N26, Revolut, Volksbank/VR) sowie generische Muster für den Import. Keine App-Implementierung, kein Code.

---

## Kurzfassung

1. **Es gibt kein einheitliches Bank-CSV.** Die sieben untersuchten Formate unterscheiden sich bei Trennzeichen, Encoding, Vorspann, Datumsformat, Dezimaltrennzeichen, Vorzeichenlogik und Spaltennamen. Ein fest verdrahteter Parser pro Bank ist deshalb nur als Komfort-Preset sinnvoll; die eigentliche Import-Engine muss generisch mappen und validieren.
2. **Deutsche Klassiker dominieren Semikolon und Dezimalkomma**, sind aber unterschiedlich kodiert: Sparkasse und ING liefern Windows-1252, DKB und Volksbank UTF-8 (teils mit BOM), Commerzbank UTF-8 mit BOM. N26 und Revolut nutzen typischerweise Komma, Punkt als Dezimaltrennzeichen und ISO-Daten.
3. **Die größten Praxisfallen sind Vorspannzeilen und zweistellige Jahre.** ING hat 12–13 Zeilen Vorspann, DKB 4, Postbank 7; Sparkasse und DKB schreiben `TT.MM.JJ`. Wer Header in Zeile 1 und `TT.MM.JJJJ` erwartet, scheitert.
4. **Encoding muss bytebasiert erkannt werden.** Reihenfolge: BOM prüfen, strikt UTF-8 versuchen, sonst Windows-1252. `ISO-8859-1` ist laut WHATWG ein Label für Windows-1252; insbesondere ist `0x80` das Eurozeichen. Ein strikter Latin-1-Decoder (wie `latin1` in Dart) liefert dort ein Steuerzeichen und ist für Bank-CSVs die falsche Wahl.
5. **Beträge kommen in drei Grundformen:** eine vorzeichenbehaftete Betragsspalte (Sparkasse, ING, DKB, Commerzbank, N26, Revolut, Volksbank), getrennte Soll-/Haben-Spalten (Postbank/Deutsche Bank, generisch) oder Betrag plus Richtungsspalte (DKB `Umsatztyp`, N26 `Type`, Revolut `Type`). Alle drei muss der Mapper abbilden können.
6. **Duplikate erkennt man am besten über einen normalisierten Inhalts-Hash plus Konto und einem Vorkommens-Zähler.** Der Zähler erlaubt echte identische Buchungen am selben Tag (z. B. zwei gleiche Kaffees) und verhindert trotzdem Doppelimporte bei überlappenden Exporten. Externe Referenzen (Kundenreferenz, End-to-End-ID) sind eine gute Zusatzquelle, aber nicht überall vorhanden.
7. **Import-Batches sind Pflicht.** Jede Importaktion bekommt eine Batch-ID; Undo löscht genau die Buchungen dieses Batches (Soft Delete). Salden, Budgets und Reports werden aus den aktiven Buchungen neu berechnet, nicht aus gespeicherten Aggregaten.
8. **Konto-Zuordnung geht bei Sparkasse, ING, DKB, Commerzbank und Volksbank über die eigene IBAN** (Spalte oder Vorspann). N26 und Revolut enthalten keine eigene IBAN; dort muss das Zielkonto vor dem Import gewählt werden.
9. **Kategorie-Zuordnung sollte Vorschlag bleiben.** Normalisierter Empfänger → zuletzt verwendete Kategorie ist ein guter MVP-Heuristik-Ansatz; bei Unsicherheit oder Typkonflikt (Ausgabe/Einnahme) fällt der Import auf eine Default-Kategorie zurück. CSV-Kategorien nur übernehmen, wenn sie bereits existieren.
10. **Der empfohlene Flow ist: Datei → Erkennen → Konto → Mapping → Prüfen → Importieren → Zusammenfassung/Undo.** Ungültige Zeilen werden nie still verworfen, sondern mit Zeilennummer und Grund gemeldet; der eigentliche Datenbank-Commit ist atomar.

---

## 1. Quellenlage und Methode

Die Banken veröffentlichen in ihren Hilfeseiten in der Regel nur, **dass** ein CSV-Export existiert, nicht **wie** er aufgebaut ist. Belastbare Strukturinformationen kommen deshalb aus drei Quellenklassen:

- **Offizielle Bank-/Support-Seiten** für Exportweg und Verfügbarkeit (z. B. Commerzbank, N26, ING, DKB, Revolut).
- **Öffentlich einsehbare, anonymisierte Beispieldateien und Open-Source-Importer** für Spaltenreihenfolge, Encoding und Eigenheiten. Die Dateien aus [Q10] wurden zusätzlich byteweise geprüft (`file`, `head`, `hexdump`): Dabei bestätigten sich z. B. UTF-8-BOM und CRLF bei Commerzbank/Volksbank, UTF-8-BOM bei DKB, ISO-8859/Windows-1252 bei ING und reines ASCII bei der Sparkassen-Beispieldatei.
- **Open-Source-Importer und Parser** (Firefly III, Actual Budget, Haben, fin.cx/csvparser, GnuCash [Q18], MoneyManagerEx [Q19]) für Mapping-, Duplikat- und Fehlerbehandlungsmuster.

**Wichtige Einschränkung:** Banken ändern ihre Exporte ohne Vorankündigung und ohne öffentliche Spezifikation. Die Matrix beschreibt den Stand vom 6. Dezember 2026, wie er aus den genannten Quellen hervorgeht. Sie ist **keine normative Spezifikation**. Saldovo sollte deshalb nicht „Bank X = Spalte 7“ hartcodieren, sondern Presets als Startpunkt nehmen und jede Datei zur Laufzeit validieren.

Die Sparkassen sind rechtlich eigenständige Institute; Exportweg, Zeitraum und einzelne Spalten können je Sparkasse abweichen. Die hier beschriebene 17-Spalten-Variante ist die verbreitete „CSV-CAMT“-Variante (V2/V8), nicht garantiert für jedes Institut.

**DACH-Abgrenzung:** Die sieben untersuchten Formate stammen von deutschen Instituten bzw. pan-europäischen Neobanken mit deutschem Markt. Für Österreich und die Schweiz wurden keine belastbaren, einheitlichen CSV-Spezifikationen gefunden; die Grundmuster (Semikolon/Dezimalkomma/Windows-1252 bzw. UTF-8, ISO-Daten) sind ähnlich, aber die Matrix ist keine AT/CH-Garantie. Gerade dort ist der generische Mapper wichtiger als ein Bank-Preset.

---

## 2. Format-Matrix

### 2.1 Technische Eckdaten

| Format | Trenner | Encoding | Header / Vorspann | Datum | Betrag | Quellen |
|---|---|---|---|---|---|---|
| **Sparkasse CSV-CAMT V2/V8** | `;` | Windows-1252 („Westeuropäisch“, oft als ISO-8859-1 bezeichnet) | kein Vorspann; Header Zeile 1; 17 Spalten | `TT.MM.JJ` (z. B. `30.10.26`) | Dezimalkomma, Vorzeichen; **keine Tausenderpunkte** (`1190,00`, `-89,00`) | [Q1], [Q10], [Q25] |
| **Sparkasse CSV-MT940** | `;` | Windows-1252 | kein Vorspann; 11 Spalten | `TT.MM.JJ` | Dezimalkomma, Vorzeichen | [Q1] |
| **Sparkasse, ältere Variante** | `;` | Windows-1252 | Header Zeile 1; 12 Spalten | `TT.MM.JJJJ` (variantenabhängig) | Dezimalkomma, Vorzeichen | [Q9] |
| **ING Umsatzanzeige** | `;` | Windows-1252 | **12–13 Zeilen Vorspann**; Header Zeile 13/14; 7–10 Spalten | `TT.MM.JJJJ` | Dezimalkomma, Tausenderpunkt (`2.647,74`, `-1.190,00`) | [Q2], [Q7], [Q27] |
| **DKB Girokonto (aktuell)** | `;` oder `,` (beide Varianten berichtet) | UTF-8, oft mit BOM | **4 Zeilen Vorspann**; Header Zeile 5; 12 Spalten | `TT.MM.JJ` | Dezimalkomma, Tausenderpunkt; variable Nachkommastellen (`-62,3`, `200`, `1.190,00`) | [Q3], [Q10], [Q26] |
| **DKB (Export bis 2023)** | `;` | UTF-8/Windows-1252 je nach Export | Header Zeile 1; ca. 9–10 Spalten | `TT.MM.JJJJ` | Dezimalkomma, Vorzeichen | [Q10], [Q11] |
| **Commerzbank** | `;` | UTF-8 mit BOM, CRLF (beobachtet) | Header Zeile 1; 8 Spalten, erweiterbar auf 11 | `TT.MM.JJJJ` | Dezimalkomma, Tausenderpunkt; auch 1 Nachkommastelle (`-10,7`) | [Q4], [Q5], [Q10], [Q24] |
| **N26** | `,` (typisch) | UTF-8 (typisch) | Header Zeile 1; 10 bzw. 11 Spalten | `YYYY-MM-DD` | Punkt als Dezimaltrennzeichen (`-1.62`) | [Q6], [Q7] |
| **Revolut** | `,` | UTF-8 (typisch; nicht garantiert) | Header Zeile 1; 10 Spalten | `YYYY-MM-DD HH:MM:SS` | Punkt als Dezimaltrennzeichen (`-12.34`), `Fee` separat | [Q8], [Q29] |
| **Volksbank / VR-Bank** | `;` | UTF-8 mit BOM, CRLF | Header Zeile 1; 18 Spalten (Varianten 19–20) | `TT.MM.JJJJ` | Dezimalkomma, Tausenderpunkt (`-1.234,56`) | [Q9], [Q10], [Q28] |
| **Postbank / Deutsche Bank (Muster)** | `;` | UTF-8 mit BOM (beobachtet) | **7 Zeilen Vorspann**; Header Zeile 8; 18 Spalten | `D.M.JJJJ` | **getrennte Spalten `Soll` / `Haben`**; `Betrag` zusätzlich möglich | [Q10], [Q14] |
| **Generisch / andere Bank** | `;`, `,`, `\t`, `\|` | UTF-8, Windows-1252, UTF-16 mit BOM | 0–n Vorspannzeilen; Header optional | viele | viele | [Q11], [Q20] |

**Legende:** `TT.MM.JJ` = zweistelliges Jahr, `TT.MM.JJJJ` = vierstelliges Jahr, `D.M.JJJJ` = ohne führende Nullen.

### 2.2 Spalten und Feldbedeutung

| Format | Eigenes Konto | Gegenpartei | Verwendungszweck | Typ / Status | Besonderheiten |
|---|---|---|---|---|---|
| **Sparkasse** | `Auftragskonto` (IBAN, jede Zeile) | `Beguenstigter/Zahlungspflichtiger`, `Kontonummer/IBAN` | `Verwendungszweck` | `Buchungstext`; Status in `Info` (`Umsatz gebucht` / `Umsatz vorgemerkt`) | 17 Spalten; SEPA-Referenzen einzeln; keine Salden; vorgemerkte Umsätze enthalten |
| **ING** | `IBAN` im Vorspann (mit Leerzeichen) | `Auftraggeber/Empfänger`; **keine** Gegen-IBAN | `Verwendungszweck` | `Buchungstext`; kein Statusfeld | zwei Spalten heißen `Währung`; `Saldo` optional; nur gebuchte Umsätze |
| **DKB** | Kontoart + IBAN in Vorspannzeile 1 | je nach `Umsatztyp`: `Zahlungspflichtige*r` (Eingang) oder `Zahlungsempfänger*in` (Ausgang); `IBAN` = Gegen-IBAN | `Verwendungszweck` | `Umsatztyp` = `Eingang`/`Ausgang`; `Status` = `Gebucht`/`vorgemerkt` | Betragsspalte heißt `Betrag (€)`; Geschlechtersternchen in Headern |
| **Commerzbank** | `IBAN Kontoinhaber` (jede Zeile) | `Sender` / `Empfänger` nur in der erweiterten Variante; sonst steht alles im `Buchungstext` | `Verwendungszweck` nur in der erweiterten Variante; sonst `Buchungstext` | `Umsatzart`; `Kategorie` meist leer | 8 Spalten Basis, 11 Spalten erweitert (hinten angehängt) |
| **N26** | **keine** eigene IBAN | `Partner Name` / `Payee`; `Partner Iban` / `Account number` | `Payment Reference` / `Verwendungszweck` | `Type` / `Transaktionstyp`; kein Statusfeld | `Amount (EUR)` und `Amount (Foreign Currency)` getrennt; deutsche und englische Header |
| **Revolut** | **keine** eigene IBAN | `Description` (Händler/Text) | `Description` | `Type`, `State` (`COMPLETED`, `PENDING`, …) | `Fee` separat; `Currency` je Zeile; ein Export je Währungskonto |
| **Volksbank/VR** | `IBAN Auftragskonto` (jede Zeile) | `Name Zahlungsbeteiligter`, `IBAN Zahlungsbeteiligter` | `Verwendungszweck` | `Buchungstext`; optionale Spalten `Kategorie`, `Gekennzeichneter Umsatz`, `Steuerrelevant` | 18 Spalten; Saldo nach Buchung; vollständige SEPA-Felder |
| **Postbank/DB** | IBAN im Vorspann | `Begünstigter / Auftraggeber` | `Verwendungszweck` | `Umsatzart` | `Soll`/`Haben` getrennt; `Betrag` kann zusätzlich gefüllt sein |

### 2.3 Varianten und Fallstricke je Bank

**Sparkasse**
- Aktuelle CSV-CAMT-Datei: 17 Spalten, alle Felder in Anführungszeichen, kein Vorspann. Spaltennamen ohne Umlaute (`Waehrung`, `Glaeubiger ID`, `Beguenstigter/Zahlungspflichtiger`).
- Datum zweistellig (`30.10.26`), Beträge ohne Tausenderpunkt (`1190,00`). Wer `1.190,00` erwartet, parst falsch.
- Vorgemerkte Umsätze sind enthalten und über `Info` markiert. Sie dürfen nicht als gebucht importiert werden, sonst entstehen Doppelbuchungen beim nächsten Export.
- Ältere/andere Variante: `Kontonummer` + `BLZ` statt `Kontonummer/IBAN` + `BIC`, teilweise mit `Kategorie` und vierstelligem Jahr [Q9].
- CSV-CAMT V2 und V8 haben dieselben 17 Spalten; laut [Q1] unterscheiden sich einzelne Buchungstexte. Für neue Presets V8 verwenden.
- CSV-MT940 existiert ebenfalls, packt SEPA-Referenzen aber in den Verwendungszweck. Für Saldovo ist CSV-CAMT die bessere Wahl.

**ING**
- 12–13 Zeilen Vorspann (IBAN, Kontoname, Zeitraum, Hinweistext; mit `Saldo` eine Zeile mehr); Header beginnt mit `Buchung;Valuta` (alt) bzw. `Buchung;Wertstellungsdatum` (neu).
- Zwei Spalten heißen `Währung`. Wer Spalten über Namen adressiert, muss Duplikate auflösen (Index oder `Währung (2)`).
- `Saldo` ist optional; die Spaltenzahl variiert dadurch (7, 9 oder 10). Die Betragsspalte steht **vor** der letzten Währungsspalte, nicht zwingend an derselben Position.
- Nur gebuchte Umsätze; vorgemerkte fehlen.

**DKB**
- Vier Vorspannzeilen: Kontoart + IBAN, Leerzeile, Kontostand, Leerzeile; Header in Zeile 5.
- Aktuell 12 Spalten; `Betrag (€)` enthält das Eurozeichen im Header. Werte können `200`, `-62,3` oder `1.190,00` sein — also nicht auf zwei Nachkommastellen verlassen.
- Die Gegenpartei steht je nach Richtung in einer anderen Spalte. `Umsatztyp` (`Eingang`/`Ausgang`) entscheidet, welche Spalte der Empfänger ist.
- Semikolon und Komma kommen beide vor; die DKB dokumentiert den CSV-Aufbau nicht.
- Ältere Exporte (bis 2023) haben andere Spalten (`Buchungstag`, `Auftraggeber/Begünstigter`, `Kontonummer`, `BLZ`).

**Commerzbank**
- Basisformat: `Buchungstag;Wertstellung;Umsatzart;Buchungstext;Betrag;Währung;IBAN Kontoinhaber;Kategorie`.
- Erweiterte Variante hängt `Sender;Empfänger;Verwendungszweck` hinten an. Das ist ein wichtiger Testfall für „Header hat sich geändert, alte Spalten sind gleich geblieben“ [Q5].
- Beträge können eine Nachkommastelle haben (`-10,7`). Im `Buchungstext` kommen deutsche Buchhaltungsnotationen wie `9,90-` vor; das ist **kein** Betragsfeld, sondern Text.
- `Kategorie` ist häufig leer; nicht als verlässliche Quelle behandeln.

**N26**
- Kein eigenes Konto/IBAN in der Datei. Das Zielkonto muss vor dem Import gewählt werden.
- Zwei Header-Generationen: älter `Date, Payee, Account number, Transaction type, Payment reference, Category, Amount (EUR), …`; neuer `Booking Date, Value Date, Partner Name, Partner Iban, Type, Payment Reference, Account Name, Amount (EUR), Original Amount, Original Currency, Exchange Rate`.
- Deutsche Variante: `Datum, Empfänger, Kontonummer, Transaktionstyp, Verwendungszweck, Kategorie, Betrag (EUR), …`.
- Bei Fremdwährung ist `Amount (EUR)` der belastete Euro-Betrag; `Original Amount`/`Original Currency` nur als Zusatzinfo. Für Saldovo zählt der Euro-Betrag.
- CSV gibt es nur im Web (Account Activity Report), nicht in der App.

**Revolut**
- 10 Spalten: `Type, Product, Started Date, Completed Date, Description, Amount, Fee, Currency, State, Balance`.
- Datum mit Uhrzeit (`YYYY-MM-DD HH:MM:SS`), Punkt als Dezimaltrennzeichen.
- `Fee` separat; für den Kontostand zählt netto `Amount + Fee` (Vorzeichen prüfen). `State` filtert auf abgeschlossene Buchungen (`COMPLETED`); `PENDING`/`REVERTED` nicht importieren.
- Ein Export je Währungskonto; Saldovo unterstützt nur EUR. Fremdwährungskonten bzw. -zeilen überspringen und melden.
- Keine eigene IBAN in der Datei; Zielkonto muss gewählt werden.

**Volksbank/VR**
- 18 Spalten, Semikolon, UTF-8 BOM, CRLF, `TT.MM.JJJJ`, Dezimalkomma, Tausenderpunkt.
- Eigene IBAN in jeder Zeile (`IBAN Auftragskonto`), Gegen-IBAN in `IBAN Zahlungsbeteiligter`. Das ist für Konto- und Umbuchungserkennung wertvoll.
- Optionale Spalten `Kategorie`, `Steuerrelevant`, `Gekennzeichneter Umsatz`; Varianten können 19–20 Spalten haben.
- `Saldo nach Buchung` ist vorhanden, darf aber nicht als Kontostand übernommen werden (siehe 3.6).

**Postbank/Deutsche Bank (Muster für Soll/Haben)**
- 7 Zeilen Vorspann, Header Zeile 8, 18 Spalten, `D.M.JJJJ`.
- `Soll` = Ausgabe, `Haben` = Einnahme; `Betrag` kann zusätzlich gefüllt sein. Nicht blind beide addieren.
- Dieses Muster deckt viele Banken ab, die keine vorzeichenbehaftete Betragsspalte exportieren.

---

## 3. Parsing-Regeln

### 3.1 Encoding und BOM

Empfohlene Entscheidungsreihenfolge beim Einlesen der **Rohbytes**:

1. **BOM prüfen:** `EF BB BF` = UTF-8; `FE FF` = UTF-16 BE; `FF FE` = UTF-16 LE. BOM entfernen, restliche Bytes mit dem erkannten Encoding decodieren.
2. **Strikt UTF-8 versuchen.** Wenn die gesamte Datei gültig UTF-8 ist, UTF-8 verwenden.
3. **Sonst Windows-1252.** Das ist der praktische Fallback für ältere deutsche Bankexporte (Sparkasse, ING, ältere DKB-Exporte, Teile von BW-Bank/Deutsche Bank) [Q1], [Q2], [Q11].
4. **UTF-16 ohne BOM** ist für Bank-CSVs unüblich; nicht raten, sondern als Fehler melden und Encoding-Auswahl anbieten.

**Warum nicht „ISO-8859-1“ als Latin-1 decodieren?** Die WHATWG Encoding Standard behandelt `iso-8859-1`, `latin1`, `cp1252` und `windows-1252` als Synonyme für **Windows-1252** [Q17]. Der Unterschied liegt im Bereich `0x80–0x9F`: In Windows-1252 ist `0x80` das Eurozeichen (`€`), in striktem ISO-8859-1 ist es ein nicht druckbares Steuerzeichen. Viele Banken und Excel nennen Windows-1252 umgangssprachlich „ISO-8859-1“ oder „Westeuropäisch“. Ein `latin1.decode` in Dart ist deshalb für Bank-CSVs die falsche Wahl; notwendig ist ein Windows-1252-Decoder (z. B. über das `charset`- oder `enough_convert`-Paket) [Q23].

**Mojibake erkennen:** Wenn die Datei gültig UTF-8 ist, aber gehäuft `Ã¤`, `Ã¶`, `Ã¼`, `ÃŸ` oder `â‚¬` auftaucht, wurde sie vermutlich mit dem falschen Encoding gelesen. Keine automatische „Reparatur“ versuchen, sondern Encoding-Override anbieten und die Vorschau neu rendern. Umgekehrt gilt: Wenn striktes UTF-8 fehlschlägt und Ersatzzeichen (`�`) entstehen, auf Windows-1252 wechseln.

**Wichtig für die UX:** Die erkannte Kodierung immer anzeigen („Windows-1252“, „UTF-8 mit BOM“) und im erweiterten Bereich änderbar machen. Ein stiller Fallback auf Windows-1252 ist bei ASCII-Dateien unsichtbar, bei Umlauten aber entscheidend.

### 3.2 Trennzeichen, Quoting und Zeilenenden

**Kandidaten:** `;`, `,`, `\t`, `|`. Reihenfolge egal, aber alle prüfen; Tab-Dateien können trotzdem `.csv` heißen.

**Erkennung:**
- Die ersten 20–50 nicht-leeren Zeilen mit einem quote-aware Parser für jeden Kandidaten parsen.
- Bewertung: (a) modale Spaltenzahl ≥ 2, (b) Konsistenz der Spaltenzahl über die Zeilen, (c) Header-Zeile enthält bekannte Synonyme, (d) in den Kandidatenspalten lassen sich Datum und Betrag plausibel parsen.
- Gleichstand: `;` vor `,` bevorzugen, weil deutsche Excel-Exporte und die meisten deutschen Banken Semikolon verwenden. Aber nie ausschließlich darauf verlassen.

**Quoting (RFC 4180):**
- Felder können in `"..."` stehen; enthaltene `"` werden durch `""` escaped.
- Innerhalb von Quotes sind Trennzeichen, `CR`, `LF` und `CRLF` erlaubt. Ein Parser, der zeilenweise mit `split(';')` arbeitet, zerstört solche Zeilen.
- Akzeptiere `LF`, `CRLF` und `CR`; die letzte Zeile muss keinen Zeilenumbruch haben [Q16].
- Nicht jede Bank quotet korrekt. Die DKB-Beispieldatei enthält z. B. eine Zeile mit einem einzelnen, nicht verdoppelten `"` (`"Mustermann, Max";Firma";...`). Solche Zeilen dürfen den Import nicht abbrechen: Zeile als fehlerhaft markieren, Rohausschnitt und Zeilennummer melden, Rest importieren.

**Spaltenzahl:**
- Weicht eine Zeile von der Header-Spaltenzahl ab, ist das ein **Fehler** (nicht raten, wohin die zusätzlichen Felder gehören). Bei mehr Spalten als Header: Fehler „Spaltenzahl weicht ab“; keine Heuristik, die Felder zusammenzieht.
- Ein nachgestelltes Trennzeichen am Zeilenende erzeugt eine leere Zusatzspalte; das darf toleriert werden.
- Doppelte Header-Namen (ING: zweimal `Währung`) in der UI eindeutig machen (`Währung`, `Währung (2)`), intern über Index mappen.

**Umsetzungshinweis:** Das Dart-Paket `csv` bringt Delimiter-Erkennung, Quoting und einen toleranten Umgang mit fehlerhaften CSV-Zeilen mit [Q22]. Die fachliche Validierung (Datum, Betrag, Währung, Spaltenzahl) bleibt Saldovo und darf nicht an die Bibliothek delegiert werden.

### 3.3 Vorspann und Header-Erkennung

**Nicht ab Zeile 1 raten.** Vorspannzeilen sind normal:

| Bank | Vorspann | Header-Zeile |
|---|---:|---:|
| Sparkasse | 0 | 1 |
| Commerzbank | 0 | 1 |
| N26 | 0 | 1 |
| Revolut | 0 | 1 |
| Volksbank | 0 | 1 |
| DKB | 4 | 5 |
| Postbank/DB | 7 | 8 |
| ING | 12 (mit Saldo 13) | 13 (bzw. 14) |

**Heuristik für die Header-Zeile:**
1. Die ersten 30 Zeilen scannen.
2. Für jede Zeile zählen, wie viele Zellen zu bekannten Synonymen passen (siehe Synonymtabelle unten).
3. Prüfen, ob die folgenden 3–5 Zeilen dieselbe Spaltenzahl haben und in den Kandidatenspalten Datum/Betrag plausibel parsen.
4. Zeile mit dem höchsten Score wählen; bei Gleichstand die frühere.
5. Wenn kein Score über der Schwelle: erste Zeile mit den meisten gefüllten Zellen vorschlagen (Haben-Heuristik) und den Nutzer bestätigen lassen [Q12].

**Header-Synonyme (nur fürs Header-Matching normalisiert: kleingeschrieben, Umlaute/ß auf `ae/oe/ue/ss`, Leerzeichen/Satzzeichen kollabiert):**

| Zielfeld | Synonyme (Auswahl) |
|---|---|
| Datum | `buchungstag`, `buchungsdatum`, `buchung`, `datum`, `date`, `booking date`, `completed date`, `transaktionsdatum` |
| Wertstellung (Fallback) | `valuta`, `valutadatum`, `wertstellung`, `wertstellungsdatum`, `value date` |
| Betrag | `betrag`, `betrag (eur)`, `betrag (€)`, `amount`, `amount (eur)`, `umsatz`, `wert` |
| Soll (Ausgabe) | `soll`, `debit`, `ausgaben`, `money out`, `withdrawal` |
| Haben (Einnahme) | `haben`, `credit`, `einnahmen`, `money in`, `deposit` |
| Empfänger/Gegenpartei | `auftraggeber/empfaenger`, `beguenstigter/zahlungspflichtiger`, `name zahlungsbeteiligter`, `zahlungspflichtige*r`, `zahlungsempfaenger*in`, `partner name`, `payee`, `description`, `sender`, `empfaenger` |
| Verwendungszweck | `verwendungszweck`, `buchungstext`, `payment reference`, `description`, `reference`, `memo` |
| Kategorie | `kategorie`, `category` |
| Währung | `waehrung`, `währung`, `currency` |
| Eigenes Konto | `auftragskonto`, `iban auftragskonto`, `iban kontoinhaber`, `iban` (im Vorspann) |
| Status | `status`, `info`, `state`, `gekennzeichneter umsatz` |
| Externe Referenz | `kundenreferenz`, `kundenreferenz (end-to-end)`, `end-to-end`, `mandatsreferenz`, `glaeubiger id`, `transaction id` |

Die Synonymliste ist bewusst breit; sie ist aus den untersuchten Headern [Q7], [Q10] und gängigen Parsern [Q20] abgeleitet. Sie ersetzt keine Validierung: Ein Feld namens `Datum` kann trotzdem Unsinn enthalten.

**Header-Signatur für Presets:** Normalisierte Header-Namen + Reihenfolge. Wenn die Bank hinten Spalten anhängt (Commerzbank 8 → 11), soll die alte Zuordnung weiter funktionieren, solange die ersten N Spalten gleich bleiben. Wenn Spalten umbenannt oder umsortiert werden, neu mappen. Diese „hinten erweitern“-Regel ist ein bekanntes Muster und verhindert, dass jede Formatänderung alle Vorlagen invalidiert [Q5].

### 3.4 Datumsformate

**Unterstützen:**
- `dd.MM.yyyy` (ING, Commerzbank, Volksbank)
- `dd.MM.yy` (Sparkasse, DKB)
- `d.M.yyyy` (Postbank/DB, ohne führende Nullen)
- `yyyy-MM-dd` (N26)
- `yyyy-MM-dd HH:mm:ss` (Revolut)
- `dd/MM/yyyy` und `MM/dd/yyyy` nur, wenn der Nutzer das Format explizit wählt oder die Datei es eindeutig macht.

**Buchungstag vor Wertstellung.** Der Buchungstag ist stabil und bildet den tatsächlichen Kontobewegungszeitpunkt ab; die Wertstellung kann sich ändern oder ungültig sein. Wenn nur die Wertstellung vorhanden ist, als Datum verwenden, aber als Warnung markieren. Das entspricht der Empfehlung etablierter Importer, den Buchungstag zu bevorzugen [Q5].

**Zweistellige Jahre:** Für Saldovo `00–99` → `2000–2099`. Das ist für den 10-Jahres-Horizont ausreichend, deckt sich mit fin.cx/csvparser [Q20] und ist einfacher zu testen als die POSIX-Konvention. Die Regel dokumentieren und in Tests abdecken.

**Mehrdeutige Daten:** `01/02/2025` kann 1. Februar oder 2. Januar sein. Wenn Tag und Monat beide ≤ 12 sind und der Trenner `/` ist, **muss** der Nutzer das Format wählen. Bei `.` als Trenner ist `dd.MM.` die deutsche Default-Annahme; trotzdem im Mapping sichtbar machen.

**Ungültige Daten:** `31.02.2025`, `00.00.0000`, fehlende Tage → Zeilenfehler. Zukunftsdatum mehr als 1 Tag nach heute → Warnung (könnte eine vorgemerkte Buchung oder ein Tippfehler sein).

**Zeitzonen:** Revolut liefert Zeitstempel; N26 nur Datum. Saldovo speichert in v1 nur ein Datum. Bei Revolut `Completed Date` verwenden und auf das lokale Datum kürzen; wenn der Export sowohl UTC- als auch Lokalzeit enthält, die lokale Spalte bevorzugen. Bei Datumswerten nahe Mitternacht kann UTC vs. lokal den Tag verschieben — im Zweifel als Warnung melden, nicht still korrigieren.

### 3.5 Betrag, Währung und Vorzeichen

**Betragsgrammatik:**
- Optionales führendes `+`/`-`
- Optionale Klammern für negativ: `(12,34)` → `-12,34`
- Nachgestelltes Minus: `12,34-` → `-12,34`
- Ziffern, Grouping-Separatoren (`.` oder `,` oder Leerzeichen/NBSP), Dezimalseparator
- Optionale Währungssymbole/-codes: `€`, `EUR`, `$`, `CHF` (letztere führen bei Saldovo zu „nicht unterstützt“)

**Bereinigung:** NBSP (`U+00A0`), NNBSP (`U+202F`), normale Leerzeichen und Apostrophe (Schweiz) entfernen. `€`/`EUR` entfernen. Keine anderen Buchstaben akzeptieren. Das deutsche Zahlenformat ist Dezimalkomma mit Punkt als Tausendertrennzeichen (`1.234,56`) [Q21]; die Erkennung muss trotzdem beide Konventionen beherrschen.

**Dezimaltrennzeichen bestimmen:**
- Kommen `.` und `,` vor: das **rechtsstehende** Zeichen ist das Dezimaltrennzeichen, das andere ist Gruppierung. `1.190,00` → 1190.00; `1,190.00` → 1190.00.
- Nur `,`: 1–2 Ziffern danach → Dezimaltrennzeichen (`-62,3` → -62.30). Drei Ziffern danach → Gruppierung, **wenn** andere Zeilen der Spalte Dezimalstellen haben; sonst mehrdeutig.
- Nur `.`: analog. `1.190` kann 1190 oder 1,190 sein. Wenn die Spalte überwiegend `1.190,00`-Werte hat, ist `.` Gruppierung; wenn alle Werte `12.34` haben, ist `.` Dezimaltrennzeichen.
- **Mehrdeutige Einzelwerte** (`1.234` ohne Kontext) nicht raten: Warnung „Zahlenformat mehrdeutig“, Formatauswahl anbieten, Vorschau neu berechnen.

**Validierung:**
- Maximal zwei Nachkommastellen. `1,005` oder `12,345` → Fehler, **nicht runden** [Q20].
- Gruppierung muss konsistent sein: `1.23.456` → Fehler.
- `0,00` → keine Buchung; als „kein Umsatz“ überspringen und im Bericht führen.
- Leerer Betrag und leere Soll/Haben-Spalten → Fehler.
- Beide Soll/Haben-Spalten gefüllt → Fehler (außer eine ist explizit 0).
- Nicht-EUR → überspringen und melden. N26: `Amount (EUR)` verwenden; Revolut: nur EUR-Konto importieren.

**Vorzeichenlogik:**
1. **Eine Betragsspalte mit Vorzeichen:** negativ = Ausgabe, positiv = Einnahme. Das ist der Default.
2. **Getrennte Soll-/Haben-Spalten:** `Soll` = Ausgabe (negativ), `Haben` = Einnahme (positiv), unabhängig vom gedruckten Vorzeichen. Firefly III behandelt Debit/ Credit genauso [Q14].
3. **Betrag plus Richtungsspalte:** `Umsatztyp`/`Type`/`Direction` kann das Vorzeichen bestätigen oder überschreiben. `Ausgang`/`Outgoing`/`Debit` → Ausgabe; `Eingang`/`Income`/`Credit` → Einnahme. Widerspruch zum Vorzeichen → Warnung, Richtungsspalte gewinnt nur nach Bestätigung.
4. **Kreditkartenexports** können umgekehrte Vorzeichen haben (positive Zahl = Belastung). Deshalb eine Option „Vorzeichen umkehren“ im Mapping anbieten; nicht automatisch raten.
5. **Umbuchungen** sind in v1 nicht als Importtyp vorgesehen. Erkannte eigene-zu-eigene-Umbuchungen werden übersprungen und gemeldet (siehe 6.3).

**Währungssymbole in Werten:** Die untersuchten Betragsspalten enthalten meist keine Symbole (Währung steht in eigener Spalte oder im Header). DKB führt `Betrag (€)` im Header, der Wert ist `1.190,00`; im Vorspann steht `4.093,32 €`. Der Parser sollte Symbole im Wert trotzdem tolerieren, aber nicht als Währungsquelle missbrauchen.

### 3.6 Spalten-Semantik, Status und Salden

**Eigenes Konto erkennen:**
- Sparkasse: `Auftragskonto` (IBAN, jede Zeile).
- ING: `IBAN` im Vorspann (Leerzeichen entfernen).
- DKB: IBAN in Vorspannzeile 1, zweites Feld.
- Commerzbank: `IBAN Kontoinhaber`.
- Volksbank: `IBAN Auftragskonto`.
- N26/Revolut: keine eigene IBAN → Kontoauswahl erforderlich.

IBAN vor dem Vergleich normalisieren (Leerzeichen entfernen, Großbuchstaben) und mit Mod-97 prüfen. Eine erkannte IBAN darf nicht blind als Konto angelegt werden; sie wird gegen bestehende Konten gematcht und sonst als „neues Konto anlegen“ vorgeschlagen.

**Empfänger vs. Verwendungszweck vs. Buchungstext:**
- `Buchungstext` ist oft die Umsatzart (`FOLGELASTSCHRIFT`, `Lastschrift`, `GUTSCHRIFT UEBERWEISUNG`) und als Bezeichnung unbrauchbar.
- `Beguenstigter/Zahlungspflichtiger`, `Auftraggeber/Empfänger`, `Name Zahlungsbeteiligter`, `Partner Name`, `Payee` sind die beste Quelle für die Saldovo-Bezeichnung.
- `Verwendungszweck`/`Payment Reference`/`Description` ist die beste Quelle für die Notiz.
- Wenn keine Empfängerspalte existiert (Commerzbank-Basisformat), muss die Bezeichnung aus `Buchungstext` abgeleitet werden; das ist ein bewusster Fallback und in der Vorschau sichtbar zu machen.
- DKB: Die Empfängerspalte hängt von `Umsatztyp` ab. Bei `Eingang` ist `Zahlungspflichtige*r` die Gegenpartei, bei `Ausgang` `Zahlungsempfänger*in`. Die jeweils andere Spalte enthält den eigenen Namen oder `ISSUER` und darf nicht verwendet werden.

**Status / vorgemerkte Umsätze:**
- Sparkasse: `Info` = `Umsatz gebucht` vs. `Umsatz vorgemerkt`; nur gebuchte importieren.
- DKB: `Status` = `Gebucht` vs. `vorgemerkt`; nur gebuchte importieren.
- Revolut: `State` = `COMPLETED`; `PENDING`, `REVERTED`, `DECLINED` überspringen.
- N26/ING: keine Statusspalte in der Regel; die Datei enthält nur gebuchte Umsätze (ING explizit).
- Wird eine vorgemerkte Zeile übersprungen, im Bericht als „vorgemerkt, nicht importiert“ führen, nicht als Fehler.

**Salden:**
- `Saldo`, `Saldo nach Buchung`, `Balance` sind **nicht** der Saldovo-Kontostand. Saldovo berechnet Kontostände aus Anfangsbestand + Buchungen. Würde man den CSV-Saldo übernehmen, käme es zu Doppelzählungen.
- Salden können für eine optionale Plausibilitätsprüfung genutzt werden (Summe der importierten Beträge vs. Saldo-Differenz), aber nicht als Datenquelle für den Kontostand. Diese Prüfung ist ein „Nice-to-have“, kein Muss für v1.

**Mehrere Konten in einer Datei:** Wenn die Datei mehrere eigene IBANs enthält, den Import ablehnen und pro Konto einen Export verlangen. Das ist bei Sparkasse/DKB/VR normalerweise nicht der Fall, kann aber bei konsolidierten Exporten passieren.

---

## 4. Validierungsregeln

| Regel | Schweregrad | Aktion | Beispielmeldung |
|---|---|---|---|
| Konto nicht bestimmt | Fehler (blockierend) | Import blockieren, Kontoauswahl anzeigen | „Bitte wähle das Zielkonto.“ |
| Eigenes Konto in Datei ≠ gewähltes Konto | Fehler (blockierend) | Import blockieren, Konto wechseln oder neue Datei | „Die Datei gehört zu DE89…1234, nicht zu deinem gewählten Konto.“ |
| Mehrere eigene IBANs | Fehler (blockierend) | Import ablehnen | „Die Datei enthält mehrere Konten. Bitte je Konto exportieren.“ |
| Datum fehlt/nicht parsebar | Fehler | Zeile überspringen | „Zeile 42: Datum ‚31.02.2026‘ ist ungültig.“ |
| Datum in der Zukunft (> heute + 1 Tag) | Warnung | Importieren, markieren | „Zeile 17: Datum liegt in der Zukunft.“ |
| Betrag fehlt/nicht parsebar | Fehler | Zeile überspringen | „Zeile 42: Betrag ‚1.23.456‘ ist ungültig.“ |
| Betrag mehrdeutig | Fehler/Warnung | Formatauswahl verlangen | „Zeile 42: ‚1.234‘ ist mehrdeutig. Bitte Zahlenformat wählen.“ |
| Betrag mit > 2 Nachkommastellen | Fehler | Zeile überspringen, nicht runden | „Zeile 42: ‚1,005‘ hat zu viele Nachkommastellen.“ |
| Betrag = 0 | Info | Überspringen | „Zeile 8: Betrag 0,00 – kein Umsatz.“ |
| Soll und Haben beide gefüllt | Fehler | Zeile überspringen | „Zeile 42: Soll und Haben sind gleichzeitig gefüllt.“ |
| Währung ≠ EUR | Warnung | Überspringen, melden | „Zeile 42: USD wird in v1 nicht unterstützt.“ |
| Pflichtspalte fehlt (Datum/Betrag) | Fehler (blockierend) | Mapping erneut anzeigen | „Ohne Datum und Betrag kann nicht importiert werden.“ |
| Spaltenzahl weicht ab | Fehler | Zeile überspringen | „Zeile 42: 18 statt 17 Spalten.“ |
| Zeile ist vorgemerkt | Info | Überspringen | „Zeile 42: vorgemerkt – wird beim nächsten Export gebucht.“ |
| Doppelter Inhalt | Info | Überspringen | „9 Zeilen sind bereits importiert.“ |
| Umbuchung zwischen eigenen Konten | Warnung | Überspringen, melden | „Zeile 42: Umbuchung erkannt – in v1 manuell erfassen.“ |
| Keine Gegenpartei, nur Buchungstext | Warnung | Importieren, Bezeichnung aus Text | „Zeile 42: Empfänger fehlt, Buchungstext wird verwendet.“ |
| Kategorie unbekannt | Info | Default-Kategorie verwenden | „Kategorie ‚Lebensmittel‘ existiert nicht – ‚Sonstiges‘.“ |
| Kategorie-Typ passt nicht | Warnung | Default-Kategorie verwenden | „Einnahme kann nicht ‚Lebensmittel‘ sein.“ |

**Grundsatz:** Fehlerzeilen werden **nie still** verworfen. Sie erscheinen in der Vorschau mit Zeilennummer, Rohausschnitt (gekürzt) und Grund. Der Nutzer kann den Import der gültigen Zeilen bestätigen oder abbrechen. Ein „Teilimport“ im Sinne von „halb in die Datenbank geschrieben“ ist ausgeschlossen: Der Datenbank-Commit ist eine Transaktion; entweder alle gültigen Zeilen werden geschrieben oder keine.

---

## 5. Duplikaterkennung, Import-Batches, Undo

### 5.1 Duplikat-Hash

**Ziel:** Dieselbe Buchung soll bei überlappenden Exporten oder beim erneuten Import derselben Datei nicht doppelt entstehen — echte identische Buchungen am selben Tag (z. B. zwei gleiche Kaffees) müssen aber beide importierbar bleiben.

Die im Ticket genannte „Beschreibung“ wird hier als Kombination aus Empfänger und Verwendungszweck verstanden; so bleiben Händler und Rechnungsnummer unterscheidbar, statt nur den Buchungstext zu hashen.

**Empfohlener Schlüssel:**

```
dedupe_key = SHA-256(
  "v1" ‖ account_id ‖ Buchungstag (ISO) ‖ Betrag in Cent (vorzeichenbehaftet)
  ‖ Währung ‖ normalisierter Empfänger ‖ normalisierter Verwendungszweck
)
```

**Normalisierung (nur für den Hash, nicht für die Anzeige):**
- Unicode NFC
- Trimmen, alle Whitespace-Folgen (inkl. NBSP/NNBSP) zu einem Leerzeichen
- Kleinschreibung (casefold)
- Steuerzeichen entfernen
- Umlaute beibehalten, nicht transliterieren (sonst kollidieren `Müller` und `Mueller` unnötig)
- Empfänger und Verwendungszweck mit einem Trennzeichen verbinden, das in normalisierten Feldern nicht vorkommt (z. B. `\u0000` oder Längenpräfix)

**Nicht in den Hash aufnehmen:**
- Kategorie, Notiz, Tags (der Nutzer darf sie ändern, ohne die Duplikaterkennung zu brechen)
- Import-Batch-ID, Zeilennummer
- Wertstellung (kann sich ändern)
- Saldo

**Vorkommens-Slots statt Zähler im Hash:** Die Zeilen eines `dedupe_key` werden in Dateireihenfolge mit `0 … file_count-1` nummeriert (Occurrence). Für jeden Index `i` wird geprüft, ob im Konto bereits eine **aktive** Buchung mit `(account_id, dedupe_key, i)` existiert:

- Ja → Zeile ist ein Duplikat und wird übersprungen.
- Nein → Zeile wird mit Occurrence `i` importiert.
- Existiert am selben Slot nur eine soft-deleted Buchung, greift die Re-Import-Regel aus 5.4 (wiederherstellen, überspringen oder neu anlegen).

Unique ist `(account_id, dedupe_key, occurrence)` für aktive Buchungen.

Beispiel:
- Datei enthält zweimal `04.12.2026 · -4,50 € · REWE · Kaffee`. Beim ersten Import werden Occurrence 0 und 1 angelegt.
- Derselbe Export noch einmal: Occurrence 0 und 1 sind aktiv → 0 neu.
- Späterer Export enthält nur eine der beiden: Occurrence 0 ist aktiv → 0 neu (korrekt, kein Duplikat).
- Erster Import enthält nur eine, späterer Export beide: Occurrence 0 ist aktiv, Occurrence 1 ist frei → eine neue Buchung.
- Wurde Occurrence 0 manuell gelöscht und Occurrence 1 ist aktiv, bleibt Slot 0 für die Re-Import-Entscheidung frei; es entsteht kein Unique-Konflikt.

**Grenze des Verfahrens:** Enthält eine spätere Datei **nur** eine weitere, echte identische Buchung (ohne die bereits importierten) und keine Bankreferenz, ist sie von einem Re-Import der alten Buchung nicht unterscheidbar: Sie würde auf Slot 0 treffen und als Duplikat gelten. Das ist ohne stabile externe Referenz prinzipiell nicht auflösbar. Die Vorschau sollte die Annahme zeigen und ein manuelles „trotzdem importieren“ für einzelne Zeilen anbieten. In der Praxis ist dieser Fall selten, weil Exporte meist den gesamten Zeitraum erneut enthalten.

Dieses Verfahren ist robuster als ein Datei-lokaler Zähler im Hash, weil es auch Teilmengen, überlappende Zeiträume und gelöschte Slots weitgehend korrekt behandelt. Haben verwendet einen ähnlichen Ansatz mit einem Zähler für gleiche Umsätze innerhalb derselben Datei [Q11]; die hier vorgeschlagene Variante verlagert den Zähler in die Datenbank und macht ihn damit exportunabhängig.

**Externe Referenzen als Zusatz:** Wenn eine stabile Bankreferenz vorhanden ist (DKB `Kundenreferenz`, Sparkasse `Kundenreferenz (End-to-End)`/`Mandatsreferenz`, Commerzbank ggf. Referenz im Buchungstext), diese separat speichern und vor dem Inhalts-Hash prüfen. Sie ist präziser, aber nicht überall vorhanden und kann sich formatieren. Firefly III bietet genau diese zwei Modi: Identifier-based und Content-based [Q13].

**Grenzen:**
- Ändert die Bank den Text (Groß-/Kleinschreibung, Leerzeichen, Kürzel), ändert sich der Hash. Dann droht ein Duplikat. Gegenmaßnahme: optionale Fuzzy-Warnung „gleiches Datum, gleicher Betrag, ähnlicher Empfänger“ in der Vorschau, nicht automatisch überspringen.
- Ändert der Nutzer das Mapping (z. B. Bezeichnung kommt plötzlich aus einer anderen Spalte), ändert sich der Hash. Die UI sollte warnen: „Durch die geänderte Zuordnung können bereits importierte Buchungen nicht mehr als Duplikate erkannt werden.“ Firefly III dokumentiert dasselbe Verhalten [Q13].
- Der Hash ist kein globaler Fingerabdruck: Zwei Konten können dieselbe Buchung haben (Umbuchung), deshalb `account_id` im Schlüssel.

**Datei-Hash:** Zusätzlich SHA-256 über die Rohbytes speichern. Bei exakt derselben Datei kann die App sofort „Diese Datei wurde am … bereits importiert“ melden. Für überlappende, aber nicht identische Exporte ist der Datei-Hash nutzlos; die Zeilen-Hashes sind der eigentliche Schutz.

### 5.2 Import-Batch

Jeder bestätigte Import erzeugt einen **Import-Batch**. Vorschlag für die fachlichen Felder (noch keine DB-Implementierung):

- `id` (UUID)
- `account_id`
- `file_name`, `file_sha256`, `file_size`
- `imported_at`
- `status`: `committed` / `undone` / `failed`
- `parser_version` und `mapping_snapshot` (welche Spalten wohin, inkl. Encoding, Delimiter, Header-Zeile, Zahlen-/Datumsformat)
- `encoding`, `delimiter`, `header_row`
- `rows_total`, `rows_imported`, `rows_duplicate`, `rows_skipped`, `rows_warning`
- `date_min`, `date_max`
- `sum_expense_cents`, `sum_income_cents`
- `undone_at`

Zusätzlich eine Liste von **Import-Problemen** pro Batch (Zeile, Schweregrad, Code, Meldung, Rohausschnitt). Damit bleibt der Fehlerbericht auch nach dem Import nachvollziehbar; der Nutzer kann die fehlerhaften Zeilen korrigieren und erneut importieren.

**Warum der Mapping-Snapshot wichtig ist:** Ohne ihn kann ein späteres Undo oder eine Fehleranalyse nicht erklären, warum eine Zeile so interpretiert wurde. Außerdem kann die App bei einem erneuten Import derselben Bank automatisch dieselbe Zuordnung vorschlagen.

### 5.3 Undo

**Semantik:** „Import rückgängig“ löscht alle Buchungen des Batches per Soft Delete (`deleted_at` setzen), markiert den Batch als `undone` und lässt den Batch samt Problemliste als Audit-Datensatz stehen.

**Auswirkungen:**
- Kontostände werden neu berechnet (sie sind abgeleitet, nicht gespeichert).
- Budgets: Ist-Werte sinken; die Budgetbeträge selbst bleiben unverändert.
- Reports/Monatsrückblick: neu berechnen; keine gespeicherten Aggregatreports, die man separat zurücksetzen müsste.
- Kategorie-Lernregeln: nicht automatisch löschen. Sie sind Nutzerwissen, kein Importartefakt. Optional kann die UI anbieten, beim Undo auch gelernte Zuordnungen aus diesem Batch zu entfernen.

**Warnungen vor dem Undo:**
- „N Buchungen wurden nach dem Import bearbeitet.“ Wenn `updated_at` nach dem Import liegt oder eine Bearbeitungshistorie existiert, nachfragen.
- „N Buchungen wurden bereits manuell gelöscht.“ Diese werden übersprungen.
- „Der Batch enthält Buchungen, die inzwischen in einem Budget/Report verwendet werden.“ Kein technisches Problem, aber der Nutzer sollte wissen, dass sich Auswertungen ändern.

**Restore:** Ein rückgängig gemachter Batch kann wiederhergestellt werden (Soft-Delete rückgängig), solange keine der betroffenen Buchungen inzwischen durch einen neuen Import mit demselben Hash angelegt wurde. Sonst warnen und den Nutzer entscheiden lassen.

### 5.4 Re-Import und gelöschte Zeilen

- Die Duplikatprüfung betrachtet **nur aktive** Buchungen. Soft-deleted Zeilen blockieren einen Re-Import nicht.
- Existiert für eine Zeile bereits eine soft-deleted Buchung mit gleichem Hash, kann die UI „Bereits importiert und gelöscht – wiederherstellen oder überspringen?“ anbieten. Das ist näher am Nutzerverhalten als stillschweigend neu anzulegen.
- Actual Budget bietet für Dateiimporte ein `reimportDeleted`-Verhalten an (Standard: gelöschte importierte Buchungen werden wieder importiert) [Q15]. Saldovo sollte die Entscheidung explizit machen, nicht verstecken: Default „nicht wiederherstellen“ oder „nachfragen“.
- Ein Re-Import nach einem Undo erzeugt neue Buchungen (neuer Batch). Das ist einfach und nachvollziehbar; die alten bleiben als undo-ter Batch erhalten.

---

## 6. Konto- und Kategorie-Zuordnung

### 6.1 Konto

**Automatisch:**
1. Eigene IBAN aus Spalte oder Vorspann extrahieren (siehe 3.6).
2. Normalisieren und Mod-97 prüfen.
3. Gegen alle aktiven Saldovo-Konten matchen.
4. Genau ein Treffer → Konto vorauswählen und anzeigen.
5. Kein Treffer → „Neues Konto anlegen“ mit Name aus Datei (z. B. `Girokonto`, `DKB Girokonto`, `…1234`) oder „bestehendes Konto zuordnen“ anbieten.
6. IBAN im Datei-Header, aber Zielkonto hat eine andere IBAN → Import blockieren.

**Manuell:**
- N26/Revolut: Kontoauswahl ist Pflicht, bevor die Vorschau sinnvoll ist.
- Wenn keine IBAN vorhanden ist, aber der Dateiname oder Kontoname einen Hinweis gibt (z. B. `girokonto.csv`), darf die App das Konto **vorschlagen**, aber nicht automatisch festlegen.
- Bei Kreditkartenkonten (Verbindlichkeit) kann die Vorzeichenlogik abweichen; nach dem Import kurz auf den Kontostand hinweisen.

**Mehrere Konten:** Datei mit mehreren eigenen IBANs → ablehnen, pro Konto exportieren. Das ist bei den untersuchten Formaten selten, aber bei konsolidierten Exporten möglich.

### 6.2 Kategorie

**Ziel:** Der Import soll nicht 200 Zeilen manuell kategorisieren müssen, aber auch keine falschen Kategorien erfinden.

**MVP-Heuristik „Last Used“:**
- Normalisierten Empfänger bilden (NFC, lowercase, Whitespace kollabieren, Punctuation entfernen).
- In der Historie die zuletzt kategorisierten Buchungen mit diesem Empfänger suchen.
- Wenn es eine eindeutige letzte Kategorie gibt: vorschlagen.
- Wenn mehrere Kategorien vorkommen: die **zuletzt verwendete** nehmen, aber als „unsicher“ markieren; bei Gleichstand keine Kategorie vorschlagen.
- Nur Kategorien vorschlagen, deren Typ zur Buchung passt (`expense`-Kategorie nicht für `income`).
- Wenn keine Übereinstimmung: Default-Kategorie (z. B. „Sonstiges“ oder eine vom Nutzer gewählte Import-Default-Kategorie).

**CSV-Kategorie:**
- Wenn die Datei eine Kategorie-Spalte hat (ING alt, N26, Commerzbank, VR optional), den Wert nur übernehmen, wenn eine Kategorie mit diesem Namen bereits existiert (case-insensitiv, getrimmt).
- Unbekannte CSV-Kategorien **nicht** automatisch anlegen; sie würden die Kategorienliste zumüllen. Stattdessen ignorieren und im Bericht vermerken.
- CSV-Kategorien sind oft Händler- oder Zahlungsarten-Kategorien, keine Saldovo-Kategorien. Sie sind ein Vorschlag, keine Wahrheit.

**Lernen:**
- Nur aus **expliziten** Nutzerentscheidungen lernen (Kategorie im Import-Dialog geändert, Buchung manuell bearbeitet).
- Nicht aus automatisch zugewiesenen Kategorien lernen, sonst verstärkt sich eine einmal falsche Zuordnung.
- Die gelernte Zuordnung ist eine Empfehlung, keine harte Regel. Ein „Für alle Zeilen mit diesem Empfänger übernehmen“-Button hilft, ist aber optional.
- Kategoriequelle an der Buchung vermerken (`manual`, `import_rule`, `csv`, `default`) — nützlich für Audit und Undo.

### 6.3 Umbuchungen

- v1 importiert nur `expense`/`income` (Ticket 15). CSV-Umbuchungen zwischen eigenen Konten dürfen daher nicht als Ausgabe/Einnahme importiert werden, sonst verfälschen sie Cashflow und Budgets.
- **Erkennung:** Gegen-IBAN (`Kontonummer/IBAN`, `IBAN Zahlungsbeteiligter`, DKB `IBAN`) matcht ein anderes Saldovo-Konto. Optional zusätzlich: Empfängertext enthält den eigenen Kontonamen.
- **Verhalten:** Zeile überspringen und als „Umbuchung erkannt – in v1 nicht importierbar“ melden. Der Nutzer kann die Umbuchung manuell erfassen.
- **Alternative (für spätere Version):** Zwei verknüpfte Buchungen oder eine Transfer-Buchung erzeugen. Das ist ausdrücklich nicht v1.
- Wenn keine Gegen-IBAN vorhanden ist (ING, N26, Revolut), ist die Erkennung unsicher. Dann nicht raten; nur bei eindeutigem Text/IBAN-Match überspringen, sonst normal importieren und ggf. warnen.

---

## 7. Empfohlener Mapping-Flow

**Leitprinzip:** Erst erkennen und vorschlagen, dann bestätigen lassen. Kein Schritt darf den Nutzer zwingen, ein Bankformat zu kennen; die App muss auch unbekannte CSVs importierbar machen.

### Schritt 1: Datei wählen und roh analysieren

- Datei-Picker (Android SAF), keine Kopie in die Cloud.
- Bytes lesen, BOM/Encoding bestimmen, Delimiter-Kandidaten prüfen, Header-Zeile raten.
- Vorschau der ersten 10–20 Rohzeilen zeigen, inkl. erkannter Metadaten:
  - „Sparkasse CSV-CAMT · 17 Spalten · 142 Zeilen · Windows-1252 · Semikolon“
  - oder „Unbekanntes Format · 9 Spalten · 87 Zeilen · UTF-8 · Komma“
- Bei erkanntem Preset: „Format erkannt“ anzeigen, aber alle Felder änderbar lassen.
- Bei unbekanntem Format: „Spalten zuordnen“ anbieten; keine Sackgasse.

### Schritt 2: Konto

- Erkannte eigene IBAN → Konto-Karte mit Name, IBAN-Endung, Kontotyp.
- Keine IBAN → Kontoauswahl (Dropdown) oder „Neues Konto anlegen“.
- Bei abweichender IBAN → blockieren und erklären.
- Bei mehreren IBANs → ablehnen.

### Schritt 3: Mapping

- Preset-Zuordnung anzeigen, z. B. für Sparkasse:
  - Datum ← `Buchungstag`
  - Betrag ← `Betrag`
  - Bezeichnung ← `Beguenstigter/Zahlungspflichtiger`
  - Notiz ← `Verwendungszweck`
  - Währung ← `Waehrung`
  - Eigenes Konto ← `Auftragskonto`
  - Status ← `Info`
- Jedes Zielfeld als Dropdown mit den Spaltennamen und einem Beispielwert darunter.
- Pflichtfelder: Datum, Betrag **oder** Soll/Haben. Alles andere optional.
- Erweiterte Optionen (eingeklappt):
  - Encoding (UTF-8, Windows-1252, UTF-16)
  - Trennzeichen (`;`, `,`, Tab, `|`)
  - Header-Zeile / „erste Datenzeile“
  - Datumsformat
  - Zahlenformat (`1.234,56` vs. `1,234.56`)
  - Vorzeichen umkehren
  - „Kategorie aus CSV übernehmen“
  - „Vorgemerkte Umsätze überspringen“ (Default an)
- Live-Vorschau: erste 10 Zeilen als Tabelle mit Datum, Betrag (in Cent), Typ, Bezeichnung, Kategorie-Vorschlag. Jede Änderung rendert neu.
- Zuordnung als Vorlage für die Header-Signatur speichern; bei geänderter Signatur „Vorlage aktualisieren“ anbieten.

### Schritt 4: Prüfen und validieren

- Vollständige Validierung aller Zeilen (nicht nur der Vorschau).
- Zusammenfassung:
  - „142 Zeilen gelesen · 128 gültig · 9 Duplikate · 3 Fehler · 2 Warnungen“
  - Datumsbereich, Summe Ausgaben/Einnahmen (nur gültige Zeilen)
  - Anzahl vorgemerkter/übersprungener Zeilen
  - Anzahl nicht-EUR-Zeilen
  - Anzahl erkannter Umbuchungen
- Filter/Tabs: „Alle“, „Gültig“, „Duplikate“, „Warnungen“, „Fehler“.
- Fehlerzeilen mit Zeilennummer, Rohausschnitt, Grund und ggf. „Wie beheben?“.
- Button „X Buchungen importieren“ (nur gültige + bestätigte Warnungen). Sekundär: „Abbrechen“.
- Optionaler Schalter „Bei Fehlern komplett abbrechen“ für Nutzer, die All-or-nothing wollen; Default bleibt „Fehler überspringen, Rest importieren“.

### Schritt 5: Importieren und Zusammenfassung

- Fortschritt für große Dateien („500 von 10.000 Zeilen“); Abbruch vor dem Commit möglich.
- Ein Datenbank-Commit; bei unerwartetem Fehler Rollback, danach den Batch als `failed` protokollieren (separate Transaktion).
- Erfolgszusammenfassung:
  - „128 Buchungen importiert · 9 Duplikate übersprungen · 3 Fehler · 2 Warnungen“
  - „Undo“-Aktion direkt in der Zusammenfassung
  - Link „Importdetails“ (Batch, Datei, Mapping, Probleme)
- Danach zur Buchungsliste oder Startseite; kein Modal-Zwang.

### Standardzuordnungen je Bank (Preset-Vorschlag)

| Bank | Datum | Betrag | Bezeichnung | Notiz | Kategorie | Eigenes Konto | Status |
|---|---|---|---|---|---|---|---|
| Sparkasse | `Buchungstag` | `Betrag` | `Beguenstigter/Zahlungspflichtiger` | `Verwendungszweck` | – | `Auftragskonto` | `Info` |
| ING | `Buchung` | `Betrag` (letzte Betragsspalte) | `Auftraggeber/Empfänger` | `Verwendungszweck` | – | IBAN im Vorspann | – |
| DKB | `Buchungsdatum` | `Betrag (€)` | je nach `Umsatztyp` | `Verwendungszweck` | – | IBAN im Vorspann | `Status` |
| Commerzbank | `Buchungstag` | `Betrag` | `Empfänger`/`Sender`, sonst `Buchungstext` | `Verwendungszweck`, sonst `Buchungstext` | `Kategorie` | `IBAN Kontoinhaber` | – |
| N26 | `Booking Date` / `Date` | `Amount (EUR)` | `Partner Name` / `Payee` | `Payment Reference` | `Category` (optional) | manuell | – |
| Revolut | `Completed Date` | `Amount` (+ `Fee`) | `Description` | `Description` | – | manuell | `State` |
| Volksbank | `Buchungstag` | `Betrag` | `Name Zahlungsbeteiligter` | `Verwendungszweck` | `Kategorie` (optional) | `IBAN Auftragskonto` | – |
| Postbank/DB | `Buchungstag` | `Soll`/`Haben` | `Begünstigter/Auftraggeber` | `Verwendungszweck` | – | IBAN im Vorspann | – |

Diese Tabelle ist ein **Startpunkt**, keine harte Codierung. Die App muss die Zuordnung bei jeder Datei validieren und bei Abweichungen neu mappen lassen.

---

## 8. Fehlerbehandlung, Vorschau und Zusammenfassung

**Zeilen-Zustände:**
- `valid`: importierbar.
- `warning`: importierbar, aber mit Hinweis (z. B. fehlender Empfänger, Zukunftsdatum, unbekannte Kategorie).
- `duplicate`: bereits vorhanden; standardmäßig überspringen.
- `skipped`: kein Umsatz (0,00 €, vorgemerkt, Fremdwährung, Umbuchung).
- `error`: nicht importierbar; Zeile wird nicht geschrieben.

**Vorschau:**
- Zeigt immer die **interpretierten** Werte, nicht nur die Rohspalten: `04.12.2026`, `-4,50 €`, `Ausgabe`, `REWE`, `Lebensmittel (zuletzt verwendet)`.
- Fehlerzeilen zeigen den Rohwert und den Grund. Bei mehrdeutigem Zahlenformat muss die Vorschau nach Auswahl neu berechnen.
- Die Vorschau ist auch bei 10.000 Zeilen nur ein Fenster (z. B. 50 Zeilen); die Zusammenfassung zählt alle.

**Teilimport:**
- Kein stiller Teilimport. Entweder der Nutzer bestätigt „3 Fehler überspringen und 128 importieren“, oder er bricht ab.
- Der Datenbank-Commit ist atomar. Wenn während des Schreibens ein Fehler auftritt (z. B. Constraint, Speicher), wird der gesamte Batch zurückgerollt; es bleibt kein halber Import zurück.
- Fehlerzeilen werden im Batch gespeichert, damit der Nutzer sie nach dem Import korrigieren und erneut importieren kann.

**Encoding-Fehler:**
- Bei ungültigem UTF-8: Windows-1252-Fallback, sichtbar machen, Vorschau prüfen.
- Bei sichtbarem Mojibake: Encoding-Override anbieten (UTF-8/Windows-1252), Vorschau neu rendern.
- Bei UTF-16 ohne BOM: nicht raten, Fehler mit Auswahl anbieten.
- Bei `�`-Zeichen nach dem Dekodieren: nicht importieren, sondern Encoding-Auswahl verlangen.

**Zusammenfassung nach dem Import:**
- Anzahl importiert, Duplikate, Fehler, Warnungen, übersprungene Statuszeilen.
- Summe Ausgaben/Einnahmen (nur importierte Zeilen) und Datumsbereich.
- Verweis auf den Batch und die Problemliste.
- Undo-Button.

**Fehlerbericht:**
- Kopierbar/teilbar als Text oder CSV, mit Zeilennummer, Rohzeile (gekürzt), Grund.
- Keine automatische Cloud-Übertragung; der Bericht bleibt lokal, bis der Nutzer ihn teilt.
- Wenn der Bericht als CSV exportiert wird, Zellen mit `=`, `+`, `-`, `@` entschärfen (CSV-Injection), falls er in Excel geöffnet wird. Das ist ein Nice-to-have, kein MVP-Blocker.

---

## 9. Performance und Sicherheit

**Performance:**
- 10.000 Zeilen sind für einen lokalen Import klein. Parsen und Validieren im Isolate/Background-Isolate, damit die UI nicht blockiert.
- Vorschau nur für die ersten ~50 Zeilen rendern; die Vollvalidierung läuft über alle Zeilen.
- Datenbank-Insert in **einer** Transaktion, aber in Chunks (z. B. 500 Zeilen pro Batch), damit Fortschritt und Speicherverbrauch beherrschbar bleiben.
- Fortschritt alle ~500 Zeilen aktualisieren; Abbruch vor dem Commit erlaubt. Nach dem Commit ist Abbruch nicht mehr möglich (nur Undo).
- Obergrenzen: z. B. 20 MB Datei, 50.000 Zeilen. Bei Überschreitung klare Meldung, kein stilles Abschneiden.
- Duplikatprüfung über einen Index auf `(account_id, dedupe_key, occurrence)`; nicht für jede Zeile die gesamte Tabelle scannen.

**Sicherheit/Privacy:**
- Keine Telemetrie, kein Upload, keine externe API. Die Datei bleibt auf dem Gerät.
- Temporäre Kopien nach dem Import löschen; nur der Batch-Metadatensatz bleibt.
- Keine Bankzugangsdaten; CSV-Import ist rein dateibasiert.
- Fehlerberichte können sensible Texte enthalten; vor dem Teilen warnen.
- Die importierten Daten unterliegen denselben Backup-/Verschlüsselungsregeln wie der Rest der DB (siehe Backup-Design).

---

## 10. Testfälle

Die folgenden Fälle decken die identifizierten Formatsunterschiede und Fehlerpfade ab. Als Fixtures eignen sich die anonymisierten Beispieldateien aus [Q10] bzw. nachgebaute Dateien mit denselben Headern. Jeder Fall sollte die erwarteten Buchungen, Beträge in Cent, Typen und Fehlerzeilen prüfen.

| ID | Fixture / Szenario | Erwartung |
|---|---|---|
| T01 | Sparkasse CSV-CAMT V8, 17 Spalten, alle Felder gequotet, `TT.MM.JJ`, `-1190,00`, eine Zeile `Umsatz vorgemerkt` | 9 gültige Ausgaben/Einnahmen; vorgemerkte Zeile übersprungen; Beträge exakt in Cent; Umlaute korrekt |
| T02 | Sparkasse ältere Variante mit `Kontonummer`/`BLZ`, `Kategorie`, vierstelligem Jahr, Windows-1252 | Mapping erkennt Variante; Umlaute korrekt; Kategorie nur übernommen, wenn eine passende Saldovo-Kategorie existiert |
| T03 | ING, 12 Zeilen Vorspann, Header `Buchung;Wertstellungsdatum;…;Betrag;Währung`, 9 Spalten mit Saldo | Header Zeile 13 erkannt; Betrag aus der richtigen Spalte; zwei `Währung`-Spalten kollidieren nicht |
| T04 | ING alt: `Buchung;Valuta;…;Kategorie;Verwendungszweck;Saldo;Währung;Betrag;Währung` | `Valuta` als Datum-Fallback; `Kategorie` optional; 10 Spalten korrekt |
| T05 | DKB, 4 Zeilen Vorspann, UTF-8 BOM, `TT.MM.JJ`, Beträge `200`, `-62,3`, `1.190,00`, `Status=Gebucht` | Header Zeile 5; alle Beträge korrekt; BOM entfernt; Status gefiltert |
| T06 | DKB-Zeile mit kaputtem Quote (`"Mustermann, Max";Firma";…`) | Nur diese Zeile Fehler mit Zeilennummer; restliche Zeilen importiert |
| T07 | Commerzbank 8 Spalten, BOM, CRLF, `-10,7`, `-1.119,00`, `9,90-` im Buchungstext | Betrag korrekt; `9,90-` wird nicht als Betrag interpretiert; CRLF korrekt |
| T08 | Commerzbank 11 Spalten (hinten `Sender;Empfänger;Verwendungszweck` angehängt) | Bestehende 8-Spalten-Vorlage erkennt die ersten Spalten; erweiterte Felder werden genutzt |
| T09 | Volksbank 18 Spalten, BOM, CRLF, eigene IBAN in jeder Zeile, `TT.MM.JJJJ` | Konto automatisch gematcht; 18 Spalten; Betrag mit Tausenderpunkt korrekt |
| T10 | N26 alt/deutsch, 10 Spalten, Komma, `YYYY-MM-DD`, `-1.62`, keine eigene IBAN | Kontoauswahl erforderlich; EUR-Betrag korrekt; Fremdwährungsspalten ignoriert |
| T11 | N26 neu/englisch: `Booking Date, Value Date, Partner Name, Partner Iban, Type, Payment Reference, Account Name, Amount (EUR), Original Amount, Original Currency, Exchange Rate` | Mapping über neue Header; `Booking Date` statt `Value Date`; EUR-Betrag |
| T12 | Revolut, 10 Spalten, `Completed Date` mit Uhrzeit, `Fee != 0`, `State=PENDING` und `COMPLETED` | `PENDING` übersprungen; `COMPLETED` importiert; Netto `Amount + Fee` korrekt |
| T13 | Postbank/DB, 7 Zeilen Vorspann, `Soll`/`Haben` getrennt, `D.M.JJJJ` | Soll → Ausgabe, Haben → Einnahme; nicht beide addiert; Header Zeile 8 |
| T14 | Generisch: Feld mit Semikolon, eingebettetem Zeilenumbruch und `""` innerhalb von Quotes | Eine Buchung, Text vollständig, keine Spaltenverschiebung |
| T15 | Header nicht in Zeile 1 (DKB/ING) und manueller Header-Override | Automatische Erkennung und manuelle Korrektur führen zum selben Ergebnis |
| T16 | Headerlose Datei (z. B. Targobank-Muster) | Kein Crash; erweiterte manuelle Zuordnung möglich; Warnung „keine Kopfzeile“ |
| T17 | Betrag `1.234` ohne weiteren Kontext, daneben `12,50` in derselben Spalte | `.` als Tausenderpunkt erkannt; bei rein isoliertem `1.234` Warnung/Formatauswahl |
| T18 | Datum `01/02/2025` | Formatauswahl `DD/MM/YYYY` oder `MM/DD/YYYY`; keine stille Fehlinterpretation |
| T19 | Datei mit `0x80`, `0xE4`, `0xF6`, `0xFC` (Windows-1252) | `€`, `ä`, `ö`, `ü` korrekt; kein Steuerzeichen |
| T20 | Gültige UTF-8-Datei, aber als Windows-1252 gelesen (`Ã¤`) | Encoding-Override UTF-8; Vorschau korrigiert |
| T21 | Dieselbe Datei zweimal importieren | Zweiter Import: 0 neu, alle Zeilen als Duplikat |
| T22 | Überlappende Exporte (Datei A: Jan–März, Datei B: März–Mai) | Nur die neuen Zeilen aus B werden importiert; März-Zeilen nicht doppelt |
| T23 | Zwei identische Buchungen am selben Tag (2 × `-4,50`, REWE, Kaffee) | Beide werden importiert (Occurrence 0/1); Re-Import überspringt beide |
| T24 | Undo eines Batches, danach Re-Import derselben Datei | Undo entfernt die Buchungen; Re-Import legt sie als neuen Batch neu an; Restore des alten Batches ist ein separater Pfad |
| T25 | Umbuchung zwischen zwei eigenen Konten (Gegen-IBAN matcht eigenes Konto) | Zeile wird als Umbuchung erkannt, übersprungen und gemeldet; keine Ausgabe/Einnahme |
| T26 | Revolut USD-Zeile bzw. N26-Fremdwährungszeile | Übersprungen und gemeldet; keine EUR-Buchung mit falschem Betrag |
| T27 | 10.000 Zeilen, Fortschritt, Abbruch vor Commit | Fortschritt sichtbar; Abbruch lässt keine Buchungen zurück; Commit atomar |
| T28 | Commerzbank alt (8 Spalten) → neu (11 Spalten), gleiche ersten 8 Spalten | Vorlage bleibt gültig oder bietet „aktualisieren“; Duplikat-Hash unverändert |
| T29 | Datei mit eigener IBAN, die nicht zum gewählten Konto passt | Import blockiert mit klarer Meldung; kein stilles Umhängen |
| T30 | Datei mit zwei eigenen IBANs | Import abgelehnt; Hinweis „je Konto exportieren“ |

**Zusätzliche Unit-Tests für die Normalisierung:**
- `Müller GmbH` vs. `müller gmbh` vs. `Müller  GmbH` → gleicher normalisierter Empfänger (Umlaute bleiben, Whitespace kollabiert, Groß-/Kleinschreibung egal).
- `Müller` vs. `Mueller` → bewusst unterschiedlich; keine Transliteration.
- `REWE SAGT DANKE` vs. `Rewe sagt danke` → gleicher Hash.
- `-4,50` vs. `-4.50` vs. `(4,50)` vs. `4,50-` → jeweils `-450` Cent.
- `1.190,00` vs. `1190,00` vs. `1,190.00` → jeweils `119000` Cent.
- `31.02.2026` → Fehler; `29.02.2024` → gültig; `29.02.2025` → Fehler.

---

## 11. Empfehlungen für Ticket 15

1. **Presets für die sieben untersuchten Formate plus generischer Mapper.** Presets erkennen und füllen das Mapping vor; sie dürfen den Import unbekannter Dateien nicht blockieren.
2. **Erkennung über Daten, nicht über Dateinamen.** Encoding, Delimiter und Header-Zeile aus den Bytes/Zeilen ableiten; Dateiendung und MIME-Type sind unzuverlässig.
3. **Konto zuerst.** Ohne Zielkonto kein Mapping/Import. Eigene IBAN automatisch matchen, sonst Auswahl erzwingen. N26/Revolut haben keine eigene IBAN.
4. **Validierung vor Commit.** Vollständige Vorschau mit Zeilenzuständen; Fehlerzeilen werden berichtet, nicht still verworfen. Commit atomar.
5. **Duplikate über normalisierten Inhalts-Hash + Konto + Occurrence.** Zusätzlich Datei-Hash und optionale externe Referenz. Fuzzy-Warnung nur als Hinweis, nicht als automatische Löschung.
6. **Import-Batch + Soft-Delete-Undo.** Batch-Metadaten und Problemliste speichern; Undo löscht den Batch, Reports/Budgets rechnen neu.
7. **Kategorie nur als Vorschlag.** Last-Used-Matching über normalisierten Empfänger; Default-Kategorie bei Unsicherheit; CSV-Kategorien nur bei existierenden Namen übernehmen.
8. **Umbuchungen in v1 überspringen und melden.** Nicht als Ausgabe/Einnahme importieren; spätere Version kann Transfers ergänzen.
9. **Nur EUR.** Fremdwährungszeilen überspringen und melden; N26-EUR-Betrag verwenden, Revolut nur EUR-Konto.
10. **Testfixtures aus den echten Headern bauen.** Die Matrix und die Testfälle in diesem Dokument sind die Grundlage; jede Formatänderung wird ein neuer Fixture-Fall.

---

## Anhang A: Header-Referenzen

Die folgenden Header-Zeilen sind anonymisierte Beispiele aus [Q10]/[Q24]–[Q28] und den in [Q1]–[Q3] beschriebenen Formaten. Sie eignen sich als Fixtures; Beträge und Namen sind synthetisch.

**Sparkasse CSV-CAMT V8 (17 Spalten):**
`"Auftragskonto";"Buchungstag";"Valutadatum";"Buchungstext";"Verwendungszweck";"Glaeubiger ID";"Mandatsreferenz";"Kundenreferenz (End-to-End)";"Sammlerreferenz";"Lastschrift Ursprungsbetrag";"Auslagenersatz Ruecklastschrift";"Beguenstigter/Zahlungspflichtiger";"Kontonummer/IBAN";"BIC (SWIFT-Code)";"Betrag";"Waehrung";"Info"`

**ING (neu, mit Saldo):**
`Buchung;Wertstellungsdatum;Auftraggeber/Empfänger;Buchungstext;Verwendungszweck;Saldo;Währung;Betrag;Währung`

**ING (alt):**
`Buchung;Valuta;Auftraggeber/Empfänger;Buchungstext;Kategorie;Verwendungszweck;Saldo;Währung;Betrag;Währung`

**DKB (aktuell):**
`"Buchungsdatum";"Wertstellung";"Status";"Zahlungspflichtige*r";"Zahlungsempfänger*in";"Verwendungszweck";"Umsatztyp";"IBAN";"Betrag (€)";"Gläubiger-ID";"Mandatsreferenz";"Kundenreferenz"`

**Commerzbank (Basis):**
`Buchungstag;Wertstellung;Umsatzart;Buchungstext;Betrag;Währung;IBAN Kontoinhaber;Kategorie`

**Commerzbank (erweitert):**
`Buchungstag;Wertstellung;Umsatzart;Buchungstext;Betrag;Währung;IBAN Kontoinhaber;Kategorie;Sender;Empfänger;Verwendungszweck`

**N26 (älter, englisch):**
`Date,Payee,Account number,Transaction type,Payment reference,Category,Amount (EUR),Amount (Foreign Currency),Type Foreign Currency,Exchange Rate`

**N26 (neuer):**
`Booking Date,Value Date,Partner Name,Partner Iban,Type,Payment Reference,Account Name,Amount (EUR),Original Amount,Original Currency,Exchange Rate`

**Revolut:**
`Type,Product,Started Date,Completed Date,Description,Amount,Fee,Currency,State,Balance`

**Volksbank/VR:**
`Bezeichnung Auftragskonto;IBAN Auftragskonto;BIC Auftragskonto;Bankname Auftragskonto;Buchungstag;Valutadatum;Name Zahlungsbeteiligter;IBAN Zahlungsbeteiligter;BIC (SWIFT-Code) Zahlungsbeteiligter;Buchungstext;Verwendungszweck;Betrag;Waehrung;Saldo nach Buchung;Bemerkung;Gekennzeichneter Umsatz;Glaeubiger ID;Mandatsreferenz`

**Postbank/Deutsche Bank (Muster):**
`Buchungstag;Wert;Umsatzart;Begünstigter / Auftraggeber;Verwendungszweck;IBAN / Kontonummer;BIC;Kundenreferenz;Mandatsreferenz;Gläubiger ID;Fremde Gebühren;Betrag;Abweichender Empfänger;Anzahl der Aufträge;Anzahl der Schecks;Soll;Haben;Währung`

---

## Quellen

**Banken, Hilfe und Formatguides**

- [Q1] SmartKontoauszug, „Sparkasse CSV-Export: Umsätze exportieren, in Excel öffnen“, 28.11.2026: <https://smartkontoauszug.de/blog/sparkasse-csv-export>
- [Q2] SmartKontoauszug, „ING CSV-Export: Umsätze exportieren und in Excel öffnen“, 11.11.2026: <https://smartkontoauszug.de/blog/ing-csv-export>
- [Q3] SmartKontoauszug, „DKB CSV-Export: Umsätze exportieren und in Excel öffnen“, 30.11.2026: <https://smartkontoauszug.de/blog/dkb-csv-export>
- [Q4] Commerzbank, „Umsätze einsehen und verwalten“: <https://www.commerzbank.de/hilfe/kontoverwaltung/umsaetze-einsehen-verwalten/>
- [Q5] Taxpool, „Hilfsdialog zum Importieren von Kontoauszügen“ (Commerzbank alt/neu, Vorlagen- und Duplikatverhalten): <https://www.taxpool.net/HTML/hilfsdialogzumimportierenvo.htm>
- [Q6] N26 Support, „Download your bank statements“ (CSV als Account Activity Report): <https://support.n26.com/en-eu/account-and-personal-details/bank-statements-and-confirmations/how-to-get-bank-statement-n26>
- [Q7] jheimbach/csvtomt940, README mit ING- und N26-Beispielformaten: <https://github.com/jheimbach/csvtomt940>
- [Q8] lastunicorn/revolut-toolkit, README mit Revolut-CSV-Spalten: <https://github.com/lastunicorn/revolut-toolkit>
- [Q9] Prof. Dr. Werner Müller, „Die Datei“ (Volksbank-, Sparkasse- und überregionales CSV-Beispiel): <https://prof-mueller.net/beratung/buchhaltung/datei>
- [Q10] RechnungsFee, „Bank-CSV Formate“ (Formatsteckbriefe und anonymisierte Beispieldateien): <https://github.com/nicolettas-muggelbude/RechnungsFee/blob/main/vorlagen/bank-csv/README.md>
- [Q11] Haben, „Bankimport und Abgleich“ (Format-Matrix, Encoding-Erkennung, Duplikat-Hash): <https://haben.app/bank.html>
- [Q12] Haben, „Andere Banken: Spalten zuordnen“ (Header-/Mapping-Heuristik): <https://haben.app/bank-spaltenzuordnung.html>
- [Q29] Revolut Help, „Account statements“ (CSV/PDF/CAMT, Zeitstempel): <https://help.revolut.com/business/help/managing-my-business/viewing-my-account-statements/how-to-get-a-monthly-statement>

**Open-Source-Importer / Parser**

- [Q13] Firefly III, „Duplicate detection“ (Content-based vs. Identifier-based): <https://docs.firefly-iii.org/references/data-importer/duplicate-detection>
- [Q14] Firefly III, „Data field roles“ (Amount, Debit/Credit, External ID, Category): <https://docs.firefly-iii.org/references/data-importer/roles>
- [Q15] Actual Budget, „Importing Transactions“ (CSV-Mapping, Duplikaterkennung, `reimportDeleted`): <https://actualbudget.org/docs/transactions/importing>
- [Q18] GnuCash Wiki, „CSV Import/Export“ (Delimiter, Encoding, Datums-/Währungsformat, Zeilen überspringen): <https://wiki.gnucash.org/wiki/CSV_Import/Export>
- [Q19] MoneyManagerEx, „Import & export“ (freie Spaltenzuordnung): <https://moneymanagerex.org/docs/features/importexport>
- [Q20] fin.cx/csvparser, README (UTF-8/Windows-1252, Anomalien, Debit/Credit, zweistellige Jahre, keine Rundung): <https://www.npmjs.com/package/@fin.cx/csvparser>

**Standards / Spezifikationen**

- [Q16] RFC 4180, „Common Format and MIME Type for Comma-Separated Values (CSV) Files“: <https://www.rfc-editor.org/rfc/rfc4180>
- [Q17] WHATWG Encoding Standard, „Names and labels“ (iso-8859-1/latin1 → windows-1252; 0x80 = €): <https://encoding.spec.whatwg.org/#names-and-labels>
- [Q21] Unicode CLDR, „Verify Number Formats: German“ (Dezimalkomma, Tausenderpunkt): <https://www.unicode.org/cldr/charts/47/verify/numbers/de.html>
- [Q22] Dart-Paket `csv` (Delimiter-Auto-Erkennung, Quoting, malformed CSV): <https://pub.dev/packages/csv>
- [Q23] Dart-Paket `charset` (Windows-125x, ISO-8859, Encoding-Erkennung): <https://pub.dev/packages/charset>

**Anonymisierte Beispieldateien (byteweise geprüft)**

- [Q24] Commerzbank-Beispiel: <https://github.com/nicolettas-muggelbude/RechnungsFee/blob/main/vorlagen/bank-csv/commerzbank.csv>
- [Q25] Sparkasse-CSV-CAMT-V8-Beispiel: <https://github.com/nicolettas-muggelbude/RechnungsFee/blob/main/vorlagen/bank-csv/sparkasse-lzo-camt-v8.csv>
- [Q26] DKB-Beispiel: <https://github.com/nicolettas-muggelbude/RechnungsFee/blob/main/vorlagen/bank-csv/dkb.csv>
- [Q27] ING-Beispiel: <https://github.com/nicolettas-muggelbude/RechnungsFee/blob/main/vorlagen/bank-csv/ing.csv>
- [Q28] Volksbank-/VR-Beispiel: <https://github.com/nicolettas-muggelbude/RechnungsFee/blob/main/vorlagen/bank-csv/vr-teilhaberbank.csv>

---

*Alle Quellen abgerufen am 6. Dezember 2026. Die Formatbeschreibungen sind beobachtete Momentaufnahmen, keine von den Banken zugesicherten Spezifikationen.*

# Bluecoins-Teardown

**Ticket:** `.scratch/saldovo-mvp/issues/02-bluecoins-teardown.md`
**Datum:** 6. Dezember 2026
**Status:** Research abgeschlossen
**Quellenstand:** 6. Dezember 2026; Bluecoins v13.2.60 (Changelog 8. November 2026), Play-Store-Listing je nach Region mit Stand 8. oder 27. November 2026
**Art:** Desk Research auf öffentlichen Quellen; kein eigener Hands-on-Test, keine Messung auf einem Gerät

> **Lesart.** „Belegt“ heißt: durch eine Primärquelle (Bluecoins-Doku, Play-Store-Listing, Changelog) gestützt. „Interpretation“ heißt: Ableitung aus mehreren Quellen. „Unsicher“ heißt: Quellen widersprechen sich oder sind zu dünn für eine feste Aussage. Nutzerrezensionen sind selbstselektiv und keine repräsentative Stichprobe; sie zeigen Muster, keine exakten Häufigkeiten.

---

## 0. Kurzfassung

1. **Bluecoins ist der Benchmark für Tiefe, nicht für Geschwindigkeit.** Stärken sind Datenmodell, Import und Reporttiefe; der tägliche Erfassungsfluss ist ein Vollformular mit guten, aber konfigurationsabhängigen Defaults.
2. **Der Add-Flow ist betragszentriert, aber nicht minimal.** Der Betrag ist das visuell dominante Feld; trotzdem sieht der Nutzer Titel, Datum/Zeit, Typ, Kategorie, Konto, Split, Status, Label, Notiz, Anhang und Währung. Die offizielle „Zwei-Tap“-Behauptung gilt erst nach Einrichtung.
3. **Die Navigation ist mächtig, aber unruhig.** Bis zu acht horizontal scrollende Home-Tabs, ein App-Drawer und eine konfigurierbare Card-Wall bilden kein stabiles mentales Modell. Power-User lieben das; Gelegenheitsnutzer und Rückkehrer verlieren die Orientierung.
4. **Reports sind tief und drill-down-fähig, aber fragmentiert und accounting-lastig.** Es gibt viele richtige Antworten auf viele Fragen, aber keinen einzelnen geführten Monatsrückblick. Bei großen Datenbeständen ist die Performance ein dokumentiertes Problem.
5. **Budgets sind flexibel, aber überkomplex.** Elf Zyklen, Custom-Monate und feste Umrechnungsfaktoren sind für Power-User stark, für ein ruhiges Haushaltsbuch zu viel. Kein Rollover ist eine bewusste, aber erklärungsbedürftige Entscheidung.
6. **Konten sind accounting-korrekt, aber überladen.** Neun Asset- und sechs Liability-Typen plus vorangelegte Konten (inkl. „House Mortgage“) erzeugen Erklärungsbedarf. Saldovos Beschränkung auf Vermögen/Verbindlichkeit ist eine echte Vereinfachung.
7. **CSV-Import ist Bluecoins’ unterschätzte Stärke und der Migrationskanal.** Templates, Per-Zeilen-Fehler, Transfer-Paare und Split-Gruppierung sind ein hoher Standard. Für Saldovo ist Import kein Nebenschauplatz, sondern das Werkzeug, um unzufriedene Bluecoins-Nutzer mit Historie zu gewinnen.
8. **Der v13-Bruch ist die Lücke für Saldovo.** Der Rebuild vom Juni 2026 brachte viele Taps, Balance-Drift, Sync-Probleme und Premium-Frust. Saldovo kann die Gegenposition besetzen: betragszentriert, ruhig, ehrlich, monatlich erzählt, ohne Paywall und ohne Telemetrie.

---

## 1. Steckbrief und Positionierung

| Merkmal | Stand (6. Dezember 2026) | Quelle |
|---|---|---|
| Entwickler | Mabuhay Software / Antonio Barria | [S1], [S18] |
| Plattformen | Android, iOS (iOS seit Dezember 2022) | [S1], [S32] |
| Android-Downloads | 1 M+ | [S2] |
| Android-Rating | 4,3 bei ca. 41.000 Reviews im US-/Global-Snapshot; je nach Region/Cache 4,5–4,7 | [S2] |
| iOS-Rating | 3,8 bei 79 Ratings | [S32] |
| Preis | Kostenlos mit Ads; Premium als Einmalkauf, keine Subscription. US-App-Store: 15,99 USD; EU-Vergleich nennt 6,49 EUR für Android | [S15], [S25], [S26] |
| Letzte Changelog-Version | v13.2.60, 8. November 2026 | [S16] |
| Auszeichnung | Google Play Editor’s Choice 2018 | [S1] |
| Positionierung | „Incredibly simple finance app“; tatsächlich ein detailorientiertes, lokal-first geführtes Haushaltsbuch mit Accounting-Anspruch | [S2], [S19] |
| Typische Zielgruppe | Detailorientierte Power-User, Quicken-/MS-Money-Umsteiger, Familien- und Kleinunternehmensbuchhaltung | [S19], [S23], [S26] |

**Belegt:** Bluecoins ist lokal-first. Alle Daten liegen auf dem Gerät; Cloud-Backup geht in den eigenen Google-Drive-, Dropbox- oder OneDrive-Account, nicht auf einen Bluecoins-Server. Es gibt keinen Bank-Login. [S1], [S18]

**Interpretation:** Die Marke sagt „simple“, das Produkt liefert „mächtig“. Diese Spannung ist die zentrale Schwäche: Wer einfach nur eine Ausgabe erfassen will, landet in einem System, das nach Buchhaltung klingt. Die Vergleichsartikel beschreiben genau das: „detailed“, „accounting-style“, „busier interface“, „learning curve“. [S25], [S26], [S27]

---

## 2. Add-Transaction-Flow

### 2.1 Einstiegspunkte

- Zentraler Plus-Button (FAB) auf dem Dashboard und in Listen. [S12]
- Android-Widget „Add transaction“ als Deep-Link direkt in das Formular. [S12]
- Kalender-Karte: Tag auswählen, im Tages-Sheet „+ Add“; das Formular startet bereits mit dem gewählten Datum. [S12]
- Bank-Benachrichtigung/SMS als automatisch erzeugte Buchung (Premium). [S15]

### 2.2 Aufbau des Formulars

Der offizielle Screenshot des „Add“-Formulars zeigt von oben nach unten: [S3]. Die ältere Doku beschreibt dieselbe Feldliste in anderer Reihenfolge. [S37]

1. Zurück, Titel „Add“, **+1** oben rechts.
2. **Titel/Payee** (groß, z. B. „Safeway“), daneben Anhang-Icon.
3. **Datum und Uhrzeit**, daneben „Schedule“.
4. **Betrag** mit Vorzeichen-Button, Taschenrechner-Icon und Währungs-Button.
5. **Kategorie** (z. B. „Household › Grocery“).
6. **Konto** (z. B. „Bank › Checking“).
7. **Split**.
8. **Status**.
9. **Label**.
10. **Notiz**.
11. Unten: Typ-Leiste **Expense / Income / Transfer**, rechts der grüne Speichern-Button.

**Beobachtung:** Der Betrag hat im Screenshot einen blauen Fokusrahmen; das spricht für eine betragszentrierte Bedienung. Der Titel steht jedoch darüber. Die exakte Fokus- und Tab-Reihenfolge beim Öffnen ist nicht dokumentiert. [S3] → **Unsicher**, aber die visuelle Priorität des Betrags ist klar.

**Interpretation:** Das ist kein Wizard und kein „three-field quick add“, sondern ein vollständiges Formular, das alle denkbaren Buchungsattribute gleichzeitig anbietet. Die vielen optionalen Felder sind einzeln nützlich, erzeugen zusammen aber Auswahl-Overhead. Genau darüber beschweren sich Nutzer nach v13: „many touches“, „cumbersome“, „clunky“. [S19]

### 2.3 Defaults und Autocomplete

| Mechanik | Verhalten | Quelle |
|---|---|---|
| Typ | Expense/Income/Transfer unten; im Screenshot ist Expense ausgewählt. Ein explizit dokumentierter Default ist nicht vorhanden. | [S3] |
| Datum | Heute als Default, leicht änderbar. | [S3] |
| Uhrzeit | Standardmäßig vorhanden, per Setting ausblendbar. | [S4] |
| Konto/Kategorie | Letzte Werte werden erinnert; zusätzlich fester Default in den Settings einstellbar. | [S3], [S4] |
| Per-Typ-Historie | Letzte Expense- und letzte Income-Kategorie werden getrennt erinnert. | [S3] |
| Payee-Autocomplete | Vorschläge aus früheren Namen. | [S3] |
| Automatische Vervollständigung | Kann Betrag, Kategorie, Konto, Notiz, Labels und Split aus der letzten Buchung übernehmen. | [S4] |
| Automatische Vorschläge | Kann historische Werte während der Eingabe vorschlagen. | [S4] |
| Betragseingabe | System-NumPad oder eingebauter Taschenrechner; Pop-up-Taschenrechner optional. | [S3], [S4], [S31] |
| „Zwei-Tap-Job“ | Offizielle Doku: Default-Konto/-Kategorie setzen und Auto-Completion aktivieren; dann sei eine neue Buchung ein Zwei-Tap-Job. | [S4] |

**Belegt:** Die schnelle Erfassung ist real, aber sie ist ein **Konfigurationsergebnis**, nicht der Out-of-the-box-Zustand. Die entscheidenden Schalter liegen unter „Settings → Transaction Setup“ und müssen erst gefunden werden. [S4]

**Interpretation:** Bluecoins verschiebt die Komplexität in die Einstellungen. Das ist für Power-User rational, für Erstnutzer und Gelegenheitsnutzer eine Hürde. Saldovo kann hier gewinnen, indem es die wichtigsten Defaults **automatisch** setzt und gar keine Erfassungs-Settings in v1 anbietet.

### 2.4 Speichern, Undo und „Plus One“

- **Save** schreibt die Buchung und schließt das Formular. [S3]
- **+1** speichert und bleibt im Formular, für mehrere Buchungen hintereinander. Eine kleine Bestätigung erscheint. [S3]
- **+1-Long-Press** legt fest, welche Felder für die nächste Buchung geleert werden. Default: Titel, Betrag und Notiz werden geleert; Konto, Kategorie, Labels und Split bleiben. [S3]
- **Löschen** ist zunächst ein Soft-Delete in den Trash; endgültiges Löschen ist separat. [S3]
- Ein sofortiges **Undo nach dem Speichern** ist in der Doku **nicht** beschrieben; der Undo-Pfad ist der Trash. Das ist keine bewiesene Abwesenheit, aber eine klare Dokumentationslücke. [S3]
- **Bestehende Buchungen** öffnen seit v13 standardmäßig in einer Read-only-Ansicht; ein zusätzlicher Tap auf „Edit“ ist nötig. Das lässt sich per Setting „Open transactions directly in edit mode“ abkürzen. [S3], [S4]

**Interpretation:** Bluecoins hat mit „+1“ ein gutes Batch-Muster, aber keinen schnellen Korrekturpfad nach dem Speichern. Die Read-only-Zwischenschicht ist ein Sicherheitsgewinn für Vielprüfer, kostet aber bei jeder Korrektur einen Tap. Saldovos geplante Undo-Snackbar und der direkte Edit-Modus sind hier die klarere Alltagsentscheidung.

### 2.5 Geschwindigkeit: Signale und Widersprüche

| Signal | Aussage | Quelle | Belastbarkeit |
|---|---|---|---|
| Offizielle Doku | „Most entries take a few taps“; mit Defaults „two-tap job“ | [S3], [S4] | Marketing/Doku; konfigurationsabhängig |
| Positive Nutzerstimme | „Adding a new transaction takes seconds“ | [S2], Review Okt 2025 (v12.9) | Einzelstimme, Vor-v13-Version |
| Negative Nutzerstimmen nach v13 | „many touches“, „cumbersome“, „clunky“ | [S19], [S2] | Aggregat vieler Reviews; subjektiv |
| Schwerer Datenbestand | Bei 30.000+ Buchungen: 15–20 s pro neuer Buchung, bis zu 1 Minute pro Edit, Listen laden nicht | [S19], [S2] | Einzelner Heavy-User; kein Benchmark |
| Entwickler-Aussage 2017 | Ab 20.000 Buchungen verlangsamt sich die App; parallele Verarbeitung sollte helfen | [S30] | Historische Selbstauskunft |
| Unabhängiger Vergleich 2025 | „启动异常缓慢“ (Start ungewöhnlich langsam), viele Ads | [S24] | Sekundärquelle, v12.9, vor v13 |

**Bewertung:** Bluecoins ist nicht prinzipiell langsam — es gibt positive „Sekunden“-Berichte. Aber die Architektur scheint bei großen Historien und nach dem v13-Rebuild schlecht zu skalieren. Der wichtigste Satz für Saldovo ist nicht „Bluecoins ist langsam“, sondern: **Bluecoins’ eigene Power-User mit großer Historie sind die Leidtragenden.** Genau das ist die Zielgruppe, die Saldovo mit Performance bei 50k Buchungen und robustem Import gewinnen kann.

---

## 3. Navigation und Informationsarchitektur

### 3.1 Aufbau

**Home-Tabs:** Bis zu acht Tabs, horizontal scrollend, optional oben oder unten: Main, Transactions, Labels, Payees, Reminders, Net earnings, Balance sheet, Budget. Reihenfolge und Sichtbarkeit sind konfigurierbar. [S12], [S13]

**Main-Tab:** Eine konfigurierbare Card-Wall mit neun Kartentypen: Account, Favourite accounts, Budget pie, Calendar, Cash flow, Credit card, Daily, Net earnings, Net worth. Karten lassen sich per Drag neu anordnen; zusätzlich gibt es 15 einzeln belegbare Account-Karten. [S12]

**App-Drawer:** Main, Calendar, Accounts, Categories, Labels, Trash, Settings, QuickSync. [S34]

**Settings:** Verschachtelt, u. a. Appearance → Tabs Customization und Main Dashboard; Settings → Transaction Setup; Settings → Data Management; Settings → Online Sync. [S13], [S4], [S35]

**Screenshot-Beobachtung:** Auf dem Dashboard sind nur „Main“, „Transactions“, „Reminders“ und angeschnitten „Balance Sheet“ sichtbar; weitere Tabs liegen außerhalb des Bildschirms. Das ist eine horizontal versteckte IA. [S12]

### 3.2 Stärken

- **Direkter Zugriff für Power-User:** Wer weiß, wo er lebt, kann Transactions, Budget oder Balance Sheet als Tab anpinnen und die anderen ausblenden.
- **Personalisierbarkeit:** Die Card-Wall erlaubt ein „Cockpit“ mit genau den Zahlen, die man täglich prüft.
- **Kalender-Tages-Sheet:** Ein Tap auf einen Tag öffnet die Tagesbuchungen inkl. „+ Add“ mit vorausgewähltem Datum. Das ist ein starker Shortcut. [S12]
- **Drill-down:** Von vielen Reports und Karten kommt man direkt in die gefilterte Buchungsliste. [S7]–[S11]

### 3.3 Schwächen

- **Kein stabiles mentales Modell:** Tabs, Drawer und Settings sind drei parallele Navigationssysteme. Welche Ziele wo liegen, muss man lernen.
- **Konfigurationslast:** Die App fragt den Nutzer, die IA selbst zu bauen. Das ist für Enthusiasten gut, für alle anderen Arbeit.
- **Versteckte Ziele:** Horizontales Scrollen von Tabs ist auf dem Telefon schlecht entdeckbar; der Screenshot zeigt nur einen Ausschnitt.
- **Tiefe Settings:** Erfassungs-Defaults, Tab-Layout und Dashboard-Karten liegen nicht dort, wo man sie beim Erfassen braucht.
- **Muskelgedächtnis-Bruch:** Der v13-Rebuild hat die gewohnte Bedienung verändert; langjährige Nutzer beschreiben „many taps and scrolls“ statt einer Gewohnheit. [S19]

**Interpretation:** Bluecoins’ Navigation ist ein Werkzeugkasten, kein Wegweiser. Saldovos Entscheidung für drei feste Tabs plus FAB ist deshalb nicht nur „weniger Feature“, sondern eine andere Produktphilosophie: **Die App entscheidet die IA, der Nutzer muss sie nicht konfigurieren.** Das ist ein Ruhe-Versprechen und ein Marketing-Unterschied.

---

## 4. Reports und Auswertungen

### 4.1 Was es gibt

| Report | Inhalt | Quelle |
|---|---|---|
| Balance Sheet / Net Worth | Assets vs. Liabilities, zwei Zeitpunkte, Prozentanteile, Net-Worth-Zeile, Drill-down | [S7] |
| Net-Worth-Verlauf | Vermögensentwicklung über Zeit | [S7] |
| Timeline: Accounts | Kontostände je Gruppe/Typ/Konto über Perioden, Drill-down pro Zelle | [S8] |
| Timeline: Categories | Ausgaben je Kategorie über Perioden, Drill-down pro Zelle | [S8] |
| Cash Flow | Einnahmen/Ausgaben über Zeit, Filter, Drill-down, Future Projection (Premium) | [S9] |
| Net Earnings | Einnahmen/Ausgaben nach Kategorie, aktueller vs. vorheriger Zeitraum, Drill-down | [S10] |
| Calendar | Monatsraster plus vier Tabs: Net Earnings, Balance Sheet, Transactions, Reminders; Future Projection (Premium) | [S11] |
| Budget Report | Budget vs. Ist, Chart/Table, Prozent, Fortschrittsbalken mit TODAY-Marker, Drill-down | [S6] |
| Labels / Payees | Ausgaben je Label bzw. Payee | [S12] |
| Category Daily | Tagesaufschlüsselung einer Kategorie mit Statistik-Tab | [S6] |

Zusätzlich: Export als PDF, Excel/CSV, HTML oder Druck. Export ist Premium, außer aus Transactions/Reminders und aus einer von einem Report geöffneten Buchungsliste. [S15]

### 4.2 Verständlichkeit

**Stärken:** Die Dokumentation erklärt die Unterschiede sauber, z. B. Net Earnings (Periodenertrag, inkl. noch nicht bezahlter Rechnungen) vs. Cash Flow (nur tatsächlich bewegtes Geld). Jede Zahl ist anklickbar und führt zu den zugrunde liegenden Buchungen. Das ist ein hoher, vorbildlicher Standard. [S9], [S10]

**Schwächen:**

- **Accounting-Vokabular:** „Net Earnings“, „Balance Sheet“, „Assets/Liabilities“, „EACR“, „Not billed yet“ sind präzise, aber nicht alltagssprachlich. Eine Play-Store-Rezension bringt es auf den Punkt: „a bit confusing if you are not from economics/accounting background“. [S2]
- **Report-Zoo:** Der Nutzer muss wissen, welcher Report welche Frage beantwortet. Die App bietet viele richtige Ansichten, aber keine Führung.
- **Visuelle Dichte:** Der Balance-Sheet-Screenshot zeigt zwei Zahlenspalten, Prozentanteile, Pfeile, Gruppen und Konten gleichzeitig. Das ist informativ, aber eine Zahlenwand. [S7]
- **Monatsansicht ist tabellarisch:** Der Kalender ist der beste monatliche Einstieg, aber er ist in vier Tabs zerlegt (Net Earnings, Balance Sheet, Transactions, Reminders). Ein einzelner „Was ist letzten Monat passiert?“-Erzählfluss fehlt. [S11]

### 4.3 Performance

- Der Entwickler schrieb bereits 2017, dass ab 20.000 Buchungen die Berechnungen spürbar werden und Tab-Wechsel beeinflussen; damals wurde Parallelverarbeitung eingeführt. [S30]
- 2026 berichten Nutzer bei 30.000+ Buchungen von 15–20 s pro neuer Buchung, bis zu 1 Minute pro Edit und nicht ladenden Listen. [S19], [S2]
- Eine Rezension nennt „delays when viewing reports“ nach dem v13-Update. [S2]
- v13.1 bewarb „Transactions save instantly“ — ein Indikator dafür, dass Speichern vorher nicht instant war. [S16]

**Interpretation:** Die Report-Tiefe ist Bluecoins’ Burggraben, aber sie kollidiert mit der Performance-Erfahrung genau der Nutzer, die viele Jahre Daten angesammelt haben. Saldovos Ziel „50k Buchungen, Monatsreport <300 ms“ ist damit nicht nur eine technische Zahl, sondern ein Wettbewerbsversprechen.

### 4.4 Chancen für Saldovo

- **Ein Monatsrückblick statt Report-Katalog:** Eine einzige, geführte Seite für den letzten abgeschlossenen Monat: Cashflow → Kategorien vs. Vormonat → Budget vs. Ist → Vermögensentwicklung + automatische Prognose → 12-Monats-Trend.
- **Alltagssprache statt Accounting:** „Was ist übrig?“ statt „Net Earnings“; „Wo ist mein Geld geblieben?“ statt „Balance Sheet“.
- **Drill-down als Selbstverständlichkeit:** Jede Kategorie, jeder Budgetposten und jede Kennzahl öffnet die gefilterte Buchungsliste. Das hat Bluecoins vorbildlich gelöst; Saldovo sollte es übernehmen, ohne den Report-Zoo.
- **Prognose ohne Paywall und ohne manuellen Input:** Bluecoins’ Future Projection ist Premium und braucht geplante/zukünftige Buchungen. Saldovos Scope verlangt eine automatische Prognose ohne manuellen Input — das ist ein direkter Vorteil.

---

## 5. Budgets

**Modell:** Budgets sind pro Kategorie oder Kategorie-Gruppe. Jedes Budget hat einen Betrag und einen Zyklus. Es gibt elf Zyklen: täglich, wöchentlich, alle 2 Wochen, alle 4 Wochen, halbmonatlich, monatlich, monatlich-custom (pro Kalendermonat unterschiedlich), alle 2 Monate, quartalsweise, halbjährlich, jährlich. [S6]

**Umrechnung:** Bluecoins rechnet Zyklen mit festen Umrechnungsfaktoren in den gewählten Berichtszeitraum um (52 Wochen, 12 Monate, 4 Quartale, 365 Tage). Ein Monat ist damit immer 1/12 eines Jahres, unabhängig von der tatsächlichen Monatslänge. [S6]

**Kein Rollover:** Budgets sind ausdrücklich keine Envelope-Budgets. Ungenutztes oder überschrittenes Budget wird nicht in den nächsten Zeitraum übertragen. Bluecoins nennt sich selbst „reporting budgeter, not an envelope app“. [S6]

**Report:** Chart-Tab (Pie) und Table-Tab (Budget, Ist, Prozent, Fortschrittsbalken mit TODAY-Marker). Zeilen sind antippbar und öffnen die passenden Buchungen. Filter und Custom-Datumsbereich sind möglich; Export ist Premium. [S6]

**Setup-Ort:** Budgets werden in der Kategorien-Liste eingerichtet, nicht in einem separaten Budget-Bereich. Das ist logisch, aber nicht selbsterklärend. [S6]

**Stärken:** Flexibilität für unregelmäßige Einkommen/Zahlungsrhythmen; transparente No-Rollover-Entscheidung; guter Budget-vs-Ist-Report mit Drill-down.

**Schwächen:** Elf Zyklen plus Umrechnungslogik sind kognitiv teuer; „Monatlich-custom“ ist ein Power-Feature, das die meisten nicht brauchen; Setup ist versteckt; No-Rollover überrascht Nutzer von Envelope-Budgets.

**Interpretation für Saldovo:** Die geplante einfache Monatsbudgetierung (eine Kategorie, ein Monatsbetrag, kein Rollover) ist keine abgespeckte Kopie, sondern die bewusste Gegenposition. Saldovo sollte **nicht** die Zyklus-Umrechnung erben. Im Monatsrückblick reicht: Budget, Ist, verbleibend, Vormonat. Keine Ampel, keine Hochrechnung auf der Startseite — das ist ohnehin so entschieden.

---

## 6. Konten, Kontotypen und Umbuchungen

### 6.1 Kontenmodell

Bluecoins hat drei Ebenen: **Account → Account Type → Account Group**. Die Account Group ist entweder **Assets** oder **Liabilities**; daraus entsteht die Bilanz. [S5]

- **Neun Asset-Typen:** Bank, Cash, Investments, Receivables, Properties, Other Assets, Foreign Assets, CryptoCurrencies, Virtual Accounts.
- **Sechs Liability-Typen:** Credit Card, Loans, Mortgages, Payables, Other Liabilities, Foreign Liabilities.
- **„No Account“:** ein Systemtyp außerhalb der Bilanz für Geld ohne Konto.
- **Default-Konten beim Setup:** Checking, Savings (Bank), Wallet (Cash), Credit Card (Credit Card), House Mortgage (Mortgages). [S5]

Jedes Konto hat Name, Typ, Währung mit eigenem Umrechnungskurs, Anfangsbestand. Konten können als Favorit markiert oder aus Pickern ausgeblendet werden. Es gibt **keine Parent/Child-Beziehung** zwischen Konten. [S5]

**Credit Cards** sind der einzige Typ mit echtem Sonderverhalten: Statement-Zyklus mit Cutoff- und Due-Day, Limit, „Not billed yet“, Ratenzahlungen, Statement-Report und Erinnerungen. [S5]

### 6.2 Umbuchungen

- Transfer ist ein eigener Transaktionstyp mit From-Account, To-Account und optionaler Transfer-Gebühr. [S3]
- Ein Transfer zählt nie als Einnahme oder Ausgabe und verändert das Nettovermögen nicht. [S3]
- Die aktuelle Doku beschreibt einen Transfer als **eine** Buchung; die alte Doku sagt, beim Speichern würden **zwei Zeilen** erzeugt. Das ist ein Dokumentationswiderspruch, kein Beleg für ein bestimmtes Datenmodell. [S3], [S36]
- Nutzer wünschen sich „split transfers“; laut Review fehlen sie. [S2], Review Kyle Gailey, Mai 2026

### 6.3 Bewertung

**Stärken:** Accounting-Korrektheit, echte Bilanz, Kreditkarten-Tiefe, Multi-Währung, klare Assets/Liabilities-Trennung. Für Power-User und Quicken-Umsteiger ist das ein echtes Argument.

**Schwächen:** Neun plus sechs Typen sind für ein persönliches Haushaltsbuch zu viel. Die Default-Konten inkl. „House Mortgage“ erzeugen bei Neueinsteigern unnötige Fragen. „Virtual Accounts“ klingen nach Unterkonten, sind aber keine. Und die Transfer-Doku ist inkonsistent.

**Interpretation für Saldovo:** Die Entscheidung „nur asset/liability, keine Untertypen, freie Namen, Verbindlichkeiten negativ“ ist richtig. Wichtig ist, die Semantik im Onboarding **einmal** zu erklären: Ein Verbindlichkeitskonto ist negativ, weil es Schulden darstellt; eine Umbuchung verändert das Nettovermögen nicht. Bluecoins zeigt, dass Accounting-Tiefe ohne Erklärung schnell nach Arbeit aussieht.

---

## 7. CSV-Import

### 7.1 Funktionsumfang

Bluecoins importiert **CSV und QIF** unter „Settings → Data Management“. [S14], [S35]

**CSV-Templates:**

- **Standard (12 Spalten):** Type, Date, Item/Payee, Amount, Category Type, Category, Account Type, Account, Notes, Label, Status, Split.
- **Advanced (14 Spalten):** zusätzlich Currency und Conversion Rate.
- Jeweils mit oder ohne Zeit in der Datumsspalte; die Template-Erkennung läuft über die Spaltenzahl. [S14]

**Optionen:**

- Datei-Encoding.
- Datumsformat (automatische Erkennung oder festes Muster).
- „Ignore amount sign“ ist standardmäßig **an**: Ausgaben werden negativ, Einnahmen positiv importiert, unabhängig vom Vorzeichen in der Datei. Ausschalten erlaubt Refunds/Reversals mit eigenem Vorzeichen. [S14]

**Transfers:** Zwei aufeinanderfolgende Zeilen, Sender negativ, Empfänger positiv; der Importer paart sie zu einem Transfer. Fehlt die zweite Zeile, wird die Zeile als normale Buchung importiert. [S14]

**Splits:** Aufeinanderfolgende Zeilen mit `s` in der Split-Spalte werden zu einem Split zusammengefasst; ein neuer Split beginnt, wenn sich Item/Payee ändert. [S14]

**Fehlerbehandlung:** Pro Zeile, nicht alles-oder-nichts. Erfolgreiche Zeilen werden gespeichert; die App meldet Fehlerzähler und -arten (falsches Datum, unbekannter Account Type/Account/Category, ungültiger Betrag, unbekannte Währung, fehlgeschlagenes Transfer-Pairing). [S14]

### 7.2 Bewertung

**Stärken:** Das ist ein ausgereifter Migrationspfad. Die Per-Zeilen-Fehler sind nutzerfreundlich; Templates senken die Einstiegshürde; Transfers und Splits werden berücksichtigt; Encoding und Datumsformat sind alltagstauglich. Für Bluecoins ist der Import ein Retention-Moat: Wer 30 Jahre Quicken-Historie importiert hat, wechselt nicht mehr leicht. [S19]

**Schwächen:** Fixe Templates statt freier Spaltenzuordnung; QIF ist Legacy; ein Teilimport kann bei einem erneuten Lauf Duplikate erzeugen, wenn keine Idempotenz-/Duplikaterkennung dokumentiert ist. [S14]

**Interpretation für Saldovo:** CSV-Import ist kein „nice to have“, sondern der Acquisition-Funnel für unzufriedene Bluecoins-Nutzer. Saldovo sollte den Bluecoins-Standard als **Floor** nehmen:

- herunterladbares Template,
- Vorschau der ersten Zeilen,
- Encoding- und Datumsformat-Erkennung,
- Per-Zeilen-Fehler mit Zeilennummer,
- Transfer-Paare,
- klare Summary (importiert / übersprungen / Fehler),
- Entscheidung „Teilimport vs. alles-oder-nichts“,
- Schutz vor Duplikaten bei Wiederholung.

Damit kann Saldovo Nutzer gewinnen, die ihre Historie nicht aufgeben wollen — genau der Switch-Cost, der Bluecoins sonst schützt.

---

## 8. Häufige Beschwerden

### 8.1 Überblick

| Cluster | Symptom | Evidenz | Relevanz für Saldovo |
|---|---|---|---|
| UX / v13-Rebuild | Viele Taps, Scrollen, Read-only-Zwischenschritt, verlorene halbfertige Eingaben | [S19], [S2] | Hoch |
| Performance | 30k+ Buchungen: 15–20 s Add, 1 min Edit, Listen laden nicht; Report-Verzögerungen | [S19], [S2], [S30] | Hoch |
| Datenintegrität | Salden driften, Vorzeichen flip, Splits sortieren sich um, Widgets zeigen falsche Beträge | [S19], [S2] | Existenziell |
| Sync | Last-write-wins, Ein-Weg-Sync, Family-Sharing bricht, v12/v13 inkompatibel | [S19], [S20], [S33] | Out of scope, aber Positionierung |
| Premium / Ads | Ads im Free-Tier; Export/Projektion/Sync/Auto-Log paywalled; Lizenz an Google-Konto gebunden | [S15], [S19], [S34] | Trust |
| Telemetrie | Play sagt „No data collected“, Datenschutzseite nennt Firebase Analytics/Crashlytics | [S2], [S18] | Trust |
| iOS | Bugs, fehlende Updates, schlechtere Parity | [S32], [S19] | Out of scope |

### 8.2 UX und v13-Rebuild

Der Rebuild vom 1. Juni 2026 [S17] sollte „faster, more modern“ sein, wurde aber für langjährige Nutzer zum Bruch:

- „New UI is very clunky… it was so much easier to enter transactions in the old one.“ [S19]
- „Many touches and scrolls“ statt einer Gewohnheit; bei einer App, die mehrmals täglich benutzt wird, ist jeder Extra-Tap eine Steuer auf das Kernverhalten. [S19]
- Read-only-Ansicht: bestehende Buchungen brauchen einen zusätzlichen „Edit“-Tap. [S3]
- App-Wechsel (z. B. zur Banking-App, um den Betrag zu prüfen) setzt die App laut Nutzerberichten auf den Home-Screen zurück und verwirft die halbfertige Eingabe. [S19]
- Tastatur springt, Back-Button versteckt sie nicht, Splits ordnen sich um, Beträge flippen das Vorzeichen. [S2], [S19]

**Interpretation:** Das sind keine „nice-to-have“-Politurprobleme. Sie treffen den Moment, in dem die App jeden Tag benutzt wird. Saldovo sollte den Erfassungsmoment als **kritische Strecke** behandeln: kein Screen-Wechsel, kein Zustandsverlust, keine optionale Zwischenansicht.

### 8.3 Performance

- 30.000+ Buchungen: 15–20 s pro neuer Buchung, bis zu 1 Minute pro Edit, Listen laden nicht. [S19]
- Report-Aufrufe verzögern sich. [S2]
- Schon 2017 schrieb der Entwickler, dass ab 20.000 Buchungen die App spürbar langsamer wird. [S30]
- Ein unabhängiger 16-App-Vergleich (April 2025, v12.9) nennt Bluecoins „启动异常缓慢“ (Start ungewöhnlich langsam) und „广告很多“ (viele Ads). [S24]
- v13.1 bewarb „Transactions save instantly“, was auf vorherige Speicherverzögerungen hindeutet. [S16]

**Interpretation:** Bluecoins hat ein Skalierungsproblem, das mit der Dauer der Nutzung wächst. Das ist besonders bitter, weil die treuesten Nutzer die größten Historien haben. Saldovo kann hier mit einer harten Performance-Disziplin und einem 50k-Benchmark differenzieren — aber nur, wenn es den Benchmark wirklich besteht.

### 8.4 Bugs und Datenvertrauen

Die schwersten Berichte betreffen nicht die UI, sondern die Zahlen:

- Laufende Salden „gehen haywire“, Transfers zeigen identische Restbeträge, das Ändern einer Notiz verändert den Kontostand. [S19]
- Beträge flippen von negativ zu positiv, Splits sortieren sich um, Widgets zeigen falsche Beträge. [S2], Dave Steinberg, September 2026
- Backup-Inkompatibilität zwischen v12 und v13; ein Rollback ist praktisch nicht möglich. [S19]

**Interpretation:** Für eine Finanz-App ist ein falscher Saldo existenziell. Nutzer beginnen, „falsche Transaktionen“ einzugeben, um den Saldo zu erzwingen — dann ist das Vertrauen weg. Saldovo muss Datenintegrität als **Feature** behandeln: Invarianten, Tests für Edit/Delete/Transfer/Undo/Import, sichtbare Konsistenz zwischen Anfangsbestand, Buchungen und Saldo.

### 8.5 Sync

Bluecoins’ „Online Sync“ ist im Kern ein **Datei-Backup mit Zeitstempel-Vergleich**, kein Datensatz-Merge:

- Die alte Sync-Doku beschreibt: Wenn die lokale Datei neuer ist, wird sie hochgeladen; wenn die Cloud-Datei neuer ist, wird gefragt, ob lokale Daten ersetzt oder Cloud-Daten überschrieben werden. [S33]
- Die aktuelle Doku sagt, Sync laufe beim Öffnen, Schließen und bei Transaktionsänderungen; Restore ersetzt lokale Daten. [S34]
- Nutzer berichten von Ein-Weg-Sync und Überschreiben: „each time you are saving your changes, you override everything the other device had on it.“ [S19]
- Ein Google-Drive-Forum-Thread beschreibt genau das: Änderungen der Frau kommen an, Änderungen des Mannes nicht; Backup/Restore funktioniert, Sync nicht. [S20]
- Ein Reddit-Nutzer nennt Multi-Device-Nutzung „mehr ein Hack als offiziell“. [S22]

**Interpretation:** Bluecoins vermarktet Family-Sharing, aber die Architektur ist dafür nicht gebaut. Saldovo hat Sync bewusst außerhalb des Scope — das ist ehrlicher, solange Saldovo **nicht** „sync-ready“ als Sync verkauft. Die Datenmodell-Vorbereitung (UUIDs, updated_at, Soft Deletes) ist interne Zukunftssicherheit, kein Nutzenversprechen für v1.

### 8.6 Premium, Ads und Lizenz

- Free-Tier zeigt AdMob-Banner und Medium-Rectangle-Ads; Premium entfernt sie. [S15], [S18]
- Premium ist ein Einmalkauf und wird von Nutzern ausdrücklich gelobt — kein Abo. [S19]
- Premium schaltet frei: Report-Export (PDF/Excel/HTML/Druck), Advanced Charts, Future Projection, Premium-Themes, Online Sync, Push-/SMS-Auto-Log, mehr Favoriten-Konten. [S15]
- Die Lizenz ist an das Google-Play-Konto gebunden; ein zweites Konto oder Gerät kann Premium „verlieren“. [S34], [S19]
- Nutzer berichten, dass Premium nach einem Kontowechsel oder einer Neuinstallation plötzlich weg war. [S19]

**Interpretation:** Das Einmalkauf-Modell ist ein Sympathieträger, aber die Umsetzung erzeugt Misstrauen: Ads im Free-Tier, Paywalls auf Datenexport und Projektion, Lizenz an ein Konto gebunden. Saldovo kann mit „kein Premium, keine Ads, keine Paywall, keine Kontobindung“ einen klaren Trust-Vorteil besetzen.

### 8.7 Telemetrie-Widerspruch

- Play-Store-Datensicherheit: „No data collected“. [S2]
- Bereits 2019 diskutierte die Community Firebase Analytics; der Entwickler bestätigte damals, dass Firebase für Crash-/Usability-Messung genutzt wird. [S21]
- Bluecoins-Datenschutzseite: „We use Google Firebase Analytics and Firebase Crashlytics… Firebase Analytics collects anonymized, aggregate usage data such as app launches, screen views, and device/platform metadata, along with app-level properties like your chosen currency, language, theme, and whether you are a premium user.“ [S18]

**Unsicher:** Das ist ein Widerspruch, der sich aus den öffentlichen Quellen nicht auflösen lässt. Möglich sind unterschiedliche Definitionen von „collection“ (z. B. „nicht personenbezogen“ vs. „nicht erhoben“) oder ein veralteter Store-Eintrag. Für Saldovo ist die Lehre unabhängig davon: **Keine Telemetrie** muss tatsächlich stimmen und auf der Datenschutzseite genauso stehen wie im Store.

### 8.8 iOS (nur als Kontext)

Bluecoins für iOS hat 3,8/79 Ratings und zahlreiche Beschwerden über Bugs, fehlende Updates, Sync-Ausfälle und schlechtere Feature-Parität. [S32], [S19]. Saldovo ist Android-only; das ist kein direkter Wettbewerbsvergleich, aber ein Warnsignal: Cross-Platform-Parität ist teuer und kann die Kernqualität verwässern.

---

## 9. Wettbewerbsmatrix: Bluecoins vs. Saldovo (geplant)

| Dimension | Bluecoins | Saldovo (geplant) | Konsequenz |
|---|---|---|---|
| Erfassung | Vollformular mit vielen optionalen Feldern; Defaults konfigurierbar | Betrag-first, System-NumPad, minimale sichtbare Felder, Defaults automatisch | Saldovo gewinnt den Alltag |
| Navigation | Bis zu 8 Tabs + Drawer + Card-Wall; konfigurierbar | 3 feste Tabs + zentraler FAB | Saldovo ist ruhiger und verlässlicher |
| Reports | Report-Katalog, drill-down, accounting-lastig | Ein Monatsrückblick + 12-Monats-Trend | Saldovo ist verständlicher |
| Budgets | 11 Zyklen, Custom-Monate, kein Rollover | Monatlich pro Kategorie, kein Rollover | Saldovo ist einfacher |
| Konten | 9 Asset-/6 Liability-Typen, Gruppen, Default-Konten | Nur Asset/Liability, freie Namen, Verbindlichkeiten negativ | Saldovo ist schlanker |
| Import | CSV/QIF, Templates, Per-Zeilen-Fehler | CSV, Design offen | Bluecoins ist der Floor |
| Sync | Backup-basiert, Last-write-wins | Kein Sync (ehrlich) | Saldovo verspricht nichts Falsches |
| Premium | Ads + Paywalls + Kontobindung | Kein Premium, keine Ads | Saldovo Trust |
| Telemetrie | Firebase Analytics/Crashlytics (laut Datenschutzseite) | Keine Telemetrie | Saldovo Privacy |
| Performance | 30k+ problematisch | 50k-Ziel, harte Gates | Saldovo muss liefern |

---

## 10. Implikationen für Saldovo

**1. Betrag-first radikal umsetzen, nicht nur metaphorisch.**
Das Formular öffnet mit fokussiertem Betrag und System-NumPad; Expense ist vorausgewählt; Datum ist heute; letztes Konto und letzte Kategorie sind vorbelegt; die Bezeichnung ist optional und kann beim Speichern einen Default bekommen. Split, Labels, Status, Anhang, Schedule und Währung sind in v1 ohnehin out of scope und dürfen die Fläche nicht verwässern.
**Spec-Konsequenz:** Eine Standardausgabe ist in ≤3 Taps erfasst; Speichern <100 ms. Pflichtentscheidung ist nur der Betrag; die Kategorie kommt mit Default.

**2. Defaults ohne Setup.**
Bluecoins’ „Zwei-Tap-Job“ existiert nur, wenn man „Settings → Transaction Setup“ findet und konfiguriert. Saldovo sollte die Defaults automatisch aus dem Verhalten ableiten: letztes Konto, letzte Kategorie, häufige Bezeichnungen. Onboarding fragt nur das Nötigste (erstes Konto, optional Standardkategorie).
**Spec-Konsequenz:** Frische Installation → erste Ausgabe in <10 s, ohne die Settings zu öffnen. Keine Erfassungs-Settings in v1.

**3. Undo statt Trash und kein Read-only-Zwischenschritt.**
Bluecoins’ Trash ist ein Undo-Ersatz, aber kein sofortiges Undo; die Read-only-Ansicht kostet bei jeder Korrektur einen Tap. Saldovo sollte nach Speichern und Löschen eine Undo-Snackbar zeigen, die den exakten Zustand wiederherstellt. Bestehende Buchungen öffnen direkt editierbar (oder Read-only nur als spätere Option).
**Spec-Konsequenz:** Speichern → Undo innerhalb von 5 s stellt die Buchung exakt wieder her; Löschen → Undo ebenso; Korrektur einer Buchung in ≤2 Taps.

**4. 3 Tabs + FAB als Produktversprechen verteidigen.**
Keine konfigurierbaren Tabs, keine Card-Wall, kein App-Drawer in v1. Start / Buchungen / Auswertungen, zentraler FAB, Konten/Kategorien/Budgets an einer klaren „Mehr“-Stelle. Die Navigation ist Teil der Positionierung, nicht nur eine UI-Entscheidung.
**Spec-Konsequenz:** Jedes Kernziel ist in ≤2 Taps ab Home erreichbar; keine horizontal versteckten Tabs; keine Einstellung, die die IA umbaut.

**5. Monatsrückblick als eine geführte Geschichte, nicht als Report-Katalog.**
Ein Scroll für den letzten abgeschlossenen Monat: Cashflow → Kategorien vs. Vormonat → Budget vs. Ist → Vermögensentwicklung + automatische Prognose → 12-Monats-Trend. Begriffe werden inline erklärt; jede Zahl öffnet die gefilterte Buchungsliste. Die Prognose ist kostenlos und braucht keinen manuellen Input.
**Spec-Konsequenz:** Ein Erstnutzer kann nach einem Screen erklären, „was letzten Monat passiert ist“; Monatsreport <300 ms bei 50k Buchungen; jede Kennzahl ist drill-down-fähig.

**6. Budgets bewusst einfach halten.**
Ein Monatsbetrag pro Kategorie, kein Rollover, keine Zyklen, keine Custom-Monate. Anzeige: Budget, Ist, verbleibend, Vormonat. Keine Ampel und keine Hochrechnung auf der Startseite; die Momentaufnahme bleibt ruhig.
**Spec-Konsequenz:** Budget-Setup in ≤2 Taps pro Kategorie; der Monatsrückblick zeigt nur die vier genannten Werte; keine Umrechnungslogik.

**7. Konten auf Asset/Liability reduzieren und das Onboarding entrümpeln.**
Keine neun Asset- und sechs Liability-Typen, keine vorangelegte „House Mortgage“, keine „Virtual Accounts“. Ein Konto wird im Onboarding angelegt; weitere Konten sind optional. Verbindlichkeiten werden negativ geführt und einmal klar erklärt. Umbuchung ist eine Buchung, kein Gebühren-/Split-Konstrukt.
**Spec-Konsequenz:** Frische Installation hat keine irrelevanten Konten; ein Transfer verändert beide Salden korrekt und das Nettovermögen nicht; Verbindlichkeitssaldo ist intuitiv negativ.

**8. CSV-Import als Migrationsprodukt behandeln.**
Bluecoins’ Import ist der Floor: Template, Vorschau, Encoding-/Datumsformat-Erkennung, Per-Zeilen-Fehler mit Zeilennummer, Transfer-Paare, Ignore-Sign-Option, klare Summary. Saldovo sollte zusätzlich über Partial-Import vs. All-or-nothing entscheiden und einen erneuten Lauf gegen Duplikate absichern.
**Spec-Konsequenz:** Ein 5.000-Zeilen-Bluecoins-Export lässt sich importieren, ohne dass eine Zeile still verloren geht; die Summary nennt importiert/übersprungen/Fehler; ein Wiederholungslauf dupliziert nicht (oder warnt sichtbar).

**9. Datenintegrität und Performance als Release-Gates.**
Bluecoins’ Balance-Drift und die 30k-Slowdowns sind die wichtigste Warnung. Saldovo sollte Invarianten testen (Anfangsbestand + Buchungen = Saldo; Transfer erzeugt keine Doppelzählung; Edit/Delete/Undo/Import bleibt konsistent) und den 50k-Benchmark als Gate definieren, bevor UI-Politur beginnt.
**Spec-Konsequenz:** Automatisierte Tests für Edit/Delete/Transfer/Undo/Import; 50k-Seed-Benchmark: Speichern <100 ms, Liste 60 fps, Monatsreport <300 ms, Cold Start <2 s. Kein v13-artiger Rewrite ohne diese Gates.

**10. Trust-Positionierung: keine Ads, keine Telemetrie, kein Premium, kein vorgetäuschter Sync.**
Bluecoins hat Ads, Firebase Analytics/Crashlytics, Paywalls auf Export/Projektion/Sync und eine an das Google-Konto gebundene Lizenz. Saldovo kann mit GPL-3.0, lokaler Datenhaltung, kostenlosem verschlüsseltem Backup und ohne Netzwerkzugriff für den Kern ein glaubwürdiges Gegenmodell sein. „Sync-ready“ bleibt ein internes Datenmodell, kein Nutzenversprechen.
**Spec-Konsequenz:** Kern-App funktioniert ohne Netzwerk; Datenschutzseite und tatsächliches Verhalten stimmen überein; Backup/Restore ist frei und verschlüsselt; keine Premium-/Ads-Codepfade in v1.

---

## 11. Unsicherheiten und Widersprüche

1. **Play-Store-Rating:** Je nach Region/Cache 4,3 (ca. 41k Reviews) vs. 4,7 (ca. 39,5k) vs. 4,5 (ca. 40k). Die genaue aktuelle Zahl ist nicht stabil belegbar; die Tendenz „solide, aber polarisiert“ ist belegt. [S2]
2. **Fokusreihenfolge im Add-Formular:** Der Screenshot zeigt den Betrag mit Fokusrahmen, aber der Titel steht darüber. Ob der Betrag beim Öffnen automatisch fokussiert wird, ist nicht dokumentiert. [S3]
3. **„Zwei-Tap-Job“:** Offizielle Doku vs. Nutzerberichte „many touches“. Beides kann gleichzeitig stimmen: nach Konfiguration schnell, out-of-the-box oder nach v13 langsam. [S4], [S19]
4. **Transfer-Darstellung:** Aktuelle Doku „eine Transaktion“, alte Doku „zwei Zeilen“. Das tatsächliche v13-Datenmodell ist aus öffentlichen Quellen nicht eindeutig. [S3], [S36]
5. **Budget und Premium:** Eine Nutzerrezension behauptet, zusätzliche Budgetkategorien bräuchten Premium; die offizielle Premium-Seite listet Budgets nicht als Premium-Feature. Ungeklärt. [S2], [S15]
6. **Performance-Zahlen:** 15–20 s/1 min sind Einzelberichte, keine Messung. Der 20k-Hinweis von 2017 ist eine Entwickler-Selbstauskunft. [S19], [S30]
7. **Review-Aggregator:** inapp.pro analysiert 500 Reviews und zitiert teils paraphrasiert; die Muster sind plausibel, die exakten Formulierungen nicht immer wörtlich. [S19]
8. **iOS:** Die iOS-Kritik ist für Saldovo (Android-only) nur Kontext; sie darf nicht als Android-Evidenz verwendet werden. [S32]
9. **Preis:** 15,99 USD (iOS) und 6,49 EUR (Android, EU-Vergleich) sind Momentaufnahmen; Bluecoins preist regional und mit Promotionen unterschiedlich. [S25], [S26]
10. **Telemetrie:** Play „No data collected“ vs. Datenschutzseite Firebase Analytics/Crashlytics. Der Widerspruch ist nicht auflösbar; als Trust-Risiko markiert. [S2], [S18]
11. **YouTube:** Die gefundenen Videos sind überwiegend Tutorials/Feature-Touren; belastbare Messungen zu Schrittzahlen oder Latenz liefern sie nicht. [S28], [S29]

---

## 12. Quellen

### Primärquellen (Bluecoins)

- [S1] Bluecoins-Website: https://www.bluecoinsapp.com/
- [S2] Google-Play-Listing: https://play.google.com/store/apps/details?id=com.rammigsoftware.bluecoins
- [S3] Guide „Transactions“: https://www.bluecoinsapp.com/guide/transactions/
- [S4] Settings „Transaction“: https://www.bluecoinsapp.com/settings/transaction/
- [S5] Guide „Accounts“: https://www.bluecoinsapp.com/guide/accounts/
- [S6] Guide „Budgets“: https://www.bluecoinsapp.com/guide/budget/
- [S7] Guide „Balance sheet and net worth“: https://www.bluecoinsapp.com/guide/balance-sheet/
- [S8] Guide „Timeline reports“: https://www.bluecoinsapp.com/guide/timeline-reports/
- [S9] Guide „Cash flow“: https://www.bluecoinsapp.com/guide/cashflow/
- [S10] Guide „Net earnings“: https://www.bluecoinsapp.com/guide/net-earnings/
- [S11] Guide „Calendar“: https://www.bluecoinsapp.com/guide/calendar/
- [S12] Guide „Dashboard and home screen“: https://www.bluecoinsapp.com/guide/dashboard/
- [S13] Settings „Tabs“: https://www.bluecoinsapp.com/settings/tabs
- [S14] Guide „Import and export“: https://www.bluecoinsapp.com/guide/import-export/
- [S15] Settings „Premium“: https://www.bluecoinsapp.com/settings/premium/
- [S16] Changelog: https://www.bluecoinsapp.com/changelog/
- [S17] News „Bluecoins v13.0 — a complete rebuild“: https://www.bluecoinsapp.com/news
- [S18] Privacy: https://www.bluecoinsapp.com/privacy
- [S30] Bluecoins-Blog 2017 zu Performance bei 20k Buchungen: https://www.bluecoinsapp.com/multiple-ui-usability-updates-v212
- [S31] Bluecoins-Blog 2018 zur NumPad-Eingabe: https://www.bluecoinsapp.com/new-frequency-options-and-transaction-entry-changes
- [S33] Alte Sync-Anleitung: https://www.bluecoinsapp.com/sync-guide
- [S34] Settings „Online sync“: https://www.bluecoinsapp.com/settings/online-sync
- [S35] Settings „Data“: https://www.bluecoinsapp.com/settings/data
- [S36] Alte Transfer-Doku: https://www.bluecoinsapp.com/transfers/
- [S37] Alte Transactions-Doku: https://www.bluecoinsapp.com/transactions

### Nutzerstimmen, Foren und Review-Analysen

- [S19] inapp.pro, „Bluecoins Finance & Budget reviews — what users love and hate“ (500 Reviews analysiert): https://inapp.pro/en/bluecoins-finance-budget
- [S20] Google-Drive-Community-Thread „Bluecoins sync issue“ (Mai 2026): https://support.google.com/drive/thread/431659813/bluecoins-sync-issue
- [S21] Reddit r/privacy zu Bluecoins-Datenschutz: https://www.reddit.com/r/privacy/comments/cqotpc/ive_been_using_bluecoins_for_personal_finance/
- [S22] Reddit r/MexicoFinanciero zu Bluecoins-Erfahrungen: https://www.reddit.com/r/MexicoFinanciero/comments/1hcn8ml/cu%C3%A1l_es_la_mejor_aplicaci%C3%B3n_que_recomiendan_para
- [S23] Reddit r/androidapps „Bluecoins vs Cashew“: https://www.reddit.com/r/androidapps/comments/1h5n314/bluecoins_vs_cashew_which_is_the_better_expense/
- [S32] Apple App Store: https://apps.apple.com/us/app/bluecoins-finance-budget/id1590297575

### Vergleiche, Fachpresse und Videos

- [S24] sspai, „16 款安卓个人记账 APP 大横评“ (April 2025, v12.9): https://pwa.sspai.com/post/98549
- [S25] Freenance, „9 Best Expense Tracker Apps in Europe (2026 Test)“: https://freenance.io/comparisons/best-expense-tracker-apps-europe-2026
- [S26] Bilt, „Bluecoins Review: Budget Tracker Pricing and Alternatives“: https://bilt.me/apps/bluecoins
- [S27] Expanager, „10 Best Budget Apps for Android in 2026“: https://www.expanager.in/guides/best-budget-apps-android
- [S28] YouTube, „Bluecoins App Review 2026 – Is Bluecoins Premium Worth It?“: https://www.youtube.com/watch?v=hdyF3iBrO_s
- [S29] YouTube, „Bluecoins: Honest Review and User Experience“: https://www.youtube.com/watch?v=LmNmnmUs15g

*Alle Quellen abgerufen am 6. Dezember 2026. Store-Listings, Preise und Ratings sind Momentaufnahmen und können sich regional unterscheiden.*

# 04: Kontenverwaltung, Archivierung & Saldenabgleich

**What to build:** Die vollständige Kontenverwaltung und das Kontodetail mit Sortierung, Archivierung und Wiederherstellung, IBAN-Pflege, Saldenabgleich sowie die eingeschränkte Bearbeitung von Saldenkorrekturen. Kontostände bleiben ausschließlich aus dem Ledger berechnet.

**Blocked by:** 03 Onboarding, erste Kontoanlage & Start-Grundgerüst

**Status:** ready-for-agent

- [ ] Die Kontenverwaltung ist unter Mehr → Verwalten → Konten erreichbar und gliedert sich in Vermögen, Verbindlichkeiten und Archiviert; aktive Konten folgen `sort_order`, archivierte stehen alphabetisch.
- [ ] Innerhalb einer aktiven Typgruppe sind Konten per Drag-and-drop sortierbar; der Overflow bietet als Accessibility-Alternative „Nach oben verschieben“ und „Nach unten verschieben“ mit Ansage und deaktivierten Rändern; zwischen Typgruppen wird nicht verschoben.
- [ ] Die Kontenzeile zeigt Icon, Name, Typ, signierten Saldo und bei Bedarf das Badge „Archiviert“; „+“ legt an, Tippen öffnet das Kontodetail.
- [ ] Empty States, Skeleton und Fehlerzustände sind umgesetzt: keine Konten vollflächig mit CTA, nur archivierte Konten mit kompaktem Hinweis, Ladefehler mit Retry, Fehler bei Archivieren/Wiederherstellen als Inline-Banner bei erhaltener Zeile.
- [ ] Bearbeiten ändert Name, Icon und IBAN; der Typ ist read-only. Name- und IBAN-Eindeutigkeit gelten über alle Konten inklusive archivierter, Speicherfehler lassen Eingaben stehen und bieten Retry.
- [ ] Das Kontodetail zeigt Icon, Name, Typ, großen signierten Kontostand und ggf. das Archiviert-Badge, die Aktion „Saldo abgleichen“ nur bei aktiven Konten sowie im Overflow Bearbeiten, Archivieren oder Wiederherstellen.
- [ ] Archivieren ist bei jedem Saldo erlaubt; bei Saldo ungleich 0 warnt ein Bestätigungsdialog über die Folgen. Archivierte Konten sind aus Startseiten-Aktivliste, Erfassungs-/Umbuchungspickern, CSV-Zielen und neuen Regeln ausgeschlossen, bleiben aber in Listen und Reports markiert sichtbar und zählen weiter zum Nettovermögen und zu laufenden Kontoständen.
- [ ] Ein archiviertes Konto ist finanziell read-only (keine neuen Buchungen, kein Saldenabgleich, Adjustments gesperrt); Name, Icon und IBAN bleiben editierbar. Wiederherstellen setzt es an seine alte Sortierposition zurück.
- [ ] Das Saldenabgleich-Sheet zeigt den berechneten Kontostand am Ende des gewählten Tages (bei heute bis jetzt), erlaubt die Eingabe des tatsächlichen signierten Saldos mit ±-Umschalter, Datum mit Vergangenheit und gesperrter Zukunft sowie die Vorschau der Differenz.
- [ ] Bei Differenz 0 entsteht keine Buchung und das Sheet schließt mit Hinweis „Keine Differenz“; bei Differenz ungleich 0 entsteht eine Adjustment-Buchung mit Titel „Saldenabgleich“, signierter Differenz, `occurred_at` aus dem gewählten Datum (heute aktuelle Uhrzeit, Vergangenheit 23:59), ohne Kategorie oder Empfänger; danach Snackbar „Saldenkorrektur gebucht“ mit Aktion „Bearbeiten“ und ohne Undo.
- [ ] Mehrere Abgleiche pro Tag sind erlaubt und erzeugen jeweils eine eigene Korrektur; Adjustments beeinflussen nur Kontostand, Nettovermögen, Vermögensdelta und Monatsbericht-Saldenkorrekturen, nicht Cashflow, Ausgaben, Einnahmen oder Budgets.
- [ ] Adjustments (inklusive Anfangsbestand) sind editierbar in Betrag (signiert, ungleich 0), Datum (nicht in Zukunft) und Notiz; Titel, Typ und Konto sind fest, Kategorie und Empfänger bleiben leer, Löschen und Undo sind nicht möglich. Auf archivierten Konten sind sie gesperrt.
- [ ] Das Kontodetail listet die Buchungen des Kontos nach Monat gruppiert mit Pagination und Empty States; Adjustments öffnen den eingeschränkten Editor, normale Buchungen werden mit dem Buchungslisten-Ticket angebunden.
- [ ] Der laufende Kontostand wird nirgends gespeichert, und Änderungen an Adjustments wirken sofort auf Salden, Reports und Prognoseanker.
- [ ] Repository-, Integrations- und Widget-Tests belegen Abgleichsmathematik, Atomarität, Archivierungswirkungen und Adjustment-Regeln.

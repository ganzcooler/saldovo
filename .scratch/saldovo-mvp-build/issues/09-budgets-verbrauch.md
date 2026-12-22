# 09: Budgets & Verbrauch

**What to build:** Das Budgetmodell mit stehenden Beträgen und versionierter Monatshistorie sowie die Budgetverwaltung: Budgets pro Kategorie anlegen, im laufenden Monat anpassen, löschen und den Netto-Verbrauch korrekt berechnen.

**Blocked by:** 05 Kategorienverwaltung; 06 Betrag-first-Erfassung

**Status:** ready-for-agent

- [ ] Ein Budget ist ein stehender Betrag pro Kategorie mit `effective_month`-Versionen; für einen Monat M gilt die jüngste aktive Version mit `effective_month <= M`, und existiert keine, hat die Kategorie in M kein Budget.
- [ ] Der Budgetverbrauch einer Kategorie in einem Monat ist Ausgaben minus Einnahmen (netto) und schließt Transfers, Saldenkorrekturen und gelöschte Buchungen aus; negative Werte sind erlaubt, und Buchungen ohne Kategorie zählen nicht in Budgets.
- [ ] Differenz ist Budget minus Ist ohne Clamping; Prozent ist kaufmännisch ganzzahlig von der Null weg gerundet und darf negativ sein.
- [ ] Die Verwaltung ist unter Mehr → Verwalten → Budgets erreichbar und hat keinen Monatsselektor; die Liste zeigt Kategorien mit aktivem Budget alphabetisch nach deutschem Namen mit Kategorie, Budget, laufendem Ist, Verbleibend und Prozent.
- [ ] Archivierte Kategorien mit aktivem Budget bleiben sichtbar mit Badge „Archiviert“, ihr Betrag ist editierbar und das Budget löschbar; eine Neuanlage ist nicht möglich.
- [ ] „Budget hinzufügen“ öffnet ein Bottom-Sheet mit Kategorie-Picker (alle aktiven Kategorien ohne aktives Budget) und Betrag (> 0); es gibt weder Mehrfach-/Bulk-Anlage noch prozentuale Sammelanpassung oder „aus Vormonaten übernehmen“.
- [ ] Tippen auf eine Zeile bearbeitet nur den Betrag (> 0), die Kategorie ist fix; eine Änderung aktualisiert die bestehende Version des laufenden Monats oder legt eine neue Version mit `effective_month` des aktuellen lokalen Monats an, ohne vergangene Monate zu verändern und ohne rückwirkende oder zukünftige Änderung.
- [ ] Löschen erfolgt sofort ohne Dialog und ohne Undo, soft-deleted alle aktiven Versionen der Kategorie, entfernt das Budget überall und wird einmal per LiveRegion „Budget gelöscht“ bestätigt; eine Neuanlage derselben Kategorie im selben Monat ist erlaubt und startet eine neue Historie.
- [ ] Über-Budget wird ausschließlich mit den warmen Akzent-Tokens für Text und Balken/Flächen dargestellt, normale Budgets mit Primary-Grün; es gibt keine Ampel, keinen Rollover und keine Hochrechnung. Balken sind zwischen 0 und 100 % gefüllt und bei Über-Budget voll.
- [ ] Empty States und blockierte Zustände sind umgesetzt: keine Budgets vollflächig mit CTA; keine freie Kategorie im Hinzufügen-Sheet mit Inline-Hinweis und deaktiviertem Betrag; keine aktive Kategorie mit Hinweis und Link zur Kategorienverwaltung; Speicher-/Löschfehler mit Banner, Retry und erhaltenen Eingaben beziehungsweise Zeilen.
- [ ] Umbenennen einer Kategorie führt das Budget über die ID mit aktuellem Namen überall; CSV-Import und wiederkehrende Buchungen ändern nur den Verbrauch, nie den Budgetbetrag; alle Versionen sind im Backup enthalten.
- [ ] Unit-, Repository- und Widget-Tests belegen Versionsauflösung, Netto-Verbrauch, Rundung, Soft-Delete und Neuanlage nach Löschen sowie die Query-Indexnutzung.

# 13: Catch-up, Badges & Archiv-Auto-Pause

**What to build:** Der automatische, idempotente Catch-up wiederkehrender Buchungen bei App-Start, Resume und Regel-Save: fällige Vorkommen werden atomar je Regel als normale Buchungen nachgezogen, in der App als „Wiederkehrend“ markiert, durch Tombstones vor Wiedererzeugung geschützt und bei archivierten Referenzen automatisch pausiert.

**Blocked by:** 12 Wiederkehrende Regeln & Wiederholungsmathematik

**Status:** ready-for-agent

- [ ] Catch-up läuft nach `ready` beziehungsweise nach dem Entsperren beim App-Start, bei jedem Resume in den Vordergrund und unmittelbar nach Anlegen oder Bearbeiten einer Regel; es gibt keinen Background-Worker, keine lokale Notification und keine Bestätigungsstufe.
- [ ] Fällig sind alle Vorkommen von `next_due_date` bis einschließlich heute (lokal), begrenzt durch `end_date` inklusiv und chronologisch aufsteigend; es gibt keine künstliche Obergrenze, sodass auch zehn Jahre monatlicher Nachholbedarf möglich sind.
- [ ] Pro Regel werden alle fälligen Inserts sowie die Fortschreibung von `next_due_date` und `last_handled_date` in einer DB-Transaktion ausgeführt; Regeln laufen nacheinander, und parallele Catch-up-Läufe sind serialisiert.
- [ ] Ein bereits vorhandener Termin – aktiv oder soft-deleted – gilt als behandelt und wird übersprungen, während die Regel weiterrückt; der Unique-Index über `(recurring_rule_id, occurrence_date)` schützt über alle Zeilen inklusive Tombstones. Eine gelöschte erzeugte Buchung wird nie neu erzeugt.
- [ ] Scheitert eine Regel unerwartet, wird nur diese Regel zurückgerollt und ihr Pointer bleibt unverändert, sodass der nächste Catch-up sie erneut versucht; technische Details werden ohne Finanzdaten geloggt, andere Regeln laufen weiter.
- [ ] Erzeugte Buchungen sind normale Buchungen mit `recurring_rule_id` und `occurrence_date`, `occurred_at` gleich `occurrence_date` plus `T00:00`, den Inhaltswerten der Regel und voller Teilnahme an Liste, Suche, Filtern, Reports, Budgets, laufenden Kontoständen und Nettovermögen; die manuelle Doppelbuchungswarnung wird nie ausgelöst.
- [ ] Bearbeiten oder Löschen einer erzeugten Buchung verändert die Regel nicht; künftige Vorkommen nutzen weiter die Regelwerte. Löschen ist ein Soft-Delete mit 5-Sekunden-Undo, und der Tombstone verhindert Wiedererzeugung.
- [ ] Erzeugte Buchungen tragen in der Buchungslisten-Zeile und im Detail-Sheet das Badge „Wiederkehrend“ mit Repeat-Icon; das Badge bleibt auch nach Bearbeiten oder Löschen der Regel und der Buchung erhalten. Es gibt keinen Regel-Link, keinen eigenen Filter und keinen eigenen Suchbegriff.
- [ ] Archivieren eines Kontos (Quelle oder Ziel) oder einer Kategorie pausiert betroffene aktive Regeln sofort automatisch; der Archiv-Dialog nennt die Anzahl pausierter Regeln, und der Pausengrund wird als „Pausiert – Konto/Kategorie archiviert“ abgeleitet.
- [ ] Wiederherstellen von Konto oder Kategorie setzt pausierte Regeln nicht automatisch fort; die Regel muss aktiv geprüft und manuell fortgesetzt werden.
- [ ] Bei Start/Resume bleiben Catch-up-Fehler still (Log und nächster Trigger); bei Nutzeraktion oder fortbestehendem Sitzungsfehler erscheint in der Regelverwaltung ein nicht blockierender Inline-Banner „Vorkommen konnten nicht erstellt werden“ mit „Erneut versuchen“, der nach Erfolg verschwindet und idempotent retrybar ist.
- [ ] Backup/Restore umfasst Regeln inklusive pausierter/beendeter/soft-deleted, Pointer und erzeugter Buchungen; nach Restore und `ready` läuft normaler Catch-up. CSV-Import erzeugt keine Regeln oder Verknüpfungen; die Prognose simuliert Regeln nicht.
- [ ] Unit-, Repository- und Integrationstests belegen chronologische Nachziehung, große Rückstände, Atomarität, Serialisierung, Unique-/Tombstone-Schutz, Edit/Skip/Pause/Resume/Beendet, Archiv-Auto-Pause ohne Auto-Resume sowie die E2E-Reise mit vorgestellter Uhr und duplikatfreiem Resume.

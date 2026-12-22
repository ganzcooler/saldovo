# 05: Kategorienverwaltung

**What to build:** Die flache, untypisierte Kategorienverwaltung mit fester Icon- und Farbpalette, Umbenennen, Archivieren und Wiederherstellen. Die beim Onboarding gesäten Kategorien verhalten sich wie normale Kategorien.

**Blocked by:** 03 Onboarding, erste Kontoanlage & Start-Grundgerüst

**Status:** ready-for-agent

- [ ] Die Kategorienverwaltung ist unter Mehr → Verwalten → Kategorien erreichbar und zeigt die Abschnitte Aktiv und Archiviert alphabetisch nach deutschem Kategorienamen.
- [ ] Die Zeile zeigt dekoratives Icon und Farbe, Namen sowie bei archivierten Kategorien das Badge „Archiviert“; „+“ legt an, Tippen bearbeitet, der Overflow bietet Archivieren beziehungsweise Wiederherstellen; Löschen und Drag-and-drop existieren nicht.
- [ ] Das Kategorieformular enthält Name (Pflicht, getrimmt nicht leer, case-insensitiv eindeutig über alle Kategorien inklusive archivierter mit Inline-Fehler), Icon aus kuratiertem Material-Symbol-Set mit Default `category` und Farbe aus der festen Kategorie-Palette mit Default erste Farbe, sichtbarem Namen und Checkmark; es gibt kein Typfeld, kein Hex-Feld und keine freie Farbwahl.
- [ ] Speicherfehler lassen das Formular mit Eingaben offen und zeigen einen persistenten Inline-Banner mit Retry.
- [ ] Archivieren entfernt die Kategorie aus Auswahl-Pickern und aus der Neuanlage von Budgets; historische Buchungen und Reports behalten sie unter dem aktuellen Namen.
- [ ] Bestehende Budgets einer archivierten Kategorie bleiben sichtbar, bearbeitbar und löschbar und tragen in der Budgetansicht das Badge „Archiviert“; eine Neuanlage ist nicht möglich.
- [ ] Wiederherstellen macht die Kategorie wieder wählbar und stellt die Neuanlage von Budgets wieder her; betroffene wiederkehrende Regeln werden nicht automatisch fortgesetzt (die automatische Pause beim Archivieren wird mit dem Catch-up-Ticket angeschlossen).
- [ ] „Ohne Kategorie“ ist keine Kategoriezeile, bleibt aber eine gültige Auswahl; „Sonstiges“ wird nie automatisch zugewiesen.
- [ ] Umbenennen wirkt überall sofort, ohne bestehende Buchungen oder Budgets zu verlieren.
- [ ] Empty States, Skeleton und Fehlerzustände sind umgesetzt: keine Kategorien vollflächig mit CTA, nur archivierte mit kompaktem Hinweis, Ladefehler mit Retry, Fehler bei Archivieren/Wiederherstellen mit erhaltener Zeile und Inline-Banner.
- [ ] Tests belegen Normalisierung von `name_key` (NFC, Trimmen, Whitespace-Kollaps, Lowercase), Eindeutigkeit, Archivierungswirkungen und Palettenauswahl.

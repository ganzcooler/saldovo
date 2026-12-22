# 10: Startseite (laufender Monat)

**What to build:** Die vollständige Startseite als ehrliche Momentaufnahme des laufenden Monats mit datengetriebenem Phasen-Hero, Kontenübersicht, Kategorien inklusive Inline-Budgets, letzten Buchungen und Nettovermögen-Kachel.

**Blocked by:** 04 Kontenverwaltung, Archivierung & Saldenabgleich; 08 FTS5-Suche, Filter & Drill-downs; 09 Budgets & Verbrauch

**Status:** ready-for-agent

- [ ] Der Kopf zeigt „Laufender Monat“, den Monatstitel und ein lokales Badge, jedoch keinen Monatswechsler.
- [ ] Der Phasen-Hero ist datengetrieben: Phase A gilt, solange keine nicht gelöschte Einnahme mit Betrag > 0 im laufenden Monat existiert, und zeigt Ausgaben positiv als große Zahl mit Badge „Ausgaben“, Unterzeile „Einnahmen noch nicht erfasst · Stand …“, Einnahmen 0,00 € mit Hinweis, Ausgabenzeile mit Ist und Vergleich – ohne Sparquote, Cashflow-Hero oder negativen „übrig“-Wert.
- [ ] Phase B gilt ab mindestens einer Einnahme > 0 im laufenden Monat (auch Erstattung) und zeigt „Cashflow bisher“ als große Zahl mit Badge, Vergleich zum gleichen Zeitraum des Vormonats, Sparquote (eine Nachkommastelle, deutsches Komma, nur bei Einnahmen > 0, sonst „—“) sowie Einnahmen- und Ausgabenzeile mit Ist und Vergleich.
- [ ] Der Vergleich nutzt Tag 1 bis heute gegen den Vormonat Tag 1 bis `min(heute, letzter Tag des Vormonats)`; das Label nennt den Zeitraum (z. B. „vs. 1.–12. November“); bei Vormonatseinnahmen 0 erscheint nicht „−100 %“, sondern „noch keine Einnahmen“, bei fehlendem Wert „neu“ beziehungsweise „0 %“, wenn beide 0 sind.
- [ ] Alle aktiven Konten erscheinen zweispaltig mit Icon, Name und größerem signierten Saldo; Tippen öffnet das Kontodetail. Archivierte Konten fehlen in der Aktivliste, zählen aber im Nettovermögen.
- [ ] Die Sektion „Kategorien“ hat die Unterzeile „Ausgaben pro Kategorie · Vergleich: …“, zeigt Top 6 nach Ist plus alle budgetierten Kategorien außerhalb der Top 6, dedupliziert und auf maximal 10 Zeilen begrenzt, sortiert nach Ist absteigend; archivierte Kategorien mit aktivem Budget erscheinen mit Badge „Archiviert“ auch bei 0,00 €.
- [ ] Eine Kategoriezeile ohne Budget zeigt Kategorie, Ist, Vergleich zum gleichen Zeitraum und relativen Ausgabenbalken; mit Budget zusätzlich Budgetbetrag, Prozent, „übrig“/„über“ und Budgetbalken. Über-Budget nutzt die warmen Akzent-Tokens, normale Budgets Primary-Grün; es gibt keine Ampel, keinen Rollover und keine Hochrechnung.
- [ ] Tippen auf eine Kategoriezeile öffnet die gefilterte Buchungsliste (Kategorie + laufender Monat), „Alle“ die Liste ohne Filter; eine Budgetzeile öffnet ebenfalls die gefilterte Liste, nicht den Editor.
- [ ] „Letzte Buchungen“ zeigt bis zu fünf Zeilen mit Tag, Bezeichnung, Kategorie/Konto beziehungsweise Quelle → Ziel, Betrag mit Vorzeichen (Umbuchungen neutral, Adjustments mit Badge); Tippen öffnet Detail/Bearbeiten, „Alle“ die Buchungsliste, und bei weniger als fünf Zeilen bleiben nur die vorhandenen; ganz ohne Buchungen erscheint ein Empty State mit CTA „Erste Buchung erfassen“.
- [ ] Die Nettovermögen-Kachel steht als letzte Sektion nach den letzten Buchungen und zeigt Betrag plus Vermögensdelta des laufenden Monats inklusive Saldenkorrekturen und archivierter Konten; sie ist in v1 nicht interaktiv.
- [ ] Empty States sind umgesetzt: ohne Konten zeigt der Hero 0,00 € und „Noch keine Konten“ mit CTA; ohne Buchungen im Monat zeigt der Hero 0,00 € mit Hinweis, während Konten und Nettovermögen sichtbar bleiben; ohne Budgets gibt es keinen separaten Budget-Empty-State.
- [ ] Laden zeigt erst nach etwa 150 ms ein strukturgleiches Skeleton; Teilfehler zeigen Sektions- oder Screen-Fehler mit Retry.
- [ ] Die Startseite nutzt ausschließlich Aggregat- und Top-N-Queries ohne Voll-Load und ist mit Unit-/Widget-Tests für Phasenwechsel, Vergleichsgrenzen, Top-6-plus-budgetiert-Begrenzung, Sortierung und Badges abgesichert.

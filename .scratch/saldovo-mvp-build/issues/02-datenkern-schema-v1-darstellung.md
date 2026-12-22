# 02: Datenkern, Schema v1 & persistente Darstellung

**What to build:** Die vollständige lokale SQLite-Persistenz für Saldovo mit dem verbindlichen Schema v1, FTS5-Suche, Indizes, Migrations- und Bootstrap-Grundlage sowie die persistente Darstellungseinstellung (Theme und Textgröße) als erster nutzbarer Pfad durch Datenbank, Repository und UI.

**Blocked by:** 01 App-Shell, Design-System & lokale Pipeline

**Status:** ready-for-agent

- [ ] Die drift-Datenbank enthält das vollständige v1-Schema für Konten, Kategorien, Buchungen, Budgets, wiederkehrende Regeln, Import-Batches, Import-Probleme, Mapping-Vorlagen und Nutzerpräferenzen mit allen fachlichen Format-Checks, Fremdschlüsseln und partiellen Unique-Indizes.
- [ ] SQLite läuft mit WAL, `synchronous=FULL`, `foreign_keys=ON`, `busy_timeout=5000`, `cache_size=-8000` und `temp_store=MEMORY`, ohne `mmap_size`; Schreibzugriffe laufen über genau ein Writer-Isolate.
- [ ] Fachliche IDs sind UUIDv7 als TEXT (UUIDv4 aus alten Backups bleibt gültig); Geldwerte sind Integer-Cents; Buchungszeitpunkte sind lokale Wanduhrzeit `YYYY-MM-DDTHH:mm`; UTC-Zeitstempel werden nur für Lifecycle-Felder genutzt; es gibt keine Audit-Timestamps und kein Change-Log.
- [ ] Die FTS5-Tabelle nutzt External Content über die Such-View mit `unicode61 remove_diacritics 2` und Prefix-Indizes für 2 und 3 Zeichen; Trigger synchronisieren Einfügen, Ändern und Löschen sowie Umbenennungen von Kategorien und Konten; „Ohne Kategorie“ ist suchbar; gelöschte Zeilen werden durch die Query ausgeschlossen.
- [ ] Ein FTS-Rebuild und Integritätscheck funktionieren, und FTS-Daten sind nicht Teil des logischen Backups.
- [ ] Hot Queries sind umgesetzt und getestet: Keyset-Liste, laufende Kontostände als gebündelte Bulk-Query ohne N+1, Budgetversionsauflösung, Recurring-Catch-up und Import-Dedupe/Undo. Query-Plan-Assertions belegen die Indexnutzung ohne vollständige Tabellenscans.
- [ ] Schema-Snapshots und die Migrationsgrundlage sind eingecheckt (`schemaVersion` startet bei 1); Migrationen legen keine Seed-Daten an, nutzen keinen destruktiven Fallback und werden von jeder Vorgängerversion mit 50k-Daten, Fremdschlüsselcheck und FTS-Rebuild getestet.
- [ ] Der Bootstrap durchläuft die Zustandsmaschine `starting → locked → ready | failure`; Öffnen und Migration laufen im Hintergrund, Fehler zeigen einen neutralen Vollbildbildschirm ohne Finanzdaten mit Retry und Diagnose-Export, aber keinem Reset-/Restore-Einstieg.
- [ ] Domänenmodelle sind unveränderliche Klassen, Persistenz-Rows und Mapper bleiben in der Datenschicht; Präsentation importiert nie drift; fachübergreifender Zugriff läuft über Repository-Interfaces; Tests überschreiben Provider gezielt.
- [ ] Unter Mehr → Darstellung lassen sich Design (System, Hell, Dunkel) und Textgröße (1,0, 1,12, 1,24) umstellen; Änderungen wirken sofort, werden in den Nutzerpräferenzen persistiert und bei Schreibfehler mit Inline-Banner und Retry behandelt, wobei die vorherige Auswahl wiederhergestellt wird.
- [ ] Die effektive Schriftgröße ist auf 200 % gedeckelt; Formulare und Sheets scrollen, essenzielle Texte werden nicht abgeschnitten, und die Einstellungen sind als Auswahlgruppen mit Zustand zugänglich.
- [ ] Repository-, Constraint-, FTS-, Query-Plan-, Migrations- und Widget-Tests bestehen.

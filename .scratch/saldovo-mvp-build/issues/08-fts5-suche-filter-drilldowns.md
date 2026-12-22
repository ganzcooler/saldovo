# 08: FTS5-Suche, Filter & Drill-downs

**What to build:** Die schnelle Volltextsuche und Filterung der Buchungsliste mit entfernbarer Chip-Anzeige, typisierten Drill-down-Zielen und nahtloser Kombination mit Keyset-Pagination.

**Blocked by:** 07 Buchungsliste, laufende Kontostände & Buchungsaktionen

**Status:** ready-for-agent

- [ ] Über der Liste sitzt ein dauerhaft sichtbares Suchfeld mit Platzhalter „Bezeichnung, Notiz, Kategorie, Konto“, Lupe, Clear und Spinner; die Suche debounced 250 ms, Clear wirkt sofort, Enter sofort und Escape leert.
- [ ] Eingaben werden normalisiert: trimmen, in Unicode-Buchstaben/-Ziffern tokenisieren, Tokens als Barewords mit Prefix `*` versehen und mit `AND` verknüpfen; Sonderzeichen und Operatoren werden verworfen und gelangen nie roh in `MATCH`. Unter zwei Zeichen beziehungsweise ohne Buchstabe/Ziffer wird nicht gefiltert, sondern ein Hinweis gezeigt.
- [ ] Durchsucht werden Bezeichnung, Empfänger, Notiz, Kategoriename, Quellkonto-Name, Zielkonto-Name und bei Ausgaben/Einnahmen ohne Kategorie der Text „Ohne Kategorie“; gelöschte Buchungen sind ausgeschlossen; es gibt keine Transliteration (`ü→ue`) und keine Komposita-Teilwortsuche.
- [ ] Laufende Suchanfragen werden über ein Sequenz-Token verworfen, sodass langsamere alte Antworten die Anzeige nicht überschreiben.
- [ ] Das Filter-Sheet „Buchungen filtern“ bietet genau vier Dimensionen mit je einer Auswahl: Zeitraum (Alle Monate als Default, Dieser Monat, Letzter Monat, Zeitraum wählen mit inklusivem Von–Bis ohne Zukunft und Inline-Fehler bei ungültig), Konto (Alle oder ein aktives/archiviertes Konto mit Badge; matcht Quelle oder Ziel), Kategorie (Alle, eine aktive/archivierte Kategorie mit Badge oder „Ohne Kategorie“ für Ausgaben/Einnahmen mit leerer Kategorie) und Typ (Alle, Ausgaben, Einnahmen, Umbuchungen, Saldenkorrekturen).
- [ ] Dimensionen und Suche sind mit `AND` verknüpft; Default sind keine Filter aktiv; eine Auswahl mehrerer Werte je Dimension gibt es nicht.
- [ ] Jede aktive Filterdimension erscheint als entfernbarer Chip, der Filter-Button zeigt die Anzahl aktiver Dimensionen, und „Alle löschen“ setzt nur die Filter zurück (Suche bleibt). Ein voller Monat als Custom-Range zeigt den Monatsnamen als Chip.
- [ ] Filter- und Suchwechsel setzen Cursor und Seite auf 1 zurück, scrollen nach oben, verwerfen laufende Antworten und aktualisieren die Liste im Hintergrund, während das Filter-Sheet offen bleibt.
- [ ] Pagination nutzt denselben Keyset-Cursor mit `LIMIT 51` und denselben Regeln für Nachladen, Duplikatfreiheit, Footer und Fehler-Retry.
- [ ] Drill-downs aus Startseite und Monatsbericht übergeben typisierte Filter (Kategorie + Monat, „Ohne Kategorie“ + Monat, Budget-Kategorie + Monat, Startkategorie + laufender Monat, „Alle“ ohne Filter); übergebene Filter erscheinen als entfernbare Chips. Top-5-Einzelausgaben öffnen direkt das Detail.
- [ ] „Keine Treffer“ zeigt den Suchbegriff-/Filterhinweis mit primär „Suche & Filter zurücksetzen“ und sekundär „Filter anpassen“; Suchfeld und Chips bleiben sichtbar, ebenso bei Ladefehlern der Liste.
- [ ] Unit- und Integrationstests belegen Tokenisierung, Sonderzeichen, Umlaute, Prefix-Suche, „Ohne Kategorie“, Filterkombinationen, Sequenz-Abbruch und stabile Pagination.

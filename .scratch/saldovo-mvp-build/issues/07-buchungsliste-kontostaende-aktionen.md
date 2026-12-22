# 07: Buchungsliste, laufende Kontostände & Buchungsaktionen

**What to build:** Der Tab „Buchungen“ als vollständiger Kontoauszug über alle Konten: Tages- und Monatsgruppen, Keyset-Pagination, laufende Kontostände je Buchung aus dem gesamten aktiven Ledger, Detail-/Bearbeiten-Sheet und Soft-Delete mit Undo für alle Buchungstypen nach ihren Regeln.

**Blocked by:** 04 Kontenverwaltung, Archivierung & Saldenabgleich; 06 Betrag-first-Erfassung

**Status:** ready-for-agent

- [ ] Der Tab „Buchungen“ zeigt eine scrollende Papierfläche mit Monatsabschnitten (aktueller Monat mit Badge „laufend“), Tagesgruppen („Heute“, „Gestern“, sonst Wochentag und Datum) und gestrichelten Trennlinien; Sortierung ist fest `occurred_at DESC, id DESC`, ohne Sortier-/Gruppierungsschalter und ohne Monatssummen.
- [ ] Die Zeile zeigt links Kategorie-Icon/Farbe (Umbuchung: Tausch-Icon; Saldenkorrektur: Waage-Icon im warmen Akzent), Bezeichnung und darunter Kategorie · Konto beziehungsweise Quellkonto → Zielkonto oder nur Konto, rechts Betrag mit Vorzeichen/Farbe und darunter den laufenden Kontostand; Badges für „Saldenkorrektur“, „Archiviert“ und „Ohne Kategorie“ sind korrekt gesetzt, Beträge nutzen tabellarische Ziffern, und Farbe ist nie alleiniger Träger.
- [ ] Die Liste lädt 50er-Seiten per Keyset-Cursor `(occurred_at, id)` mit `LIMIT 51`, infinite Scroll kurz vor Listenende und zusätzlichem Button „Weitere 50 laden“; der Footer meldet „50 geladen · Seite 1 · noch mehr verfügbar“ beziehungsweise „Alle X Buchungen geladen“, ohne `COUNT(*)` auf der Hot Query.
- [ ] Nachladen hängt Seiten an, erzeugt keine Duplikate, verwirft veraltete Antworten über ein Sequenz-Token und zeigt bei Fehler die geladenen Zeilen mit Footer-Retry; initial erscheint ein Skeleton erst nach etwa 150 ms ohne Layoutsprung.
- [ ] Der laufende Kontostand jeder Zeile ist der Kontostand des betroffenen Kontos nach dieser Buchung, berechnet aus dem gesamten nicht gelöschten Ledger inklusive archivierter Konten und unabhängig von Suche/Filter; er wird pro Seite gebündelt über eine Window-/Präfixsummen-Query ohne N+1 ermittelt und bei jeder Ledger-Mutation (Anlegen, Bearbeiten, Löschen, Undo, Datumsänderung, Import) invalidiert.
- [ ] Ausgabe/Einnahme/Saldenkorrektur zeigen ihren Kontostand unter dem Betrag; Umbuchungen zeigen zwei Zeilen „Quelle“ und „Ziel“, bei aktivem Kontofilter genau den Kontostand des gefilterten Kontos; Vorzeichen und Format entsprechen der Spec.
- [ ] Das Detail-Sheet zeigt Icon/Typ, Titel, großen Betrag, Badges, Datum, Kategorie/Konten/Empfänger/Notiz je Typ, „Kontostand danach“ (bei Umbuchung beide Seiten) und Feld-Badges für archivierte Referenzen.
- [ ] Bearbeiten einer Ausgabe/Einnahme erlaubt Bezeichnung (Pflicht), Betrag (>0), Datum (nicht Zukunft), Kategorie optional inklusive „Ohne Kategorie“ (aktive plus aktuelle archivierte), Konto (aktive plus aktuelles archiviertes), Empfänger und Notiz.
- [ ] Bearbeiten einer Umbuchung erlaubt Bezeichnung, Betrag (>0), Datum, Quell- und Zielkonto (Ziel ungleich Quelle, aktive plus jeweiliges aktuelles archiviertes) und Notiz; Kategorie und Empfänger fehlen.
- [ ] Saldenkorrekturen öffnen den eingeschränkten Editor aus dem Konten-Ticket; Bearbeiten zeigt Inline-Fehler mit Fokus auf den ersten Fehler und schließt nach Speichern mit Erfolgsmeldung ohne Undo.
- [ ] Löschen ist nur für Ausgabe, Einnahme und Umbuchung verfügbar, per Swipe nach links mit freigelegter Aktion und per Button im Detail-Sheet; die Zeile verschwindet sofort, eine 5-Sekunden-Snackbar „Buchung gelöscht“ bietet „Rückgängig“, das Buchung und alle Kontostände wiederherstellt. Ein zweites Löschen ersetzt die letzte Undo-Möglichkeit.
- [ ] Adjustments haben weder Swipe noch Löschen und erklären das im Detail; archivierte Konten/Kategorien bleiben in Zeilen markiert und normale Buchungen bleiben bearbeitbar/löschbar, ohne archivierte Werte als Neuwahl anzubieten.
- [ ] Empty States, Fehler und Laden sind umgesetzt: keine Buchungen vollflächig mit CTA „Erste Buchung erfassen“ und ausgeblendeter Such-/Filterkontrolle, Ladefehler mit Retry, keine stille Fehlanzeige; das Kontodetail und die Startseite öffnen denselben Detail-/Bearbeiten-Flow.
- [ ] Query-Plan-, Integrations- und Widget-Tests belegen Keyset-Pagination, laufende Kontostände inklusive Umbuchungen und Soft-Delete/Undo-Invalidierung.

# 06: Betrag-first-Erfassung

**What to build:** Der zentrale Betrag-first-Erfassungsflow als Vollbild-Modal für Ausgaben, Einnahmen und Umbuchungen mit System-Numpad, Pflicht-Bezeichnung, historienbasierten Vorschlägen und Last-Used-Defaults, Validierung, Doppelbuchungswarnung, „Speichern & Neu“ und 5-Sekunden-Undo.

**Blocked by:** 03 Onboarding, erste Kontoanlage & Start-Grundgerüst; 05 Kategorienverwaltung

**Status:** ready-for-agent

- [ ] Der mittlere FAB beziehungsweise „+“ öffnet ein Vollbild-Modal über dem aktuellen Screen; Default-Typ ist Ausgabe, die drei Typen Ausgabe, Einnahme und Umbuchung sind als Segmented Tabs oben wählbar.
- [ ] Das Betragsfeld ist autofokussiert und öffnet das System-Numpad mit Dezimaltastatur; es gibt kein eigenes Flutter-Numpad. Komma und Punkt werden akzeptiert, die Anzeige ist deutsch, intern wird in Integer-Cents gerechnet; leer, 0 und Unparsebares sind Inline-Fehler mit Fokus zurück aufs Betragsfeld.
- [ ] Enter/„Weiter“ im Betragsfeld springt zur Bezeichnung; ein sichtbarer „Weiter“-Link dient als Fallback. Die Bezeichnung ist Pflicht (reiner Whitespace gilt als leer) und wird inline mit Fokus validiert.
- [ ] Typwechsel behält Betrag und Bezeichnung; fehlende typspezifische Felder werden aus den Last-Used-Defaults des neuen Typs gesetzt oder geleert.
- [ ] Unter der Bezeichnung erscheinen maximal drei Vorschläge: zwei häufigste plus eine zuletzt genutzte Bezeichnung, dedupliziert, typ-biased mit aktuellem Typ zuerst; Treffer mit `startsWith` vor `includes`; Match normalisiert (Trimmen, Case, Whitespace, Diakritika), Anzeige im Original; gelöschte Buchungen sind ausgeschlossen.
- [ ] Die Auswahl eines Vorschlags übernimmt Typ, Kategorie, Konto und ggf. Zielkonto, lässt Betrag und Datum unverändert und wechselt ggf. den Typ-Tab mit Badge; die Vorschlagsliste ist nicht typ-gefiltert, und ein Typwechsel per Vorschlag ist erlaubt.
- [ ] Neue Bezeichnungen nutzen die getrennten Last-Used-Defaults je Typ für Kategorie und Konto; Speichern aktualisiert sie, Undo stellt den Stand vor dem Speichern wieder her. Es gibt keine separate Suggestions-Tabelle und keinen separaten Such-Screen.
- [ ] Die Zusammenfassung zeigt antippbare Zeilen für Kategorie · Konto · Datum (bei Umbuchung Von · Nach · Datum) und „Mehr“; „Mehr“ blendet Empfänger/Zahlungspartner (nur Ausgabe/Einnahme) und Notiz (alle Typen) inline auf.
- [ ] Kategorie-Sheet listet aktive Kategorien plus „Ohne Kategorie“ und schließt archivierte aus; Konto-Sheet listet aktive Konten mit Typ und Saldo und schließt archivierte aus; Datum-Sheet bietet Heute/Gestern, sperrt zukünftige Tage und navigiert höchstens bis zum aktuellen Monat.
- [ ] Umbuchungen ersetzen Kategorie durch Quell- und Zielkonto; Ziel ist Pflicht und ungleich Quelle, Kategorie und Empfänger entfallen. Der Titel wird automatisch als „Umbuchung Quelle → Ziel“ gesetzt, bleibt editierbar und wird nach manueller Änderung nicht mehr überschrieben; beim Zurückwechseln wird ein automatisch gesetzter Titel entfernt.
- [ ] Das Datumsverhalten entspricht der Spec: neue Buchungen an heute erhalten die aktuelle lokale Minute, Vergangenheit `T00:00`, Bearbeiten behält die Uhrzeit bei unverändertem Datum.
- [ ] Ohne aktives Konto blockiert ein Empty State „Lege zuerst ein Konto an“ mit CTA zur Kontoanlage; nach Rückkehr ist das neue Konto vorausgewählt. Bei Umbuchung mit nur einem aktiven Konto zeigt das Zielkonto-Sheet „Weiteres Konto anlegen“, und Speichern bleibt blockiert.
- [ ] Die Validierungsreihenfolge ist Betrag, Bezeichnung, Konto, Umbuchungsziel, Zukunft; Fehler erscheinen inline an Feld/Zeile mit Fokus auf den ersten Fehler, Primäraktionen bleiben aktiv und Validierung passiert beim Tap.
- [ ] Nach gültiger Eingabe prüft die Doppelbuchungswarnung auf gleichen Typ, gleiche normalisierte Bezeichnung, gleichen Betrag und gleiches Datum (kontounabhängig) und bietet „Trotzdem speichern“ oder „Zurück zur Buchung“; sie blockiert nie.
- [ ] „Speichern“ speichert die Buchung und schließt das Modal; die neue Buchung erscheint oben in der Liste, sobald die Liste existiert. Eine Snackbar mit „Rückgängig“ läuft 5 Sekunden; Undo soft-deletet die Buchung, entfernt sie überall und stellt Verlauf sowie Last-Used wieder her. Bei aktiver Bedienungshilfe bleibt die Undo-Snackbar bis Aktion, Schließen oder Verdrängen stehen.
- [ ] „Speichern & Neu“ speichert, bleibt im Modal und behält Typ, Kategorie, Konto, Zielkonto und Datum, leert aber Betrag, Bezeichnung, Empfänger und Notiz, fokussiert den Betrag und zeigt eine 5-Sekunden-Undo-Snackbar; ein zweiter Speichervorgang ersetzt die letzte Undo-Möglichkeit. Enter in der Bezeichnung speichert, wenn gültig, nach der Doppelbuchungsprüfung.
- [ ] Unit-, Widget- und Integrations-Tests belegen Vorschlagsranking, Normalisierung, Validierungsreihenfolge, Umbuchungstitel, Last-Used, Undo-Restore und Doppelbuchungswarnung.

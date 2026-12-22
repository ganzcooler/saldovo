# 15: CSV-Zuordnungsvorlagen & IBAN-Erkennung

**What to build:** Das generische Gedächtnis des CSV-Imports über automatisch gespeicherte Zuordnungsvorlagen pro normalisierter Header-Signatur sowie die optionale Konten-IBAN für Zielkonto-Erkennung, Konfliktbehandlung und das Überspringen eigener Umbuchungen.

**Blocked by:** 14 CSV-Import: Wizard, Prüfung, Commit, Verlauf & Undo

**Status:** ready-for-agent

- [ ] Die optionale IBAN ist im Kontoformular und Kontodetail sichtbar und editierbar, wird normalisiert (Leerzeichen entfernen, Großbuchstaben), auf Format `^[A-Z]{2}[0-9]{2}[A-Z0-9]{11,30}$` mit Länge 15–34 und Mod-97-Prüfsumme 1 validiert und ist über alle Konten inklusive archivierter eindeutig; leer entspricht `null`, Duplikate sind Inline-Fehler, und Backup/Restore sichert das Feld.
- [ ] Der Import erkennt eine eigene IBAN optional aus einem gemappten Feld „Eigene IBAN“ sowie heuristisch aus Header-Synonymen (`Auftragskonto`, `IBAN Auftragskonto`, `IBAN Kontoinhaber`) und gültigen Mod-97-IBANs in Vorspannzeilen; der Konto-Schritt zeigt die erkannte IBAN, und Änderungen der Zuordnung validieren live neu.
- [ ] Enthält eine Datei mehrere unterschiedliche gültige eigene IBANs, wird der Import mit „Bitte je Konto exportieren“ blockiert.
- [ ] Matcht die eigene IBAN genau ein aktives Konto, ist dieses Konto im Konto-Schritt vorausgewählt; matcht sie nur ein archiviertes Konto, ist der Import blockiert mit Hinweis „Konto wiederherstellen“. Archivierte Konten bleiben als Ziel ausgeschlossen.
- [ ] Ohne Treffer oder ohne eigene IBAN in der Datei ist die Auswahl eines aktiven Kontos Pflicht; „Neues Konto anlegen“ öffnet das Kontoformular mit vorbefüllter erkannter IBAN und kehrt nach dem Speichern mit dem neuen Konto in den Wizard zurück. Konten werden nie automatisch angelegt.
- [ ] Hat das gewählte Konto eine andere gespeicherte IBAN als die Datei, ist der Import blockiert. Hat es keine IBAN und die Datei genau eine gültige eigene IBAN, erscheint ein Toggle „IBAN am Konto speichern“ (Default an), der atomar mit dem Import-Commit gespeichert wird; Abbruch speichert die IBAN nicht.
- [ ] Das optionale Mapping-Feld „Gegen-IBAN“ überspringt eine Zeile als `skipped` mit Grund „Umbuchung zwischen eigenen Konten – in v1 manuell erfassen“, wenn die normalisierte Gegen-IBAN der gespeicherten IBAN irgendeines eigenen Kontos (aktiv oder archiviert) entspricht; ohne IBAN-Treffer wird nicht anhand von Buchungstexten geraten, und es werden nie Transfers aus CSV erzeugt.
- [ ] Nach jedem erfolgreich committeten Import wird der Mapping-Snapshot automatisch als Vorlage unter der vollen normalisierten Header-Signatur gespeichert; fehlgeschlagene, abgebrochene oder verworfene Importe speichern nichts. Encoding und Trenner gehören nicht zur Vorlage.
- [ ] Die Vorlage enthält Spaltenzuordnung inklusive Richtung, Status, Währung, eigener/Gegen-IBAN und Kategorie sowie Header-Zeile, Datums-/Zahlenformat, Vorzeichen-Toggle und Fallback-Kategorie.
- [ ] Beim Datei-Start wird zuerst eine exakte Signaturvorlage angewendet, alternativ die längste Vorlage, deren normalisierte Header-Liste ein Präfix der neuen Header-Liste ist (nur hinten angehängte Spalten bleiben ungemappt); gespeichert/aktualisiert wird unter der vollen aktuellen Signatur, die kürzere Präfix-Vorlage bleibt erhalten.
- [ ] Eine Vorlage füllt nur vor, erzwingt nie eine Zuordnung, und alle Felder bleiben änderbar; im Zuordnungsschritt ist sichtbar, welche Vorlage angewendet oder aktualisiert wurde. Archivierte Kategorie- oder Fallback-IDs werden beim Anwenden ignoriert („Ohne Kategorie“).
- [ ] Headerlose Dateien speichern keine Vorlage; es gibt keine Vorlagen-Verwaltungs-UI (weder Umbenennen noch Löschen); Backup/Restore enthält die Vorlagen, und Data Reset entfernt sie.
- [ ] Unit-, Repository- und Widget-Tests belegen IBAN-Validierung/Mod-97, Matching aller Active-/Archived-/Konflikt-/Mehrfach-Fälle, atomare IBAN-Speicherung, Gegen-IBAN-Skip ohne Heuristik, exakte und Präfix-Vorlagen, Vorlagen-Update nur bei Commit sowie den 50k-Import mit Vorlage.

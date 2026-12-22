# 19: Alle Daten löschen (Data Reset)

**What to build:** Der vollständige, crash-sichere Data Reset: Alle lokalen Saldovo-Daten, Einstellungen, Logs, Caches und Restore-Artefakte werden gelöscht und die App in den frischen Erststart-Zustand mit Onboarding versetzt – mit Auth-Schutz, Bestätigung, optionalem Vorab-Backup und Fortsetzung nach Unterbrechung.

**Blocked by:** 16 Verschlüsseltes Backup erstellen; 18 App-Sperre

**Status:** ready-for-agent

- [ ] Der Einstieg liegt unter Mehr → Daten → Alle Daten löschen; ist die App-Sperre aktiv, wird zuerst die Geräte-Authentifizierung verlangt.
- [ ] Die Warnseite nennt die Konsequenzen und bietet eine Pflicht-Checkbox, einen destruktiven Button, der erst nach der Checkbox aktiv wird, und optional „Vorher Backup erstellen“; es gibt keine Passphrase-Abfrage.
- [ ] Der Reset löscht alle Konten, Kategorien, Buchungen inklusive Soft-Deletes, Budgets, wiederkehrende Regeln, Import-Batches/-Probleme/-Vorlagen, alle App-Einstellungen inklusive App-Sperre/Biometrie-Flags/Timeout/letztem Backup-Zeitpunkt, Diagnose- und Logdaten, Cache-Backups sowie Restore-Journal- und Staging-Dateien; danach entsteht eine frische Datenbank mit aktuellem Schema, `onboarding_completed = 0` und ausgeschalteter App-Sperre.
- [ ] Die Unterbrechungssicherheit nutzt die geräte-lokale Markierung `reset_pending` außerhalb von Backup/Export: Markierung setzen → Daten und Einstellungen inklusive App-Sperre löschen → frische DB/Onboarding herstellen → Markierung entfernen.
- [ ] Bei unterbrochenem Reset setzt der nächste App-Start den Reset vor Shell und Onboarding fort. Der Fortschritt ist blockierend und nicht abbrechbar; ein Fehler zeigt die blockierende Seite „Löschen konnte nicht abgeschlossen werden“ mit idempotentem Retry und Diagnose.
- [ ] Die App zeigt nie die Shell mit halb gelöschtem Zustand und nie fälschlich Onboarding als Erfolg, bevor der Reset vollständig abgeschlossen ist; auf dem Bootstrap-Fehlerbildschirm gibt es keinen Wipe-/Reset-Einstieg.
- [ ] Ein abgeschlossener Reset führt zur frischen DB mit Onboarding; dort werden beim Abschluss wieder die 16 Standardkategorien gesät, und der frühere Datenbestand ist vollständig entfernt.
- [ ] Tests belegen Idempotenz und Crash-Unterbrechung an jedem Schritt mit anschließender Fortsetzung, Auth-Gating bei aktiver App-Sperre, den optionalen Vorab-Backup-Flow mit Rückkehr zum Reset sowie die Fehler-/Retry-Anzeige.

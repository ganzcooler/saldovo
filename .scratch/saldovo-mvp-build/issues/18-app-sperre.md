# 18: App-Sperre

**What to build:** Die optionale App-Sperre über die Android-Gerätesperre: Aktivieren und Deaktivieren nur nach Authentifizierung, Timeout-Steuerung, neutraler Sperrbildschirm beim Kaltstart und nach Resume sowie robuste Behandlung von Lockout und fehlender Hardware.

**Blocked by:** 02 Datenkern, Schema v1 & persistente Darstellung

**Status:** ready-for-agent

- [ ] Die App-Sperre ist optional und standardmäßig aus; der Einstieg liegt unter Mehr → Sicherheit → App-Sperre mit dem ausdrücklichen Hinweis, dass es keine Datenbankverschlüsselung ist.
- [ ] Aktivieren authentifiziert einmal über die Android-Gerätesperre (Biometrie bevorzugt, Geräte-PIN/-Muster/-Passwort als Fallback mit `biometricOnly: false`); erst nach Erfolg werden `app_lock_enabled` und Timeout gesetzt. Deaktivieren erfordert ebenfalls eine erneute Geräte-Authentifizierung, sodass die Sperre nicht ohne Authentifizierung ausgeschaltet werden kann.
- [ ] Existiert keine Gerätesperre, ist der Schalter deaktiviert und eine verständliche Erklärung mit Verweis auf die Android-Sicherheitseinstellungen wird gezeigt; Aktivierung ist erst nach Einrichtung möglich. Es gibt keine separate App-PIN und keinen „nur Biometrie“-Modus.
- [ ] Die Timeout-Optionen sind Sofort, 30 s, 1 min (Default) und 5 min und nur bei aktivierter Sperre sichtbar.
- [ ] Bei Kaltstart ist die App immer gesperrt; beim Wechsel in den Hintergrund wird der Zeitstempel gemerkt, und bei Rückkehr in den Vordergrund wird gesperrt, wenn `now − pausedAt >= timeout`. Während eines Biometrie-Dialogs, Datei-Picker oder Share-Sheet wird nicht gesperrt; nach erfolgreichem Entsperren wird der Zeitstempel zurückgesetzt.
- [ ] Der Sperrbildschirm ist ein neutraler Vollbild-Screen ohne Finanzinhalt in UI, Semantik und Recents; „Entsperren“ startet den Systemdialog. Abbruch lässt die App gesperrt, ein Lockout wird verständlich gemeldet und der Geräte-Fallback angeboten, und es gibt keinen Bypass.
- [ ] `noBiometricHardware`-/Lockout-Fälle werden verständlich behandelt, mit Geräte-Fallback beziehungsweise Erklärung.
- [ ] Die Bootstrap-State-Machine `starting → locked → ready | failure` prüft die App-Sperre vor der Shell; nach dem Entsperren öffnet die Shell und der Recurring-Catch-up läuft wie vorgesehen.
- [ ] Gerätegebundene Sperr-Einstellungen (aktiviert, Timeout, Biometrie-Flags) liegen außerhalb der exportier-/backupbaren Daten in den lokalen Geräteeinstellungen; ein Restore auf einem anderen Gerät aktiviert die Sperre dort nicht.
- [ ] Die Einstellungszeile zeigt Verfügbarkeitsprüfung mit Inline-Progress; Auth-Abbruch ist neutral, und ohne Erfolg ändert sich kein Zustand.
- [ ] Widget- und Lifecycle-Tests mit injizierter Uhr belegen Kaltstart-Sperre, alle Timeouts, Pause/Resume ohne Sperre während Systemoberflächen, Abbruch, Lockout/keine Hardware und die Fokus-/Label-Semantik des Sperrbildschirms.

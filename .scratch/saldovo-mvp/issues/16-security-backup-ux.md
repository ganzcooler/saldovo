# Sicherheit, Backup & Restore UX

Type: grilling
Status: resolved
Blocked by: 04

## Question

Wie funktionieren App-Sperre, Backup und Restore für Nutzer – inklusive Passphrase, Dateiformat, Android-Auto-Backup, Fehlerfällen und Replace-all-Semantik?

## Decision areas

- App-Sperre: optional Biometrie/PIN; Timeout; Fallback; Verhalten bei fehlender Biometrie.
- Backup erstellen: Passphrase + Bestätigung; Warnung „keine Wiederherstellung ohne Passphrase“; Dateiname; Share-Sheet.
- Dateiformat/Parameter: aus Research 04 übernehmen; Schema-/App-Version; verschlüsselter JSON-Snapshot.
- Restore: Datei wählen, Passphrase, Metadaten-Vorschau, „Ersetzt alle Daten“, Bestätigung; Fehlerfälle.
- Android: Auto-Backup der DB deaktivieren; Data-Extraction-Rules; was wird gesichert/nicht gesichert.
- Daten löschen/Reset: Bestätigung; App-Sperre/Passphrase.
- Settings-IA für Sicherheit/Backup.
- Keine Cloud-Integration in v1; Nutzer legt Datei selbst ab.

## Answer

**Ergebnis:** Verbindliche Security-, Backup-, Restore- und Reset-Spezifikation für das lokale Android-Kern-MVP. Alle Empfehlungen aus Runde 1 am 2026-12-19 angenommen. Grundlage für die Spec-Konsolidierung (Ticket 18) und die Umsetzung; das Format/die Krypto aus dem Research [Verschlüsseltes Backup: Format, Crypto & Android](../research/04-encrypted-backup.md) gilt unverändert.

### 1. App-Sperre

- **Optional, Default aus.** Einstieg unter **Mehr → Sicherheit → App-Sperre**. Die App-Sperre ist **keine Verschlüsselung** der lokalen DB; das steht als Hinweis in den Einstellungen.
- **Mechanismus:** `local_auth` nutzt die **Android-Gerätesperre** – Biometrie bevorzugt, Geräte-PIN/-Muster/-Passwort als Fallback (`biometricOnly: false`). Kein separater App-PIN und kein „nur Biometrie“-Modus in v1.
- **Aktivieren:** einmal authentifizieren; `app_lock_enabled` (und Timeout) werden erst nach erfolgreicher Authentifizierung gesetzt.
- **Deaktivieren:** erneute Geräte-Authentifizierung nötig; kein Ausschalten durch fremde Hand.
- **Keine Gerätesperre eingerichtet:** Schalter deaktiviert, verständliche Erklärung und Link zu den Android-Sicherheitseinstellungen; Aktivierung erst möglich, wenn eine Gerätesperre existiert.
- **Timeout:** Optionen **Sofort · 30 s · 1 min · 5 min**, Default **1 min**. Bei Kaltstart immer sperren. Beim Wechsel in den Hintergrund (`paused`) Zeitstempel merken; bei `resumed` sperren, wenn `now - pausedAt >= timeout`. Während Biometrie-Dialog, File-Picker oder Share-Sheet wird nicht gesperrt. Nach erfolgreichem Entsperren wird der Zeitstempel zurückgesetzt.
- **Sperrbildschirm:** neutraler Vollbild-Lock ohne Finanzinhalt; „Entsperren“ startet den Systemdialog (bei Kaltstart/Resume initialer Prompt). Abbruch lässt die App gesperrt, Lockout wird verständlich gemeldet und der Geräte-Fallback angeboten; kein Bypass. `LocalAuthException`-Fälle (`noBiometricHardware`, `temporaryLockout`, `biometricLockout`) werden behandelt.
- **Nach dem Entsperren:** Bootstrap läuft weiter (`starting → locked → ready | failure`); die Shell wird geöffnet, Recurring-Catch-up läuft wie in Ticket 19 beschrieben.
- **Privacy:** `FLAG_SECURE` gilt **app-weit** (keine Screenshots, neutrale Recents-Vorschau, auch wenn gesperrt). Passphrase-Felder: verdeckte Eingabe, Autokorrektur/Vorschläge aus, kein automatisches Kopieren in die Zwischenablage; Einfügen aus Passwortmanagern bleibt erlaubt; niemals Passphrase in Logs/Toasts/Fehlermeldungen.

### 2. Backup-Format & -Inhalt

- **Format unverändert aus Research 04:** verschlüsselter JSON-Snapshot im Container `SALDOVO-BACKUP`, `formatVersion 1`, `createdAt` UTC (RFC 3339), `app.version`/`buildNumber`/`platform` informativ, `schemaVersion`, selbstbeschreibender KDF-/Cipher-Header, Ciphertext + MAC base64. Einzige Dateiendung `.saldovo`, Dateiname `saldovo-backup-YYYYMMDD-HHmmss.saldovo` (UTC), MIME `application/octet-stream`.
- **Krypto:** Argon2id v1.3 (`m=65536 KiB`, `t=3`, `p=1`, Salt 16 Byte pro Backup, Output 32 Byte), AES-256-GCM (12-Byte-Nonce, 16-Byte-Tag), Header als AAD, DEFLATE (ZLIB-Container, Level 6) vor der Verschlüsselung, Passphrase NFC-normalisiert und UTF-8-kodiert. Limits: max. 64 MiB Datei, max. 128 MiB dekomprimierter Payload; KDF-Grenzen beim Restore: Memory 19–128 MiB, Iterationen 1–10, Parallelität 1–4, Salt 16–64 Byte.
- **Inhalt (Payload):** alle logischen Entitäten – Konten (inkl. archivierter, IBAN, Icon, `sort_order`, Anfangsbestand/Saldenkorrekturen), Kategorien, Buchungen aller vier Typen, alle Budgetversionen, Import-Batches inkl. Probleme und Mapping-Vorlagen (Ticket 15), wiederkehrende Regeln sobald durch Ticket 19 definiert. **Soft-Deletes werden mitgesichert und wiederhergestellt**; die UI behandelt sie wie gelöscht. Der Backup-Hinweis sagt transparent, dass auch gelöschte Einträge in der Datei enthalten sind.
- **Einstellungen:** Nutzerpräferenzen (Darstellung/Theme, Textgröße, Onboarding-Status) werden exportiert. **Nicht exportiert:** `app_lock_enabled`, Timeout, Biometrie-Flags, `last_backup_at`, Diagnose-/Logdaten, Geräte-IDs, Keystore-Referenzen, Passphrase. Keine abgeleiteten Werte (Salden, Reports, Prognosen); sie werden nach dem Restore neu berechnet.
- **Versionierung:** `formatVersion`/`schemaVersion` > unterstützt ⇒ ablehnen („neuere App-Version“); älteres Schema per JSON-Migration auf Staging-DB, Fehler bricht ab; unbekannte Felder bei gleicher Schema-Version ignorieren, Pflichtfelder validieren. `counts` im Payload dienen Validierung und Restore-Vorschau.

### 3. Backup erstellen

- **Einstieg:** **Mehr → Sicherheit → Backup erstellen**.
- **Passphrase-Screen:** Felder **Passphrase + Bestätigung**, Sichtbarkeits-Toggle, kein Trimmen, Leerzeichen/Unicode erlaubt, keine Kompositionsregeln, NFC-normalisiert, **mindestens 12 Zeichen**, **maximal 1024 UTF-8-Bytes**. Offline-Stärkeprüfung (zxcvbn bzw. Common-Password-Liste): harte Sperre unter 12 Zeichen, bei Common-Password-Treffer oder Score < 2; Warnung bei Score 2; grün ab Score 3.
- **Generieren:** Button **„Passphrase generieren“** erzeugt 5–6 Wörter, zeigt sie einmal an und kopiert sie **nicht** automatisch in die Zwischenablage; der Nutzer muss sie selbst sichern.
- **Autofill:** Passwortmanager-Autofill ist erlaubt; die App speichert/loggt die Passphrase nie und bietet keine Wiederherstellung, keinen Hinweis und keine Sicherheitsfrage. Hinweis, die Geräte-PIN nicht wiederzuverwenden.
- **Bestätigung:** Pflicht-Checkbox „Ich habe die Passphrase gesichert – ohne sie ist keine Wiederherstellung möglich“ vor dem Export.
- **Erzeugen:** Argon2id/Verschlüsselung im Background-Isolate mit Fortschritt; Klartext-JSON wird nie auf Disk geschrieben; verschlüsselte Datei nur im Cache (`getTemporaryDirectory()/backups/`).
- **Aktionen:** **„Teilen“ (Share-Sheet)** als primäre Aktion und **„In Datei speichern“ (SAF)** als sekundäre Aktion. Share über `share_plus`/FileProvider (`content://`, kein `file://`), MIME `application/octet-stream`. Temporäre Cache-Datei wird nach dem Teilen/Speichern bzw. beim nächsten App-Start aufgeräumt.
- **Status:** `last_backup_at` wird nur bei erfolgreichem Teilen/Speichern lokal gesetzt (nicht exportiert) und als „Zuletzt gesichert am …“ bzw. „Noch kein Backup“ in den Einstellungen angezeigt. Erfolgsmeldung zeigt lokalen Zeitpunkt und Dateinamen.
- **Keine Cloud-Automatik:** Die App lädt nichts hoch; Ziel wählt der Nutzer im Share-Sheet/SAF selbst.

### 4. Restore (Replace-all)

- **Einstiege:** **Mehr → Sicherheit → Backup wiederherstellen** sowie sekundär **„Aus Backup wiederherstellen“** auf dem Onboarding-/Willkommensbildschirm (nach Erfolg wird das Onboarding übersprungen und die Shell mit den wiederhergestellten Daten geöffnet).
- **Datei:** SAF-Picker (`file_picker`, `.saldovo`), Größe vor/mit dem Lesen auf max. 64 MiB prüfen, `retrieveLostData()` beim Start des Restore-Screens; nur `content://`-Streams verwenden.
- **Klartext-Vorschau (vor Passphrase):** Backup-Datum lokal, App-Version/Build, Schema-/Formatversion, KDF-Profil. Keine Finanzdaten, Kontostände oder Counts vor der Entschlüsselung.
- **Passphrase:** Eingabefeld (NFC-normalisiert, Autofill erlaubt, Sichtbarkeits-Toggle, kein Bestätigungsfeld). Entschlüsselung, Dekompression, JSON-Parsing, Schema-Migration und inhaltliche Validierung laufen im Background-Isolate.
- **Fehler:** Falsche Passphrase, manipulierte Datei/Header/Ciphertext ergeben dieselbe generische Meldung **„Passphrase falsch oder Datei beschädigt“**; nach 3 Fehlversuchen Backoff 1 s, 2 s, 4 s … max. 30 s. Weitere Fälle: neuere App-Version/Format/Schema („Bitte aktualisiere Saldovo“), nicht unterstütztes KDF/Cipher, ungültige KDF-Parameter, Datei zu groß/Decompression-Bomb, JSON-/Schema-/Referenzfehler, doppelte UUIDs, Counts-Abweichung, zu wenig Speicherplatz. **Jeder Fehler vor dem Swap lässt die Live-Daten unverändert.**
- **Bestätigung nach erfolgreicher Prüfung:** Zusammenfassung mit Backup-Datum und Counts (Konten, Kategorien, Buchungen, Budgets, Regeln, Importe) und einziger destruktiver Button **„Alle Daten ersetzen“**; Zurück/Abbruch bleibt möglich.
- **Schutz der aktuellen Daten:** Interner Rollback während des atomaren Swaps (Staging-DB `saldovo.restore.sqlite`, `PRAGMA integrity_check`/`foreign_key_check`, Journal mit `prepared`/`swapping`/`verifying`/`done`, `saldovo.pre-restore.sqlite` erst nach erfolgreicher Verifikation löschen; bei Fehler zurückrollen). **Keine automatisch aufbewahrte Nutzer-Kopie**; auf der Bestätigungsseite bei vorhandenen Daten optionaler Einstieg **„Vorher Backup erstellen“**, der in den normalen Backup-Flow führt und danach zum Restore zurückkehrt. Ein leeres Backup (Counts 0) ist ein gültiger Replace-all-Fall.
- **Swap/Replace-all:** Live-DB schließen (WAL-Checkpoint), veraltete `-wal`/`-shm` entfernen, Staging → Live-DB atomar umbenennen, Live-DB verifizieren, Provider/Caches invalidieren, Erfolg mit Counts anzeigen. Reihenfolge der Entitäten: Accounts/Categories → Transactions → Budgets → Settings.
- **Semantik:** Ersetzt **alle** lokalen Daten (inkl. Soft-Deletes, Budgets, Import-Batches/-Vorlagen, Regeln, Nutzerpräferenzen) durch den Backup-Inhalt; **nicht** ersetzt werden gerätegebundene Einstellungen (App-Sperre, Timeout, Biometrie-Flags, `last_backup_at`). Nach Restore auf neuem Gerät bleibt die App-Sperre aus, bis sie dort aktiviert wird. „Backup von anderem Gerät/Nutzer“ ist erlaubt und wird mit Warnung bestätigt.

### 5. Android Auto-Backup & Data-Extraction-Rules

- **Immer deaktiviert, kein Nutzer-Toggle:** `android:allowBackup="false"` plus `fullBackupContent="@xml/backup_rules"` (API ≤ 30) plus `dataExtractionRules="@xml/data_extraction_rules"` (API ≥ 31) mit vollständigen `<exclude>`-Regeln für `database`, `sharedpref`, `file`, `root`, `external` in **cloud-backup und device-transfer**; keine `<include>`-Regeln; `disableIfNoEncryptionCapabilities="true"` als Defense-in-Depth. Tests über `bmgr`/D2D-Script laut Research 04.
- **Was gesichert wird:** Automatisch gar nichts – weder DB noch SharedPreferences/Dateien/Logs via Android Cloud-Backup oder Device-Transfer. Gesichert wird ausschließlich die vom Nutzer explizit exportierte, verschlüsselte `.saldovo`-Datei; temporäre Cache-Dateien werden aufgeräumt.
- **Settings-Info:** Zeile **Android-Auto-Backup: Deaktiviert** in der Sektion **Sicherheit** mit Erklärung, dass weder Cloud-Backup noch Device-Transfer die Finanzdaten sichern und Backups nur über „Backup erstellen“ entstehen.

### 6. Daten löschen/Reset

- **Einstieg:** **Mehr → Daten → Alle Daten löschen**. Ist die App-Sperre aktiv, wird zuerst die Geräte-Authentifizierung verlangt.
- **Bestätigung:** Warnseite mit Konsequenzen, Pflicht-Checkbox und destruktivem Button (erst nach Checkbox aktiv) sowie optionalem **„Vorher Backup erstellen“**. Keine Passphrase-Abfrage.
- **Umfang:** Alle Konten, Kategorien, Buchungen (inkl. Soft-Deletes), Budgets, wiederkehrenden Regeln, Import-Batches/-Probleme/-Vorlagen, alle Einstellungen inkl. App-Sperre/Biometrie-Flags/Timeout/`last_backup_at`, Diagnose-/Logdaten, Cache-Backups, Restore-Journal/Staging-Dateien. Danach frische DB mit aktuellem Schema und erneutes Onboarding; **App-Sperre ist aus**.

### 7. Settings-IA & Backup-Erinnerungen

- **Einstieg über „Mehr“**; Struktur bleibt aus Ticket 08:
  - **Verwalten:** Konten, Kategorien, Budgets, Wiederkehrende Buchungen.
  - **Sicherheit:** App-Sperre (Toggle, Timeout-Auswahl nur bei aktivierter Sperre), **Backup erstellen**, **Backup wiederherstellen**, Statuszeile **Zuletzt gesichert** („Noch kein Backup“ / Datum), Info-Zeile **Android-Auto-Backup: Deaktiviert**. Kein separater Backup-Hub.
  - **Daten:** CSV-Import, Alle Daten löschen.
  - **Darstellung:** Design, Textgröße, festes Farbschema.
  - **Über:** Version, Lizenz, Open Source, Datenschutz.
- **Backup-Erinnerungen:** In v1 **keine** aktiven Erinnerungen/Banner/Benachrichtigungen und keine Notification-Permission; nur die passive Statuszeile „Zuletzt gesichert“ in den Einstellungen.

### 8. Konsequenzen & Abnahme

- **Glossar:** Begriffe **Backup**, **Backup Passphrase**, **Restore**, **App Lock** und **Data Reset** aufgenommen.
- **Schema (Ticket 17):** device-lokale Einstellungen (`app_lock_enabled`, Timeout, Biometrie-Flags, `last_backup_at`) getrennt von exportierten Nutzerpräferenzen; keine abgeleiteten Werte im Backup.
- **Ticket 19:** wiederkehrende Regeln werden in Backup-Inhalt und Replace-all einbezogen, sobald definiert.
- **Tests:** E2E-Reise 10 (Export inkl. Teilen/Speichern, Restore ersetzt Daten, falsche Passphrase, korrupte Datei) und 12 (App-Sperre aktivieren, Hintergrund/Timeout, Entsperren) aus Ticket 07; zusätzlich Reset-Flow, Onboarding-Restore, Auto-Backup-Konfiguration und die Security-Checkliste/Testfälle aus Research 04 (AAD-/Nonce-Manipulation, abgeschnittene Datei, Schema alt/neu, Disk-full, Crash an jedem Swap-Schritt, 50k-Round-Trip).

## Comments

- 2026-12-19: Randfälle durch [Ticket 26](26-empty-states-accessibility.md) ergänzt: App-Sperre-Verfügbarkeit/Fehler, Backup-Export-Abbruch/-Fehler, Restore-Abbruch vor Swap/Backoff-Countdown, Reset-Fehler + `reset_pending`-Wiederaufnahme, Passphrase-Feld-Semantik, Datenschutz-/Diagnose-Inhalte.

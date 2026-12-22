# Verschlüsseltes Backup: Format, Crypto & Android

Type: research
Status: resolved
Blocked by:

## Question

Welches Dateiformat, welche Krypto-Parameter und welche Android-Praktiken sind für ein lokales, verschlüsseltes Backup geeignet, das später auch als Sync-Grundlage dienen kann?

## Research brief

- Quellen: OWASP Password Storage Cheat Sheet, Argon2-Spezifikation, AES-GCM-Empfehlungen, Flutter-Pakete (`cryptography`, `argon2`, `pointycastle`), Android-Doku zu Auto-Backup (`allowBackup`, `dataExtractionRules`), SQLite/JSON-Snapshot-Muster.
- Prüfen:
  - Dateiformat: verschlüsselter JSON-Snapshot vs. SQLite-Snapshot; Schema-Version, App-Version, Metadaten.
  - Schlüsselableitung: Argon2id-Parameter (Memory, Iterationen, Parallelität) für Mobile; Salt/Nonce-Handling; Passphrase-Policy.
  - Integrität/Authentizität: AES-256-GCM, Associated Data, Nonce-Wiederverwendung vermeiden.
  - Restore: Replace-all, Schema-Migration, Fehlerfälle (falsche Passphrase, korrupte Datei, neuere Version).
  - Android: Auto-Backup der DB verhindern; Share-Sheet/File-Provider; App-Sperre (local_auth) und Timeout.
  - Flutter-Paketempfehlungen und bekannte Fallstricke.
- Output: `.scratch/saldovo-mvp/research/04-encrypted-backup.md` mit empfohlenem Format, Parametern, Paketen, Restore-Strategie und Security-Checkliste.

## Answer

Research-File: [04-encrypted-backup.md](../research/04-encrypted-backup.md)

1. **Format:** Versionierter, verschlüsselter **JSON-Snapshot** statt SQLite-Datei-Snapshot. UTF-8-Container mit `magic`, `formatVersion`, `createdAt`, App-Version, `schemaVersion` und selbstbeschreibenden KDF-/Cipher-Parametern; Ciphertext und MAC base64-kodiert. DEFLATE vor der Verschlüsselung. UUIDs, `updated_at` und Soft-Deletes bleiben erhalten (Sync-Basis, aber kein Merge-Format).
2. **KDF:** **Argon2id v1.3 (0x13)**, `m=65536 KiB` (64 MiB), `t=3`, `p=1`, Salt 16 Byte pro Backup, Output 32 Byte. Fallback-Profile 32 MiB/t=3 und 19 MiB/t=2. Passphrase mindestens 12 Zeichen plus Stärkeprüfung (besser 15+ oder 5–6 Wörter), max. 1024 UTF-8-Bytes, Unicode/Leerzeichen erlaubt, NFC-normalisiert, keine Wiederherstellung, kein Hinweis.
3. **AEAD:** **AES-256-GCM**, 12-Byte-Nonce, 16-Byte-Tag. Der Header (inkl. KDF-Parameter, Salt, Nonce, Schema-/App-Version) wird als **AAD** authentifiziert. Pro Backup frischer Salt ⇒ frischer Key ⇒ Nonce-Reuse über Dateien praktisch ausgeschlossen. XChaCha20-Poly1305 ist für v1 nicht nötig, aber eine Option für spätere Sync-Szenarien mit langlebigem Key.
4. **Restore:** Import nur in eine **Staging-DB**, dann `PRAGMA integrity_check`/`foreign_key_check`, atomarer Rename und Journal für Crash-Recovery; nie direkt in die Live-DB. Älteres `schemaVersion` per JSON-Migration, neueres ablehnen. Falsche Passphrase/korrupte Datei ergeben dieselbe generische Meldung; Fehler vor dem Swap lassen die Live-Daten unverändert.
5. **Android:** `android:allowBackup="false"` **plus** `fullBackupContent` (API ≤ 30) **plus** `dataExtractionRules` (API ≥ 31) für **cloud-backup und device-transfer**. Backup-Dateien im Cache, Export über `share_plus`/FileProvider (`content://`, kein `file://`), Import über `file_picker`/SAF. App-Sperre über `local_auth` mit Geräte-PIN-Fallback und Timeout (Default 60 s); sie ist **keine** DB-Verschlüsselung.
6. **Pakete:** `cryptography` 2.9.0 für Argon2id **und** AES-GCM, plus `cryptography_flutter` 2.3.4 für AES-GCM-Beschleunigung (Argon2id bleibt pure Dart; `FlutterCryptography.enable()` ist nötig). `argon2` 1.0.1 nur als Fallback (seit 2021 unverändert, alte Defaults); `pointycastle` nicht nötig; `archive` optional. Dazu `local_auth` 3.0.2, `share_plus` 13.3.1, `file_picker` 13.5.0, `package_info_plus` 10.2.2, `unorm_dart` 0.3.4.
7. **Konkrete Limits:** max. 64 MiB Backup-Datei, max. 128 MiB dekomprimierter Payload; KDF-Grenzen beim Restore: Memory 19–128 MiB, Iterationen 1–10, Parallelität 1–4, Salt 16–64 Byte. Damit werden Decompression-Bombs und KDF-DoS verhindert.
8. **Sicherheitscheckliste und Testplan** liegen im Research-File: RFC-9106-Argon2id-Testvektor, AES-GCM-Testvektoren, AAD-/Nonce-Manipulation, falsche Passphrase, abgeschnittene Dateien, Schema neu/alt, doppelte UUIDs, fehlende Referenzen, Disk-full, Crash an jedem Swap-Schritt, 50k-Buchungen-Round-Trip, Android-`bmgr`/D2D-Tests.
9. **Größte Restrisiken:** schwache/verlorene Passphrase und ein Restore-Bug, der die Live-DB beschädigt. Beides wird durch Passphrase-Policy, Staging-/Swap-Architektur und Tests adressiert.
10. **Offen für Ticket 16:** genaue App-Lock-Timeout-Optionen, Autofill/Passwortmanager, Pre-restore-Kopie, Backup-Vorschau-Metadaten, „Save to file“ zusätzlich zum Share-Sheet, Umgang mit Soft-Deletes/Einstellungen im Backup.

## Comments

- 2026-12-09: Backup-Format und Krypto-Design bleiben gültig. Die Flutter-Paketwahl (`cryptography`, `local_auth`, `share_plus`, …) wird bei einem React-Native-Wechsel im Rahmen von [Ticket 21](21-stack-decision-react-native.md) neu geprüft.
- 2026-12-09: Revision abgeschlossen. **Flutter bleibt** ([Ticket 21](21-stack-decision-react-native.md)); Format, Krypto-Parameter und Flutter-Paketwahl gelten unverändert.

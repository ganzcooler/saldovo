# Research: Verschlüsseltes Backup – Format, Krypto & Android

- **Datum:** 6. Dezember 2026
- **Ticket:** `.scratch/saldovo-mvp/issues/04-encrypted-backup.md`
- **Status:** abgeschlossen (Research)
- **Kontext:** Lokales Android-Kern-MVP, Flutter, drift/SQLite, minSdk 26, 50k Buchungen/10 Jahre, keine Cloud, keine Telemetrie, GPL-3.0.

## TL;DR

1. **Format:** Verschlüsselter **JSON-Snapshot** (logische Entitäten), kein SQLite-Datei-Snapshot. JSON ist portabel, migrations- und testfreundlich, enthält UUIDs/`updated_at`/Soft-Deletes und ist damit als Basis für eine spätere Sync-Schicht geeignet. SQLite-Snapshots sind kompakter, aber schema-gekoppelt, opak und schlechter migrierbar.
2. **Container:** UTF-8-JSON mit kleinem Klartext-Header (Formatversion, App-Version, Schema-Version, KDF-/Cipher-Parameter, Salt, Nonce) und base64-kodiertem Ciphertext + MAC. Keine sensitiven Daten im Klartext-Header.
3. **KDF:** **Argon2id v1.3 (0x13)**, `m = 65536 KiB` (64 MiB), `t = 3`, `p = 1`, Salt 16 Byte, Output 32 Byte. Das entspricht dem RFC-9106-Profil „64 MiB, 3 Pässe“ für speicherbeschränkte Umgebungen, angepasst auf `p = 1` für Mobile.
4. **AEAD:** **AES-256-GCM**, 12-Byte-Nonce, 16-Byte-Tag. Der Header wird als **Associated Data (AAD)** authentifiziert, damit KDF-/Cipher-Parameter und Metadaten nicht manipuliert werden können. Pro Backup ein frischer Salt ⇒ frischer Key ⇒ Nonce-Reuse über Dateien hinweg praktisch ausgeschlossen.
5. **Passphrase:** Mindestens 12 Zeichen **plus** Stärkeprüfung; empfohlen 5–6 Wörter oder 16+ Zufallszeichen. Maximal 1024 UTF-8-Bytes, Unicode erlaubt, keine Kompositionsregeln, kein Trimming, keine Wiederherstellung, kein Hinweis. NFC-Normalisierung vor UTF-8.
6. **Restore:** **Staging-DB + atomarer Swap**, nie direkt in die Live-DB importieren. Vor dem Swap `PRAGMA integrity_check` und `PRAGMA foreign_key_check`; Journal-Datei für Crash-Recovery. Fehler vor dem Swap lassen die Live-Daten unverändert.
7. **Android:** `android:allowBackup="false"` **und** `fullBackupContent` (API ≤ 30) **und** `dataExtractionRules` (API ≥ 31) für **cloud-backup und device-transfer**. Auf Android 12+ reicht `allowBackup=false` bei manchen Herstellern nicht für D2D.
8. **Share/Restore:** Export über Share-Sheet (`share_plus`, FileProvider/content-URI), Datei im Cache und danach löschen. Import über SAF (`file_picker`), Größenlimit vor dem Einlesen.
9. **App-Sperre:** `local_auth` mit Geräte-PIN/Pattern-Fallback, Lock bei Kaltstart und nach konfigurierbarem Hintergrund-Timeout (Default 60 s). App-Sperre ist **keine** Verschlüsselung der Live-DB.
10. **Pakete:** `cryptography` 2.9.0 für Argon2id **und** AES-GCM; `cryptography_flutter` 2.3.4 beschleunigt AES-GCM, **nicht** Argon2id. `argon2` 1.0.1 nur als Fallback (seit 2021 unverändert, alte Defaults). `pointycastle` nicht nötig. `archive` optional; `dart:io`-`ZLibCodec` reicht für Android.

---

## 1. Anforderungen und Annahmen

Aus Map und Ticket:

- Nur Android, minSdk 26, lokale App-Sandbox, keine Cloud, keine Telemetrie.
- Verschlüsseltes lokales Backup mit Export und Import.
- Später sync-taugliches Datenmodell: UUIDs, `updated_at`, Soft Deletes; **keine** Sync-Implementierung in v1.
- 50k Buchungen über 10 Jahre; Backup darf einige Sekunden dauern, Restore darf nicht partiell fehlschlagen.
- Restore ersetzt **alle** Daten nach Bestätigung (Replace-all).
- Optionale App-Sperre über Biometrie/Geräte-PIN.
- Android-Auto-Backup der DB muss verhindert werden.

**Wichtige Abgrenzung:** „Sync-taugliches Backup“ bedeutet hier: Die exportierten Entitäten behalten stabile IDs und Zeitstempel, sodass eine spätere Sync-Engine dieselbe logische Struktur nutzen kann. Es bedeutet **nicht**, dass eine einzelne Backup-Datei zwischen Geräten gemerged werden kann. Dafür braucht es ein Sync-Protokoll (Change-Log, Konfliktauflösung, ggf. per-Entity-Verschlüsselung) – out of scope.

---

## 2. Threat Model

### 2.1 Schutzziele

| Ziel | Bedeutung |
|---|---|
| **Vertraulichkeit** | Wer die Backup-Datei erhält, aber nicht die Passphrase kennt, darf keine Finanzdaten lesen können. |
| **Integrität/Authentizität** | Manipulation an Header, Ciphertext oder Metadaten muss beim Restore erkannt werden. |
| **Verfügbarkeit** | Ein abgebrochener oder fehlgeschlagener Restore darf die vorhandenen Daten nicht zerstören. |
| **Keine unbeabsichtigte Exposition** | Android Auto-Backup/D2D, Cache-Dateien, Logs, Screenshots und Tastatur-Caches dürfen keine Klartextdaten preisgeben. |

### 2.2 Angreifer

- Person, die die Backup-Datei in Cloud, E-Mail, Messenger oder auf einem USB-Stick findet/erhält (Offline-Rateversuche).
- Person mit kurzzeitigem physischem Zugriff auf das entsperrte oder gesperrte Gerät (App-Sperre, Screenshots, Recents).
- Beschädigte/abgeschnittene Datei, fehlerhafte Speicherkarte, abgebrochener Schreibvorgang.
- Böswillige Backup-Datei mit manipulierten KDF-Parametern (DoS), falschem Schema oder übergroßen Daten (Decompression Bomb).

### 2.3 Nicht im Scope

- Gerootetes/kompromittiertes Gerät, Malware, Keylogger, Forensic-Auslesung der Live-DB.
- Cloud-Provider-Kompromittierung (die Datei ist trotzdem E2E-verschlüsselt, aber der Provider sieht Metadaten).
- Multi-Device-Konflikte, Cloud-Sync, Wiederherstellung ohne Passphrase.
- Post-Quanten-Sicherheit (AES-256/Argon2id sind für den MVP ausreichend; spätere Migration über Formatversion).

**Kernaussage:** Die Passphrase ist der schwächste Punkt. Argon2id erhöht die Kosten pro Rateversuch, kann aber eine schwache Passphrase nicht retten. Deshalb ist die Passphrase-Policy (Abschnitt 4.3) sicherheitsrelevant, nicht nur UX.

---

## 3. Dateiformat

### 3.1 JSON-Snapshot vs. SQLite-Snapshot

| Kriterium | Verschlüsselter JSON-Snapshot | Verschlüsselter SQLite-Snapshot |
|---|---|---|
| Portabilität | Hoch: logische Entitäten, unabhängig von SQLite-Version/Page-Size | Niedrig: an Schema, SQLite-Version, ggf. Page-Size gebunden |
| Migration | Gut: Schema-Version + explizite JSON-Migrationen | Schwierig: alte DDL/`user_version` nötig; Schema-Drift |
| Sync-Vorbereitung | Gut: UUIDs, `updated_at`, `deleted_at` bleiben erhalten | Schlecht: interne RowIDs/Pages, kein logisches Diff |
| Testbarkeit | Gut: Golden-Dateien, Fuzzing, menschenlesbar nach Entschlüsselung | Schlecht: opak, Binärvergleich |
| Größe | Größer, aber mit DEFLATE gut komprimierbar | Kleiner |
| Performance | 50k Buchungen: JSON ca. 15–30 MB, deflate ca. 3–8 MB; in Isolate handhabbar | Schneller zu erzeugen |
| Gelöschte Daten | Nur explizit exportierte Soft-Deletes | Freie Datenbankseiten können gelöschte Daten enthalten (forensisch) |
| WAL/SHM | Kein Problem | Konsistenz-/WAL-Handling nötig |
| Zukunftssicherheit | Hoch: Formatversion, Felder ergänzbar | Gering: jede Schemaänderung koppelt das Backup |

**Entscheidung:** JSON-Snapshot. SQLite bleibt das Live-Format; das Backup ist ein logischer Export. Falls JSON bei 50k Buchungen zu groß/langsam wird, kann `formatVersion 2` einen SQLite-Snapshot im selben Container verwenden – der Container ist davon unabhängig.

SQLite bietet für einen Snapshot `VACUUM INTO` (konsistente, kompakte Kopie, löscht freie Datenbankseiten) oder die Online-Backup-API; beide sind für ein logisches, sync-vorbereitetes Format aber nicht ideal. `VACUUM INTO` kann bei Stromausfall eine unvollständige/korrupte Zieldatei hinterlassen; die Backup-API ist transaktionaler, aber weiterhin schema-gekoppelt. [SQLite Backup API](https://www.sqlite.org/backup.html), [VACUUM INTO](https://www.sqlite.org/lang_vacuum.html#vacuuminto)

### 3.2 Empfohlenes Container-Format (Saldovo backup v1)

Ein einziges UTF-8-JSON-Dokument. Binäre Felder als Standard-Base64 (RFC 4648 §4). Kein ZIP, kein Tar, keine eigene Binärstruktur in v1.

```json
{
  "magic": "SALDOVO-BACKUP",
  "formatVersion": 1,
  "createdAt": "2026-12-06T20:15:00.000Z",
  "app": {
    "version": "1.0.0",
    "buildNumber": 1,
    "platform": "android"
  },
  "schemaVersion": 3,
  "kdf": {
    "algorithm": "argon2id",
    "version": 19,
    "memoryKiB": 65536,
    "iterations": 3,
    "parallelism": 1,
    "salt": "<base64, 16 Byte>"
  },
  "cipher": {
    "algorithm": "AES-256-GCM",
    "nonce": "<base64, 12 Byte>",
    "tagLength": 16
  },
  "payload": {
    "encoding": "json",
    "compression": "deflate",
    "ciphertext": "<base64>"
  },
  "mac": "<base64, 16 Byte>"
}
```

**Begründungen:**

- `magic` + `formatVersion` ermöglichen eine klare Ablehnung fremder/neuerer Dateien.
- `createdAt` in UTC mit `Z` (RFC 3339) für Anzeige und Sortierung; keine lokale Zeitzone.
- `app.version`/`buildNumber` sind informativ; sie steuern **nicht** die Kompatibilität. Das tut `schemaVersion`.
- `kdf`/`cipher` sind vollständig selbstbeschreibend; der Restore kann alte Parameter weiterhin lesen.
- `salt`/`nonce` sind öffentlich; sie müssen nicht verschlüsselt werden, aber authentifiziert (AAD).
- `mac` separat statt an den Ciphertext angehängt: klarer, einfacher zu validieren, keine doppelte Nonce-Speicherung. `cryptography` liefert `SecretBox` mit getrenntem `mac`.
- Base64 kostet ca. 33 % Overhead; bei 3–8 MB komprimiertem Payload ist das akzeptabel. Ein binärer Container (z. B. Magic + Header-Länge + Header + Ciphertext + Tag) wäre für `formatVersion 2` eine Optimierung.

**Alternative:** Ein binärer Container mit fester Header-Struktur vermeidet JSON-Parser-Ambiguitäten (z. B. doppelte Keys) und Base64-Overhead. Für den MVP ist JSON einfacher zu debuggen, zu testen und zu versionieren. Doppelte JSON-Keys sollten beim Parsen abgelehnt werden, falls der Parser das unterstützt; ansonsten ist das ein bekanntes, geringes Restrisiko.

**Wichtig:** Der Klartext-Header ist für jeden lesbar, der die Datei hat. Deshalb enthält er nur technische Metadaten (Format, Zeitstempel, App-/Schema-Version, KDF-/Cipher-Parameter, Salt, Nonce) – keine Kontostände, keine Anzahl Buchungen, keinen Nutzernamen, keine Geräte-ID.

### 3.3 AAD (Associated Data)

Die AAD wird **nicht** verschlüsselt, aber von GCM authentifiziert. Sie muss auf beiden Seiten byte-identisch sein. Empfohlen: eine kanonische, zeilenbasierte ASCII-Zeichenkette, die aus den geparsten Header-Feldern gebaut wird – **nicht** aus dem rohen JSON-Text, damit Pretty-Printing/Whitespace keine Rolle spielt.

Beispiel:

```text
saldovo-backup-v1
formatVersion=1
createdAt=2026-12-06T20:15:00.000Z
appVersion=1.0.0
buildNumber=1
platform=android
schemaVersion=3
kdf=argon2id;version=19;memoryKiB=65536;iterations=3;parallelism=1;salt=<base64>
cipher=AES-256-GCM;nonce=<base64>;tagLength=16
payload=json;compression=deflate;encoding=utf-8
```

Regeln:

- Felder in fester Reihenfolge, `\n` als Trenner, **kein** trailing newline.
- Werte dürfen keine `\n` enthalten; App-Version auf `[0-9A-Za-z.+-]` beschränken; Base64 enthält keine Zeilenumbrüche.
- Die AAD bindet Formatversion, Zeitstempel, App-Version, Schema-Version, KDF-Parameter, Salt, Cipher, Nonce und Payload-Format.
- Ein Angreifer kann damit keine KDF-Parameter „downgraden“, keine Schema-Version ändern und keine Metadaten unterschieben, ohne die GCM-Authentifizierung zu brechen.
- Die AAD enthält **keine** sensitiven Daten (keine Kontostände, keine Anzahl Buchungen, keinen Nutzernamen).

### 3.4 Payload (nach Entschlüsselung und Dekompression)

```json
{
  "format": "saldovo-data",
  "formatVersion": 1,
  "schemaVersion": 3,
  "exportedAt": "2026-12-06T20:15:00.000Z",
  "app": { "version": "1.0.0", "buildNumber": 1 },
  "counts": {
    "accounts": 5,
    "categories": 24,
    "transactions": 12345,
    "budgets": 36,
    "settings": 8
  },
  "data": {
    "accounts": [],
    "categories": [],
    "transactions": [],
    "budgets": [],
    "settings": []
  }
}
```

**Entity-Regeln:**

- Jede Entität hat `id` (UUID, kanonisch klein), `created_at`, `updated_at`, optional `deleted_at` (Soft Delete). Zeitstempel als UTC-ISO-8601-String mit `Z`, z. B. `2026-12-06T20:15:00.000Z` (RFC 3339).
- Geldbeträge als **Integer-Cent**, nie als Float. Beträge bleiben unter 2^53, damit eine spätere JS/Web-Nutzung keine Präzisionsprobleme bekommt.
- Keine SQLite-RowIDs, keine Auto-Increment-IDs, keine internen Drift-Tabellen exportieren. UUIDs sind die stabilen Identitäten.
- Referenzen (z. B. `account_id`, `category_id`, `target_account_id`) bleiben UUIDs. Beim Import werden sie validiert.
- Soft-deleted Datensätze werden exportiert (für Sync/Historie), aber in der UI wie gelöscht behandelt. Das muss in der Backup-Beschreibung stehen, damit Nutzer nicht über „gelöschte“ Daten in der Datei überrascht sind.
- `settings`: nur Nutzerpräferenzen (Theme, Locale, Budget-Einstellungen, Onboarding-Status). **Nicht** exportieren: `app_lock_enabled`, Biometrie-Flags, letzte Backup-Zeit, gerätespezifische IDs, Keystore-Referenzen. Diese bleiben gerätegebunden.
- Keine abgeleiteten Werte (Kontostände, Monatssummen) exportieren; sie werden nach dem Import neu berechnet. Das vermeidet Inkonsistenzen.

### 3.5 Metadaten und Versionierung

Drei unabhängige Versionen:

| Feld | Bedeutung | Änderung |
|---|---|---|
| `formatVersion` | Container-/Krypto-Format | Bei brechenden Änderungen (z. B. binärer Container, neues AEAD) |
| `schemaVersion` | Datenmodell/Entitäten | Bei jeder Drift-Schemaänderung, die die exportierten Felder betrifft |
| `app.version`/`buildNumber` | Informativ | Bei jedem Release; **kein** Kompatibilitätsgate |

**Regeln:**

- `formatVersion > supportedFormatVersion` ⇒ ablehnen: „Diese Sicherung wurde mit einer neueren Saldovo-Version erstellt. Bitte aktualisiere die App.“
- `schemaVersion > currentSchemaVersion` ⇒ ablehnen (gleiche Meldung).
- `schemaVersion < currentSchemaVersion` ⇒ auf einer Staging-DB bzw. im JSON migrieren; bei Fehler abbrechen, Live-Daten unverändert.
- Unbekannte Felder bei **gleicher** `schemaVersion` ignorieren (Vorwärtskompatibilität), aber Pflichtfelder validieren.
- `formatVersion` und `schemaVersion` müssen im Container und im Payload übereinstimmen; zusätzlich muss die AAD sie binden.

### 3.6 Kompression

- **DEFLATE (RFC 1951) im ZLIB-Container (RFC 1950)**, Level 6, **vor** der Verschlüsselung (compress-then-encrypt). Im Formatfeld heißt das kurz `deflate`.
- Kein ZIP: ZIP bringt eigene Verschlüsselung/Container-Logik, die wir nicht brauchen; außerdem ist ZIP als Ganzes komplexer und fehleranfälliger. `archive` kann DEFLATE/GZip, aber für Android reicht `dart:io`-`ZLibCodec`.
- Kein GZip-Header mit mtime, wenn Determinismus/keine Zeitleckage gewünscht ist; DEFLATE hat keinen Zeitstempel.
- **Größenlimits:** max. 64 MiB Backup-Datei (inkl. Base64-Overhead), max. 128 MiB dekomprimierter Payload. Das verhindert Decompression-Bombs und begrenzt den Speicherbedarf. Bei Überschreitung abbrechen, bevor JSON geparst wird.
- Kompression ist kein Sicherheitsmerkmal; sie reduziert nur die Dateigröße. Ein Kompressions-Orakel ist hier nicht relevant, weil keine vom Angreifer kontrollierten Daten mit Geheimnissen in einem Stream komprimiert werden.

### 3.7 Dateiname, MIME, Größe

- Dateiname: `saldovo-backup-YYYYMMDD-HHmmss.saldovo` (UTC), z. B. `saldovo-backup-20261206-201500.saldovo`.
- Endung: `.saldovo`.
- MIME beim Share: `application/octet-stream` (sicherer Default; viele Apps kennen `.saldovo` nicht). Optional zusätzlich ein Intent-Filter für `application/vnd.saldovo.backup+json` registrieren, aber nicht für v1 nötig.
- Keine Nutzernamen, Kontonamen oder Beträge im Dateinamen.
- Erwartete Größe bei 50k Buchungen: ca. 3–10 MB (komprimiert + Base64); das ist für Share-Sheet/SAF unproblematisch.
- Die Datei wird **verschlüsselt** geschrieben; Klartext-JSON wird nie auf Disk persistiert.

---

## 4. Schlüsselableitung

### 4.1 Argon2id-Parameter

**Empfehlung (Default):**

| Parameter | Wert | Begründung |
|---|---|---|
| Algorithmus | Argon2id | RFC 9106: MUST support; OWASP: erste Wahl; balanciert Side-Channel- und GPU-Widerstand |
| Version | 19 (`0x13`) | Aktuelle Argon2-Version 1.3; `cryptography` nutzt `19` ([Quelle](https://github.com/dint-dev/cryptography/blob/master/cryptography/lib/src/dart/argon2.dart)) |
| Memory `m` | 65536 KiB (64 MiB) | RFC-9106-Profil „64 MiB, 3 Pässe“ für speicherbeschränkte Umgebungen; auf Mobile gut machbar |
| Iterations `t` | 3 | Wie RFC-Profil; erhöht Zeitkosten |
| Parallelism `p` | 1 | Mobile: ein Thread, weniger Thermal-/Battery-Throttling, vorhersagbar; OWASP-Minimum-Konfigurationen nutzen ebenfalls `p=1` |
| Salt | 16 Byte, CSPRNG | RFC 9106: 128 Bit empfohlen; eindeutig pro Backup |
| Output | 32 Byte | AES-256-Key |
| Argon2-Secret/Pepper | keiner | Kein Server/Keystore-Zwang; Pepper wäre gerätegebunden und würde Restore auf neuen Geräten verhindern |
| Argon2-Associated-Data | keine | Die Header-Bindung erfolgt über die AEAD-AAD; Argon2-AAD wäre redundant |

**Einordnung:**

- OWASP nennt als Minimum u. a. `m=19456` (19 MiB), `t=2`, `p=1`. 64 MiB/3 Pässe liegen deutlich darüber. [OWASP Password Storage](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html)
- RFC 9106 empfiehlt für speicherbeschränkte Umgebungen `t=3`, `p=4`, `m=2^16` (64 MiB), Salt 128 Bit, Tag 256 Bit. Wir übernehmen memory/time, setzen aber `p=1` für Mobile-Predictability. OWASP betont, dass `p` weder Speicher noch Iterationen multipliziert; die Verteidigung wird primär von `m` und `t` bestimmt. [RFC 9106 §4](https://www.rfc-editor.org/rfc/rfc9106.html#section-4)
- `p=1` ist kein Sicherheitsverlust gegenüber `p=4` im Sinne des Speicher-/Zeitprodukts; es nutzt nur weniger Kerne. Für ein Backup, das einmal pro Export läuft, ist das ein guter Trade-off.

**Fallback-Profile (nur falls Benchmark auf Zielgerät zu langsam):**

| Profil | m | t | p | Einsatz |
|---|---:|---:|---:|---|
| Default | 65536 KiB | 3 | 1 | Midrange/High-end, Ziel 0,5–2 s |
| Low-end | 32768 KiB | 3 | 1 | Sehr langsame Geräte, Ziel < 3 s |
| Minimum | 19456 KiB | 2 | 1 | Absolutes OWASP-Minimum; nur wenn Default nicht machbar |

Die konkreten Parameter werden im Header gespeichert; ein Restore muss **alle** unterstützten Profile lesen können. Ein stilles Auto-Tuning pro Export ist möglich, erhöht aber die Testmatrix; für v1 besser ein festes Default-Profil und ein dokumentierter Fallback.

**Wichtig:** `cryptography` erwartet `memory` in **KiB** (1-kB-Blöcke), nicht in Bytes oder MB. `memory: 65536` = 64 MiB. [cryptography Argon2id API](https://pub.dev/documentation/cryptography/latest/cryptography/Argon2id-class.html)

### 4.2 Salt und Nonce

- **Salt:** 16 Byte aus einem CSPRNG (`Random.secure()` oder `cryptography`-`newNonce()`), **pro Backup neu**. Salt ist öffentlich und wird im Header gespeichert.
- **Warum pro Backup ein neuer Salt?** Dann ist jeder Backup-Key unterschiedlich. Selbst wenn versehentlich dieselbe Nonce verwendet würde, wäre der Key ein anderer. Das entschärft Nonce-Reuse über Dateien hinweg.
- **Nonce:** 12 Byte aus CSPRNG, **pro Verschlüsselung neu**. Nonce ist öffentlich und wird im Header gespeichert.
- **Nie:** Salt aus der Passphrase ableiten, Salt wiederverwenden, Nonce aus `DateTime.now()` oder einem nicht-persistenten Zähler ableiten.
- **Wiederholung:** Wenn ein Export abgebrochen und neu gestartet wird, neuen Salt und neue Nonce erzeugen. Keine Wiederverwendung von Zwischenständen.
- **Salt-Länge beim Restore validieren:** 16–64 Byte; alles andere ablehnen (DoS-/Format-Schutz).

### 4.3 Passphrase-Policy

**Harte Regeln:**

- Minimum **12 Zeichen** (besser 15+ oder 5+ Wörter). NIST SP 800-63B nennt 15 Zeichen als Untergrenze ohne MFA; für ein Backup ohne zweiten Faktor ist das die relevanteste Orientierung. [NIST SP 800-63B-4](https://pages.nist.gov/800-63-4/sp800-63b.html), [OWASP Authentication](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html)
- Maximum **1024 UTF-8-Bytes**; nicht abschneiden, sondern mit klarer Meldung ablehnen.
- **Unicode und Leerzeichen erlauben.** Keine Kompositionsregeln (kein „muss Großbuchstaben/Zahl/Sonderzeichen enthalten“).
- **Nicht trimmen.** Führende/abschließende Leerzeichen sind Teil der Passphrase; UI-Hinweis „Leerzeichen am Anfang/Ende zählen mit“.
- **Bestätigungsfeld** beim Erstellen; Vergleich nach NFC-Normalisierung.
- **Keine Wiederherstellung, kein Hinweis, keine Sicherheitsfrage.** Warnung: „Ohne diese Passphrase kann das Backup nicht wiederhergestellt werden.“ Checkbox/explizite Bestätigung vor dem Export.
- **Nicht speichern** – weder in SharedPreferences noch in der Backup-Datei noch in Logs/Crash-Reports.
- **Nicht periodisch erzwingen.** Ein Wechsel erfolgt durch neuen Export mit neuer Passphrase.
- **Blocklist/Stärkeprüfung:** Offline-zxcvbn oder eine mitgelieferte Common-Password-Liste; Score ≥ 3 anstreben. Kein Online-Check (keine Telemetrie, keine Netzverbindung).
- **Passwortmanager zulassen:** Autofill für die Passphrase ist besser als eine aufgeschriebene schwache Passphrase. Die App speichert sie trotzdem nicht selbst.
- **Getrennt aufbewahren:** Die Passphrase nicht in derselben Cloud-/E-Mail-Konversation wie die Backup-Datei speichern; idealerweise im Passwortmanager.
- **Nicht die Geräte-PIN wiederverwenden.** Explizit warnen: Die Backup-Passphrase sollte einzigartig und stärker als die Geräte-PIN sein.
- **Generierte Passphrase optional:** 5–6 Wörter aus einer Diceware-Liste (ca. 64–77 Bit) anbieten; Nutzer muss sie selbst sichern. Nicht automatisch in die Zwischenablage kopieren.

**Warum 12 statt 8?** Ohne MFA und bei einer Datei, die in einer Cloud landen kann, ist 8 zu schwach. 12 + Stärkeprüfung ist ein pragmatischer Kompromiss; 15+ oder 5 Wörter sind die klar sichere Empfehlung. Die App sollte die Empfehlung prominent zeigen, aber nicht durch übertriebene Regeln Nutzer zu vorhersehbaren Varianten treiben.

### 4.4 Unicode und Encoding

- Passphrase vor der Ableitung **NFC-normalisieren** (`unorm_dart` 0.3.4, Unicode 18) und dann **UTF-8** kodieren. `cryptography.deriveKeyFromPassword` nutzt UTF-8. [unorm_dart](https://pub.dev/packages/unorm_dart), [cryptography KdfAlgorithm](https://github.com/dint-dev/cryptography/blob/master/cryptography/lib/src/cryptography/kdf_algorithm.dart)
- Grund: „é“ kann als U+00E9 (NFC) oder „e“ + U+0301 (NFD) eingegeben werden. Ohne Normalisierung wäre dieselbe sichtbare Passphrase auf einem anderen Gerät/Keyboard ein anderer Key.
- Längenlimit in **UTF-8-Bytes** prüfen, nicht in Dart-`String`-Code-Units.
- Keine Case-Folding, keine Locale-spezifische Normalisierung.
- Beim Restore dieselbe Normalisierung verwenden; die Normalisierung ist Teil des Formats und muss dokumentiert und getestet werden.

### 4.5 Benchmark und Speicherbudget

- Ziel: Argon2id (64 MiB, t=3, p=1) in **0,5–2,0 s** auf einem typischen Midrange-Gerät (API 26–28, 2–3 GB RAM).
- Auf dem langsamsten unterstützten Gerät testen; wenn > 3 s oder OOM, auf 32 MiB/t=3 wechseln.
- Argon2id läuft **nicht** auf dem UI-Isolate. `cryptography` kann intern Isolates nutzen; trotzdem Fortschritt anzeigen und die UI nicht blockieren.
- Speicherreihenfolge: Key ableiten (Peak ~64 MiB) → Argon2-Speicher freigeben → JSON bauen/komprimieren/verschlüsseln. So liegen nicht 64 MiB Argon2 und 30 MB JSON gleichzeitig im Speicher.
- Beim Restore: zuerst entschlüsseln, dann dekomprimieren, dann parsen; Größenlimits einhalten. Bei 128 MiB Cap kann der Peak hoch werden; für 50k Buchungen reicht das. Empfehlung: **128 MiB dekomprimiert** als harte Obergrenze.
- `cryptography`-Argon2id ist pure Dart; `cryptography_flutter` beschleunigt es **nicht** (kein Argon2 in Android JCA). Das ist ein wichtiger Performance-Fallstrick. [cryptography_flutter „Behavior by algorithm“](https://pub.dev/packages/cryptography_flutter)

---

## 5. Verschlüsselung und Integrität

### 5.1 AES-256-GCM

| Parameter | Wert |
|---|---|
| Algorithmus | AES-256-GCM (AEAD) |
| Key | 32 Byte aus Argon2id |
| Nonce | 12 Byte (96 Bit), CSPRNG, pro Verschlüsselung neu |
| Tag | 16 Byte (128 Bit) |
| AAD | Kanonischer Header-String (Abschnitt 3.3) |
| Max. Klartext | 2^36 − 31 Byte (~64 GiB) laut RFC 5116; wir begrenzen auf 128 MiB |

AES-GCM ist ein AEAD-Verfahren: Es liefert Vertraulichkeit und Integrität in einem Schritt. RFC 5116 definiert `AEAD_AES_256_GCM` mit 32-Byte-Key, 12-Byte-Nonce und 16-Byte-Tag. [RFC 5116 §5.2](https://www.rfc-editor.org/rfc/rfc5116.html#section-5.2), [NIST SP 800-38D](https://csrc.nist.gov/pubs/sp/800/38/d/final)

GCM liefert **symmetrische** Authentizität: Wer die Passphrase kennt, kann gültige Dateien erzeugen. Es ist keine Signatur und bietet keine Nichtabstreitbarkeit. Für ein Single-User-Backup ist das genau richtig; für eine spätere Multi-User-/Sync-Situation mit unterschiedlichen Vertrauensdomänen wäre zusätzlich eine Signatur oder per-Entity-Authentisierung nötig.

### 5.2 Warum AES-GCM hier passt

- **Standard und verbreitet:** NIST-standardisiert, in Android JCA/Conscrypt und in `cryptography_flutter` über Plattform-APIs verfügbar.
- **Hardware-Beschleunigung:** Auf ARMv8-CPUs mit AES-Extensions typischerweise sehr schnell; `cryptography_flutter` meldet für AES-GCM bis zu ~50× schnellere Plattform-Implementierung gegenüber pure Dart. [cryptography_flutter](https://pub.dev/packages/cryptography_flutter)
- **Nonce-Länge reicht:** 96 Bit sind der Standard für GCM. Bei **einem Key pro Backup** und wenigen Messages pro Key ist das Geburtstagsrisiko irrelevant. Wir erzeugen pro Export einen frischen Key (frischer Salt), also gibt es gar keine langlebige Key/Nonce-Kombination.
- **Einfache API:** `AesGcm.with256bits()` + `SecretBox` + `aad`; weniger Angriffsfläche als eine Eigenkonstruktion aus CBC + HMAC.
- **Kein Bedarf für XChaCha:** XChaCha20-Poly1305 mit 192-Bit-Nonce ist dann interessant, wenn ein langlebiger Key viele Messages verschlüsselt (z. B. Sync mit per-Entity-Verschlüsselung). Für einzelne Backup-Dateien bringt es keinen praktischen Vorteil und ist in Flutter/Android weniger gut beschleunigt.

### 5.3 Nonce-Handling und GCM-Fallstricke

- **Nonce nie mit demselben Key wiederverwenden.** GCM-Nonce-Reuse bricht Vertraulichkeit **und** Integrität: Angreifer können XOR der Klartexte rekonstruieren und den GHASH-Key erlernen; danach sind Fälschungen trivial. [RFC 5116 §5.1.1](https://www.rfc-editor.org/rfc/rfc5116.html#section-5.1.1)
- **Frischer Salt pro Backup ⇒ frischer Key.** Zusätzlich frische 12-Byte-Nonce pro Verschlüsselung. Das ist Defense-in-Depth.
- **Keine zeitbasierten Nonces.** `DateTime.now()` ist keine Nonce; zwei Exporte in derselben Millisekunde wären eine Katastrophe.
- **Kein Counter ohne Persistenz.** Ein Zähler müsste crash-sicher gespeichert werden; für Backup nicht nötig.
- **Tag nicht abschneiden.** 16 Byte; `cryptography` liefert 16 Byte. Keine 12-/8-Byte-Tags akzeptieren.
- **AAD exakt gleich.** Schon ein anderes Newline oder eine andere Zahlformatierung bricht die Authentifizierung. AAD-Builder und Parser gemeinsam testen.
- **Erst authentifizieren, dann parsen.** `cryptography.decrypt` wirft `SecretBoxAuthenticationError` bei falschem MAC; erst danach dekomprimieren/JSON parsen. [cryptography SecretBox](https://pub.dev/documentation/cryptography/latest/cryptography/SecretBox-class.html)
- **Streaming:** `encryptStream`/`decryptStream` sind verfügbar, aber der GCM-Tag wird erst am Ende geprüft. Beim Restore nicht mit dem Parsen/Anwenden beginnen, bevor der Tag verifiziert ist; sonst kann ein Angreifer partiellen Klartext einschleusen. Für den MVP reicht In-Memory; bei größeren Dateien in eine Temp-Datei schreiben und bei MAC-Fehler löschen.
- **Keine selbstgebaute Krypto.** Kein AES-CBC + HMAC, kein ECB, kein „Passphrase als Key“. AEAD + KDF reichen.

### 5.4 AES-GCM vs. XChaCha20-Poly1305

| Kriterium | AES-256-GCM | XChaCha20-Poly1305 |
|---|---|---|
| Standard | NIST SP 800-38D, RFC 5116 | RFC 8439 + XChaCha-Draft (IRTF) |
| Nonce | 96 Bit | 192 Bit |
| Nonce-Misuse | Katastrophal bei Reuse | Deutlich robuster; 192-Bit-Zufallsnonce kollidiert praktisch nie |
| Android-Beschleunigung | Ja, JCA/Conscrypt, AES-Extensions | Nein in JCA; pure Dart/Software |
| Flutter-Unterstützung | `cryptography` + `cryptography_flutter` | `cryptography` (`Xchacha20.poly1305Aead`), keine Platform-Beschleunigung |
| Reifegrad | Sehr hoch | Hoch, aber im Flutter-Ökosystem weniger verbreitet |
| Einsatz hier | **Empfohlen** | Für spätere Sync-Szenarien mit langlebigem Key interessant |

**Begründung:** Bei einem Backup pro Export mit frischem Key ist die 96-Bit-Nonce von AES-GCM völlig ausreichend. XChaCha20-Poly1305 wäre die bessere Wahl, wenn ein Gerät viele Datensätze unter einem langlebigen Key verschlüsselt und Nonce-Reuse durch Bugs/Parallelität wahrscheinlicher wird. Diese Entscheidung kann mit `formatVersion 2` nachgeholt werden; der Container ist algorithmus-agnostisch.

### 5.5 `cryptography`-spezifische Fallstricke

- `AesGcm.with256bits()` verwendet standardmäßig 12-Byte-Nonces und 16-Byte-MACs. Keine anderen Längen übergeben; `checkParameters` wirft sonst `ArgumentError`.
- `SecretBox` speichert `nonce`, `cipherText`, `mac` getrennt. `SecretBox.concatenation()` hängt `nonce + cipherText + mac` aneinander; wenn du die Felder separat im JSON speicherst, nicht zusätzlich die Nonce im Ciphertext duplizieren.
- `decrypt` wirft `SecretBoxAuthenticationError` bei MAC-Fehler. Das ist der erwartete „falsche Passphrase oder manipuliert“-Fall. `ArgumentError` ist dagegen ein Format-/Parameterfehler und sollte anders gemeldet werden.
- `newNonce()` nutzt `Random.secure` (oder die konfigurierte RNG). Für Salt/Nonce ok; nicht durch `Random()` ersetzen. [cryptography Cipher](https://github.com/dint-dev/cryptography/blob/master/cryptography/lib/src/cryptography/cipher.dart)
- Die API-Doku enthält im AES-GCM-Beispiel einen Tippfehler (`decrypt` ruft `encrypt` auf). Nicht blind kopieren; eigene Round-Trip-Tests schreiben.
- `cryptography` ist Apache-2.0; kompatibel mit GPL-3.0 (nicht mit GPL-2.0). Das Projekt ist GPL-3.0, daher ok.

---

## 6. Restore

### 6.1 Ablauf

1. **Datei auswählen** über SAF (`file_picker`), Größe prüfen (max. 64 MiB), in den App-Cache streamen/kopieren.
2. **Container parsen:** JSON lesen, `magic`, `formatVersion`, Pflichtfelder, Base64-Längen, Algorithmus-IDs validieren. Bei Fehler: „Keine gültige Saldovo-Backup-Datei“, keine KDF-Ausführung.
3. **Klartext-Vorschau:** `createdAt`, `app.version`, `schemaVersion`, KDF-Profil. **Keine** Kontostände/Anzahl Buchungen vor der Entschlüsselung anzeigen (die stehen im verschlüsselten Payload).
4. **Passphrase abfragen.** KDF-Parameter aus dem Header validieren (Bereiche, Abschnitt 9), bevor Argon2id läuft. Das verhindert OOM/DoS durch `memoryKiB = 2^31`.
5. **Key ableiten** (Argon2id), **entschlüsseln** (AES-GCM, AAD). Bei MAC-Fehler: generische Meldung „Passphrase falsch oder Datei beschädigt“; keine Unterscheidung (verhindert ein Orakel). Nach 3 Fehlversuchen exponentielles UI-Delay (1 s, 2 s, 4 s, max. 30 s).
6. **Dekomprimieren** mit Größenlimit, **JSON parsen**, Typen/Felder validieren.
7. **Schema prüfen:** `schemaVersion` gegen `currentSchemaVersion`.
   - `>` ⇒ ablehnen (neuere App nötig).
   - `<` ⇒ JSON-Migration auf aktuelles Schema; bei Fehler abbrechen.
   - `==` ⇒ direkt importieren.
8. **Inhaltliche Validierung:** doppelte UUIDs, fehlende Referenzen, ungültige Beträge/Daten, Budget-Duplikate, Transfer-Konten, String-Längen. Bei Fehler: konkrete Meldung, **kein** Import.
9. **Staging-DB** im selben Verzeichnis wie die Live-DB anlegen (aktuelle Schema-Version), alle Entitäten in einer Transaktion importieren. `PRAGMA foreign_keys=ON`, Insert-Reihenfolge: Accounts/Categories → Transactions → Budgets → Settings.
10. **Staging verifizieren:** `PRAGMA integrity_check` = `ok`, `PRAGMA foreign_key_check` leer, Counts stimmen mit `counts` überein.
11. **Replace-all:** Live-DB schließen (WAL-Checkpoint ausführen), Live-DB → `saldovo.pre-restore.sqlite` umbenennen, Staging → Live-DB umbenennen. Veraltete `-wal`/`-shm` der alten DB löschen.
12. **Live-DB öffnen und erneut verifizieren.** Bei Erfolg: Caches/Provider invalidieren, Erfolg mit Counts anzeigen, alte DB nach erfolgreichem Start löschen (oder für eine Sitzung als Rollback behalten). Bei Fehler: alte DB zurückbenennen und Fehler melden.

### 6.2 Replace-all und atomarer Swap

**Niemals** `DELETE FROM ...` + Insert in die Live-DB. Ein Fehler mittendrin hinterlässt eine halb leere Datenbank. Stattdessen:

- Staging-Datei `saldovo.restore.sqlite` (oder `.tmp`) im selben Verzeichnis.
- Nach erfolgreicher Verifikation: `saldovo.sqlite` → `saldovo.pre-restore.sqlite`, `saldovo.restore.sqlite` → `saldovo.sqlite`.
- `File.rename` innerhalb desselben Verzeichnisses ist auf Android/Linux ein atomarer Rename auf Dateisystemebene; die Durability über Stromausfall ist ohne `fsync` des Verzeichnisses nicht garantiert. Deshalb Journal + Recovery.
- **WAL/SHM:** Beim Schließen der Live-DB führt SQLite normalerweise einen WAL-Checkpoint aus. Trotzdem vor dem Rename prüfen, dass keine `-wal`/`-shm`-Dateien mehr offen sind; nach dem Rename veraltete Dateien löschen, sonst könnte die neue DB eine alte WAL anwenden.
- **Speicherplatz:** Vor dem Restore prüfen, dass mindestens `2 × DB-Größe + Backup-Datei` frei ist. Bei zu wenig Platz früh abbrechen.
- **Rollback:** `saldovo.pre-restore.sqlite` erst löschen, wenn die neue DB geöffnet und verifiziert wurde. Bei App-Crash zwischen Rename und Verify entscheidet das Journal.

### 6.3 Schema-Migration

Zwei Ebenen:

1. **Live-DB-Migrationen:** Drift `schemaVersion` + `MigrationStrategy`/`stepByStep`, getestet mit `drift_dev make-migrations`. [Drift Migrations](https://drift.simonbinder.eu/migrations/)
2. **Backup-JSON-Migrationen:** Eine explizite Kette `v1 → v2 → v3` auf den geparsten Maps, bevor in die frische DB importiert wird. Das ist unabhängig von SQLite-DDL und mit Golden-Backup-Dateien testbar.

**Empfehlung:** JSON-Migrationen für Backups, Drift-Migrationen für die Live-DB. Beide mit denselben Fixture-Daten testen, damit sie nicht auseinanderlaufen. Für v1 gibt es nur `schemaVersion 1`, also keine Migration; die Struktur sollte aber von Anfang an vorgesehen sein.

**Warum nicht eine alte Staging-DB mit alter DDL anlegen?** Das würde erfordern, alte `CREATE TABLE`-Statements zur Laufzeit zu bundlen, und die Drift-Migrationen müssten auf einer künstlich alten DB laufen. Das ist mehr Komplexität als eine JSON-Transformationskette. Wenn die JSON-Migrationen zu aufwendig werden, ist die alte-DDL-Variante eine Alternative – aber erst ab mehreren Schema-Versionen.

### 6.4 Fehlerfälle

| Fall | Erkennung | Verhalten |
|---|---|---|
| Falsche Passphrase | GCM-MAC-Fehler | Generisch „Passphrase falsch oder Datei beschädigt“; Live-Daten unverändert; Backoff |
| Manipulierter Header/AAD | GCM-MAC-Fehler | Wie falsche Passphrase; keine Detailinfos |
| Manipulierter Ciphertext/Tag | GCM-MAC-Fehler | Wie falsche Passphrase |
| Abgeschnittene/korrupte Datei | JSON/Base64/Längenfehler | „Datei beschädigt“; keine KDF-Ausführung |
| Unbekanntes `formatVersion` | `>` supported | „Neuere App-Version nötig“; keine Änderung |
| Unbekanntes KDF/Cipher | Algorithmus-ID | „Nicht unterstützt“; keine Änderung |
| KDF-Parameter außerhalb der Grenzen | Bereichsprüfung | „Datei ungültig“; keine Argon2-Ausführung (DoS-Schutz) |
| Decompression Bomb | Größenlimit | „Datei zu groß“; keine Änderung |
| JSON-Schemafehler | Validierung | „Datei beschädigt/inkompatibel“; keine Änderung |
| `schemaVersion` neuer | Versionsvergleich | „Neuere App-Version nötig“ |
| `schemaVersion` älter | Versionsvergleich | Migration; bei Fehler „inkompatibel“, keine Änderung |
| Doppelte UUIDs | Set-Prüfung | „Datei beschädigt“; keine Änderung |
| Fehlende Referenzen | FK-Prüfung | „Datei beschädigt“ (mit Anzahl); keine Änderung |
| Counts stimmen nicht | Count-Vergleich | „Datei beschädigt“; keine Änderung |
| Zu wenig Speicherplatz | Freispeicherprüfung/IO-Fehler | „Nicht genügend Speicherplatz“; keine Änderung |
| App während Restore getötet | Journal beim Start | Swap abschließen oder zurückrollen; Live-DB nie halb importiert |
| Fehler nach Swap | Verify der Live-DB | Alte DB zurück; falls Rollback fehlschlägt, beide Dateien behalten und Support-Hinweis |
| Backup von anderem Gerät/Nutzer | Kein Nutzerfeld; Format gültig | Erlauben, aber warnen: „Enthält alle Saldovo-Daten aus diesem Backup“ |
| Leere Datenbank | Counts = 0 | Erlauben; Erfolg mit 0 anzeigen |

### 6.5 Abgebrochener Restore / Crash-Recovery

Journal-Datei `restore.journal` (JSON) im App-Support-Verzeichnis:

```json
{
  "state": "prepared",
  "livePath": ".../saldovo.sqlite",
  "stagedPath": ".../saldovo.restore.sqlite",
  "backupPath": ".../saldovo.pre-restore.sqlite",
  "startedAt": "2026-12-06T20:15:00.000Z"
}
```

Zustände:

- `prepared`: Staging existiert, Live unverändert. Beim Start: Staging löschen, Journal löschen.
- `swapping`: Rename begonnen. Beim Start: prüfen, welche Datei existiert; wenn Live fehlt und Staging existiert, Swap abschließen; wenn beide existieren, Verify; bei Fehler zurückrollen.
- `verifying`: Live ist die neue DB; Verify erneut ausführen; bei Erfolg Journal löschen, bei Fehler alte DB zurück.
- `done`: Journal löschen.

Wichtig: Das Journal darf **keine** Passphrase und keinen Key enthalten. Es enthält nur Pfade und Status.

---

## 7. Android

### 7.1 Auto-Backup der DB verhindern

Android Auto Backup ist standardmäßig aktiv (`android:allowBackup` default `true`) und sichert u. a. Dateien aus `getFilesDir()`, `getDatabasePath()` (also die Drift-DB) und SharedPreferences. [Android Auto Backup](https://developer.android.com/identity/data/autobackup)

**Maßnahmen (alle drei):**

1. `android:allowBackup="false"` im `<application>`.
2. `android:fullBackupContent="@xml/backup_rules"` für Android 11 und niedriger.
3. `android:dataExtractionRules="@xml/data_extraction_rules"` für Android 12+.

**Warum alle drei?** Auf Android 12+ kann `allowBackup="false"` bei manchen Herstellern Cloud-Backup deaktivieren, aber **nicht** Device-to-Device-Transfer. Die neuen `dataExtractionRules` trennen `cloud-backup` und `device-transfer` explizit. [Android 12 Backup-Änderungen](https://developer.android.com/about/versions/12/backup-restore)

**Beispiel `AndroidManifest.xml` (Auszug):**

```xml
<application
    android:allowBackup="false"
    android:fullBackupContent="@xml/backup_rules"
    android:dataExtractionRules="@xml/data_extraction_rules">
    <!-- weitere Attribute -->
</application>
```

**`res/xml/backup_rules.xml` (API ≤ 30):**

```xml
<?xml version="1.0" encoding="utf-8"?>
<full-backup-content>
    <exclude domain="database" path="." />
    <exclude domain="sharedpref" path="." />
    <exclude domain="file" path="." />
    <exclude domain="root" path="." />
    <exclude domain="external" path="." />
</full-backup-content>
```

**`res/xml/data_extraction_rules.xml` (API ≥ 31):**

```xml
<?xml version="1.0" encoding="utf-8"?>
<data-extraction-rules>
    <cloud-backup disableIfNoEncryptionCapabilities="true">
        <exclude domain="database" path="." />
        <exclude domain="sharedpref" path="." />
        <exclude domain="file" path="." />
        <exclude domain="root" path="." />
        <exclude domain="external" path="." />
    </cloud-backup>
    <device-transfer>
        <exclude domain="database" path="." />
        <exclude domain="sharedpref" path="." />
        <exclude domain="file" path="." />
        <exclude domain="root" path="." />
        <exclude domain="external" path="." />
    </device-transfer>
</data-extraction-rules>
```

Hinweise:

- `disableIfNoEncryptionCapabilities="true"` stellt sicher, dass Cloud-Backup nur mit Client-Side-Encryption läuft. Da wir ohnehin alles ausschließen, ist es Defense-in-Depth.
- Keine `<include>`-Regeln verwenden, sonst ändert sich das Default-Verhalten.
- `getCacheDir()`, `getCodeCacheDir()` und `getNoBackupFilesDir()` sind **immer** vom Auto-Backup ausgeschlossen. Backups für das Share-Sheet daher in den Cache schreiben, nicht in `files/`. [Android Auto Backup: Files that are backed up](https://developer.android.com/identity/data/autobackup)
- Optional zusätzlich die DB in `getNoBackupFilesDir()` legen; das erfordert aber einen Plattform-Kanal, weil `path_provider` dieses Verzeichnis nicht direkt anbietet. `allowBackup=false` + Rules reichen für v1.
- Android 16 QPR2 ergänzt `<cross-platform-transfer platform="ios">` in `dataExtractionRules`. Für Saldovo v1 (Android-only) nicht relevant; bei einem späteren iOS-Client ebenfalls excluden. [Android Auto Backup: Cross-Platform Transfers](https://developer.android.com/identity/data/autobackup)
- `adb backup` ist für Apps mit `targetSdk >= 31` standardmäßig ausgeschlossen (außer `debuggable=true`). Nicht als Testmechanismus einplanen. [Android 12 Backup-Änderungen](https://developer.android.com/about/versions/12/backup-restore)
- **Test:** `adb shell bmgr backupnow <package>` und Logcat prüfen; für D2D das Script aus der Android-Doku verwenden. [Test backup and restore](https://developer.android.com/identity/data/testingbackup)

### 7.2 Share-Sheet und FileProvider

- **Paket:** `share_plus` 13.3.1 (BSD-3). Es nutzt `ACTION_SEND` und einen eigenen FileProvider; für App-private Cache-Dateien sind keine Storage-Permissions nötig. [share_plus](https://pub.dev/packages/share_plus)
- **Ablauf:** Verschlüsselte Datei in `getTemporaryDirectory()/backups/` schreiben, `SharePlus.instance.share(ShareParams(files: [XFile(path, mimeType: 'application/octet-stream')], subject: 'Saldovo Backup'))`, danach Datei löschen (oder beim nächsten App-Start aufräumen).
- **FileProvider-Regeln:** `android:exported="false"`, `android:grantUriPermissions="true"`, nur `cache-path` für `backups/` freigeben. Keine `root`-/`files`-Pfade.
- **Content-URI statt `file://`:** `file://`-URIs führen auf Android 7+ zu `FileUriExposedException`; FileProvider erzeugt `content://`-URIs mit temporärer Leseberechtigung (`FLAG_GRANT_READ_URI_PERMISSION`). [FileProvider](https://developer.android.com/reference/androidx/core/content/FileProvider)
- **MIME:** `application/octet-stream`; die Datei ist verschlüsselt und soll nicht als JSON in einem Texteditor geöffnet werden. Ein optionaler Intent-Filter für `application/vnd.saldovo.backup+json` kann später „Öffnen mit Saldovo“ ermöglichen.
- **Aufräumen:** `share_plus` weist explizit darauf hin, dass temporäre Dateien aus `XFile.fromData` im Cache liegen und regelmäßig gelöscht werden sollten. Besser eine eigene Datei mit kontrolliertem Pfad schreiben und nach dem Share-Ergebnis löschen. [share_plus: Known Issues](https://pub.dev/packages/share_plus)
- **Keine Cloud-Automatik:** Das Share-Sheet lässt den Nutzer selbst wählen; die App lädt nichts hoch. Die Datei ist bereits verschlüsselt, auch wenn sie in Google Drive/OneDrive landet.

### 7.3 Restore-Datei auswählen

- **Paket:** `file_picker` 13.5.0 (MIT). Es nutzt den nativen Android-Picker (SAF) und benötigt keine Storage-Permission für den vom Nutzer ausgewählten `content://`-URI. [file_picker](https://pub.dev/packages/file_picker)
- **API (v13):** `FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['saldovo'])`; danach `PlatformFile.readAsBytes()` oder `readAsByteStream()`. Die alten `withData`/`withReadStream`-Parameter sind entfernt.
- **Größenlimit:** Vor dem vollständigen Einlesen `length()` prüfen; max. 64 MiB. Bei Cloud-Providern kann die Größe unbekannt sein; dann streamen und während des Lesens abbrechen.
- **Lost Data:** Android kann die App während des Pickers killen. `FilePickerAndroid.retrieveLostData()` beim Start des Restore-Screens aufrufen und das Ergebnis wiederherstellen. [file_picker: Recover a pick on Android](https://pub.dev/packages/file_picker)
- **Kein `file://`:** Immer den vom Picker gelieferten `content://`-URI/Stream verwenden; nicht den Pfad als `File` öffnen, wenn er nicht lesbar ist.

### 7.4 App-Sperre und Timeout

**Paket:** `local_auth` 3.0.2 (BSD-3), Android-Implementierung `local_auth_android` 2.3.1. [local_auth](https://pub.dev/packages/local_auth), [local_auth_android](https://pub.dev/packages/local_auth_android)

**Android-Setup:**

- `MainActivity` muss von `FlutterFragmentActivity` erben (nicht `FlutterActivity`), sonst schlägt die Biometrie-Abfrage fehl.
- `<uses-permission android:name="android.permission.USE_BIOMETRIC" />`.
- `LaunchTheme`-Parent muss ein `Theme.AppCompat`-Theme sein (für Android 8 und niedriger); z. B. `Theme.AppCompat.DayNight`.
- `minSdk 26` erfüllt die Anforderung (local_auth Android SDK 24+).

**Verhalten:**

- `authenticate(localizedReason: ..., biometricOnly: false, persistAcrossBackgrounding: true)`.
  - `biometricOnly: false` erlaubt Geräte-PIN/Pattern/Passcode als Fallback. Das ist für eine App-Sperre meist gewünscht; `biometricOnly: true` nur, wenn ausschließlich Biometrie erlaubt sein soll.
  - `persistAcrossBackgrounding: true` verhindert, dass die Authentifizierung abgebrochen wird, wenn die App während der Biometrie-Abfrage in den Hintergrund geht (z. B. Anruf).
- **Timeout:** Default **60 s**; Optionen „sofort“, 30 s, 1 min, 5 min. Bei Kaltstart immer sperren. Bei `AppLifecycleState.paused` Zeitstempel merken; bei `resumed` prüfen, ob `now - pausedAt >= timeout`. `AppLifecycleListener`/`WidgetsBindingObserver` verwenden. [AppLifecycleListener](https://api.flutter.dev/flutter/widgets/AppLifecycleListener-class.html)
- **Nicht während der Biometrie-Abfrage oder des File-Pickers sperren:** Flags `_isAuthenticating`, `_isPickingFile`, `_isSharing` setzen; sonst sperrt sich die App mitten im Systemdialog.
- **Fehlerbehandlung:** `LocalAuthException` mit Codes wie `noBiometricHardware`, `temporaryLockout`, `biometricLockout` behandeln; bei Lockout Geräte-PIN-Fallback anbieten; bei fehlender Gerätesperre App-Sperre nicht aktivierbar machen und erklären warum.
- **Keine Wiederherstellung der App-Sperre aus dem Backup:** `app_lock_enabled` ist gerätegebunden. Nach einem Restore auf einem neuen Gerät bleibt die App-Sperre aus, bis der Nutzer sie dort erneut aktiviert. Das verhindert Lockout auf Geräten ohne passende Biometrie/PIN.
- **App-Sperre ist keine Verschlüsselung:** Die Live-DB bleibt im App-Sandbox-Klartext. Root/Malware/ADB können sie lesen. Wenn DB-at-rest-Schutz gewünscht ist, wäre SQLCipher/drift-Encryption ein separates Feature (nicht v1). Das muss in der Spec klarstehen.

### 7.5 Screenshots, Tastatur, Zwischenablage

- **Screenshots/Recents:** `FLAG_SECURE` auf Passphrase-, Backup- und Restore-Screens (oder app-weit) verhindert Screenshots und die Vorschau im App-Switcher. In Flutter über einen Plattform-Kanal oder `screen_protector` 1.5.3 (Apache-2.0). Achtung: Versionen 1.4.4–1.4.13 hatten Crashes; 1.5.1+ verwenden. [screen_protector](https://pub.dev/packages/screen_protector), [Android FLAG_SECURE](https://developer.android.com/reference/android/view/WindowManager.LayoutParams#FLAG_SECURE)
- **Tastatur:** Für Passphrase-Felder `obscureText: true`, `autocorrect: false`, `enableSuggestions: false`, `TextInputType.visiblePassword`. Das verhindert Autokorrektur und reduziert das Risiko, dass die IME die Passphrase lernt. Ein vollständiger Incognito-Keyboard-Flag ist in Flutter nicht direkt verfügbar; optional per Plattform-Kanal (`IME_FLAG_NO_PERSONALIZED_LEARNING`). [OWASP MASTG-BEST-0019](https://mas.owasp.org/MASTG/best-practices/MASTG-BEST-0019/), [MASTG-BEST-0026](https://mas.owasp.org/MASTG/best-practices/MASTG-BEST-0026/)
- **Zwischenablage:** Einfügen erlauben (Passwortmanager), aber nicht automatisch in die Zwischenablage kopieren. Keine Passphrase in Logs/Toast/Fehlermeldungen.
- **App-Switcher:** `FLAG_SECURE` deckt auch die Recents-Vorschau ab; alternativ beim Pausieren einen neutralen Screen anzeigen.

---

## 8. Flutter-Pakete

### 8.1 Empfehlung

**Kern:** `cryptography` 2.9.0 für **Argon2id und AES-GCM**, plus `cryptography_flutter` 2.3.4 für Plattform-AES-GCM. Das reduziert die API-/Audit-Fläche gegenüber zwei getrennten Krypto-Paketen.

**Aktivierung:** `FlutterCryptography.enable()` in `main()` aufrufen. Ohne diesen Aufruf bleibt `cryptography` bei der pure-Dart-Implementierung; das bloße Einbinden des Plugins reicht laut Doku nicht. [FlutterCryptography API](https://pub.dev/documentation/cryptography_flutter/latest/cryptography_flutter/FlutterCryptography-class.html)

**`argon2` 1.0.1** nur als Fallback, falls der Benchmark zeigt, dass `cryptography`-Argon2id auf dem Zielgerät zu langsam ist. Die Stack-Notiz „cryptography + argon2“ sollte auf „cryptography (+ cryptography_flutter)“ präzisiert werden; `argon2` ist optional.

**`pointycastle`** nicht als primäre Wahl: Es ist mächtig und korrekt, aber low-level; Argon2/GCM erfordern mehr manuelle Parameter und bieten mehr Fehlerquellen. Nur einsetzen, wenn Streaming oder ein Algorithmus gebraucht wird, den `cryptography` nicht bietet.

### 8.2 Paket-Tabelle (Stand 6. Dezember 2026)

| Paket | Version | Lizenz | Rolle | Bewertung / Fallstricke |
|---|---:|---|---|---|
| `cryptography` | 2.9.0 | Apache-2.0 | Argon2id, AES-GCM | **Empfohlen.** Argon2id pure Dart (Isolates), AES-GCM mit Plattform-Fallback. RFC-9106-Testvektor validieren. `memory` in KiB. |
| `cryptography_flutter` | 2.3.4 | Apache-2.0 | AES-GCM über Android JCA | **Empfohlen.** Bis zu ~50× schneller bei AES-GCM. **Kein** Argon2id-Support; Argon2id bleibt pure Dart. |
| `argon2` | 1.0.1 | Apache-2.0 | Pure-Dart-Argon2 | Nur Fallback. Seit 2021 unverändert; Beispiel nutzt `ARGON2_i`/`ARGON2_VERSION_10`. Explizit `ARGON2_id`/`ARGON2_VERSION_13`/`memory` setzen. |
| `pointycastle` | 4.0.0 | MIT | Low-level Krypto | Nicht nötig. GCM/Argon2 manuell; Tag-Länge/Nonce/Parameter leicht falsch. |
| `archive` | 4.7.1 | MIT | gzip/zlib/zip | Optional. 4.6+ bietet `maxOutputSize`, `throwOnError`, `verify`; Decompression-Bombs begrenzen. `dart:io`-`ZLibCodec` reicht für Android. |
| `local_auth` | 3.0.2 | BSD-3 | App-Sperre | `FlutterFragmentActivity`, `USE_BIOMETRIC`, AppCompat-Theme; `LocalAuthException` behandeln. |
| `share_plus` | 13.3.1 | BSD-3 | Share-Sheet | Benötigt Flutter ≥3.38.1, Java 17, AGP ≥8.12.1, Gradle ≥8.13. Temp-Dateien aufräumen. |
| `file_picker` | 13.5.0 | MIT | SAF-Dateiauswahl | v13-API; `readAsBytes()`/`readAsByteStream()`; `retrieveLostData()`; keine Storage-Permission. |
| `package_info_plus` | 10.2.2 | BSD-3 | App-Version/Build | Nach `runApp()` aufrufen; `PackageInfo.fromPlatform()`. |
| `unorm_dart` | 0.3.4 | MIT | NFC-Normalisierung | Unicode 18; für Passphrase-Encoding. |
| `screen_protector` | 1.5.3 | Apache-2.0 | `FLAG_SECURE` | Optional; 1.4.4–1.4.13 crasht auf manchen Geräten, 1.5.1+ nutzen. |
| `path_provider` | aktuell | BSD-3 | Cache/Temp-Verzeichnisse | Backup-Dateien in `getTemporaryDirectory()`, nicht in `files/`. |
| `drift` | aktuell | MIT | DB/Schema/Migrationen | `schemaVersion` + `MigrationStrategy`; `make-migrations` für Tests. |

### 8.3 Bekannte Fallstricke

1. **`cryptography`-Argon2id ist pure Dart.** `cryptography_flutter` listet Argon2id nicht unter den Plattform-Algorithmen; es bleibt bei der Dart-Implementierung. 64 MiB/t=3 kann auf Low-End-Geräten mehrere Sekunden dauern. In Isolate ausführen, Fortschritt anzeigen, Benchmark einplanen.
2. **`cryptography_flutter` muss aktiviert werden.** `FlutterCryptography.enable()` in `main()` aufrufen; sonst bleibt AES-GCM bei der pure-Dart-Implementierung. Das Plugin-Register allein garantiert nicht, dass `Cryptography.instance` die Plattform-Implementierung nutzt. [FlutterCryptography API](https://pub.dev/documentation/cryptography_flutter/latest/cryptography_flutter/FlutterCryptography-class.html)
3. **`argon2`-Paket-Defaults sind alt.** Das README-Beispiel verwendet `ARGON2_i` und `ARGON2_VERSION_10` (v1.0, 16). Für Argon2id v1.3 explizit `Argon2Parameters.ARGON2_id`, `ARGON2_VERSION_13`, `memory` (KiB)/`iterations`/`lanes` setzen. Die `memoryPowerOf2`-API ist bequem, aber begrenzt auf Zweierpotenzen; exakte `memory`-Werte sind flexibler. [argon2 API](https://pub.dev/documentation/argon2/latest/argon2/Argon2Parameters-class.html)
4. **`archive` 4.x API-Brüche:** `decodeBuffer` → `decodeStream`, `InputStream` → `InputMemoryStream`, `OutputStream` → `OutputMemoryStream`. Nicht alte Beispiele kopieren. [archive](https://pub.dev/packages/archive)
5. **`share_plus`-Toolchain:** Die aktuelle Version verlangt Flutter ≥3.38.1, Dart ≥3.10, Java 17, Kotlin 2.2.0, AGP ≥8.12.1, Gradle ≥8.13. Das ist ein realer Upgrade-Aufwand; früh im Projekt einplanen. [share_plus Requirements](https://pub.dev/packages/share_plus)
6. **`file_picker` v13:** `withData`/`withReadStream`/`FilePickerResult` sind entfernt; `pickFile()` gibt `PlatformFile?` zurück, `pickFiles()` eine `List<PlatformFile>`. `PlatformFile.size` ist weg; `length()`/`lengthSync()` nutzen. [file_picker Migration](https://pub.dev/packages/file_picker)
7. **`local_auth`:** Ohne `FlutterFragmentActivity` crasht die Biometrie-Abfrage. Ohne `USE_BIOMETRIC` schlägt sie fehl. `biometricOnly: true` verhindert PIN-Fallback. `persistAcrossBackgrounding: true` ist für App-Sperren meist richtig. [local_auth_android Setup](https://pub.dev/packages/local_auth_android)
8. **`package_info_plus`:** `PackageInfo.fromPlatform()` nach `runApp()` aufrufen; falls es früh benötigt wird, `WidgetsFlutterBinding.ensureInitialized()` setzen und die bekannte Einschränkung beachten. [package_info_plus](https://pub.dev/packages/package_info_plus)
9. **`screen_protector`:** Versionen 1.4.4–1.4.13 können auf manchen Geräten crashen; 1.5.1+ oder ≤1.4.3. [screen_protector](https://pub.dev/packages/screen_protector)
10. **Dart-Strings sind unveränderlich.** Eine Passphrase kann nicht zuverlässig aus dem Speicher gelöscht werden; nur Byte-Buffer (Key, Salt, Nonce) lassen sich überschreiben. Keine unnötigen Kopien, keine Logs, keine Crash-Reports mit Variablen-Dumps.
11. **JSON-Speicher:** `jsonDecode` eines 30-MB-Dokuments kann auf Low-End-Geräten kurzzeitig viel Speicher belegen. In Isolate ausführen, Größenlimit setzen, bei Bedarf streaming-fähigen Parser für `formatVersion 2` vorsehen.
12. **Wartung:** `cryptography`/`cryptography_flutter` hatten ihr letztes Release im November 2025. Vor der Adoption Changelog/Issue-Tracker prüfen und Versionen pinnen; die Pakete sind weit verbreitet, aber ein Jahr ohne Release ist ein Risiko-Signal. `argon2` ist seit 2021 unverändert und sollte nur Fallback sein.

---

## 9. Empfohlene konkrete Parameter

| Parameter | Empfehlung |
|---|---|
| Container | UTF-8-JSON, `magic = "SALDOVO-BACKUP"`, `formatVersion = 1` |
| Datei | `.saldovo`, MIME `application/octet-stream`, Name `saldovo-backup-YYYYMMDD-HHmmss.saldovo` |
| KDF | Argon2id, Version `19` (0x13) |
| KDF-Memory | `65536` KiB (64 MiB) |
| KDF-Iterationen | `3` |
| KDF-Parallelität | `1` |
| KDF-Salt | 16 Byte, CSPRNG, pro Backup neu |
| KDF-Output | 32 Byte |
| AEAD | AES-256-GCM |
| Nonce | 12 Byte, CSPRNG, pro Verschlüsselung neu |
| Tag | 16 Byte |
| AAD | Kanonischer Header-String (Abschnitt 3.3) |
| Kompression | ZLIB/DEFLATE, Level 6, vor Verschlüsselung |
| Payload | JSON, `schemaVersion` = Drift-Schema-Version |
| Max. Datei | 64 MiB (inkl. Base64-Overhead) |
| Max. Klartext | 128 MiB dekomprimiert |
| KDF-Grenzen beim Restore | Memory 19 MiB–128 MiB; Iterationen 1–10; Parallelität 1–4; Salt 16–64 Byte |
| Passphrase | 12–1024 UTF-8-Bytes, NFC, Unicode/Leerzeichen erlaubt, Stärkeprüfung, Bestätigung |
| App-Lock-Timeout | Default 60 s; Optionen sofort/30 s/1 min/5 min |
| Backup-Datei-Lebensdauer | Cache; nach Share oder nächstem App-Start löschen |

**Beispiel für die Größenordnung:** 50k Buchungen à ~400 Byte JSON ≈ 20 MB; DEFLATE ≈ 3–6 MB; Base64 ≈ 4–8 MB. Das passt in das 64-MiB-Limit und ist für Share-Sheet/SAF unkritisch. Bei sehr langen Notizen/Bezeichnungen kann es größer werden; dann das 64-MiB-Dateilimit und den Speicherpeak prüfen und die Limits mit Testnachweis anpassen.

---

## 10. Security-Checkliste

### Format & Krypto

- [ ] `magic` + `formatVersion` vorhanden; unbekannte/neuere Versionen werden abgelehnt.
- [ ] `schemaVersion` vorhanden; neuer als die App ⇒ ablehnen; älter ⇒ auf Staging/JSON migrieren.
- [ ] Argon2id v1.3, 64 MiB, t=3, p=1, Salt 16 Byte, Output 32 Byte (oder dokumentiertes Fallback-Profil).
- [ ] Salt pro Backup neu aus CSPRNG; nie wiederverwendet.
- [ ] AES-256-GCM, 12-Byte-Nonce, 16-Byte-Tag; Nonce pro Verschlüsselung neu.
- [ ] AAD bindet Formatversion, Zeitstempel, App-/Schema-Version, KDF-Parameter, Salt, Cipher, Nonce.
- [ ] Keine Nonce-Wiederverwendung mit demselben Key; bei Retry neuer Salt + neue Nonce.
- [ ] Keine selbstgebaute Krypto, kein AES-CBC/ECB, kein abgeschnittener Tag.
- [ ] KDF-Parameter vor der Ableitung validieren (Memory/Iterationen/Parallelität/Salt-Länge).
- [ ] Größenlimits für Datei, Ciphertext und dekomprimierten Payload.
- [ ] Kompression vor Verschlüsselung; kein Klartext-Tempfile.
- [ ] Testvektoren: RFC 9106 §5.3 (Argon2id), NIST/RFC AES-GCM, AAD-Manipulation, Nonce-Länge.

### Passphrase

- [ ] Minimum 12 Zeichen + Stärkeprüfung; empfohlen 5–6 Wörter/16+ Zeichen.
- [ ] Maximum 1024 UTF-8-Bytes; keine stille Kürzung.
- [ ] Unicode/Leerzeichen erlaubt; NFC-Normalisierung; UTF-8.
- [ ] Keine Kompositionsregeln, kein periodischer Zwang.
- [ ] Bestätigungsfeld; Warnung „keine Wiederherstellung ohne Passphrase“.
- [ ] Passphrase niemals speichern/loggen/in die Backup-Datei schreiben.
- [ ] Nicht die Geräte-PIN wiederverwenden; Warnung anzeigen.
- [ ] Passphrase-Felder: obscured, keine Suggestions/Autocorrect, `FLAG_SECURE`.
- [ ] Nach 3 Fehlversuchen exponentielles UI-Delay; keine Detailunterscheidung falsche Passphrase vs. korrupt.

### Restore

- [ ] Import nur in Staging-DB, nie direkt in die Live-DB.
- [ ] `PRAGMA foreign_keys=ON`; Insert-Reihenfolge Accounts/Categories → Transactions → Budgets → Settings.
- [ ] `PRAGMA integrity_check` + `PRAGMA foreign_key_check` vor und nach dem Swap.
- [ ] Atomarer Rename; veraltete `-wal`/`-shm` entfernen.
- [ ] Journal für Crash-Recovery; keine Passphrase/Key im Journal.
- [ ] Alte DB erst nach erfolgreicher Verifikation löschen; Rollback-Pfad testen.
- [ ] Speicherplatz vor dem Restore prüfen.
- [ ] Fehler vor dem Swap lassen die Live-Daten unverändert.
- [ ] Doppelte UUIDs, fehlende Referenzen, Counts, Beträge, Daten validieren.
- [ ] Schema-Migration mit Golden-Backup-Dateien testen.
- [ ] Restore von neuerer App/Schema ablehnen; von älterer migrieren.
- [ ] Nach Restore: Provider/Caches invalidieren, Erfolg mit Counts anzeigen.

### Android

- [ ] `android:allowBackup="false"`.
- [ ] `android:fullBackupContent="@xml/backup_rules"` für API ≤ 30.
- [ ] `android:dataExtractionRules="@xml/data_extraction_rules"` für API ≥ 31.
- [ ] In `dataExtractionRules` **beide** Bereiche `cloud-backup` und `device-transfer` excluden.
- [ ] `disableIfNoEncryptionCapabilities="true"` im Cloud-Backup.
- [ ] Backup-Dateien im Cache, nicht in `files/`; nach Share löschen.
- [ ] `bmgr backupnow` + D2D-Test; prüfen, dass keine DB-Daten gesichert werden.
- [ ] FileProvider: `exported=false`, `grantUriPermissions=true`, nur Cache-Pfad; `content://`, kein `file://`.
- [ ] Share-Sheet nutzt `FLAG_GRANT_READ_URI_PERMISSION` (nur lesen).
- [ ] Restore-Picker nutzt SAF; Größenlimit; Lost-Data-Handling.
- [ ] App-Sperre: `FlutterFragmentActivity`, `USE_BIOMETRIC`, AppCompat-Theme.
- [ ] Timeout + Kaltstart-Lock; nicht während Biometrie/File-Picker sperren.
- [ ] App-Sperre nicht aus Backup wiederherstellen; gerätegebunden.
- [ ] `FLAG_SECURE` für sensible Screens; Tastaturvorschläge aus.
- [ ] Keine `INTERNET`-Permission im Release (sofern keine Netzfunktion nötig) – starke Privacy-Garantie.

### Tests & Betrieb

- [ ] Unit-Tests für KDF/AEAD mit Standard-Testvektoren.
- [ ] Round-Trip-Test mit 50k Buchungen, Soft-Deletes, Archivierungen, Budgets, Transfers.
- [ ] Fehlerfälle: falsche Passphrase, manipulierter Header/Ciphertext/Tag, abgeschnittene Datei, riesige KDF-Parameter, Decompression Bomb, neueres Schema, älteres Schema, doppelte UUIDs, fehlende Referenzen.
- [ ] Crash-Recovery: App an jedem Swap-Schritt killen; Journal-Recovery testen.
- [ ] Android-Gerätematrix: API 26, 31, 35/36; verschiedene Hersteller (D2D!).
- [ ] Performance: Export/Restore auf Low-End; Argon2id-Zeit; Speicherpeak.
- [ ] Keine Telemetrie/Netzwerkaufrufe im Backup-Pfad.
- [ ] Release-Build: `debuggable=false`, keine Logs mit Daten, keine Crash-Report-Variablen.
- [ ] Dokumentation: „Ohne Passphrase keine Wiederherstellung“, „Backup enthält soft-deleted Datensätze“, „App-Sperre ist keine DB-Verschlüsselung“.
- [ ] Lizenzcheck: Apache-2.0/MIT/BSD-3 mit GPL-3.0 kompatibel.

---

## 11. Testplan (konkret)

1. **Argon2id-Testvektor:** RFC 9106 §5.3 (Argon2id, Version 19, m=32 KiB, t=3, p=4, Tag 32 Byte) gegen die Implementierung prüfen. Der Vektor enthält Secret- und AD-Felder; für den exakten Test `deriveKey` mit `optionalSecret`/`associatedData` verwenden, nicht `deriveKeyFromPassword`. [RFC 9106 §5.3](https://www.rfc-editor.org/rfc/rfc9106.html#section-5.3)
2. **AES-GCM-Testvektoren:** NIST CAVP GCM bzw. RFC 5116-Testfälle; zusätzlich eigener AAD-Round-Trip.
3. **Golden Backup:** Feste Test-Passphrase, deterministische RNG (nur Test), festes Payload; Container-Felder und Entschlüsselung vergleichen.
4. **Fuzzing:** Zufällige Bitflips/Kürzungen/Base64-Fehler; Parser darf nie crashen, nur sauber ablehnen.
5. **Restore-Integration:** DB mit 50k Buchungen erzeugen, exportieren, DB löschen, restoren, Counts und Stichproben vergleichen.
6. **Interrupt-Tests:** App an jedem Schritt des Swaps killen; beim nächsten Start muss entweder die alte oder die neue DB vollständig sein.
7. **Disk-full:** Staging-Schreiben mit vollem Speicher simulieren; Live-Daten unverändert.
8. **Schema:** Backup mit `schemaVersion` älter/neuer; Migration/Refusal testen.
9. **Unicode:** Passphrase mit NFC/NFD-äquivalenten Zeichen, Emoji, Leerzeichen; Round-Trip.
10. **Android:** `bmgr backupnow` + D2D-Script; Share-Sheet zu Drive/Dateien; File-Picker aus Drive/Downloads; Biometrie-Lock/Timeout; Screenshot/Recents.
11. **Performance:** Kaltstart/Export/Restore auf API-26-Gerät; Argon2id-Zeit und Speicherpeak messen.

---

## 12. Offene Entscheidungen für Ticket 16

Diese Research liefert die technischen Defaults; die UX-/Produktentscheidungen gehören in Ticket 16:

1. Genaues App-Lock-Timeout und Optionen (Default 60 s? sofort?).
2. Wird die App-Sperre im Backup gespeichert oder bewusst nicht? (Empfehlung: nicht; gerätegebunden.)
3. Passphrase-Autofill/Passwortmanager erlauben? (Empfehlung: ja, aber nicht erzwingen.)
4. Backup-Vorschau: Welche Metadaten vor der Passphrase? (Empfehlung: Datum, App-Version, Schema; keine Counts.)
5. Pre-restore-Kopie behalten? Wie lange? (Empfehlung: bis zur erfolgreichen Verifikation, dann löschen.)
6. Backup-Erinnerung: Intervall und UI (nicht Teil dieser Research).
7. „Save to file“ zusätzlich zum Share-Sheet? (SAF-Save ist nutzerfreundlicher für lokale Ablage.)
8. Werden soft-deleted Datensätze im Backup standardmäßig mit exportiert? (Empfehlung: ja, für Sync/Historie; in der UI erklären.)
9. Werden Einstellungen exportiert? (Empfehlung: Nutzerpräferenzen ja; gerätegebundene Sicherheitseinstellungen nein.)
10. Soll die Live-DB zusätzlich verschlüsselt werden (SQLCipher)? (Out of scope v1; App-Sperre ist keine Verschlüsselung.)

---

## 13. Quellen

### Standards & offizielle Dokumentation

- [RFC 9106 – Argon2](https://www.rfc-editor.org/rfc/rfc9106.html) — Argon2id, Parameterempfehlungen (§4), Testvektoren (§5.3)
- [RFC 5116 – AEAD Interface](https://www.rfc-editor.org/rfc/rfc5116.html) — AES-256-GCM, 12-Byte-Nonce, 16-Byte-Tag, Nonce-Reuse (§5.1.1)
- [NIST SP 800-38D – GCM/GMAC](https://csrc.nist.gov/pubs/sp/800/38/d/final) — GCM-Spezifikation; PDF: [nvlpubs.nist.gov](https://nvlpubs.nist.gov/nistpubs/Legacy/SP/nistspecialpublication800-38d.pdf)
- [RFC 8439 – ChaCha20-Poly1305](https://www.rfc-editor.org/rfc/rfc8439) — Grundlage für XChaCha20-Poly1305
- [draft-irtf-cfrg-xchacha-03](https://datatracker.ietf.org/doc/html/draft-irtf-cfrg-xchacha) — 192-Bit-Nonce, Nonce-Misuse
- [RFC 3339 – Date and Time on the Internet](https://www.rfc-editor.org/rfc/rfc3339) — UTC-Zeitstempel
- [RFC 4648 – Base16/32/64](https://www.rfc-editor.org/rfc/rfc4648) — Base64
- [RFC 9562 – UUIDs](https://www.rfc-editor.org/rfc/rfc9562) — UUID-Format
- [RFC 8259 – JSON](https://www.rfc-editor.org/rfc/rfc8259) — JSON-Format
- [RFC 1950 – ZLIB](https://www.rfc-editor.org/rfc/rfc1950) und [RFC 1951 – DEFLATE](https://www.rfc-editor.org/rfc/rfc1951) — Kompression

### OWASP

- [OWASP Password Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html) — Argon2id-Minimumparameter, `p`-Semantik
- [OWASP Cryptographic Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Cryptographic_Storage_Cheat_Sheet.html) — AEAD/GCM, IV-Anforderungen, Key-Rotation
- [OWASP Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html) — Passphrase-Länge, Unicode, keine Kompositionsregeln
- [NIST SP 800-63B-4](https://pages.nist.gov/800-63-4/sp800-63b.html) — Passwort-/Passphrase-Anforderungen
- [OWASP MASVS-STORAGE](https://mas.owasp.org/MASVS/05-MASVS-STORAGE/) — sensible Daten, Backups
- [OWASP MASTG-BEST-0004 – Exclude Sensitive Data from Backups](https://mas.owasp.org/MASTG/best-practices/MASTG-BEST-0004/) — `cloud-backup` + `device-transfer`
- [OWASP MASTG-BEST-0019 – Non-Caching Input Types](https://mas.owasp.org/MASTG/best-practices/MASTG-BEST-0019/) — Tastatur-Cache
- [OWASP MASTG-BEST-0026 – Keyboard Caching](https://mas.owasp.org/MASTG/best-practices/MASTG-BEST-0026/) — sensible Eingaben

### Android

- [Android Auto Backup](https://developer.android.com/identity/data/autobackup) — `allowBackup`, `fullBackupContent`, `dataExtractionRules`, `getNoBackupFilesDir`
- [Android 12 Backup- und Restore-Änderungen](https://developer.android.com/about/versions/12/backup-restore) — D2D, `allowBackup=false`-Caveat, `dataExtractionRules`
- [Test backup and restore](https://developer.android.com/identity/data/testingbackup) — `bmgr`, D2D-Testscript
- [FileProvider](https://developer.android.com/reference/androidx/core/content/FileProvider) — `content://`, `FLAG_GRANT_READ_URI_PERMISSION`, `<cache-path>`
- [FLAG_SECURE](https://developer.android.com/reference/android/view/WindowManager.LayoutParams#FLAG_SECURE) — Screenshots/Recents
- [Context.getNoBackupFilesDir()](https://developer.android.com/reference/android/content/Context#getNoBackupFilesDir()) — immer vom Backup ausgeschlossen

### SQLite & Drift

- [SQLite Backup API](https://www.sqlite.org/backup.html) — Online-Backup, Konsistenz
- [SQLite VACUUM INTO](https://www.sqlite.org/lang_vacuum.html#vacuuminto) — konsistente, kompakte Kopie; Free-Page-Bereinigung; Power-Loss-Caveat
- [SQLite PRAGMA integrity_check](https://www.sqlite.org/pragma.html#pragma_integrity_check)
- [SQLite PRAGMA foreign_key_check](https://www.sqlite.org/pragma.html#pragma_foreign_key_check)
- [Drift Migrations](https://drift.simonbinder.eu/migrations/) — `schemaVersion`, `MigrationStrategy`, `make-migrations`

### Flutter-Pakete (pub.dev, Stand 6. Dezember 2026)

- [cryptography 2.9.0](https://pub.dev/packages/cryptography) — Argon2id, AES-GCM, Plattform-Fallback
- [cryptography Argon2id API](https://pub.dev/documentation/cryptography/latest/cryptography/Argon2id-class.html) — `memory` in KiB, `parallelism`, `iterations`, `hashLength`
- [cryptography AesGcm API](https://pub.dev/documentation/cryptography/latest/cryptography/AesGcm-class.html) — 128-Bit-Nonce-Block, 96-Bit-Zufallsanteil, 128-Bit-MAC
- [cryptography SecretBox API](https://pub.dev/documentation/cryptography/latest/cryptography/SecretBox-class.html) — `nonce`/`cipherText`/`mac`, `SecretBoxAuthenticationError`
- [cryptography_flutter 2.3.4](https://pub.dev/packages/cryptography_flutter) — AES-GCM-Plattformbeschleunigung; Argon2id nicht gelistet
- [argon2 1.0.1](https://pub.dev/packages/argon2) — pure Dart, letztes Update 2021; Beispiel mit `ARGON2_i`/`VERSION_10`
- [argon2 Argon2Parameters API](https://pub.dev/documentation/argon2/latest/argon2/Argon2Parameters-class.html) — `ARGON2_id`, `ARGON2_VERSION_13`, `memory`/`memoryPowerOf2`
- [pointycastle 4.0.0](https://pub.dev/packages/pointycastle) — Argon2/GCM low-level
- [archive 4.7.1](https://pub.dev/packages/archive) — gzip/zlib, `maxOutputSize`, `throwOnError`
- [local_auth 3.0.2](https://pub.dev/packages/local_auth) — `authenticate`, `biometricOnly`, `persistAcrossBackgrounding`
- [local_auth_android 2.3.1](https://pub.dev/packages/local_auth_android) — `FlutterFragmentActivity`, `USE_BIOMETRIC`, AppCompat-Theme
- [share_plus 13.3.1](https://pub.dev/packages/share_plus) — `SharePlus.instance.share`, FileProvider, Temp-Dateien
- [file_picker 13.5.0](https://pub.dev/packages/file_picker) — SAF, v13-API, `retrieveLostData`
- [package_info_plus 10.2.2](https://pub.dev/packages/package_info_plus) — `PackageInfo.fromPlatform`
- [unorm_dart 0.3.4](https://pub.dev/packages/unorm_dart) — Unicode-18-NFC
- [screen_protector 1.5.3](https://pub.dev/packages/screen_protector) — `FLAG_SECURE`; Crash-Hinweis 1.4.4–1.4.13
- [path_provider](https://pub.dev/packages/path_provider) — Cache/Temp-Verzeichnisse

### Flutter/Dart API

- [AppLifecycleListener](https://api.flutter.dev/flutter/widgets/AppLifecycleListener-class.html) — Vordergrund/Hintergrund-Timeout
- [Random.secure](https://api.dart.dev/stable/dart-math/Random/Random.secure.html) — CSPRNG
- [Dart `ZLibCodec`](https://api.dart.dev/stable/dart-io/ZLibCodec-class.html) — DEFLATE (Android)

---

## 14. Fazit

Für Saldovo v1 ist ein **versionierter JSON-Snapshot mit Argon2id + AES-256-GCM** die beste Balance aus Sicherheit, Portabilität, Testbarkeit und Sync-Vorbereitung. Die wichtigsten nicht-funktionalen Entscheidungen sind:

- **Frischer Salt + frischer Key pro Backup** (entschärft Nonce-Reuse).
- **AAD über den Header** (verhindert Parameter-/Metadaten-Manipulation).
- **Staging-DB + atomarer Swap + Journal** (kein partieller Datenverlust).
- **Android Auto-Backup vollständig ausschließen** (inkl. D2D, nicht nur Cloud).
- **Passphrase-Policy ernst nehmen** (der eigentliche Sicherheitsanker).

Die größten Restrisiken sind eine schwache/verlorene Passphrase und ein Restore-Bug, der die Live-DB beschädigt. Beides wird durch Policy, Tests und die Staging-/Swap-Architektur adressiert. Die App-Sperre ist eine UX-/Privacy-Maßnahme, **kein** Ersatz für DB-Verschlüsselung oder Backup-Verschlüsselung.

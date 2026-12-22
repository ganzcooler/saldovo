# React-Native-Machbarkeit für Saldovo

- **Datum:** 9. Dezember 2026
- **Ticket:** [`20-react-native-feasibility.md`](../issues/20-react-native-feasibility.md)
- **Entscheidung:** [Ticket 21](../issues/21-stack-decision-react-native.md) (HITL)
- **Kontext:** Lokales Android-Kern-MVP, Android-only v1, minSdk 26, 50k Buchungen/10 Jahre, SQLite inkl. FTS5, Argon2id (64 MiB, t=3, p=1) + AES-256-GCM, Biometrie/App-Sperre, CSV-Import und verschlüsseltes Backup, deutsche UI, GPL-3.0, keine Telemetrie, Release ohne `INTERNET`-Permission, lokale CI ohne Hosted-CI, Cold Start <2 s (Midrange), Liste 60 fps, Speichern <100 ms.
- **Methode:** Primärquellen (offizielle Docs, Release Notes, Quellcode/Manifeste, npm-Registry, RFCs/Android-Doku), Stand 9. Dezember 2026. Keine App-Implementierung; alle Codeblöcke sind Konfigurations-/Prüfskizzen, kein Produktcode.

---

## 1. Kurzfazit & Empfehlung

### 1.1 Empfehlung

**No-Go für einen Wechsel in v1.** React Native ist für Saldovo technisch machbar — alle harten Randbedingungen lassen sich mit dem aktuellen Ökosystem erfüllen —, aber der Wechsel bringt gegenüber Flutter **keinen Produktvorteil**, der die zusätzlichen Risiken rechtfertigt:

- **iOS ist explizit out of scope.** Das stärkste generische RN-Argument (eine Codebasis für Android und iOS) fällt weg. Die Map sagt ausdrücklich: „RN ist kein Vehikel, iOS nachzuziehen.“
- **Die bestehende Research- und Architekturarbeit ist Flutter-spezifisch.** Zwar existiert noch kein App-Code, aber Tickets 01/03/04/07/08/09/17 enthalten bereits belastbare, getestete technische Festlegungen (drift, SQLite-Strategie, Backup-Format, Testpyramide). Ein RN-Wechsel würde diese Arbeit nicht „migrieren“, sondern technisch neu bewerten und neu schreiben.
- **RN erkauft sich neue native Risiken** genau an den empfindlichen Stellen: Krypto/Backup (Argon2id, AES-GCM, DEFLATE, atomarer DB-Swap), SQLite-Migrationen ohne drift-Äquivalent, ein Release ohne `INTERNET` trotz Expo-Defaults, 16-KB-Page-Kompatibilität, App-Größe und eine höhere Upgrade-Frequenz.
- **Flutter ist für dieses Profil die reifere Wahl:** drift + gebündeltes SQLite, `cryptography` für Argon2id/AES-GCM, `local_auth`, `share_plus`, `file_picker` sind für genau diese Anforderungen bereits evaluiert und in Ticket 03/04 dokumentiert.

**Wenn RN trotzdem gewählt wird** (z. B. wegen konkreter Team-Erfahrung, gemeinsamer Codebasis mit anderen RN-Apps oder Hiring), ist die belastbare Variante:

> **Expo Prebuild (CNG) + React Native 0.88 + Hermes V1 + op-sqlite 19 (FTS5) + react-native-quick-crypto 1.1.10 + React Navigation 7 + eigenes Design-System + i18next/Intl.** Kein Expo Go, kein EAS, kein `expo-updates`, kein OTA. Die native `android/`-Projektgenerierung wird committet; Release-Manifeste werden explizit von `INTERNET` und unnötigen Storage-/Media-Permissions befreit.

Die Entscheidung bleibt HITL (Ticket 21). Die Research liefert die Fakten und den kleinsten Spike, der die Entscheidung in ca. 1,5–2 Tagen absichert (§12).

### 1.2 Bedingung für ein „Go“

Ein Wechsel ist nur dann sinnvoll, wenn **mindestens einer** dieser Gründe konkret und belegbar ist:

1. Das Team hat deutlich mehr RN- als Flutter-Erfahrung und dadurch messbar geringeres Delivery-Risiko.
2. Saldovo soll später mit einer bestehenden RN-Codebasis/Design-System/Team geteilt werden.
3. Es gibt einen konkreten Ökosystem-Grund (z. B. eine RN-only-Bibliothek, die für das Produkt entscheidend ist).

„RN ist moderner / größerer JS-Ökosystem / vielleicht später iOS“ sind **keine** ausreichenden Gründe, solange iOS out of scope ist und die harten Kriterien von Flutter bereits erfüllt werden.

### 1.3 Die fünf wichtigsten Befunde

1. **Die harten Kriterien sind mit RN erfüllbar.** op-sqlite 19 bietet echtes SQLite mit FTS5, WAL und einem dedizierten DB-Thread; quick-crypto 1.1.10 bietet Argon2id, AES-256-GCM und CSPRNG in nativer C++/OpenSSL-Implementierung; Expo Prebuild liefert lokale, reproduzierbare Android-Builds ohne EAS; ein Release ohne `INTERNET` ist möglich, erfordert aber Manifest-Surgery, weil Expo/`expo-file-system` die Permission standardmäßig setzen.
2. **Der größte RN-spezifische Gap ist nicht SQLite, sondern Backup/I/O.** Der JSON-Snapshot mit DEFLATE + AES-GCM + atomarem Staging-/Swap braucht in RN ein kleines natives Kompressionsmodul (oder einen sehr gut getesteten JS-Fallback) und einen zuverlässigen Pfadzugriff auf die DB-Datei. Das ist lösbar, aber es ist neuer, selbst zu verantwortender nativer Code — genau die Art Code, die Flutter mit `cryptography`/`archive` vermeidet.
3. **SQLite-Migrationen sind in RN schwächer abgesichert.** drift bietet Schema-Snapshots, `make-migrations` und Migrationstests aus dem Ökosystem. In RN gibt es kein gleichwertiges, stabiles Tool für op-sqlite: Drizzle 0.45.4 ist mit op-sqlite ≥17 nachweislich defekt (Fix nur im 1.0-RC), Nitro SQLite + Drizzle ist stimmig, hat aber keinen dokumentierten DB-Pfad für den Staging-/Swap-Restore. Die pragmatische Lösung ist handgeschriebenes, versioniertes SQL plus `PRAGMA user_version` und eigene Migrationstests.
4. **Performance ist wahrscheinlich kein Blocker, aber ein Messrisiko.** Die SQLite-Arbeit aus Ticket 03 (Keyset-Pagination, partielle Indizes, FTS5, Covering-Indizes, On-the-fly-Aggregate) bleibt auf SQL-Ebene vollständig gültig. Die Host-Zahlen (Liste 0,16 ms, FTS 0,02–0,2 ms, Report 0,5 ms, Kontostände 11 ms) lassen auch mit 2–5× Android-Faktor Luft. Der RN-spezifische Aufwand liegt in UI-Rendering (FlashList v2), JS-/JSI-Kopien und Cold Start — nicht in den Queries.
5. **Der Wechsel ist eine Produkt-/Team-Entscheidung, keine technische Notwendigkeit.** RN ist keine „bessere Flutter-Version“ für Saldovo; es ist ein anderer Satz von Trade-offs. Ohne Team-Fit-Grund überwiegen die Kosten und Risiken.

### 1.4 Was die Entscheidung nicht ändert

Unabhängig von Flutter oder RN bleiben gültig: Scope, Domänenmodell, UX-Flows, visuelle Sprache/Tokens, Backup-Format und Krypto-Parameter, CSV-Import-Verhalten, Performance-Budgets, GPL-3.0, deutsche UI, keine Telemetrie, Android-only, minSdk 26. Details in §11.

---

## 2. Vergleichstabelle Flutter vs. React Native

### 2.1 Harte Kriterien

| Kriterium | Flutter (bisheriger Stand) | React Native (empfohlene Variante) | Bewertung |
|---|---|---|---|
| Android-only, minSdk 26 | Flutter stable; minSdk 26 | RN 0.88 / Expo SDK 58; minSdk 26 über `expo-build-properties` | **Gleich** |
| 50k Buchungen / 10 Jahre | drift + gebündeltes SQLite; Background-Isolate | op-sqlite 19; dedizierter DB-Thread; JSI | **RN gleichwertig, aber weniger ORM/Tooling** |
| SQLite inkl. FTS5 | drift + `sqlite3_flutter_libs` (FTS5) | op-sqlite mit `fts5: true`; SQLite aus Source | **Gleich** |
| Argon2id 64 MiB/t=3/p=1 | `cryptography` (pure Dart, Isolate) | quick-crypto 1.1.10 (nativ, OpenSSL, Thread-Pool) | **RN schneller; Testvektoren/Parameter prüfen** |
| AES-256-GCM | `cryptography` + `cryptography_flutter` (JCA) | quick-crypto (OpenSSL, AEAD) | **Gleichwertig; RN eine Bibliothek für beides** |
| CSPRNG | `Random.secure`/`cryptography` | `crypto.randomBytes`/`getRandomValues` (OpenSSL RAND) | **Gleich** |
| Biometrie/App-Sperre | `local_auth` + `FlutterFragmentActivity` | `expo-local-authentication` + `expo-secure-store` | **Gleich** |
| CSV-Import | `file_picker`/SAF, `csv`, `charset_converter` | `expo-document-picker`/SAF, `papaparse`, `iconv-lite` | **Gleich; Encoding/50k-Parsing testen** |
| Verschlüsseltes Backup | `cryptography`, `archive`, `share_plus`, `file_picker` | quick-crypto, lokales Deflater-Modul, `expo-sharing`, `expo-document-picker` | **RN: ein kleines natives Modul mehr** |
| Release ohne `INTERNET` | Flutter-Release-Manifest entfernen; einfach | Expo-Template + `expo-file-system` setzen `INTERNET`; Release-Manifest muss sie entfernen | **RN: Manifest-Surgery + CI-Assertion** |
| Lokale CI ohne Hosted-CI | Flutter/Dart + Gradle; ein Toolchain | Node + Gradle + Expo Prebuild + Android SDK; mehr Moving Parts | **Flutter einfacher** |
| Cold Start <2 s (Midrange) | typischerweise schnell; muss gemessen werden | RN 0.88/Hermes V1; Expo SDK 56+ ~40 % schneller; Release messen | **Offen; beide messen** |
| Liste 60 fps | `ListView.builder` + Isolate | FlashList v2 + Keyset-Pagination | **Gleichwertig; RN UI-Rendering testen** |
| Speichern <100 ms | WAL `NORMAL`; Commit | op-sqlite async + WAL `NORMAL` | **Gleichwertig; p95 messen** |
| GPL-3.0 | Flutter/BSD-3, drift MIT, cryptography Apache-2.0 | RN/Expo MIT, op-sqlite MIT, quick-crypto MIT/OpenSSL Apache-2.0 | **Gleich; Lizenznotices pflegen** |
| Keine Telemetrie | per Manifest/Architektur | per Manifest/Architektur; `INTERNET` fehlt | **Gleich; RN braucht strikte Dependency-Auswahl** |
| App-Größe | ~40 MB Universal-APK (Hello World) | ~45 MB Universal-APK (RN 0.84 Hello World); Saldovo eher 50–65 MB | **RN etwas größer; ABI-Splits** |
| Wartung/Upgrades | Flutter stable ~quartalsweise; ein Toolchain | RN ~alle 2 Monate, Expo SDK 3×/Jahr; native Module | **Flutter niedriger** |

### 2.2 Weiche Kriterien

| Kriterium | Flutter | React Native |
|---|---|---|
| Sprache/Ökosystem | Dart; kleiner, aber für Finance-Apps ausreichend | TypeScript/JS; größtes Mobile-Ökosystem |
| UI-Kontrolle | eigene Render-Pipeline; Pixel-genau | native Views; Design-System muss selbst gebaut werden |
| Material 3 | `MaterialApp`, M3-Widgets | keine M3-Basis; React Native Paper 6 ist Alpha; eigenes Kit |
| Navigation | go_router typisiert | React Navigation 7 stabil; 8 noch Alpha |
| State | Riverpod | TanStack Query + Zustand |
| Formulare | eigene Validatoren | React Hook Form + Zod |
| Testing | Widget/Golden/Integration | Jest/RNTL/Maestro; Screenshot-Tests schwächer |
| Native Module | Platform Channels; `local_auth` etc. fertig | JSI/Nitro; mehr Auswahl, mehr Versionkopplung |
| Team-Fit | unbekannt | unbekannt; **entscheidend** |
| iOS-Optionalität | vorhanden, aber out of scope | vorhanden, aber out of scope |

### 2.3 Verdikt

| Frage | Antwort |
|---|---|
| Erfüllt RN die harten Kriterien? | **Ja, mit hoher Wahrscheinlichkeit** — vorbehaltlich Spike (§12). |
| Ist RN für Saldovo v1 die bessere Wahl? | **Nein, nicht aus technischen Gründen.** |
| Wann RN? | Wenn Team-/Ökosystem-Gründe den Wechsel tragen und der Spike die harten Kriterien bestätigt. |
| Was ist der kleinste absichernde Schritt? | 1,5–2 Tage Spike auf echtem Midrange-Gerät (§12). |

---

## 3. Variante: Expo (Prebuild) vs. bare React Native

### 3.1 Warum Expo Prebuild, nicht „managed“/Expo Go

Expo hat den Begriff „managed vs. bare“ offiziell abgelöst: Alle Expo-Projekte nutzen **Continuous Native Generation (CNG)**. `npx expo prebuild` erzeugt aus `app.json`/Config-Plugins ein natives `android/`-Projekt, das lokal mit Gradle gebaut wird. Es besteht **kein Zwang zu EAS** oder Expo Go. [Expo CNG](https://docs.expo.dev/workflow/continuous-native-generation/), [Lokale Builds](https://docs.expo.dev/guides/local-app-development/)

Für Saldovo ist das die richtige Variante:

- **Lokale Builds ohne Hosted-CI:** `npx expo run:android` (Debug) und `./gradlew assembleRelease` (Release) laufen auf der eigenen Maschine. EAS wird nicht benötigt.
- **Expo-Module für genau die gebrauchten Android-Funktionen:** `expo-local-authentication`, `expo-secure-store`, `expo-screen-capture`, `expo-file-system`, `expo-sharing`, `expo-document-picker`, `expo-font`, `expo-splash-screen`, `expo-system-ui`.
- **Kein Expo Go:** op-sqlite, quick-crypto und Nitro-Module sind nicht in Expo Go enthalten. Das ist kein Verlust, weil Saldovo ohnehin einen Development Build bzw. Release-Build braucht.
- **Kein `expo-updates`:** OTA wäre ein Netzwerkpfad und würde `INTERNET` erzwingen. Saldovo will keine Telemetrie und keine Netzfunktion; Updates erfolgen als neues APK.

**Bare React Native** wäre ebenfalls möglich, würde aber die Expo-Module und die Config-Plugin-Infrastruktur manuell nachbauen. Der einzige Vorteil (volle Kontrolle über `android/`) ist mit „Prebuild + committetes `android/`“ ebenfalls erreichbar.

**Empfehlung:** **Expo Prebuild (CNG) mit committetem `android/`-Verzeichnis.** Das ist weder „managed“ noch „bare“ im alten Sinn, sondern ein lokaler, reproduzierbarer Build aus Config + Native-Projekt.

### 3.2 New Architecture und Hermes

- **New Architecture ist ab RN 0.82 immer aktiv und nicht abschaltbar.** Expo SDK 58 nutzt RN 0.88; die Legacy Architecture ist in SDK 55 entfernt worden. [Expo New Architecture](https://docs.expo.dev/guides/new-architecture), [SDK 58 Changelog](https://expo.dev/changelog/sdk-58)
- **Hermes V1 ist seit RN 0.84 der Default** auf Android und iOS. RN 0.88 nutzt ihn. Hermes V1 bringt schnellere Starts und weniger GC-Pausen; Expo SDK 56 meldete ~40 % schnellere Android-Cold-Starts und ~1,5× schnellere Time-to-Interactive (531 ms vs. 797 ms). [Expo SDK 56](https://expo.dev/changelog/sdk-56), [RN 0.84](https://reactnative.com/react-native-v0-84-released)
- **JSI/Nitro:** op-sqlite und quick-crypto sind JSI-/Nitro-Module und laufen direkt im JS-Runtime-Adressraum; schwere Crypto-Arbeit wird in einen C++-Thread-Pool ausgelagert. Das ist für die Performance-Anforderungen genau richtig, erhöht aber die Kopplung an RN-Versionen.
- **Hermes-Memory-Regression:** Expo SDK 56 dokumentierte eine Hermes-V1-Memory-Regression (August 2026). Für Saldovo ist das ein Messpunkt im Spike, kein Ausschlusskriterium. [SDK 56 Changelog](https://expo.dev/changelog/sdk-56)

### 3.3 Native Module

Die für Saldovo nötigen nativen Module sind alle New-Architecture-/Fabric-/TurboModule-kompatibel:

| Modul | Rolle | New Architecture |
|---|---|---|
| `@op-engineering/op-sqlite` 19.0.7 | SQLite/FTS5 | JSI/C++, ja |
| `react-native-quick-crypto` 1.1.10 | Argon2id/AES-GCM/CSPRNG | Nitro/JSI, ja |
| `react-native-nitro-modules` 0.37.2 | Nitro-Laufzeit | ja |
| `expo-local-authentication` 58.0.3 | Biometrie/PIN | Expo Modules, ja |
| `expo-secure-store` 58.0.3 | Keystore/SharedPreferences | ja |
| `expo-screen-capture` 58.0.6 | FLAG_SECURE | ja |
| `expo-file-system` 58.0.16 | Datei-I/O/FileProvider | ja |
| `expo-sharing` 58.0.24 | Share-Sheet | ja |
| `expo-document-picker` 58.0.5 | SAF | ja |
| `react-native-screens` 4.31.0 | Navigation | ja |
| `react-native-safe-area-context` 5.11.1 | Insets | ja |
| `@shopify/flash-list` 2.3.3 | Liste | ja (v2 ist New-Architecture-only) |

**Nicht** verwenden: alte Bridge-only-Libraries, `react-native-crypto` (abandoned), `react-native-quick-sqlite` (deprecated), UI-Kits ohne Fabric-Support.

### 3.4 Build-Reproduzierbarkeit

- **Toolchain pinnen:** Node 24 LTS (Expo SDK 58 verlangt Node ≥22.13/≥24.3/≥26), JDK 17 (RN-Empfehlung), Android SDK 36 + Build-Tools 36.0.0, NDK 27.1/CMake 3.22.1, Gradle-Wrapper und AGP 9.2.1/Kotlin 2.2.0 aus dem RN-0.88-Template. [RN 0.88 Environment](https://reactnative.dev/docs/0.88/set-up-your-environment), [RN 0.88 Gradle-Versionen](https://github.com/facebook/react-native/blob/0.88-stable/packages/gradle-plugin/gradle/libs.versions.toml)
- **`android/` committen.** Normalerweise ist `android/` bei CNG gitignored. Saldovo sollte es committen, weil (a) das Release-Manifest chirurgisch von `INTERNET` befreit wird, (b) Backup-Rules/FileProvider sichtbar und reviewbar sein sollen und (c) lokale Builds ohne `prebuild`-Überraschungen reproduzierbar sind. `npx expo prebuild --clean` wird nur bei SDK-Upgrades ausgeführt und der Diff reviewt.
- **Lockfile + exakte Versionen:** `npm ci`, keine `^`-Ranges für native Module, `packageManager`-Feld, `.nvmrc`/`.java-version`.
- **Gradle offline:** Nach einem Warm-up kann `./gradlew --offline assembleRelease` mit gefülltem Gradle-Cache laufen. Der erste Build braucht Netz (npm/Maven); das ist Build-Zeit, nicht App-Laufzeit.
- **Grenze:** Android-Release-Builds sind nicht bit-identisch reproduzierbar (Timestamps, Signierung, R8). „Reproduzierbar“ heißt hier: gleiche Inputs, gleiche Toolchain, gleicher Build-Output funktional; nicht Byte-for-Byte. Das ist bei Flutter genauso.

### 3.5 Offline-Zwang

- **App-Laufzeit:** Der Release-Bundle ist eingebettet; SQLite, Krypto, CSV und Backup laufen lokal. Es gibt keinen Netzwerkaufruf, keine Telemetrie, kein Crash-Reporting, kein OTA.
- **Harte Garantie:** Keine `INTERNET`-Permission im Release-Manifest. Damit kann die App selbst dann nicht ins Netz, wenn eine Bibliothek es versuchte.
- **Debug:** Metro braucht `INTERNET` (localhost/adb reverse). Das bleibt auf den Debug-Build beschränkt.
- **Build-Zeit:** Kein Offline-Zwang; der erste Build darf Downloads machen. Wenn „offline“ auch Build-Offline meint, ist das mit Warm-Cache möglich, aber nicht der kritische Pfad.

### 3.6 Entscheidung

**Expo Prebuild, committetes `android/`, kein EAS, kein Expo Go, kein `expo-updates`.** Das erfüllt „lokal, reproduzierbar, offline“ am besten, ohne die Expo-Module zu verlieren.

---

## 4. Datenzugriff: SQLite

### 4.1 Kandidaten und Versionen (Stand 9.12.2026)

| Bibliothek | Version | Lizenz | SQLite | FTS5 | Threading | Migrationen/Tooling | Bewertung |
|---|---:|---|---|---|---|---|---|
| **op-sqlite** | **19.0.7** | MIT | gebündelt (Source, Android immer) | opt-in `fts5: true` | **ein dedizierter DB-Thread**; `execute` async, `executeSync` blockiert | keine Schema-Tooling; `getDbPath()`; Drizzle nur 1.0-RC | **Empfehlung für Saldovo** |
| expo-sqlite | 58.0.18 | MIT | gebündelt/konfigurierbar | default `enableFTS: true` | Async-Queue (seit Apr 2025); `databasePath` | Drizzle/Knex; Drizzle-0.45-Treiber war sync | Solide first-party Alternative |
| react-native-nitro-sqlite | 10.5.1 | MIT | gebündelt | Config-Plugin `fts5: true` | async im Hintergrund | **offizieller Drizzle-0.45.4-Treiber**, `migrate()` | Gute ORM-Variante; **kein dokumentierter DB-Pfad** |
| react-native-quick-sqlite | 8.x | MIT | gebündelt | ja | JSI | deprecated | Nicht verwenden |
| sqflite | – | BSD | System-SQLite | nicht garantiert | Plattform-Thread | manuell | Nicht verwenden |

Quellen: [op-sqlite Docs](https://op-engineering.github.io/op-sqlite/docs/installation), [op-sqlite API](https://op-engineering.github.io/op-sqlite/docs/api), [expo-sqlite Docs](https://docs.expo.dev/versions/v58.0.0/sdk/sqlite/), [Nitro SQLite Docs](https://sqlite.margelo.com/docs), [Nitro SQLite Drizzle](https://sqlite.margelo.com/docs/integrations/drizzle).

### 4.2 Warum op-sqlite die beste Wahl für Saldovo ist

1. **Dedizierter DB-Thread:** „All execute calls run on a single separate and dedicated thread, so the JS thread is not blocked.“ Das ist genau das Modell, das Ticket 03 für drift beschreibt (ein Writer-Isolate), nur ohne Flutter-Isolate. [op-sqlite API](https://op-engineering.github.io/op-sqlite/docs/api)
2. **`getDbPath()`:** Der absolute DB-Pfad ist verfügbar. Das ist für den Staging-/Swap-Restore aus Ticket 04 entscheidend. Nitro SQLite bietet das nicht dokumentiert; expo-sqlite bietet `databasePath`.
3. **FTS5, WAL, Transaktionen, Batch, Interrupt:** Alles vorhanden. `interrupt()` bricht lange Queries ab (Suche/Report), was bei „Suche while typing“ und Filterwechseln hilft.
4. **Kein ORM-Zwang:** Saldovo hat ein kleines Schema (5–6 Tabellen). Handgeschriebenes SQL mit typisierten Row-Mappern ist hier robuster als ein ORM, dessen Treiber zwischen 0.45 und 1.0 RC bricht.
5. **Aktive Wartung:** 19.0.7 (3.12.2026), RN-0.89-Support, regelmäßige Releases. [op-sqlite Releases](https://github.com/OP-Engineering/op-sqlite/releases)

**Bewusster Verzicht:** Drizzle. Der stabile Drizzle-Treiber `drizzle-orm/op-sqlite` 0.45.4 ist mit op-sqlite ≥17 defekt (`executeRaw` liefert seit 17 ein Objekt statt Array); der Fix ist nur in `1.0.0-rc.5`. [Drizzle #5928](https://github.com/drizzle-team/drizzle-orm/issues/5928) Für Saldovo v1 ist das ein unnötiges Risiko. Wenn ORM gewünscht ist, dann **Nitro SQLite 10.5.1 + `react-native-nitro-sqlite-drizzle` 10.5.1 + drizzle-orm 0.45.4** — aber dann fehlt der DB-Pfad für den atomaren Restore und muss über ein kleines natives Pfad-Modul oder eine andere Swap-Strategie gelöst werden.

### 4.3 SQLite-Setup (aus Ticket 03 übernommen)

```sql
PRAGMA journal_mode = WAL;        -- persistent, einmal pro DB
PRAGMA synchronous = NORMAL;      -- nur mit WAL; FULL als konservative Option testen
PRAGMA foreign_keys = ON;         -- pro Verbindung
PRAGMA busy_timeout = 5000;       -- pro Verbindung
PRAGMA cache_size = -8000;        -- optional 8 MiB
PRAGMA temp_store = MEMORY;       -- optional
-- kein mmap_size auf Android
```

- `journal_mode=WAL` und `synchronous=NORMAL` bleiben gültig. Nitro SQLite setzt für WAL-DBs default `synchronous=NORMAL`; op-sqlite muss es explizit setzen.
- `foreign_keys=ON` pro Verbindung, nicht persistent.
- `PRAGMA optimize` nach Migration/Import, nicht bei jedem Start.
- `busy_timeout` schützt bei Backup/Import mit zweiter Verbindung.
- Kein `mmap_size` (Android-Doku), kein `auto_vacuum=FULL`.

Quellen: [SQLite WAL](https://sqlite.org/wal.html), [Android SQLite best practices](https://developer.android.com/topic/performance/sqlite-performance-best-practices), [Ticket 03](../issues/03-sqlite-performance-50k.md).

### 4.4 FTS5

- op-sqlite: `"op-sqlite": { "fts5": true }` in `package.json`; danach `npx expo prebuild --clean`. [op-sqlite Configuration](https://op-engineering.github.io/op-sqlite/docs/installation)
- Nitro SQLite: Expo-Plugin `["react-native-nitro-sqlite", { "fts5": true }]`.
- expo-sqlite: `enableFTS` default `true`; auf Web nicht relevant.
- Schema/Trigger/Suchquery aus Ticket 03 bleiben unverändert: External Content, `content_rowid='row_id'`, `unicode61 remove_diacritics 2`, `prefix='2 3'`, Trigger für Insert/Update/Delete, Rebuild nach Restore. [Ticket 03 §7](../research/03-sqlite-performance-50k.md)
- **Wichtig:** `INSERT OR REPLACE` auf `transactions` vermeiden (FTS5-External-Content-Pitfall); `ON CONFLICT DO UPDATE` oder delete+insert.
- **Wichtig:** Jede Lese-Query muss `deleted_at IS NULL` enthalten, sonst greift der partielle Index nicht.

### 4.5 Migrationen und Schema-Tooling

**Es gibt in RN kein drift-Äquivalent.** Die Optionen:

| Option | Vorteil | Nachteil |
|---|---|---|
| **Handgeschriebene SQL-Migrationen + `PRAGMA user_version`** | klein, auditierbar, volle Kontrolle über FTS5/Partitionsindizes; unabhängig von ORM-Churn | Mapping/Tests selbst; keine generierten Snapshots |
| Drizzle 0.45.4 + Nitro SQLite | typsicheres Schema, `drizzle-kit generate`, `migrate()` | ORM-/Treiberkopplung; SQLite-Migrator hatte Rebuild-Bugs; kein DB-Pfad |
| Drizzle 1.0 RC + op-sqlite | zukünftiger Standard | RC; nicht für ein 10-Jahres-Finanzprodukt |

**Empfehlung:** handgeschriebene, versionierte SQL-Migrationen.

```ts
// Skizze, kein Produktcode
const MIGRATIONS = [
  {
    version: 1,
    statements: [
      `CREATE TABLE accounts (...)`,
      `CREATE TABLE transactions (...)`,
      `CREATE INDEX idx_tx_date ON transactions(date DESC, id DESC) WHERE deleted_at IS NULL`,
      // ... weitere Einzelstatements
    ],
  },
  {
    version: 2,
    statements: [
      `ALTER TABLE transactions ADD COLUMN ...`,
      `CREATE INDEX ...`,
    ],
  },
] as const;

async function migrate(db: DB) {
  const { rows } = await db.execute('PRAGMA user_version');
  let current = Number(rows[0]?.user_version ?? 0);
  for (const m of MIGRATIONS) {
    if (m.version <= current) continue;
    await db.transaction(async (tx) => {
      for (const sql of m.statements) {
        await tx.execute(sql); // ein Statement pro Aufruf
      }
      await tx.execute(`PRAGMA user_version = ${m.version}`); // geprüfte Ganzzahl
    });
    current = m.version;
  }
}
```

**Wichtig:** op-sqlite führt bei `execute()` auf Native nur das **erste** Prepared Statement eines Strings aus. Migrationen deshalb als **Array von Einzelstatements** pflegen (oder `executeBatch` nutzen); niemals `CREATE TABLE ...; CREATE INDEX ...;` in einem `execute`-String. [op-sqlite API](https://op-engineering.github.io/op-sqlite/docs/api)

Regeln (aus Ticket 07/17):

- Jede Schemaänderung = neue Version + schrittweise Migration + Test **von jeder vorherigen Version**.
- Schema-Snapshots (`schema/v1.sql`, `v2.sql`, …) im Repo; released Migrationen nie editieren.
- Additive Änderungen zuerst; Tabellen-Rebuilds mit `foreign_keys=OFF`, danach `PRAGMA foreign_key_check`.
- Migrationstests mit 50k-Fixture, `PRAGMA integrity_check`, `PRAGMA foreign_key_check`, Counts, `EXPLAIN QUERY PLAN`-Assertions.
- Backup-`schemaVersion` bleibt unabhängig von `user_version`; Restore aus neuerer Version ablehnen.

**Konsequenz:** Der Migrationsteil von Ticket 17 muss von drift auf diesen Runner übertragen werden; die DDL selbst bleibt gültig.

### 4.6 Threading/JSI und Performance bei 50k

- **op-sqlite:** Async-Aufrufe laufen auf einem dedizierten Thread; `executeSync` blockiert den JS-Thread und ist nur für winzige PRAGMAs zu verwenden. Ergebnisse werden als JS-Objekte/Arrays zurückgegeben; bei 51 Zeilen pro Seite ist die Kopie vernachlässigbar.
- **Kein `SELECT *`** auf der Liste; nur die benötigten Spalten.
- **Keyset-Pagination** `(date, id) < (?, ?)` + `LIMIT 51`; keine 50k-Liste in den Speicher.
- **Suche:** FTS5 im DB-Thread; Debounce 200–300 ms; `interrupt()` bei neuer Eingabe.
- **Reports:** Aggregat-Queries im DB-Thread; Ergebnis als DTO; keine `SUM`-Schleife in JS.
- **Import:** `executeBatch`/`transaction` in einer Transaktion; Fortschritt über Chunks; UI bleibt bedienbar.
- **Speichern:** async `transaction` + Commit; Undo als Soft Delete; p95 messen.

Die SQLite-Host-Zahlen aus Ticket 03 bleiben die Referenz:

| Query | Host-Median | Android-Erwartung (2–5×) | Budget |
|---|---:|---:|---:|
| Liste, erste Seite | 0,16 ms | <1 ms | 60 fps |
| Keyset tief | 0,16 ms | <1 ms | 60 fps |
| Monatsreport | 0,50 ms | <2,5 ms | <300 ms |
| 12-Monats-Trend | 7,93 ms | <40 ms | <300 ms |
| Kontostände (korreliert) | 10,99 ms | <55 ms | Start/Refresh |
| FTS-Treffer | 0,02–0,2 ms | <1 ms | Suche |
| FTS + Join + Sort | 3,71 ms | <20 ms | Suche |
| Einzelinsert | 0,128 ms | <1 ms + fsync | <100 ms |

**Fazit:** Die 50k-Performance ist auf SQL-Ebene kein Blocker. Der RN-Risikofaktor ist die UI (FlashList, Re-Renders) und der Cold Start, nicht die Query.

### 4.7 Was aus Research 03 gültig bleibt

**Vollständig gültig (SQL-Ebene):**

- WAL, `synchronous=NORMAL`, `foreign_keys=ON`, `busy_timeout`, `cache_size`, kein `mmap_size`.
- Keyset-Pagination über `(date, id)`, `LIMIT pageSize + 1`, Seitengröße 50/100.
- Partielle Indizes auf `deleted_at IS NULL`; jede Query mit Soft-Delete-Filter.
- FTS5 External Content, `unicode61 remove_diacritics 2`, Prefix-Indizes, Trigger, Rebuild.
- Monatsaggregate/Kontostände/Vermögenshistorie on-the-fly; keine Summary-Tabelle in v1.
- Covering-Indizes für Kontostände; korrelierte Query statt naiver CTE.
- Migrationen additiv, Schema-Snapshots, Tests von jeder Version.
- Backup als logischer Snapshot, nicht als Kopie der DB-Datei bei aktiver WAL.
- `EXPLAIN QUERY PLAN`-Assertions, 50k-Abnahmekatalog.

**Zu ersetzen (Flutter-spezifisch):**

- drift/`NativeDatabase.createInBackground`/`driftDatabase`/`readPool` → op-sqlite-Thread/Connection.
- `make-migrations`/`schemaVersion` → `PRAGMA user_version` + eigener Runner.
- `ListView.builder`/`prototypeItem` → FlashList v2.
- Flutter-Isolate für CSV-Parsing → JS-Chunking/native Optionen.
- `VACUUM INTO`-Backup → JSON-Snapshot + eigener Staging-/Swap.

### 4.8 Konkrete op-sqlite-Konfiguration (Skizze)

`package.json`:

```json
{
  "op-sqlite": {
    "fts5": true,
    "performanceMode": true
  }
}
```

Öffnen:

```ts
import { open } from '@op-engineering/op-sqlite';

const db = open({ name: 'saldovo.sqlite' });

await db.execute('PRAGMA journal_mode = WAL');
await db.execute('PRAGMA synchronous = NORMAL');
await db.execute('PRAGMA foreign_keys = ON');
await db.execute('PRAGMA busy_timeout = 5000');
await db.execute('PRAGMA cache_size = -8000');
```

Nach Migration/Import:

```ts
await db.execute('PRAGMA optimize');
```

Check im Spike:

```sql
SELECT sqlite_version();
SELECT sqlite_compileoption_used('ENABLE_FTS5');
```

---

## 5. Krypto & Backup

### 5.1 Anforderungen (aus Ticket 04, unverändert)

- Argon2id v1.3 (0x13), `m=65536 KiB` (64 MiB), `t=3`, `p=1`, Salt 16 Byte, Output 32 Byte.
- AES-256-GCM, 12-Byte-Nonce, 16-Byte-Tag, Header als AAD.
- CSPRNG für Salt/Nonce.
- Passphrase NFC-normalisiert, UTF-8, 12–1024 Byte.
- DEFLATE (Level 6) vor der Verschlüsselung.
- JSON-Snapshot, max. 64 MiB Datei, max. 128 MiB dekomprimiert.
- Staging-DB + atomarer Swap + Journal.
- Keine Telemetrie, keine Netzwerkpfade.

### 5.2 Kandidaten

| Bibliothek | Version | Lizenz | Argon2id | AES-256-GCM | CSPRNG | Bewertung |
|---|---:|---|---|---|---|---|
| **react-native-quick-crypto** | **1.1.10** | MIT (OpenSSL Apache-2.0) | ✅ `argon2`/`argon2Sync`/`subtle.deriveBits` | ✅ `createCipheriv('aes-256-gcm')`/`subtle` | ✅ `randomBytes`/`getRandomValues` | **Empfehlung** |
| react-native-libsodium | 1.7.0 | MIT (libsodium ISC) | ✅ `crypto_pwhash` | ✅ `crypto_aead_aes256gcm_*` (nur mit Hardware-Support) | ✅ | Auditiertes libsodium, aber kleineres Binding; AES-GCM-Hardware-Fallback nötig |
| @noble/hashes + @noble/ciphers | 2.x | MIT | ✅ pure JS | ✅ pure JS | ✅ | Zu langsam für 64 MiB Argon2 auf Hermes; nur Fallback/Cross-Check |
| `react-native-argon2` | 4.0.0 | MIT | ✅ native | ❌ | – | Alt, nur Argon2; keine AES-GCM |
| WebCrypto-Polyfill | – | – | ❌ | teilweise | teilweise | RN hat kein vollständiges WebCrypto; nicht ausreichend |

### 5.3 Argon2id mit quick-crypto

```ts
import { argon2, randomBytes } from 'react-native-quick-crypto';

const salt = randomBytes(16);
argon2('argon2id', {
  pass: passphraseBytes,       // Uint8Array/Buffer, NFC-normalisiert
  salt,
  memoryCost: 65536,           // KiB = 64 MiB
  timeCost: 3,
  parallelism: 1,
  hashLength: 32,
}, (err, key) => { /* ... */ });
```

- **Async verwenden.** Die Doku sagt: schwere Operationen laufen in einem C++-Thread-Pool; die Sync-Variante blockiert den JS-Thread. [quick-crypto Argon2](https://margelo.github.io/react-native-quick-crypto/docs/api/argon2)
- **Parameter prüfen:** `memoryCost` ist KiB, nicht Bytes. `parallelism: 1` für Mobile-Predictability (wie Ticket 04).
- **Version prüfen:** Argon2id v1.3 (0x13) muss explizit bestätigt werden; quick-crypto/OpenSSL sollten v1.3 nutzen, aber der Referenzvektor ist der Nachweis. `pass` als Buffer (UTF-8), `salt` als Buffer.
- **Testvektor:** RFC 9106 §5.3 enthält Secret/AD; quick-crypto exponiert diese im `argon2`-API nicht. Für den Spike entweder einen Referenzvektor ohne Secret/AD mit `argon2` CLI/lib sodium erzeugen und vergleichen oder die WebCrypto-`deriveBits`-Variante nutzen. **Nicht** blind einen Flutter-Testvektor übernehmen.
- **Performance:** 64 MiB/t=3/p=1 sollte auf Midrange in 0,5–3 s liegen; auf dem langsamsten Gerät messen. Bei OOM/>3 s auf 32 MiB/t=3 fallbacken (Ticket 04).
- **Speicherreihenfolge:** Key ableiten → Argon2-Speicher freigeben → JSON bauen/komprimieren/verschlüsseln. Nicht 64 MiB Argon2 und 30 MB JSON gleichzeitig halten.

### 5.4 AES-256-GCM mit quick-crypto

```ts
import { createCipheriv, createDecipheriv, randomBytes } from 'react-native-quick-crypto';

const nonce = randomBytes(12);
const cipher = createCipheriv('aes-256-gcm', key, nonce);
cipher.setAAD(aadBytes);
const ct = Buffer.concat([cipher.update(plaintext), cipher.final()]);
const tag = cipher.getAuthTag();

const decipher = createDecipheriv('aes-256-gcm', key, nonce);
decipher.setAAD(aadBytes);
decipher.setAuthTag(tag);
const pt = Buffer.concat([decipher.update(ct), decipher.final()]);
```

- **AAD byte-identisch** auf beiden Seiten; kanonischer Header-String aus Ticket 04.
- **Nonce nie wiederverwenden**; pro Backup neuer Salt ⇒ neuer Key ⇒ neue Nonce.
- **Tag nicht abschneiden**; 16 Byte.
- **Erst authentifizieren, dann parsen:** `final()` wirft bei falschem Tag; erst danach dekomprimieren/JSON parsen.
- **Testvektoren:** NIST/RFC 5116 AES-GCM + eigener AAD-Round-Trip; AAD-Manipulation, Nonce-Länge, Tag-Manipulation.
- **Buffer:** RN hat kein globales `Buffer`. `react-native-quick-crypto` bringt `install()` mit, das `global.crypto`/`global.Buffer` setzt; alternativ `Buffer` explizit aus dem Polyfill importieren. `react-native-quick-base64` 3.0.3 für Base64. `install()` früh in `index.js` aufrufen, bevor Crypto-Code läuft. [quick-crypto Quick Start](https://margelo.github.io/react-native-quick-crypto/docs/introduction/quick-start)

### 5.5 CSPRNG

- `crypto.randomBytes(16)` für Salt, `randomBytes(12)` für Nonce.
- `crypto.getRandomValues(new Uint8Array(16))` für WebCrypto-Pfade.
- Nicht `Math.random()`, nicht `Date.now()`.

### 5.6 NFC-Normalisierung

- Hermes auf Android nutzt für `String.prototype.normalize` den **Plattform-Normalizer (Java/ICU)**; NFC/NFD/NFKC/NFKD sind verfügbar. Die Hermes-Design-Notiz vom 26.08.2026 nennt Android ausdrücklich als Backend mit „real platform normalizer“. [Hermes ICU-free normalize design](https://github.com/meta/hermes/blob/static_h/doc/superpowers/specs/2026-08-26-icu-free-normalize-design.md)
- Also: `passphrase.normalize('NFC')` und dann `new TextEncoder().encode(...)`. Kein Polyfill nötig; trotzdem im Spike mit NFD-Eingabe testen.
- Länge in **UTF-8-Bytes** prüfen, nicht in JS-`String.length`.
- Nicht trimmen; Leerzeichen am Anfang/Ende zählen.

### 5.7 Kompression und Datei-I/O: der RN-Gap

**Problem:** `fflate`/`pako` sind pure JS. 20–30 MB JSON mit Level 6 auf einem Midrange-ARM können 2–8 s blockieren; das ist für eine UI mit Progress-Dialog grenzwertig und kann bei >5 s einen ANR auslösen. `react-native-nitro-zlib` 0.3.1 existiert, hat aber nur sehr geringe Verbreitung (8 Stars) und wäre ein zusätzliches Supply-Chain-Risiko in einem sicherheitskritischen Pfad.

**Empfehlung:** kleines **lokales Expo-Modul** `SaldovoZlib` (Kotlin, `java.util.zip.Deflater`/`Inflater`) mit:

- `deflate(bytes: Uint8Array, level: number): Uint8Array`
- `inflate(bytes: Uint8Array, maxOutputBytes: number): Uint8Array`
- Streaming-Variante für >32 MiB; harte 128-MiB-Grenze; Fehler bei Überschreitung.
- Ausführung auf einem Hintergrund-Thread (Coroutine/Executor), Promise-basiert.

Das Modul ist klein (~100 Zeilen), auditierbar und vermeidet eine fremde Rust-/Nitro-Abhängigkeit. Alternativ: `fflate` als Fallback, wenn der Spike zeigt, dass 20 MB in <2 s auf dem Zielgerät durchlaufen; dann aber mit sichtbarem Progress und ohne parallele UI-Arbeit.

**Datei-I/O:**

- `expo-file-system` 58.0.16: `File`, `Paths.cache`, `File.write(Uint8Array)`, `File.bytes()`, `FileHandle`/Streams für große Dateien.
- Export: verschlüsselte Bytes in `Paths.cache` schreiben, `expo-sharing.shareAsync(file.uri, { mimeType: 'application/octet-stream' })`, danach löschen.
- Import: `expo-document-picker.getDocumentAsync({ copyToCacheDirectory: true })`, Größe prüfen (max. 64 MiB), `File.bytes()`/Stream lesen.
- **Kein Klartext-Tempfile.** Immer erst verschlüsseln, dann schreiben.
- **FileProvider:** `expo-sharing`/`expo-file-system` liefern `content://`-URIs; kein `file://`.

**CSV-Import (Nebenpfad):** `papaparse` 5.7.1 (Chunk-/Step-Modus) + `iconv-lite` 0.7.3 für windows-1252/ISO-8859-1; `TextDecoder` in Hermes ist primär UTF-8. 50k-Zeilen in Chunks parsen, Fortschritt anzeigen, in einer DB-Transaktion schreiben, Hash-Duplikate prüfen, Undo über Import-Batch. Encoding-/Delimiter-Erkennung und 50k-Parsing sind ein Spike-Punkt (§12.1), kein Blocker.

### 5.8 Backup-/Restore-Ablauf in RN

**Export:**

1. DB-Snapshot logisch lesen (Accounts, Categories, Transactions, Budgets, Settings) – nicht die DB-Datei kopieren.
2. JSON bauen; `schemaVersion`/`formatVersion`/`createdAt` setzen.
3. UTF-8 encodieren; DEFLATE (nativ); AES-256-GCM mit Argon2id-Key; Header als AAD.
4. Base64/Container bauen; in Cache schreiben; Share-Sheet; Datei löschen.
5. Fortschritt/Fehler; keine Passphrase loggen.

**Restore:**

1. Datei über SAF wählen; Größe prüfen; Container parsen; KDF-Parameter validieren.
2. Passphrase abfragen; Argon2id; AES-GCM entschlüsseln; DEFLATE inflate mit 128-MiB-Cap; JSON parsen.
3. Schema-Version prüfen; JSON-Migrationen; Inhalte validieren (UUIDs, Referenzen, Beträge, Counts).
4. Staging-DB `saldovo-restore.sqlite` über op-sqlite öffnen; Schema migrieren; Import in einer Transaktion; `PRAGMA integrity_check`/`foreign_key_check`; Counts.
5. Staging schließen; Live-DB `wal_checkpoint(TRUNCATE)` + schließen.
6. `saldovo.sqlite` → `saldovo.pre-restore.sqlite`; `saldovo-restore.sqlite` → `saldovo.sqlite`; alte `-wal`/`-shm` löschen; Journal.
7. Live-DB öffnen; erneut verifizieren; Caches invalidieren; alte DB nach Erfolg löschen.

**Pfadzugriff:** `db.getDbPath()` (op-sqlite) liefert den absoluten Pfad. `expo-file-system` `File.move` im selben Verzeichnis sollte ein Rename sein; die Atomarität/Crash-Recovery wird über das Journal aus Ticket 04 abgesichert. Im Spike prüfen, ob `File.move` auf Android tatsächlich `rename(2)` nutzt und ob `fsync` des Verzeichnisses möglich ist; sonst kleines natives Modul.

### 5.9 Testvektoren und Fehlerfälle

- Argon2id: RFC 9106 §5.3 (mit Secret/AD, falls API es erlaubt) **oder** Referenzvektor ohne Secret/AD; Salt/Nonce-Längen; 64 MiB/32 MiB.
- AES-GCM: NIST CAVP/RFC 5116; eigener AAD-Round-Trip; AAD-Manipulation; Tag-Truncation; Nonce-Reuse-Test (muss fehlschlagen).
- Wrong passphrase/corrupt file: gleiche generische Meldung; Live-DB unverändert.
- Abgeschnittene Datei, Decompression Bomb, KDF-DoS (Memory 19–128 MiB, t 1–10, p 1–4, Salt 16–64 Byte).
- 50k-Round-Trip: Export → Restore → Counts/Stichproben.
- Crash an jedem Swap-Schritt; Journal-Recovery.
- Disk-full; App-Kill während Export/Restore.
- NFC/NFD-Passphrase; Unicode/Emoji; 1024-Byte-Grenze.
- Keine Finanzdaten in Logs/Fehlermeldungen.

### 5.10 Empfehlung

**quick-crypto 1.1.10 für Argon2id, AES-256-GCM und CSPRNG; lokales Deflater-Modul für DEFLATE; expo-file-system/expo-sharing/expo-document-picker für I/O.** Kein libsodium zusätzlich, solange quick-crypto die Testvektoren besteht. libsodium ist der Cross-Check/Fallback, nicht die Primärwahl.

**Restrisiko:** quick-crypto ist eine breite Node-Crypto-Nachbildung (OpenSSL); die sechsphasige Auditierung 2026 und die aktive Wartung senken das Risiko, aber Saldovo nutzt nur einen kleinen Ausschnitt. Deshalb: schmale interne `crypto/`-Fassade, Testvektoren, Versionspin, keine direkten Aufrufe aus der UI.

---

## 6. App-Sperre & Android-Sicherheit

### 6.1 Biometrie/PIN

**Paket:** `expo-local-authentication` 58.0.3.

- `hasHardwareAsync()`, `isEnrolledAsync()`, `getEnrolledLevelAsync()`, `supportedAuthenticationTypesAsync()`.
- `authenticateAsync({ promptMessage, cancelLabel, disableDeviceFallback: false, biometricsSecurityLevel: 'strong', requireConfirmation: true })`.
  - `disableDeviceFallback: false` erlaubt Geräte-PIN/Pattern/Passcode als Fallback. Das ist für eine App-Sperre meist gewünscht.
  - `biometricsSecurityLevel: 'strong'` vermeidet schwache 2D-Gesichtserkennung; `weak` nur, wenn Produkt das will.
- Fehler: `not_enrolled`, `user_cancel`, `lockout`, `passcode_not_set`, `authentication_failed` etc. mapping auf deutsche UI.
- Timeout: `AppState` (`background`/`active`), Zeitstempel merken, bei Resume prüfen (Default 60 s; Optionen sofort/30 s/1 min/5 min). Kaltstart immer sperren.
- Nicht sperren während Biometrie-Prompt, File-Picker, Share-Sheet: Flags setzen.

**App-spezifische PIN** (falls Ticket 16 das will): PIN-Hash mit Argon2id (oder PBKDF2) + Salt in SecureStore; Konstantzeit-Vergleich; Rate-Limit/Backoff; keine Wiederherstellung. Device-PIN-Fallback ist einfacher und sicherer, weil er die System-Sperre nutzt.

### 6.2 Keychain/Keystore

**Paket:** `expo-secure-store` 58.0.3.

- Android: SharedPreferences, verschlüsselt mit Android Keystore (AES-GCM).
- `requireAuthentication: true` → `setUserAuthenticationRequired(true)`; für hochsensible Secrets.
- **Caveat:** Keys mit `requireAuthentication` werden ungültig, wenn Biometrie sich ändert; nicht als einzige Kopie eines Schlüssels verwenden. Für App-Lock-Flags reicht SecureStore ohne `requireAuthentication`.
- **Caveat:** `expo-secure-store`-Daten werden bei App-Deinstallation auf Android gelöscht; nicht als Backup-Quelle missbrauchen.
- **Caveat:** `expo-secure-store`-Plugin `configureAndroidBackup: false` setzen, wenn Saldovo eigene Backup-Rules hat, sonst konkurrieren die Regeln.

### 6.3 FLAG_SECURE

**Paket:** `expo-screen-capture` 58.0.6.

- `usePreventScreenCapture()`/`preventScreenCaptureAsync()` setzt auf Android `FLAG_SECURE`; Screenshots und Recents-Vorschau werden blockiert. [Expo ScreenCapture](https://docs.expo.dev/versions/v58.0.0/sdk/screen-capture/)
- Einsatz: Passphrase-, Backup-, Restore-Screens **zwingend**; app-weit optional (Produktentscheidung, weil Nutzer ggf. Screenshots wollen).
- **Permissions:** Das Library-Manifest fügt `READ_EXTERNAL_STORAGE` (maxSdk 32), `READ_MEDIA_IMAGES` (API 33) und `DETECT_SCREEN_CAPTURE` (API 34) hinzu. Saldovo nutzt nur `preventScreenCapture`, nicht den Screenshot-Listener; diese Permissions im Release entfernen. [Manifest](https://github.com/expo/expo/blob/sdk-58/packages/expo-screen-capture/android/src/main/AndroidManifest.xml)

### 6.4 Android Auto Backup

**Ziel:** DB, WAL/SHM, SecureStore und Backup-Cache dürfen weder in Cloud-Backup noch in D2D-Transfer landen.

**Maßnahmen (alle):**

1. `android.allowBackup: false` in `app.json` (mappt auf `android:allowBackup="false"`). [Expo App Config](https://docs.expo.dev/versions/v58.0.0/config/app/)
2. `res/xml/backup_rules.xml` für API ≤ 30: alle Domains (`database`, `sharedpref`, `file`, `root`, `external`) excluden.
3. `res/xml/data_extraction_rules.xml` für API ≥ 31: **sowohl** `cloud-backup` **als auch** `device-transfer` excluden; `disableIfNoEncryptionCapabilities="true"`.
4. Manifest-Attribute `android:fullBackupContent="@xml/backup_rules"` und `android:dataExtractionRules="@xml/data_extraction_rules"`.
5. `expo-secure-store`-Plugin `configureAndroidBackup: false`, damit die eigenen Rules nicht überschrieben werden.
6. Test: `adb shell bmgr backupnow <package>` + D2D-Script; `adb backup` ist bei targetSdk ≥31 kein verlässlicher Test.

Quellen: [Android Auto Backup](https://developer.android.com/identity/data/autobackup), [Android 12 Backup-Änderungen](https://developer.android.com/about/versions/12/backup-restore), Ticket 04.

**Umsetzung in Expo:** kleines lokales Config-Plugin `withSaldovoBackupRules`, das die XML-Dateien schreibt und die Manifest-Attribute setzt. Da `android/` committed wird, ist der Output sichtbar und reviewbar.

### 6.5 FileProvider/Share/SAF

- **Export:** `expo-sharing` 58.0.24; eigener `SharingFileProvider`, `content://`, `FLAG_GRANT_READ_URI_PERMISSION`; Cache-Datei nach Share löschen. [Expo Sharing](https://docs.expo.dev/versions/v58.0.0/sdk/sharing/)
- **Import:** `expo-document-picker` 58.0.5; nativer SAF-Picker; `copyToCacheDirectory: true`; keine Storage-Permission nötig. [Expo DocumentPicker](https://docs.expo.dev/versions/v58.0.0/sdk/document-picker/)
  - MIME `application/octet-stream`; viele Provider kennen `.saldovo` nicht. Für den Picker `*/*` anbieten und nach dem Auswählen Magic/Endung/Größe validieren, nicht auf den MIME-Type vertrauen.
  - `DocumentPickerAsset.size` kann fehlen; nach dem Kopieren `File.size` prüfen und bei >64 MiB abbrechen.
- **FileSystem:** `expo-file-system` 58.0.16; eigener `FileSystemFileProvider`; `File.bytes()`/`FileHandle`; Cache/Document-Paths. [Expo FileSystem](https://docs.expo.dev/versions/v58.0.0/sdk/filesystem/)
- **Permissions:** `expo-file-system` fügt `INTERNET` und `READ/WRITE_EXTERNAL_STORAGE` (maxSdk 32) hinzu. Im Release entfernen; SAF/app-private Files brauchen sie nicht. [Manifest](https://github.com/expo/expo/blob/sdk-58/packages/expo-file-system/android/src/main/AndroidManifest.xml)
- **Kein `file://`** nach außen; immer `content://`.
- **Größenlimit:** 64 MiB Datei; vor dem vollständigen Einlesen prüfen; bei Cloud-Providern streamen/abbrechen.

### 6.6 Passphrase-Felder

- `TextInput` mit `secureTextEntry`, `autoCorrect={false}`, `autoCapitalize="none"`, `spellCheck={false}`, `autoComplete="new-password"`/`"password"`.
- `FLAG_SECURE` auf dem Screen.
- Passphrase nicht in Logs, nicht in die Zwischenablage (außer expliziter Nutzeraktion), nicht in SecureStore speichern.
- Bestätigungsfeld; NFC-Vergleich; Warnung „ohne Passphrase keine Wiederherstellung“.
- Nach 3 Fehlversuchen exponentielles UI-Delay; keine Unterscheidung „falsche Passphrase“ vs. „korrupt“.

### 6.7 Sicherheitscheckliste (RN-spezifisch)

- [ ] Release-Manifest ohne `INTERNET`; Debug-Build mit `INTERNET` für Metro.
- [ ] Release-Manifest ohne `READ_EXTERNAL_STORAGE`/`WRITE_EXTERNAL_STORAGE`/`READ_MEDIA_IMAGES`/`DETECT_SCREEN_CAPTURE` (nur wenn nicht genutzt).
- [ ] `allowBackup=false` + beide Backup-Rules + D2D-Test.
- [ ] `expo-secure-store`-Plugin `configureAndroidBackup: false`.
- [ ] FileProvider nur Cache-Pfad; `content://`; `exported=false`.
- [ ] Biometrie: `disableDeviceFallback: false`; Lockout/PIN-Fallback; Timeout.
- [ ] `FLAG_SECURE` auf Passphrase/Backup/Restore.
- [ ] Keine Passphrase/Finanzdaten in Logs, Crash-Report, Clipboard.
- [ ] 16-KB-Page-Check der nativen Libs.
- [ ] `aapt dump permissions` als CI-Gate.

---

## 7. UI, Navigation, i18n

### 7.1 Navigation

**Empfehlung:** **React Navigation 7.5.3** (stabil) mit `@react-navigation/native-stack` 7.21.2 und `@react-navigation/bottom-tabs` 7.22.1. **Nicht** React Navigation 8 (Stand 9.12.2026: `8.0.0-alpha.51`; die 8.x-Docs sind bereits online, aber der stabile Zweig ist 7.x). [React Navigation 8 Docs](https://reactnavigation.org/docs/8.x/getting-started), [npm](https://www.npmjs.com/package/@react-navigation/native)

- Root-Stack: App-Shell + Vollbild-Erfassung (`presentation: 'fullScreenModal'`, `animation: 'slide_from_bottom'`; auf Android als modaler Stack-Screen im Spike verifizieren).
- Bottom-Tabs: 5 Slots (Start, Buchungen, **Erfassen-FAB mittig**, Auswertungen, Mehr). Custom `tabBar` mit zentralem FAB; der FAB öffnet die Erfassung als Root-Modal, nicht als Tab.
- Settings/Detailseiten als Kindrouten.
- Keine Deep Links in v1; Struktur schließt sie nicht aus.
- `react-native-screens` 4.31.0 + `react-native-safe-area-context` 5.11.1.
- Android Predictive Back: React Navigation 7 unterstützt es noch nicht; `android:enableOnBackInvokedCallback="false"` im Manifest setzen, sonst funktioniert der System-Back-Gesture nicht sauber. [React Navigation 7 Setup](https://reactnavigation.org/docs/7.x/getting-started)

**Alternative:** Expo Router 58 (file-based, auf React Navigation aufbauend). Für Saldovo nicht nötig: Android-only, keine Deep Links, keine Web-Routen. React Navigation 7 ist expliziter und leichter.

### 7.2 Komponenten/Theme

**Empfehlung:** **eigenes, kleines Design-System** statt UI-Kit.

- Tokens aus Ticket 08: Farben (Light/Dark), Typografie, Radien, Spacing, Touch-Ziele.
- Primitives: `AppText`, `AmountText`, `Card`, `Screen`, `ListRow`, `Chip`, `Button`, `EmptyState`, `Snackbar/Undo`, `BottomSheet`.
- `StyleSheet.create` + Token-Modul; `useColorScheme()` für Light/Dark; `expo-system-ui` für Root-Hintergrund; `expo-status-bar` für StatusBar.
- **Kein React Native Paper:** Paper 6 ist Alpha (M3 Expressive); die visuelle Sprache aus Ticket 08 ist nicht Material-3-Standard, sondern eine eigene dichte B-Anmutung mit A-Farben. Ein UI-Kit würde mehr Überschreiben als helfen. [React Native Paper Releases](https://github.com/callstack/react-native-paper/releases)
- **Optional `react-native-unistyles` 3.8.0**, wenn Theme-Switching/Breakpoints/Responsive zu aufwändig werden; es ist New-Architecture-nah und performant. Für v1 nicht nötig.
- Icons: `lucide-react-native` 1.89.0 + `react-native-svg` 15.16.2 (ISC/MIT). Keine Icon-Fonts.
- BottomSheet: `@gorhom/bottom-sheet` (MIT) oder eigene `Modal`-Lösung; für die drei Detail-Sheets reicht ein eigenes `Modal` mit `presentationStyle`. Kein zusätzliches Gesture-/Reanimated-Paket, wenn nicht nötig.

### 7.3 Fonts und tabellarische Ziffern

- Design: System-Sans (Android: Roboto) mit tabellarischen Ziffern.
- RN: `Text`-Style `fontVariant: ['tabular-nums']` (Android supported seit RN 0.60). [RN Text Style Props](https://reactnative.dev/docs/text-style-props)
- Falls die System-Schrift keine `tnum`-Feature hat: `expo-font` 58.0.12 + eine Schrift mit tabellarischen Ziffern (z. B. Inter/Roboto) bündeln; `fontFeatureSettings: '"tnum"'` als Alternative testen.
- Beträge immer als Integer-Cent formatieren, nie als Float.
- `Intl.NumberFormat('de-DE', { style: 'currency', currency: 'EUR' })`; Test mit 1.234,56 €, negativen Beträgen, 0.
- Keine eigene Numpad-Tastatur; System-Numpad (`keyboardType="decimal-pad"`), Dezimalkomma und -punkt akzeptieren; Anzeige deutsch.

### 7.4 Dynamic Type/Accessibility

- `Text` skaliert standardmäßig mit der Android-Schriftgröße (`allowFontScaling` default true).
- `maxFontSizeMultiplier` für Hero-Beträge/enge Zeilen setzen, damit das Layout bei 1,24× nicht bricht; besser: flexible Höhen und `numberOfLines` vermeiden.
- Test bei Font-Scale 1,0/1,12/1,24 (Ticket 08) und TalkBack.
- `accessibilityRole`, `accessibilityLabel`, `accessibilityState`, `accessibilityHint`; Betragszeile als ein zusammenhängendes Label („Ausgabe 12,34 Euro, Lebensmittel, Girokonto“).
- Touch-Ziele ≥48 dp; `hitSlop` für kleine Icons.
- Kontrast: Token-Palette aus Ticket 08 prüfen (WCAG AA für Text).
- Fokus-Reihenfolge im Erfassungs-Modal; `autoFocus` auf Betrag; `returnKeyType="next"`/`"done"`; `onSubmitEditing`.
- Keine Farbe als einziger Informationsträger (Über-Budget zusätzlich Text/Icon).

### 7.5 i18n und deutsche Formatierung

- **i18next 27.2.11 + react-i18next 18.0.3**, Deutsch als Quelle, Englisch später. [i18next](https://www.i18next.com/), [react-i18next](https://www.npmjs.com/package/react-i18next)
- Kein `react-intl` zusätzlich; i18next reicht für Messages/Pluralisierung. `Intl` für Zahlen/Datum/PluralRules.
- Hermes auf Android hat `Intl` (ICU über Plattform); `Intl.NumberFormat`, `Intl.DateTimeFormat`, `Intl.PluralRules` funktionieren. Die Hermes-Design-Notiz bestätigt, dass `HERMES_ENABLE_INTL` nur für Android gesetzt ist. [Hermes ICU-free normalize design](https://github.com/meta/hermes/blob/static_h/doc/superpowers/specs/2026-08-26-icu-free-normalize-design.md)
- Fallback, falls eine Intl-Lücke auftritt: `@formatjs/intl-numberformat`/`@formatjs/intl-datetimeformat` mit `de`-Daten; kostet Bundle-Größe, deshalb erst nach Test.
- Datum: `YYYY-MM-DD` lokal speichern; für die Anzeige `Intl.DateTimeFormat('de-DE')` oder `date-fns` 4.x mit `de`-Locale. **Nicht** `new Date('YYYY-MM-DD')` (UTC-Falle); lokale Date um 12:00 konstruieren oder `date-fns parse`.
- Währung: `de-DE`, EUR, 2 Nachkommastellen; Dezimalkomma; Tausenderpunkt.
- UI-Texte: „Bezeichnung“, „Konto“, „Umbuchung“, „Monatsbericht“, „Rückgängig“ etc. aus Ticket 06/09; keine englischen Roh-Keys in der UI.

### 7.6 Erfassungsflow (System-NumPad)

- `TextInput` mit `autoFocus`, `keyboardType="decimal-pad"`, `returnKeyType="next"`, `onSubmitEditing` → Bezeichnung.
- Android `decimal-pad` zeigt je nach Locale/Gerät `,` oder `.`; beides akzeptieren, intern in Cent parsen. **Im Spike prüfen**, ob das deutsche System-Numpad das Komma anbietet; falls nicht, ist das ein UX-Risiko (kein eigenes Numpad erlaubt).
- `enterKeyhint`/`returnKeyType` in der Bezeichnung = `"done"`; Enter speichert (Ticket 09).
- Vorschläge als horizontale/vertikale Liste unter dem Feld; `FlatList`/`FlashList` mit max. 3–10 Einträgen; keine eigene Suggestions-Tabelle.
- Detail-Sheets für Kategorie/Konto/Datum/Mehr; Zustand sofort ändern, kein „Übernehmen“.
- Undo-Snackbar 5 s; Soft Delete; Last-Used/Suggestions zurücksetzen.
- Doppelbuchungs-Sheet „Trotzdem speichern“/„Zurück“.
- Kein Konto: blockierender Empty State mit CTA.

### 7.7 Empfehlung

**React Navigation 7 + eigenes Token-/Primitive-System + i18next/Intl + FlashList v2 + System-Numpad.** Kein Material-3-UI-Kit, kein Expo Router, kein eigenes Numpad. Die visuelle Sprache aus Ticket 08 bleibt; die Umsetzung wird von Flutter-Widgets auf RN-Primitives gemappt.

---

## 8. State, Formulare, Validierung

### 8.1 State

**Empfehlung:** **TanStack Query 5.108.7 + Zustand 5.1.0.**

- **TanStack Query** für asynchrone DB-Lesemodelle und Mutationen:
  - `useQuery` für Startseite, Monatsbericht, Kontostände.
  - `useInfiniteQuery` für die Transaktionsliste (Keyset-Cursor als `pageParam`).
  - `useMutation` für Speichern/Undo/Import/Restore; danach `invalidateQueries`.
  - `staleTime: Infinity` (lokale DB, kein Netz), `refetchOnWindowFocus: false` oder gezielt bei App-Resume.
  - Query-Keys zentral definieren (`['transactions', filters]`, `['report', month]`, …).
- **Zustand** für flüchtigen UI-State: Erfassungs-Draft, Filter-Chips, ausgewählter Monat, Bottom-Sheet-Status. Kein Persist-Middleware für fachliche Daten; DB ist die Wahrheit.
- **Kein Redux Toolkit** für v1: zu viel Boilerplate für 5 Screens; TanStack Query + Zustand deckt alles ab.
- **Keine Provider-Berge:** `QueryClientProvider` + ein `AppBootstrap`-Context für DB/Repositories; Repositories als einfache Objekte, in Tests überschreibbar.

### 8.2 Formulare

- **react-hook-form 7.93.0 + zod 4.6.7 + `@hookform/resolvers` 5.x** für Settings/Import-Mapping/Backup-Passphrase.
- **Erfassungs-Composer** besser mit `useReducer`/Zustand-Draft + Zod-Schema, weil der Betrag-first-Flow (Auto-Fokus, Vorschläge, Typwechsel, Detail-Sheets) nicht dem klassischen Formularmodell entspricht. Validierung beim Speichern, Inline-Fehler, Fokus auf das erste ungültige Feld.
- Zod-Schemas für Domain-Validierung (Betrag >0, Titel nicht leer, Transfer source≠target, Datum nicht in der Zukunft, Passphrase 12–1024 UTF-8-Bytes).
- Keine `Result<T>`-Monade; typisierte `AppFailure`-Fehler an Repository-/Service-Grenzen.

### 8.3 Fehlerbehandlung

- `AppFailure`-Union: `ValidationFailure`, `NotFoundFailure`, `CryptoFailure`, `ImportFailure`, `StorageFailure`.
- React Error Boundary pro Screen/Shell; Fallback mit „Erneut versuchen“ und Diagnose.
- Zentrale `mapFailureToGerman(failure)`-Funktion; keine technischen Fehlercodes in der UI.
- Keine Telemetrie; lokale Logs (20 MB, rotierend) ohne Finanzdaten; Diagnose-Screen.

### 8.4 Testbarkeit

- Domänenregeln/Validatoren/Zod-Schemas als pure Funktionen; keine RN-/DB-Abhängigkeit.
- Repositories hinter Interfaces; Tests mit op-sqlite-Node-Façade oder `better-sqlite3` für SQL.
- State-Tests: Query-Client mit Fake-Repository; Zustand-Store isoliert.
- Formular-Tests: RHF mit RNTL; Validierungsfehler sichtbar.

### 8.5 Empfehlung

**TanStack Query + Zustand + RHF/Zod.** Das ist der kleinste Satz, der reaktive DB-Daten, flüchtigen UI-State und validierte Formulare sauber trennt. Riverpod/freezed/go_router aus Ticket 07 werden durch diese vier Bausteine ersetzt.

---

## 9. Testing & lokale CI

### 9.1 Unit/Widget

- **Jest 30.5.2 + `jest-expo` 58.0.16 + React Native Testing Library 14.1.1.**
- `jest-expo` liefert das Expo/RN-Preset und mocked Expo-Module; `@react-native/jest-preset` 0.88.x ist die Basis. [jest-expo](https://www.npmjs.com/package/jest-expo), [RNTL](https://callstack.github.io/react-native-testing-library/)
- Unit: Domänenregeln (Budgetverbrauch, Cashflow, Prognose, Recurring-Termine), Validatoren, Mapper, Krypto-Testvektoren, Migrations-Runner.
- Repository: SQLite-In-Memory/Datei-Fixture; Queries/Constraints/Soft-Delete/Index-Plan.
- Widget: Kernflows mit Fake-Repositories und überschriebenen Providern (Erfassung, Liste/Filter, Budget, Monatsbericht).
- E2E/Integration: echte DB, echter Router, echte Krypto; Plattformränder (Dateiauswahl, Biometrie, Share) über einen Debug-Testmodus/Fixtures.

### 9.2 E2E

**Empfehlung:** **Maestro 2.x** (YAML, schwarzbox, Emulator/Device, keine Testkompilierung). [Maestro](https://maestro.dev/)

- 12 Kernreisen aus Ticket 07 (Onboarding, Ausgabe, Einnahme/Umbuchung, Bearbeiten/Löschen, Konto, Budget, Liste, Monatsbericht, CSV-Import, Backup/Restore, Recurring, App-Sperre).
- `testID` auf zentralen Elementen; `accessibilityLabel` für TalkBack.
- Smoke: 2, 10, 11 (Erfassung, Backup/Restore, Recurring) bei jedem Push; Full manuell.
- Plattformränder: Android-Emulator kann Fingerprint (`adb -e emu finger touch 1`); File-Picker/Share über Debug-Testmodus mit Fixture-Datei oder UI-Automation; Biometrie über Emulator.
- **Detox** ist die Alternative, wennnative Mocks/Determinismus gebraucht werden; für Saldovo ist Maestro einfacher und schneller. Detox ist schwerer zu warten und flakier.

### 9.3 Screenshot-/Golden-Tests

- Maestro bietet Visual Testing/Screenshots; lokal mit `takeScreenshot` + `pixelmatch`/`pngjs` vergleichen. [Maestro Visual Testing](https://maestro.dev/blog/visual-testing)
- Start mit 3–5 Screens: Start, Erfassung, Monatsbericht, Liste, Settings. Keine vollständige Abdeckung in v1.
- Determinismus: fester Emulator/Device, feste Auflösung, Font-Scale 1.0, Locale `de-DE`, Theme light/dark getrennt, Testdaten-Seed, StatusBar/Clock ausblenden.
- Toleranz: 0,2 % Pixel oder per-Region-Masken; keine hosted Baseline-Dienste (keine Telemetrie/Cloud).
- Golden-Tests sind optional; die Flutter-Planung hatte sie ebenfalls gestaffelt. Wenn sie zu flaky sind, auf visuelle Smoke-Screenshots reduzieren.

### 9.4 TypeScript/Lint/Format

- **TypeScript 6.0.x** (Expo SDK 58 Template; `@typescript-eslint` 8.75 unterstützt `<6.1.0`). TS 7.0.2 ist stable, aber die ESLint-Toolchain noch nicht; für v1 TS 6.0.3 pinnen. [TypeScript 6.0](https://devblogs.microsoft.com/typescript/announcing-typescript-6-0)
- `strict: true`, `noUncheckedIndexedAccess`, `noImplicitOverride`, `exactOptionalPropertyTypes` (wenn Ökosystem mitspielt).
- ESLint 9/10 + `eslint-config-expo` 58.0.4 + `@typescript-eslint` 8.75 + `eslint-plugin-react-hooks` 7.1.1; Prettier 3.10.2.
- Keine `any`-Flucht; `unknown` + Zod an den Rändern.
- React 19: `use`/Suspense nur gezielt; keine Legacy-Lifecycles.

### 9.5 Lokale Pipeline

`.githooks/pre-push` + `tool/ci.sh`:

```bash
# fast
npm ci
npm run format:check
npm run lint
npm run typecheck
npm test -- --ci

# full (manuell/vor Merge/Release)
tool/ci.sh fast
./gradlew assembleRelease
aapt dump permissions android/app/build/outputs/apk/release/app-release.apk
# assert: keine INTERNET-Permission
maestro test .maestro/
```

- **Keine GitHub Actions / kein Hosted-CI.**
- Pre-push: fast + Smoke-Maestro. Full: alle Maestro-Flows + Release-Build + Permission-Assertion + 50k-Perf-Skript.
- Release-Permission-Check als hartes Gate: `aapt dump permissions` oder `apkanalyzer manifest permissions`.
- 16-KB-Page-Check: `zipalign -c -P 16 -v 4 app-release.apk`; zusätzlich `llvm-readelf -l` auf jede `.so`.
- Build-Toolchain pinnen: Node 24 LTS, JDK 17, Android SDK 36, Build-Tools 36.0.0, NDK 27.1, Gradle-Wrapper/AGP 9.2.1/Kotlin 2.2.0 aus RN 0.88.
- `android/` committen; `expo prebuild --clean` nur bei SDK-Upgrades, Diff reviewen.

### 9.6 Reproduzierbarkeit

- `npm ci` + Lockfile; exakte Versionen für native Module; `packageManager`-Feld.
- `.nvmrc`/`.java-version`; `ANDROID_HOME` dokumentiert; SDK/Build-Tools/NDK-Versionen in `android/build.gradle`/`gradle.properties`.
- Gradle-Cache warm halten; `./gradlew --offline` nach Warm-up.
- Keine dynamischen Versionen (`^`, `~`) für `op-sqlite`, `quick-crypto`, `nitro`, `expo`, `react-native`.
- Build-Output funktional reproduzierbar, nicht bit-identisch (Signierung/Timestamps).

### 9.7 Empfehlung

**Jest/RNTL/Maestro + ESLint/Prettier/tsc + lokales `tool/ci.sh`.** Das ist die RN-Entsprechung zur Flutter-Pipeline aus Ticket 07. Der größte Unterschied: mehr Moving Parts (Node + Gradle + Expo Prebuild) und schwächere Golden-Tests; dafür schnelle E2E-Flows mit Maestro.

---

## 10. Betrieb: Release, Permissions, Größe, Cold Start, GPL, Wartung

### 10.1 Release ohne `INTERNET`-Permission

**Fakt:** Das Expo-Prebuild-Template und `expo-file-system` setzen `android.permission.INTERNET` standardmäßig. Das Template enthält sie in `src/main/AndroidManifest.xml`; `expo-file-system` fügt sie in seinem Library-Manifest hinzu. [Template-Manifest](https://github.com/expo/expo/blob/sdk-58/templates/expo-template-bare-minimum/android/app/src/main/AndroidManifest.xml), [FileSystem-Manifest](https://github.com/expo/expo/blob/sdk-58/packages/expo-file-system/android/src/main/AndroidManifest.xml)

**Lösung:**

1. `src/main/AndroidManifest.xml`: `INTERNET` entfernen (oder drinlassen, wenn der Release-Source-Set sie entfernt).
2. `src/debug/AndroidManifest.xml`: `INTERNET` **hinzufügen** (Metro/Dev-Server).
3. `src/release/AndroidManifest.xml`: `INTERNET` und unnötige Permissions mit `tools:node="remove"` entfernen. Das ist der robusteste Weg, weil es auch Library-Manifeste überschreibt.

```xml
<!-- android/app/src/release/AndroidManifest.xml -->
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
          xmlns:tools="http://schemas.android.com/tools">
  <uses-permission android:name="android.permission.INTERNET" tools:node="remove" />
  <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" tools:node="remove" />
  <uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" tools:node="remove" />
  <uses-permission android:name="android.permission.VIBRATE" tools:node="remove" />
  <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" tools:node="remove" />
  <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" tools:node="remove" />
  <uses-permission android:name="android.permission.READ_MEDIA_IMAGES" tools:node="remove" />
  <uses-permission android:name="android.permission.DETECT_SCREEN_CAPTURE" tools:node="remove" />
</manifest>
```

4. CI-Gate: `aapt dump permissions app-release.apk` und assert, dass `INTERNET` fehlt.
5. Debug-Build prüfen: `aapt dump permissions app-debug.apk` enthält `INTERNET` (Metro).

Das Expo-Template bringt zusätzlich `SYSTEM_ALERT_WINDOW` und `VIBRATE` mit; `SYSTEM_ALERT_WINDOW` wird nie gebraucht, `VIBRATE` nur, wenn Haptik eingesetzt wird. Beide gehören in den Release-Remove, ebenso die Storage-/Media-Permissions von `expo-file-system`/`expo-screen-capture`.

**Warum nicht `android.blockedPermissions`?** Es funktioniert, entfernt die Permission aber aus **allen** Varianten, inklusive Debug; dann kein Metro. Der Release-Source-Set ist präziser. Wenn man `blockedPermissions` nutzt, muss der Debug-Build sie über ein Debug-Manifest wieder hinzufügen; das ist möglich, aber fragiler.

**Umsetzung in Expo:** lokales Config-Plugin `withSaldovoReleasePermissions`, das `src/release/AndroidManifest.xml` schreibt; `android/` committen. Bei `expo prebuild --clean` wird die Datei neu erzeugt; Diff prüfen.

### 10.2 Debug vs. Release/OTA

- **Debug:** `npx expo run:android`; Metro über localhost/adb reverse; `INTERNET` nötig; Dev-Menü; keine Finanzdaten in Logs.
- **Release:** `./gradlew assembleRelease` oder `npx expo run:android --variant release`; JS-Bundle eingebettet (`export:embed`); kein Dev-Server; keine `INTERNET`-Permission.
- **Kein OTA:** `expo-updates` nicht installieren; `updates.enabled: false` wäre nur Defense-in-Depth. Kein Remote-Code, keine Update-Server, keine Telemetrie. Updates = neues APK + DB-Migration.
- **Trade-off:** Hotfixes kosten einen neuen Build/Download; für ein lokales GPL-Projekt ohne Store ist das akzeptabel. Kein staged Rollout, keine A/B-Updates.

### 10.3 App-Größe

- **Baseline:** RN 0.84 Hello World Release-APK (R8, alle ABIs) = **44,9 MB**; Flutter 3.41 = **39,7 MB**. [app-size-compare](https://github.com/smootar/app-size-compare)
- **Saldovo:** op-sqlite (SQLite + evtl. OpenSSL), quick-crypto (OpenSSL), Nitro, Expo-Module, Fonts/Icons → universal eher **50–65 MB**.
- **Play-Download:** deutlich kleiner (ABI-Split, R8, Ressourcen); typisch **10–20 MB**. Für Sideload/APK-Distribution ist die Universalgröße relevant.
- **Mitigation:** `reactNativeArchitectures=arm64-v8a` für lokale APKs; R8 default in Expo SDK 58; keine Web-/Dev-Client-/OTA-Module im Release; Fonts subsetten; keine großen Bilder.
- **Bewertung:** Kein Hard-Blocker, aber RN ist etwas größer als Flutter. Bei einer GPL-App, die per APK verteilt wird, ist das ein UX-/Transfer-Kostenfaktor.

### 10.4 Cold Start

- **Ziel:** <2 s auf Midrange (3–4 GB RAM, eMMC), Release-Build, kalt.
- **RN 0.88/Hermes V1 + Expo SDK 58:** Expo SDK 56 meldete ~40 % schnellere Android-Cold-Starts und TTI 531 ms vs. 797 ms (Testgerät). SDK 58 precompiled `expo-modules-core` und R8 default. [SDK 56](https://expo.dev/changelog/sdk-56), [SDK 58](https://expo.dev/changelog/sdk-58)
- **Saldovo-Start:** native Splash → JS-Mount → App-Lock/Shell → DB öffnen/migrieren (async) → erste Query. DB-Open/Migration nicht vor dem ersten Frame blockieren; Bootstrap-State-Machine aus Ticket 07 beibehalten.
- **Risiken:** viele Expo-Module initialisieren nativ; Hermes-V1-Memory; Migration auf 50k; Krypto beim Start (nicht nötig). Auf dem Zielgerät messen, nicht aus Hello-World-Zahlen ableiten.
- **Bewertung:** Wahrscheinlich erfüllbar; **muss gemessen werden** (Spike S1).

### 10.5 Hermes/New Architecture

- New Architecture only; Hermes V1; JSI/Nitro. Das ist für op-sqlite/quick-crypto ein Vorteil, aber es gibt keinen Legacy-Fallback für alte Libraries.
- **Strict TypeScript API:** RN 0.87 macht die Strict TypeScript API zum Default; Deep Imports aus `react-native/Libraries/*` sind Typfehler; Refs nutzen `ViewInstance`/`TextInputInstance`. [RN 0.87](https://reactnative.dev/blog/2026/08/11/react-native-0.87), [Strict TS API](https://reactnative.dev/docs/strict-typescript-api)
- **API-Entfernungen:** `InteractionManager`, `Touchable`, `NativeMethods`, `Modal animated`, `StatusBar backgroundColor/translucent` in RN 0.88 entfernt. Code/Beispiele nicht aus alten Tutorials kopieren. [SDK 58 Breaking Changes](https://expo.dev/changelog/sdk-58)
- **Hermes-Memory:** SDK 56 dokumentierte eine Regression; SDK 58 sollte sie adressieren, aber auf 3–4-GB-Geräten mit 50k-DB messen.

### 10.6 16-KB-Pages und Android 16

- Android verlangt für Apps, die Android 15+ targeten, 16-KB-Page-Support; die Play-Deadline wurde verschoben, aber Geräte mit 16-KB-Pages existieren. RN 0.77+ unterstützt 16 KB; native Libs müssen mit NDK 27+ gebaut/ausgerichtet sein. [Android 16 KB](https://developer.android.com/guide/practices/page-sizes), [RN 0.77](https://reactnative.dev/blog/2025/01/21/version-0.77)
- **Check:** `zipalign -c -P 16 -v 4 app-release.apk`; `llvm-readelf -l` auf `libop-sqlite.so`, `libquickcrypto.so`, `libnitro*.so`, `libhermes.so`, `libreactnative.so`.
- **Risiko:** op-sqlite/quick-crypto/Nitro müssen 16-KB-kompatibel sein; aktuelle Releases sollten es sein, aber der Spike muss es bestätigen. Wenn eine Lib nicht kompatibel ist, ist das ein Hard-Blocker für Android-16-Geräte.

### 10.7 GPL-3.0

| Komponente | Lizenz | GPL-3.0-kompatibel? |
|---|---|---|
| React Native / Expo | MIT | Ja |
| op-sqlite | MIT | Ja |
| react-native-quick-crypto | MIT (OpenSSL Apache-2.0) | Ja |
| react-native-nitro-modules | MIT | Ja |
| expo-* Module | MIT | Ja |
| React Navigation / Screens / SafeArea | MIT | Ja |
| FlashList | MIT | Ja |
| TanStack Query / Zustand | MIT | Ja |
| i18next / react-i18next | MIT | Ja |
| Zod / React Hook Form | MIT | Ja |
| RNTL / Jest / Maestro | MIT | Ja |
| Drizzle (falls genutzt) | Apache-2.0 | Ja (GPLv3) |
| SQLite | Public Domain | Ja |
| Lucide Icons | ISC | Ja |
| Roboto/Inter (falls gebündelt) | Apache-2.0 / OFL-1.1 | Ja (Notices) |

- **Keine** proprietären SDKs, keine Analytics-/Crash-SDKs, kein EAS-Runtime, kein Expo Go im Release.
- **Lizenznotices:** `NOTICE`/`LICENSES.md` mit allen Third-Party-Lizenzen; Quellcode-Angebot für GPL-3.0.
- **Vorsicht:** `react-native-nitro-sqlite` SEE (SQLite Encryption Extension) ist kommerziell lizenziert; Saldovo nutzt es nicht. Keine GPL-inkompatiblen UI-Kits oder Fonts.

### 10.8 Wartungsrisiko

| Risiko | Wahrscheinlichkeit | Impact | Mitigation |
|---|---|---|---|
| Expo-SDK-/RN-Upgrade bricht native Module | Mittel | Mittel | Versionen pinnen; quartalsweise Upgrades; Spike pro Upgrade; `android/` diffen |
| quick-crypto/OpenSSL-Schwachstelle | Niedrig–Mittel | Hoch | schnelle Patch-Upgrades; Testvektoren; schmale Fassade |
| op-sqlite-Bug/RN-Kompatibilität | Niedrig–Mittel | Mittel | 19.x pinnen; Fallback expo-sqlite/Nitro SQLite |
| Drizzle-Treiber-Churn | Hoch (falls genutzt) | Mittel | **nicht nutzen**; handgeschriebenes SQL |
| 16-KB-Pages | Mittel | Hoch | NDK 27+, `zipalign`/`readelf`-Gate |
| Kein OTA | Sicher | Niedrig–Mittel | APK-Updates; gute Migrationen; Backup vor Update |
| App-Größe | Mittel | Niedrig | ABI-Splits, R8, Modul-Auswahl |
| Lokale CI driftet | Mittel | Mittel | Toolchain pinnen, `.nvmrc`/`.java-version`, Docker/Devcontainer optional |
| Hermes-Intl/NFC-Lücken | Niedrig | Mittel | Spike; FormatJS/unorm-Fallback |
| React Navigation 8 alpha | Sicher | Niedrig | bei 7.5.x bleiben |
| Android Auto Backup/D2D-Lücke | Niedrig | Hoch | `allowBackup=false` + beide Rules + `bmgr`/D2D-Test |
| Native Modul ohne 16-KB-Support | Niedrig | Hoch | Release-Gate; Alternative prüfen |

**Gesamt:** RN hat ein höheres Wartungs- und Integrationsrisiko als Flutter, aber kein unmanagebares. Die kritischen Risiken sind alle in einem 1,5-Tage-Spike prüfbar.

---

## 11. Migration: Was bleibt, was fällt

### 11.1 Gültig (stack-neutral)

| Ticket | Bleibt gültig |
|---|---|
| 01 Scope | Scope, Rollen, Konten, Budgets, Reports, Sicherheitsziele, Performance-Budgets, GPL, deutsche UI, keine Telemetrie |
| 02 Bluecoins | Produktdifferenzierung, UX-Lehren |
| 05 CSV-Import | Formate, Encoding-/Delimiter-Erkennung, Mapping, Duplikate, Import-Batches, Undo |
| 06 Domain | Ledger-only, Adjustment, untypisierte Kategorien, Netto-Budget, lokale Wanduhrzeit, UUIDv7, Soft Delete, Metriken/Prognose |
| 08 Design | Visuelle Sprache, Tokens, 5-Slot-Shell, Dichte, Farben, Typografie, Über-Budget |
| 09 Erfassung | Betrag-first, System-Numpad, Vorschläge, Last-Used, Speichern & Neu, Undo, Doppelbuchung, Umbuchungstitel |
| 10–16 Feature-Tickets | Produktverhalten; Implementierungsnotizen ggf. anpassen |
| 19 Recurring | Catch-up bei Start/Resume, keine exakte Hintergrundgarantie |
| 04 Backup-Format | JSON-Container, Argon2id-Parameter, AES-GCM, AAD, Staging/Swap, Auto-Backup-Abschaltung, Passphrase-Policy |
| 03 SQLite-Strategie | WAL, Keyset, partielle Indizes, FTS5, Aggregate, Covering-Indizes, Migrationsregeln, Abnahmekatalog |

### 11.2 Flutter-spezifisch (zu revidieren)

| Ticket | Flutter-spezifisch |
|---|---|
| 01 Stack-Zeile | Flutter stable, drift, Riverpod, go_router, freezed, intl, local_auth, cryptography |
| 03 | drift, `NativeDatabase.createInBackground`, `driftDatabase`, `readPool`, `make-migrations`, `ListView.builder` |
| 04 | `cryptography`, `cryptography_flutter`, `local_auth`, `share_plus`, `file_picker`, `package_info_plus`, `unorm_dart`, `screen_protector`, `path_provider` |
| 07 | Riverpod/`riverpod_generator`, freezed, go_router, `gen_l10n`, drift-In-Memory, `integration_test`, Flutter-Goldens, `flutter analyze`, FVM |
| 08 | Material 3/Flutter-Widgets, `TextInputType`, `ListView`, `ThemeData` |
| 09 | `TextField`, `TextInputType.numberWithOptions`, `TextInputAction` |
| 17 | drift-`schemaVersion`, `make-migrations`, Schema-Dumps |
| 18 | Spec-Stack-Referenzen |

### 11.3 Ticket-für-Ticket

| Ticket | Bei RN-Wechsel |
|---|---|
| 01 | Stack-Zeile ersetzen; Scope/Produkt bleibt. |
| 03 | SQLite-Teil auf op-sqlite übertragen; SQL/Index/FTS5/Performance bleibt; Threading/Listen/Tooling neu. |
| 04 | Format/Parameter bleibt; Paketwahl + DEFLATE-Modul + Pfad-/Swap-Details neu. |
| 05 | Verhalten bleibt; `papaparse`/`iconv-lite` + 50k-Parsing testen. |
| 06 | Unverändert. |
| 07 | Architektur/Test/CI auf RN mappen (TanStack Query/Zustand/RHF/Zod/React Navigation/Jest/RNTL/Maestro). |
| 08 | Visuelle Sprache bleibt; RN-Primitives/React Navigation/FlashList; M3-Mapping. |
| 09 | Flow bleibt; RN-`TextInput`-Details; `decimal-pad`-Test. |
| 17 | DDL bleibt; Migrations-Runner/`user_version`/Schema-Snapshots neu. |
| 18 | Nach 21; Stack-Referenzen austauschen; RN-Revisionstickets als Blocker. |
| 19 | Verhalten bleibt; `AppState`/Catch-up. |
| 20/21 | 20 ist diese Research; 21 entscheidet. |

### 11.4 Entscheidungsfolgen

**Wenn RN (Go):**

1. Ticket 21 dokumentiert Go, Variante, Begründung, revidierte Tickets.
2. Neue Revisionstickets (Vorschlag): 22 „Architektur/Test/CI RN“, 23 „Datenzugriff/SQLite/Migrationen RN“, 24 „Design-System/Navigation RN“, 25 „Krypto/Backup/App-Sperre RN“, 26 „Build/Release/Permissions RN“.
3. 01/03/04/07/08/09/17/18 werden kommentiert/aktualisiert; Produkt-/Domänenentscheidungen bleiben.
4. ADR 0005 „Stack: React Native“ (oder „Flutter bleibt“) anlegen.
5. 50k-Benchmark und Spike-Ergebnisse in die Spec; `map.md`-Stack-Notiz aktualisieren (Hauptagent).
6. Keine Implementierung vor 18; 18 bleibt blockiert, bis die Revisionstickets durch sind.

**Wenn Flutter bleibt (No-Go):**

1. Ticket 20/21 als „evaluiert, No-Go“ schließen; Begründung: kein iOS-Scope, bestehende Flutter-Research, höheres RN-Integrationsrisiko, kein Team-Fit-Grund.
2. Keine Änderungen an 01/03/04/07/08 außer einem Kommentar „RN geprüft, verworfen“.
3. 17/18 wie geplant fortsetzen.
4. Optional: RN-Erkenntnisse als Risiko-/Alternativen-Abschnitt in die Spec aufnehmen.

---

## 12. Must spike before deciding

Der Spike ist **keine App-Implementierung**, sondern ein Wegwerf-Projekt mit 50k-Seed, denselben Queries/Indizes wie Ticket 03 und den kritischen nativen Pfaden. Timebox: **1,5–2 Tage** auf einem echten Midrange-Android-Gerät (nicht nur Emulator), Release-Build.

### 12.1 Spike S1 – SQLite/50k/Performance (4–5 h)

**Aufbau:** Expo Prebuild + RN 0.88 + op-sqlite 19.0.7 (`fts5: true`), Schema/Indizes/FTS5 aus Ticket 03, 50k Seed-Daten, 5 Konten/19 Kategorien, 10 Jahre.

**Messen:**

- Kaltstart Prozessstart → erster vollständiger Home-Frame (Release, kalt, 5×).
- Liste: Keyset-Seiten 50/100, tief scrollen (10k+), schnelle Flings, Filterwechsel; FPS/Jank (Perfetto/React DevTools).
- Suche: FTS5 (Treffer, kein Treffer, Umlaute/ß, Prefix, Sonderzeichen); p95.
- Monatsreport/12-Monats-Trend/Vermögenshistorie; p95.
- Kontostände (5/20 Konten).
- Speichern p95 über 100 Buchungen (mit FTS-Triggern/Indizes).
- `SELECT sqlite_version()`, `EXPLAIN QUERY PLAN` für alle Hot Queries.
- CSV-Import 50k (parsen + insert + FTS), Dauer/Speicher/UI-Freeze.
- Migration 50k (Index/FTS-Neuaufbau), Dauer.

**Pass:** Cold Start <2 s; Liste 60 fps ohne Frames >16 ms durch DB/Mapping; Suche p95 <100 ms; Report <300 ms; Speichern p95 <100 ms; Import in vertretbarer Zeit (<60 s) mit Progress.

### 12.2 Spike S2 – Krypto/Backup (4–5 h)

**Aufbau:** quick-crypto 1.1.10; RFC-9106-Referenzvektor (oder Referenzvektor ohne Secret/AD); AES-GCM-NIST-Vektor; 50k-JSON-Snapshot; natives Deflater-Modul vs. `fflate`; 64-MiB-Datei-Cap.

**Messen:**

- Argon2id 64 MiB/t=3/p=1: Zeit, Speicherpeak, UI-Freeze (async), Low-End-Fallback 32 MiB.
- AES-GCM 20–30 MB: Zeit, Speicherpeak; AAD-Manipulation/Falschpassphrase.
- DEFLATE/INFLATE 20–30 MB: nativ vs. `fflate`; Zeit/ANR-Risiko.
- Backup-Roundtrip 50k: Export → Share-Datei → Import → Counts/Stichproben; Dauer/Peak.
- NFC/NFD-Passphrase, Unicode/Emoji, 1024-Byte-Grenze.
- Crash an jedem Swap-Schritt; Journal-Recovery; Disk-full.

**Pass:** Argon2 0,5–3 s ohne OOM; AES-GCM-Roundtrip korrekt; Backup/Restore <60 s; Peak <256 MB; falsche Passphrase/korrupte Datei lässt Live-DB unverändert; keine Klartext-Tempfiles.

### 12.3 Spike S3 – Android-Sicherheit/Release (3–4 h)

**Aufbau:** Release-APK mit `src/release`-Manifest; Debug-Build; Biometrie; SecureStore; FLAG_SECURE; Auto-Backup-Rules; FileProvider/SAF.

**Prüfen:**

- `aapt dump permissions` Release: **kein** `INTERNET`, keine unnötigen Storage-/Media-Permissions.
- Debug: `INTERNET` vorhanden, Metro funktioniert.
- `adb shell bmgr backupnow` + D2D-Script: DB/WAL/SHM/SecureStore nicht im Backup.
- Share-Sheet zu Dateien/Drive; Import aus Downloads/Drive; `content://`; Größenlimit.
- Biometrie mit Geräte-PIN-Fallback; Lockout; Timeout; Kaltstart-Lock.
- `FLAG_SECURE`: Screenshot/Recents blockiert.
- 16-KB-Pages: `zipalign -c -P 16 -v 4` + `readelf` auf alle `.so`.

**Pass:** Release ohne `INTERNET`; Debug mit Metro; Backup/D2D sauber; Share/SAF funktionieren; Biometrie/Lock/FLAG_SECURE korrekt; 16-KB-Check grün.

### 12.4 Spike S4 – UI/UX (3–4 h)

**Aufbau:** 5-Slot-Bottom-Bar mit mittigem FAB, Vollbild-Erfassung, Betrag-first mit System-Numpad, deutsche Formatierung, tabellarische Ziffern, Light/Dark, Font-Scale 1,24.

**Prüfen:**

- System-Numpad zeigt Dezimalkomma (oder akzeptiert es); `autoFocus`; Enter → Bezeichnung → Speichern.
- Betragsanzeige `1.234,56 €`; Tabularziffern; kein Layout-Jitter.
- Font-Scale 1,24; TalkBack-Labels; Touch-Ziele.
- 5-Slot-Bar + FAB verdeckt keine Liste; Modal-Animation; Back-Verhalten.
- 60 fps beim Öffnen/Schließen/Scrollen.

**Pass:** Flow fühlt sich „betrag-first“ an; System-Numpad akzeptiert Komma; keine Layout-Brüche bei 1,24; TalkBack verständlich; 60 fps.

### 12.5 Spike S5 – Lokale CI/Reproduzierbarkeit (2–3 h)

**Aufbau:** Frischer Clone; `.nvmrc`/`.java-version`; `npm ci`; `tool/ci.sh full`; Release-Build; Permission-Gate; Maestro-Smoke.

**Prüfen:**

- `format:check`, `lint`, `typecheck`, `test` laufen.
- `./gradlew assembleRelease` mit gepinnter Toolchain; `aapt`-Gate.
- Maestro-Smoke auf Emulator/Gerät.
- `gradle --offline` nach Warm-up.
- `expo prebuild --clean` erzeugt denselben `android/`-Diff (oder nur erwartete Änderungen).

**Pass:** Ein Befehl baut/tests das Projekt auf einer sauberen Maschine; Release-Permission-Gate schlägt bei `INTERNET` fehl; Offline-Build nach Cache funktioniert.

### 12.6 Was der Spike nicht beweist

- Keine vollständige Produkt-UX; keine 12 E2E-Reisen; keine 10-Jahres-Datenpflege.
- Keine Bit-Reproduzierbarkeit; keine Play-Store-Compliance.
- Keine dauerhafte Wartungsqualität; nur die harten Kriterien.
- Keine Team-Fit-Bewertung; die bleibt HITL.

---

## 13. Risiken

### 13.1 Ranked

| # | Risiko | Eintritt | Impact | Frühwarnsignal | Mitigation |
|---:|---|---|---|---|---|
| 1 | Team-Fit/Gründe für RN unklar | – | Hoch | „RN ist moderner“ ohne konkreten Grund | HITL; nur bei belegbarem Team-/Ökosystem-Grund wechseln |
| 2 | Backup/DEFLATE/Swap native Lücke | Mittel | Hoch | `fflate` >2 s/ANR; `File.move` nicht atomar | natives Deflater-Modul; Journal; Spike S2 |
| 3 | SQLite-Migrationen ohne drift-Äquivalent | Mittel | Mittel | Drizzle-Treiber bricht; keine Schema-Snapshots | handgeschriebenes SQL + `user_version` + Migrationstests |
| 4 | Release-`INTERNET`/Permissions | Mittel | Hoch | `aapt` zeigt `INTERNET`; Debug bricht nach Entfernen | Release-Source-Set + CI-Gate + Spike S3 |
| 5 | 50k/60fps/Cold Start auf Midrange | Mittel | Hoch | Frames >16 ms; Start >2 s; Speichern >100 ms | Spike S1; FlashList; Query-Design aus Ticket 03 |
| 6 | 16-KB-Pages/native Libs | Niedrig–Mittel | Hoch | `zipalign`/`readelf` rot; Crash auf Android 16 | NDK 27+; Release-Gate; Libs updaten |
| 7 | App-Größe/dupliziertes OpenSSL | Mittel | Niedrig–Mittel | Universal-APK >65 MB | ABI-Splits; R8; Modul-Auswahl; Spike |
| 8 | Expo/RN-Upgrade-Kadenz | Hoch | Mittel | SDK-Upgrade bricht Native-Module | Versionen pinnen; quartalsweise; `android/` diffen |
| 9 | quick-crypto/OpenSSL-Audit | Niedrig–Mittel | Hoch | Keine Testvektoren; API-Drift | schmale Fassade; Testvektoren; Patch-Upgrades |
| 10 | React Navigation 8 Alpha | Sicher | Niedrig | 8.x-Docs verleiten | bei 7.5.x bleiben |
| 11 | Drizzle-Churn | Hoch (falls genutzt) | Mittel | op-sqlite-Treiber defekt | nicht nutzen; ggf. Nitro SQLite + Drizzle |
| 12 | Kein OTA | Sicher | Niedrig–Mittel | Hotfix dauert | APK-Updates; gute Migration; Backup |
| 13 | Hermes-Intl/NFC-Lücken | Niedrig | Mittel | Falsche Formatierung/Passphrase-Key | Spike; FormatJS/unorm-Fallback |
| 14 | Auto-Backup/D2D-Lücke | Niedrig | Hoch | `bmgr` zeigt DB | `allowBackup=false` + beide Rules + Test |
| 15 | Lokale CI driftet | Mittel | Mittel | „works on my machine“ | Toolchain pinnen; Devcontainer; `--offline` |
| 16 | CSV-Encoding/50k-Parsing | Mittel | Mittel | Mojibake; UI-Freeze | `iconv-lite`/`papaparse`; Chunking; Spike |

### 13.2 Restrisiken

- **Passphrase-Verlust** und **Restore-Bug** bleiben die größten Produktrisiken — unabhängig vom Stack (Ticket 04).
- **App-Sperre ist keine DB-Verschlüsselung**; die Live-DB bleibt im App-Sandbox-Klartext. Das gilt für Flutter und RN.
- **Keine Telemetrie** bedeutet auch keine Crash-Daten aus dem Feld; Diagnose muss lokal/optional sein.
- **RN-Ökosystem** ist schnelllebig; die in diesem Dokument genannten Versionen sind eine Momentaufnahme (9.12.2026) und müssen vor Implementierung erneut geprüft/gepinnt werden.

---

## 14. Quellen

### 14.1 RN/Expo

- [Expo SDK 58 Changelog](https://expo.dev/changelog/sdk-58) — RN 0.88, React 19.2/19.3, R8 default, precompiled Expo Modules.
- [Expo SDK 56 Changelog](https://expo.dev/changelog/sdk-56) — Hermes V1, ~40 % schnellere Cold Starts, TTI 531 ms vs. 797 ms.
- [Expo SDK 55 Changelog](https://expo.dev/changelog/sdk-55) — Legacy Architecture entfernt.
- [Expo SDK 57 Changelog](https://expo.dev/changelog/sdk-57) — RN 0.86, kleineres Release.
- [Expo CNG/Prebuild](https://docs.expo.dev/workflow/continuous-native-generation/) — lokale Native-Generierung, Config Plugins, `--clean`.
- [Expo Local App Development](https://docs.expo.dev/guides/local-app-development/) — `expo run:android`, lokale Builds ohne EAS.
- [Expo Permissions](https://docs.expo.dev/guides/permissions/) — `android.permissions`/`blockedPermissions`.
- [Expo App Config](https://docs.expo.dev/versions/v58.0.0/config/app/) — `android.allowBackup`, `updates.enabled`, Permissions.
- [Expo App Size](https://docs.expo.dev/distribution/app-size/) — APK/AAB/Download-Größen.
- [Expo New Architecture](https://docs.expo.dev/guides/new-architecture) — RN 0.82+ always on.
- [Expo Bare Template Manifest](https://github.com/expo/expo/blob/sdk-58/templates/expo-template-bare-minimum/android/app/src/main/AndroidManifest.xml) — `INTERNET` default.
- [Expo FileSystem Manifest](https://github.com/expo/expo/blob/sdk-58/packages/expo-file-system/android/src/main/AndroidManifest.xml) — `INTERNET`, Storage-Permissions.
- [Expo ScreenCapture Manifest](https://github.com/expo/expo/blob/sdk-58/packages/expo-screen-capture/android/src/main/AndroidManifest.xml) — Media-/Storage-Permissions.
- [React Native 0.88](https://reactnative.dev/blog/2026/10/19/react-native-0.88) — Release Notes.
- [React Native 0.87](https://reactnative.dev/blog/2026/08/11/react-native-0.87) — Strict TypeScript API default.
- [React Native 0.85](https://reactnative.dev/blog/2026/04/07/react-native-0.85) — neues Jest-Preset, Animation-Backend.
- [React Native Releases Overview](https://reactnative.dev/docs/0.85/releases) — Support-Fenster.
- [React Native 0.88 Environment](https://reactnative.dev/docs/0.88/set-up-your-environment) — Node/JDK/Android SDK.
- [React Native 0.88 Gradle-Versionen](https://github.com/facebook/react-native/blob/0.88-stable/packages/gradle-plugin/gradle/libs.versions.toml) — AGP 9.2.1, Kotlin 2.2.0.
- [React Native Strict TypeScript API](https://reactnative.dev/docs/strict-typescript-api) — Deep Imports/Refs.
- [React Native Testing Overview](https://reactnative.dev/docs/0.88/testing-overview) — Jest/RNTL.
- [React Native Text Style Props](https://reactnative.dev/docs/text-style-props) — `fontVariant`.
- [Hermes ICU-free normalize design](https://github.com/meta/hermes/blob/static_h/doc/superpowers/specs/2026-08-26-icu-free-normalize-design.md) — Android-Plattform-Normalizer, Intl nur Android.
- [Hermes Stable Release 2026](https://github.com/facebook/hermes/blob/static_h/doc/blog/2026-06-05-new-hermes-stable-release.md) — Unicode 17, TextDecoder, JSON-Performance.

### 14.2 SQLite/Datenzugriff

- [op-sqlite Installation/Configuration](https://op-engineering.github.io/op-sqlite/docs/installation) — FTS5, SQLCipher, Prebuild.
- [op-sqlite API](https://op-engineering.github.io/op-sqlite/docs/api) — dedizierter Thread, `getDbPath`, `interrupt`, Transaktionen, Batch.
- [op-sqlite Gotchas](https://op-engineering.github.io/op-sqlite/docs/gotchas) — JS-Zahlen, FKs, Strict.
- [op-sqlite GitHub/Releases](https://github.com/OP-Engineering/op-sqlite/releases) — 19.0.7, RN 0.89.
- [expo-sqlite Docs](https://docs.expo.dev/versions/v58.0.0/sdk/sqlite/) — FTS default, SQLCipher, `databasePath`, Async-Queue.
- [expo-sqlite Async-Queue Fix](https://github.com/expo/expo/issues/34531) — Apr 2025.
- [Nitro SQLite Docs](https://sqlite.margelo.com/docs) — 10.5, FTS5-Plugin, Drizzle.
- [Nitro SQLite Sync/Async](https://sqlite.margelo.com/docs/guides/sync-and-async) — Hintergrundarbeit, Connection-Ordering.
- [Nitro SQLite Expo Config](https://sqlite.margelo.com/docs/configuration/expo) — `fts5: true`.
- [Nitro SQLite Drizzle](https://sqlite.margelo.com/docs/integrations/drizzle) — Drizzle 0.45.4, `migrate()`.
- [Nitro SQLite Lifecycle](https://sqlite.margelo.com/docs/guides/database-lifecycle) — Name/Location, kein Pfad.
- [Drizzle OP SQLite](https://orm.drizzle.team/docs/sqlite/connect-op-sqlite) — Driver, Migrationen.
- [Drizzle #5928](https://github.com/drizzle-team/drizzle-orm/issues/5928) — op-sqlite ≥17 bricht stabile 0.45.x; Fix 1.0.0-rc.5.
- [Drizzle #5240](https://github.com/drizzle-team/drizzle-orm/issues/5240) — expo-sqlite-Treiber war sync/blockierend; Async-Fix 1.0 RC.
- [SQLite FTS5](https://sqlite.org/fts5.html) — External Content, Tokenizer, Trigger.
- [SQLite WAL](https://sqlite.org/wal.html) — WAL/Checkpoint.
- [SQLite Partial Indexes](https://sqlite.org/partialindex.html) — Soft-Delete-Indizes.
- [SQLite Row Values](https://sqlite.org/rowvalue.html) — Keyset-Pagination.
- [SQLite Chronology](https://sqlite.org/chronology.html) — 3.55.0 (07.12.2026).
- [Android SQLite best practices](https://developer.android.com/topic/performance/sqlite-performance-best-practices) — WAL, kein mmap.

### 14.3 Krypto/Backup

- [quick-crypto Docs](https://margelo.github.io/react-native-quick-crypto/) — Node-Crypto-Nachbildung, JSI/Nitro.
- [quick-crypto Argon2](https://margelo.github.io/react-native-quick-crypto/docs/api/argon2) — `argon2`/`argon2Sync`, Parameter.
- [quick-crypto Comparison/Threading](https://margelo.github.io/react-native-quick-crypto/docs/introduction/comparison) — Thread-Pool, AES-GCM-Benchmarks.
- [quick-crypto Coverage](https://github.com/margelo/react-native-quick-crypto/blob/main/.docs/implementation-coverage.md) — Argon2id, AES-GCM, CSPRNG.
- [Four Years of quick-crypto](https://margelo.com/blog/four-years-of-react-native-quick-crypto) — Audit 2026, OpenSSL, Adoption.
- [libsodium AES-256-GCM](https://libsodium.gitbook.io/doc/secret-key_cryptography/aead/aes-256-gcm) — Hardware-Support.
- [react-native-libsodium](https://www.npmjs.com/package/react-native-libsodium) — 1.7.0.
- [RFC 9106](https://www.rfc-editor.org/rfc/rfc9106.html) — Argon2id, Testvektoren.
- [RFC 5116](https://www.rfc-editor.org/rfc/rfc5116.html) — AES-256-GCM, Nonce/Tag.
- [NIST SP 800-38D](https://csrc.nist.gov/pubs/sp/800/38/d/final) — GCM.
- [OWASP Password Storage](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html) — Argon2id-Minimum.
- [Ticket 04 Research](../research/04-encrypted-backup.md) — Format, AAD, Staging/Swap, Testplan.

### 14.4 Android/Sicherheit

- [Android Auto Backup](https://developer.android.com/identity/data/autobackup) — `allowBackup`, Rules, D2D.
- [Android 12 Backup-Änderungen](https://developer.android.com/about/versions/12/backup-restore) — `dataExtractionRules`.
- [Android FileProvider](https://developer.android.com/reference/androidx/core/content/FileProvider) — `content://`.
- [Android FLAG_SECURE](https://developer.android.com/reference/android/view/WindowManager.LayoutParams#FLAG_SECURE) — Screenshots/Recents.
- [Android 16 KB Pages](https://developer.android.com/guide/practices/page-sizes) — Build/Check.
- [React Native 0.77 (16 KB)](https://reactnative.dev/blog/2025/01/21/version-0.77) — RN-Support.
- [Expo LocalAuthentication](https://docs.expo.dev/versions/v58.0.0/sdk/local-authentication/) — BiometricPrompt, Device-Fallback.
- [Expo SecureStore](https://docs.expo.dev/versions/v58.0.0/sdk/securestore/) — Keystore, `requireAuthentication`.
- [Expo ScreenCapture](https://docs.expo.dev/versions/v58.0.0/sdk/screen-capture/) — FLAG_SECURE.
- [Expo Sharing](https://docs.expo.dev/versions/v58.0.0/sdk/sharing/) — Share-Sheet/FileProvider.
- [Expo DocumentPicker](https://docs.expo.dev/versions/v58.0.0/sdk/document-picker/) — SAF.
- [Expo FileSystem](https://docs.expo.dev/versions/v58.0.0/sdk/filesystem/) — File/Paths/Streams.
- [Android Permissions](https://developer.android.com/guide/topics/permissions/overview) — Permission-Modell.

### 14.5 UI/State/Testing

- [React Navigation 7/8 Docs](https://reactnavigation.org/docs/8.x/getting-started) — 8.x Alpha; 7.x stabil.
- [React Navigation npm](https://www.npmjs.com/package/@react-navigation/native) — 7.5.3 vs. 8.0.0-alpha.
- [FlashList](https://shopify.github.io/flash-list/) — v2, New Architecture.
- [FlashList v2](https://shopify.engineering/flashlist-v2) — Rewrite.
- [TanStack Query RN](https://tanstack.com/query/latest/docs/framework/react/react-native) — Async State.
- [Zustand](https://www.npmjs.com/package/zustand) — 5.1.0.
- [i18next](https://www.i18next.com/) / [react-i18next](https://www.npmjs.com/package/react-i18next) — 27.2.11/18.0.3.
- [Zod](https://zod.dev/) — 4.6.7.
- [React Hook Form](https://react-hook-form.com/) — 7.93.0.
- [RNTL](https://callstack.github.io/react-native-testing-library/) — 14.1.1.
- [jest-expo](https://www.npmjs.com/package/jest-expo) — 58.0.16.
- [Maestro](https://maestro.dev/) — E2E/Visual Testing.
- [Maestro Visual Testing](https://maestro.dev/blog/visual-testing) — Screenshots/Baselines.
- [app-size-compare](https://github.com/smootar/app-size-compare) — RN 0.84 44,9 MB vs. Flutter 3.41 39,7 MB.

### 14.6 Versionen (npm-Registry, 9.12.2026)

| Paket | Version |
|---|---:|
| `expo` | 58.1.2 |
| `react-native` | 0.88.2 |
| `react` | 19.3.0 (SDK-58-Template) |
| `@op-engineering/op-sqlite` | 19.0.7 |
| `expo-sqlite` | 58.0.18 |
| `react-native-nitro-sqlite` | 10.5.1 |
| `react-native-nitro-sqlite-drizzle` | 10.5.1 |
| `react-native-nitro-modules` | 0.37.2 |
| `react-native-quick-crypto` | 1.1.10 |
| `react-native-quick-base64` | 3.0.3 |
| `expo-local-authentication` | 58.0.3 |
| `expo-secure-store` | 58.0.3 |
| `expo-screen-capture` | 58.0.6 |
| `expo-file-system` | 58.0.16 |
| `expo-sharing` | 58.0.24 |
| `expo-document-picker` | 58.0.5 |
| `@react-navigation/native` | 7.5.3 |
| `@react-navigation/native-stack` | 7.21.2 |
| `@react-navigation/bottom-tabs` | 7.22.1 |
| `react-native-screens` | 4.31.0 |
| `react-native-safe-area-context` | 5.11.1 |
| `@shopify/flash-list` | 2.3.3 |
| `@tanstack/react-query` | 5.108.7 |
| `zustand` | 5.1.0 |
| `i18next` | 27.2.11 |
| `react-i18next` | 18.0.3 |
| `zod` | 4.6.7 |
| `react-hook-form` | 7.93.0 |
| `@testing-library/react-native` | 14.1.1 |
| `jest` | 30.5.2 |
| `jest-expo` | 58.0.16 |
| `drizzle-orm` | 0.45.4 (stable) / 1.0.0-rc.6 |
| `papaparse` | 5.7.1 |
| `iconv-lite` | 0.7.3 |
| `fflate` | 0.8.4 |
| `react-native-svg` | 15.16.2 |
| `lucide-react-native` | 1.89.0 |
| `typescript` | 6.0.3 (empfohlen) / 7.0.2 (stable, ESLint noch nicht) |

---

## 15. Anhang: Konkrete Konfigurationsskizzen

### 15.1 `app.json` (Auszug)

```json
{
  "expo": {
    "name": "Saldovo",
    "slug": "saldovo",
    "platforms": ["android"],
    "android": {
      "package": "de.saldovo.app",
      "versionCode": 1,
      "minSdkVersion": 26,
      "allowBackup": false,
      "blockedPermissions": [
        "android.permission.ACCESS_NETWORK_STATE"
      ]
    },
    "plugins": [
      ["expo-build-properties", {
        "android": {
          "minSdkVersion": 26,
          "compileSdkVersion": 36,
          "targetSdkVersion": 36,
          "enableMinifyInReleaseBuilds": true
        }
      }],
      ["expo-local-authentication", { "faceIDPermission": false }],
      ["expo-secure-store", { "configureAndroidBackup": false }],
      "expo-screen-capture",
      "expo-file-system",
      "expo-sharing",
      "expo-document-picker",
      "./plugins/withSaldovoBackupRules",
      "./plugins/withSaldovoReleasePermissions"
    ],
    "updates": { "enabled": false }
  }
}
```

**Hinweis:** `blockedPermissions` für `INTERNET` nicht verwenden, wenn Debug-Metro laufen soll; stattdessen das Release-Source-Set (siehe 15.2).

### 15.2 Release-Manifest (Skizze)

```xml
<!-- android/app/src/release/AndroidManifest.xml -->
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
          xmlns:tools="http://schemas.android.com/tools">
  <uses-permission android:name="android.permission.INTERNET" tools:node="remove" />
  <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" tools:node="remove" />
  <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" tools:node="remove" />
  <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" tools:node="remove" />
  <uses-permission android:name="android.permission.READ_MEDIA_IMAGES" tools:node="remove" />
  <uses-permission android:name="android.permission.DETECT_SCREEN_CAPTURE" tools:node="remove" />
</manifest>
```

```xml
<!-- android/app/src/debug/AndroidManifest.xml -->
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <uses-permission android:name="android.permission.INTERNET" />
</manifest>
```

### 15.3 Backup-Rules (Skizze)

```xml
<!-- res/xml/backup_rules.xml (API <= 30) -->
<full-backup-content>
  <exclude domain="database" path="." />
  <exclude domain="sharedpref" path="." />
  <exclude domain="file" path="." />
  <exclude domain="root" path="." />
  <exclude domain="external" path="." />
</full-backup-content>
```

```xml
<!-- res/xml/data_extraction_rules.xml (API >= 31) -->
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

### 15.4 Migration-Runner (Skizze)

Siehe §4.5. Zusätzlich:

```ts
async function assertQueryPlans(db: DB) {
  const plans = await db.execute(
    "EXPLAIN QUERY PLAN SELECT id FROM transactions WHERE deleted_at IS NULL ORDER BY date DESC, id DESC LIMIT 51"
  );
  // assert: nutzt idx_tx_date, kein "SCAN transactions"
}
```

### 15.5 Krypto-Fassade (Skizze)

```ts
// Nur diese schmale API aus der App nutzen; keine direkten quick-crypto-Aufrufe in der UI.
export interface BackupCrypto {
  deriveKey(passphrase: Uint8Array, salt: Uint8Array): Promise<Uint8Array>;
  encrypt(key: Uint8Array, nonce: Uint8Array, aad: Uint8Array, plaintext: Uint8Array): Promise<{ ct: Uint8Array; tag: Uint8Array }>;
  decrypt(key: Uint8Array, nonce: Uint8Array, aad: Uint8Array, ct: Uint8Array, tag: Uint8Array): Promise<Uint8Array>;
  randomBytes(n: number): Uint8Array;
}
```

### 15.6 CI-Skript (Skizze)

```bash
#!/usr/bin/env bash
set -euo pipefail

case "${1:-fast}" in
  fast)
    npm ci
    npm run format:check
    npm run lint
    npm run typecheck
    npm test -- --ci
    ;;
  full)
    "$0" fast
    (cd android && ./gradlew assembleRelease)
    APK=android/app/build/outputs/apk/release/app-release.apk
    PERMS=$(aapt dump permissions "$APK")
    if grep -q "android.permission.INTERNET" <<<"$PERMS"; then
      echo "Release APK contains INTERNET permission" >&2
      exit 1
    fi
    zipalign -c -P 16 -v 4 "$APK"
    maestro test .maestro/
    ;;
  *)
    echo "usage: $0 [fast|full]" >&2
    exit 2
    ;;
esac
```

### 15.7 50k-Performance-Abnahme (Checkliste)

- [ ] Cold Start Release, kalt, 5×, Median/p95.
- [ ] Liste 60 fps, tief scrollen, Filterwechsel.
- [ ] Suche FTS5, Treffer/kein Treffer/Umlaute/ß/Prefix/Sonderzeichen.
- [ ] Monatsreport/12-Monats-Trend/Vermögenshistorie.
- [ ] Kontostände 5/20 Konten.
- [ ] Speichern p95 <100 ms.
- [ ] CSV-Import 50k mit Progress/Abbruch/Rollback.
- [ ] Migration 50k inkl. Index/FTS.
- [ ] Backup/Restore 50k inkl. falscher Passphrase/korrupter Datei.
- [ ] `EXPLAIN QUERY PLAN`-Assertions.
- [ ] 16-KB-Pages.
- [ ] Release ohne `INTERNET`.

---

## 16. Fazit

React Native ist für Saldovo **kein technisches No-Go**, aber für v1 **keine bessere Wahl als Flutter**. Die harten Kriterien sind mit Expo Prebuild, RN 0.88, op-sqlite 19 und quick-crypto 1.1.10 erfüllbar; die kritischen RN-spezifischen Gaps (DEFLATE/Backup-Swap, Migrations-Tooling, No-INTERNET-Release, 16-KB-Pages, App-Größe, Upgrade-Kadenz) sind lösbar, aber sie kosten Zeit und erzeugen neues, selbst zu verantwortendes Risiko. Ohne einen belegbaren Team-/Ökosystem-Grund überwiegen die Kosten.

**Entscheidungsvorlage für Ticket 21:**

| Option | Empfehlung | Bedingung |
|---|---|---|
| **A: Flutter bleibt** | **Empfohlen** | Kein belegbarer RN-Team-/Ökosystem-Grund; bestehende Research/Architektur bleibt gültig. |
| **B: RN Expo Prebuild** | Nur bei Team-Fit | 1,5–2-Tage-Spike (§12) besteht alle harten Kriterien; Revisionstickets 22–26; HITL-Entscheidung. |
| **C: RN bare** | Nicht empfohlen | Nur wenn Expo-Module/Config-Plugins bewusst vermieden werden sollen; mehr manuelle Native-Arbeit, gleiche Risiken. |

**Empfehlung an Ticket 21:** **No-Go für den Wechsel**, es sei denn, der Mensch nennt einen konkreten Team-/Ökosystem-Grund. In dem Fall: RN-Variante aus §1.1, Spike aus §12, danach Go/No-Go auf Basis der Messwerte — nicht auf Basis von Blogposts.

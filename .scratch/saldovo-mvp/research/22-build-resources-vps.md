# Code- und Test-Ressourcen auf dem VPS: Flutter vs. React Native

- **Datum:** 9. Dezember 2026
- **Ticket:** [`22-build-resources-vps.md`](../issues/22-build-resources-vps.md)
- **Entscheidung:** [Ticket 21](../issues/21-stack-decision-react-native.md) (HITL)
- **Präzisierter Kontext:** Der VPS (2 vCPU, 4 GB RAM) ist **nur für Code schreiben und Testsuites** gedacht. Android-Builds, Emulator und App-Ausführung laufen auf einem starken lokalen Rechner. Auf dem VPS soll **kein Android SDK** installiert werden, wenn es nicht wirklich nötig ist. Die frühere Frage „Android-Release-Build auf dem VPS“ ist für diese Entscheidung nicht mehr relevant; die ARM64/x86_64-Build-Tool-Recherche ist nur noch eine Randnotiz (§11).
- **Methode:** Ist-Messung auf der tatsächlichen ARM64-VPS (Flutter 3.50.2 aus dem Quellbaum, Node 24.16, **ohne Android SDK/JDK/ADB**) plus Primärquellen (offizielle Docs, Template-/Paketquellen). Keine Produktimplementierung; die Testprojekte sind Wegwerf-Artefakte und wurden nach der Messung gelöscht.

---

## 1. Kurzfazit

**Für den neuen Fokus braucht weder Flutter noch React Native das Android SDK auf dem VPS.**

- **Flutter:** `flutter pub get`, `flutter analyze` und `flutter test` (Unit/Widget) laufen mit dem Flutter-/Dart-SDK allein. `flutter doctor` meldet auf der VPS „Android SDK missing“ — die Tests laufen trotzdem. `drift`/`sqlite3` und `cryptography` lassen sich auf dem Host **echt** testen: SQLite inkl. FTS5 über ein prebuilt Linux-arm64-Binary, Argon2id/AES-GCM in pure Dart.
- **React Native:** `npm test`/Jest, `tsc`, ESLint, Metro und `expo export --no-bytecode` laufen mit Node + `node_modules` allein. `quick-crypto` wird in Jest über den offiziellen Mock auf `node:crypto` abgebildet; `op-sqlite` hat einen Node-Adapter über `better-sqlite3`. Beides ist **nicht** die native Android-Implementierung; echte native Modul-Tests brauchen ein Gerät.
- **Ressourcen:** Beide Workflows passen mit Tuning auf 4 GB. Flutter liegt bei `analyze`/`test` bei ca. **0,9–1,0 GB Peak** und 9–20 s; RN bei Jest/ESLint/Metro bei ca. **0,2–0,7 GB** und 3–25 s, `tsc` kalt bei ca. **0,7 GB** und 20 s. RN ist bei den reinen Host-Tests **etwas leichter**, Flutter hat die **höhere Test-Fidelity** und weniger Konfigurationsaufwand.
- **Empfehlung:** **Flutter behalten.** Der VPS-Ressourcen-Treiber trägt den RN-Wechsel **nicht mehr**: Ohne Android SDK/Gradle ist der große Flutter-Nachteil weg, beide Workflows passen auf 4 GB, und RNs kleinerer Host-Test-RAM-Vorteil wiegt die Rewrite-/Fidelity-/Konfigurationskosten nicht auf. Android SDK/Gradle/NDK bleiben auf dem lokalen Rechner; auf dem VPS wird nichts davon installiert.

### 1.1 Die kurze Antwort auf die drei Kernfragen

| Frage | Antwort |
|---|---|
| Braucht Flutter für `pub get`/`analyze`/`test` das Android SDK? | **Nein.** Flutter/Dart-SDK genügt; Android SDK wird erst für Android-Run/Build/Deploy gebraucht. |
| Braucht RN für `npm test`/Jest/`tsc`/ESLint/Metro das Android SDK? | **Nein.** Node + `node_modules` genügen; Android SDK erst für `expo run:android`/`react-native run-android` und Release-Builds. |
| Trägt der VPS-Ressourcen-Treiber den RN-Wechsel noch? | **Nein.** Beide passen ohne Android SDK auf 4 GB; RN ist bei Host-Tests nur marginal leichter, Flutter bleibt wegen Fidelity, bestehender Arbeit und einfacherer Testsuite die günstigere Wahl. |

---

## 2. Ist-Umgebung (gemessen am 9. Dezember 2026)

| Merkmal | Wert |
|---|---|
| Host | Debian GNU/Linux 13 (trixie), Kernel 6.12.63+deb13-arm64 |
| Architektur | **aarch64** (ARM64), 2 vCPU ARM Neoverse-N1 |
| RAM | 3,7 GiB total; im Leerlauf ca. 2,3 GiB durch Agent/Monitoring belegt; 4,0 GiB Swap, davon ca. 2,3–2,7 GiB belegt |
| Disk | 38 GB total; vor den Messungen 16 GB frei; nach beiden Toolchains ca. 11 GB frei |
| JDK | **nicht installiert** (`java: command not found`) |
| Android SDK / ADB / Gradle | **nicht installiert**; `ANDROID_HOME` leer; `~/Android/Sdk` fehlt |
| Compiler / SQLite | **kein** `clang`, `gcc`, `make`, `cmake`, `sqlite3`, `libsqlite3`-Header |
| Node/npm | Node **v24.16.0**, npm **12.2.3** |
| Flutter/Dart | Flutter **3.50.2** (stable, aus dem Quellbaum), Dart **3.14.2**; kein Android SDK |
| Docker | Docker **29.10.1** (für diese Research nicht nötig) |

**Wichtig:** Es wurde zu keinem Zeitpunkt ein Android SDK installiert. `flutter doctor` zeigt die Android-Toolchain als fehlend:

```text
[✗] Android toolchain - develop for Android devices
    ✗ Unable to locate Android SDK.
```

Trotzdem liefen `flutter pub get`, `flutter analyze`, `flutter test`, `dart analyze` und die Host-SQLite-/Krypto-Tests erfolgreich. Das ist der zentrale empirische Beleg für Frage 1.

Die 4 GB sind auf dieser Maschine **nicht exklusiv für den Testlauf**: Agent/Monitoring belegten im Leerlauf ca. 2,3 GiB. Während der Flutter-/RN-Messungen fiel `MemAvailable` zeitweise auf **578–735 MiB**. Ein dedizierter Code-/Test-VPS hätte mehr Luft. Die Peaks in §7 sind Momentaufnahmen unter Speicherdruck; die echte Saldovo-Suite kann darüber liegen.

---

## 3. Aufgabenmatrix: Was braucht Android SDK, was ein Gerät?

| Aufgabe | Flutter | React Native | Android SDK? | Gerät/Emulator? |
|---|---|---|---|---|
| Abhängigkeiten installieren | `flutter pub get` | `npm ci` / `npm install` | **nein** | nein |
| Statische Analyse | `flutter analyze` | `tsc --noEmit`, ESLint | **nein** | nein |
| Unit-Tests | `flutter test` | Jest | **nein** | nein |
| Widget-/Component-Tests | `flutter test` (flutter_tester) | Jest + RNTL | **nein** | nein |
| Golden-/Snapshot-Tests | `flutter test` (host, Fonts nötig) | Jest/Visual-Regression | **nein** | nein |
| Host-SQLite-Tests | `drift`/`sqlite3` `NativeDatabase.memory()` | `op-sqlite`-Node-Adapter (`better-sqlite3`) oder Mock | **nein** | nein (Host-Adapter) |
| Host-Krypto-Tests | `cryptography` pure Dart | `quick-crypto`-Jest-Mock → `node:crypto` | **nein** | nein (Mock/Node) |
| Integration-/E2E-Tests | `integration_test`/`flutter drive` | Detox, Maestro | teilweise (Build) | **ja** |
| App auf Gerät starten | `flutter run`/`flutter install` | `expo run:android`/`react-native run-android` | **ja** | **ja** |
| Release-APK/AAB bauen | `flutter build apk/appbundle` | `expo prebuild` + `gradlew assembleRelease` | **ja** | nein (Build-Rechner) |
| Metro/Dev-Server | — | `npx expo start` | **nein** | nein (nur für Geräte-Launch) |
| Echte native Modul-Funktion | `local_auth`, Secure Storage, File Picker, Share, Screen Capture | `expo-local-authentication`, `expo-secure-store`, `expo-document-picker`, `expo-sharing`, `op-sqlite`, `quick-crypto` | nein | **ja** |

**Kurz:** Alles, was reine Dart-/TS-Logik, Widgets/Components, SQL und Krypto-Algorithmen testet, läuft ohne Android SDK auf dem VPS. Alles, was die **native Android-Bindung** oder die **echte Geräteumgebung** prüft, braucht Gerät/Emulator bzw. den lokalen Build-Rechner.

---

## 4. Flutter: Belege und Messungen

### 4.1 Offizielle Docs: Was läuft auf dem Host?

| Quelle | Aussage | Konsequenz |
|---|---|---|
| [Flutter Testing Overview](https://docs.flutter.dev/testing/overview) | Unit- und Widget-Tests laufen in einer Testumgebung; **Integrationstests** laufen „on a real device or an OS emulator“ | `flutter test` für Unit/Widget ohne Gerät; `integration_test` mit Gerät |
| [Flutter: Integration Tests](https://docs.flutter.dev/testing/integration-tests) | `flutter drive` läuft „on a physical device or emulator“ | Braucht Gerät/Emulator, nicht auf dem VPS |
| [Flutter CLI](https://docs.flutter.dev/reference/flutter-cli) | `flutter analyze`, `flutter test`, `flutter pub` sind eigenständige Tool-Befehle | Kein Android SDK in der Befehlskette |
| [Flutter: Android Setup](https://docs.flutter.dev/platform-integration/android/setup) | Die Seite beschreibt das Setup, um Flutter-Apps „for Android devices“ zu **run, build, and deploy** | Android SDK ist für Android-Run/Build/Deploy, nicht für Host-Unit-/Widget-Tests |
| [Flutter: Install manual](https://docs.flutter.dev/install/manual) | Offizielles Linux-Archiv: `flutter_linux_3.50.2-stable.tar.xz` | Offiziell x86_64; ARM64 über Snap/Quellbaum (§4.3) |

**Empirischer Beleg:** `flutter doctor` meldet keine Android-Toolchain, dennoch liefen `flutter pub get`, `flutter analyze` und `flutter test` erfolgreich. Es war kein JDK, kein `adb`, kein `aapt2` und kein Gradle installiert.

### 4.2 Gemessene Flutter-Host-Workflows

| Workflow | Wall | Peak RSS | Anmerkung |
|---|---:|---:|---|
| `flutter --version` (Erstinstallation) | **50,1 s** | **1.393 MiB** | Klont Quellbaum, lädt Dart-SDK 251 MB + Linux-arm64-Engine-Artefakte, baut Flutter-Tool |
| `flutter create --platforms=android,linux` | 8,9 s | 114 MiB | Kein Android SDK nötig |
| `flutter pub add drift sqlite3 cryptography` | 2,4 s | 129 MiB | drift 2.35.4, sqlite3 3.9.3, cryptography 2.9.0 |
| `flutter pub get` (warm) | **0,7 s** | 86 MiB | Kein Android SDK |
| `flutter analyze` (warm) | **20,0 s** | **993 MiB** | Dart Analysis Server; 2 Info-Findings im Wegwerf-Test |
| `flutter test` (Default, warm) | 15,2 s | 898 MiB | 5 Tests, 2 Kerne |
| `flutter test --concurrency=1` (warm) | **13,3–15,3 s** | **894–900 MiB** | Empfohlene Einstellung auf 2 Kernen/4 GB |
| `flutter test` nur Unit, `--no-test-assets` (warm) | **9,2–9,4 s** | 830–840 MiB | Ohne Widget-/Shader-Anteil |
| `flutter test` nur Widget (warm) | 9,9 s | 868 MiB | Erster Lauf: 19,1 s / **1.129 MiB** (Shader-/Impeller-Build) |
| `drift` `NativeDatabase.memory()` (Host) | 3,9 s | 411 MiB | Echte SQLite-Verbindung, kein Mock |
| Argon2id 64 MiB / t=3 / p=1 (pure Dart) | **1,46 s** | — | AES-256-GCM-Roundtrip ebenfalls erfolgreich |

Das Wegwerf-Projekt ist klein (5 Tests). Die echte Saldovo-Suite wird bei `flutter analyze`/`test` tendenziell mehr Zeit/RAM brauchen; die Werte sind eine belastbare Größenordnung und Untergrenze, kein exaktes Budget. Der Messplan in §9 prüft die echte Suite.

**Flutter-Disk (ohne Android SDK):**

| Posten | Größe |
|---|---:|
| Flutter-Quellbaum + Cache | **1,2 GB** (Dart-SDK 718 MB, Engine-Artefakte 129 MB, Tool-Snapshot 78 MB) |
| `~/.pub-cache` | 246 MB |
| Wegwerf-Projekt | 67–94 MB |
| **Summe** | **ca. 1,5 GB** |

### 4.3 ARM64: Flutter läuft, mit einem Installations-Fallstrick

- Das **offizielle Linux-SDK-Archiv** ist x86_64-only; ein `linux-arm64`-Archiv existiert nicht. Auf ARM64 funktionieren aber:
  - der **Flutter-Snap** mit arm64-Channel, oder
  - ein **Git-Clone** des Flutter-Repos (`git clone --depth 1 -b stable …`), der beim ersten `flutter --version` die arm64-Dart-SDK- und Engine-Artefakte herunterlädt.
- Auf dieser VPS wurde der Git-Clone verwendet: **244 MB** Repo, Erstlauf **50,1 s**, danach Flutter 3.50.2/Dart 3.14.2 einsatzbereit.
- `flutter_tester` (57 MB) und `impellerc` (8,8 MB) liegen als **ARM-aarch64-ELF** vor; `flutter test` und Widget-Tests laufen damit nativ.
- **Fallstrick:** Auf der Minimal-VPS fehlte `unzip`. Flutters SDK-Update/Artefakt-Extraktion braucht es; auf einem echten VPS `apt-get install unzip` (oder ein gleichwertiges Tool) einplanen. Kein Android SDK, kein JDK, kein Compiler nötig.
- **Kein NDK/CMake für SQLite:** `sqlite3` 3.x nutzt Dart-Hooks und lädt ein **prebuilt** `libsqlite3.so` für Linux aarch64 (1,8 MB) aus dem Paket-Release herunter; es wurde nach `build/native_assets/linux/libsqlite3.so` gelegt. Kein System-`libsqlite3`, kein `clang`, kein NDK.

### 4.4 Host-SQLite: drift/sqlite3 funktionieren echt

Getestet mit `drift` 2.35.4 + `sqlite3` 3.9.3:

```dart
final executor = NativeDatabase.memory();
await executor.ensureOpen(_User());
await executor.runCustom('CREATE TABLE t (...)');
await executor.runCustom("INSERT INTO t ...");
final rows = await executor.runSelect('SELECT ...', const []);
```

Ergebnis:

- `SELECT sqlite_version()` → **3.54.1**
- `sqlite_compileoption_used('ENABLE_FTS5')` → **1**
- FTS5-Tabelle + `MATCH 'Lebens*'` → Treffer
- Kein Android SDK, kein System-`libsqlite3`, kein Compiler.

Das ist **echte SQLite-Fidelity**, nicht ein Mock. Die Host-Binary und die Android-Binary stammen aus demselben `sqlite3`-Paketrelease (3.9.3); die Plattform-Binaries unterscheiden sich, die SQLite-Version/Compile-Optionen sind aber aus demselben Release. Das ist deutlich näher an der App als ein generischer Mock.

### 4.5 Host-Krypto: cryptography läuft pure Dart

`cryptography` 2.9.0 ist auf dem Host ohne Plattformkanal nutzbar; die Paketdocs beschreiben explizit den Fallback auf pure-Dart-Implementierungen, wenn die Plattform einen Algorithmus nicht liefert. Getestet:

- **Argon2id** 64 MiB, t=3, p=1, 32-Byte-Key: **1,46 s** auf 2 Kernen.
- **AES-256-GCM** Encrypt/Decrypt-Roundtrip: erfolgreich.
- Kein Android SDK, kein Gerät, kein JCA/Keystore.

**Grenze:** Wenn die App auf Android `cryptography_flutter` für JCA-Beschleunigung nutzt, testet der Host die pure-Dart-Implementierung, nicht den JCA-Pfad. Für Backup-Format/Parameter/Testvektoren ist das okay; die plattformspezifische Performance/Keystore-Integration braucht ein Gerät.

### 4.6 Was auf dem Host nicht geht

- `integration_test`/`flutter drive`: braucht Gerät/Emulator (offizielle Docs).
- Echte Plugin-Interaktion: `local_auth`, Secure Storage, File Picker, Share, Screen Capture, Biometrie — Platform Channels müssen in Widget-Tests gemockt werden; echtes Verhalten nur auf dem Gerät.
- Android-spezifische SQLite-/Gradle-/Packaging-Fragen (z. B. 16-KB-Pages, Release-Manifest, `INTERNET`-Entfernung) — das ist Build-/Geräte-Scope, nicht VPS-Test-Scope.

---

## 5. React Native: Belege und Messungen

### 5.1 Offizielle Docs: Was läuft auf dem Host?

| Quelle | Aussage | Konsequenz |
|---|---|---|
| [RN Testing Overview](https://reactnative.dev/docs/testing-overview) | Das RN-Template nutzt **Jest**; Unit-Tests laufen in Jest; native Module werden in JS-Unit-Tests **gemockt**; E2E-Tests laufen „on a device (or a simulator / emulator)“ | Jest/RNTL ohne Gerät; Detox/Maestro mit Gerät |
| [Expo: Unit Testing with Jest](https://docs.expo.dev/develop/unit-testing/) | `jest-expo` „mocks the native part of the Expo SDK“ | Expo-Module in Jest gemockt; kein Android SDK |
| [Expo: Local App Development](https://docs.expo.dev/guides/local-app-development/) | `npx expo run:android` kompiliert mit dem lokal installierten **Android SDK**; danach startet `npx expo start` nur noch den **Metro-Bundler** | `expo start` ohne SDK; `run:android` mit SDK + Gerät |
| [Detox](https://wix.github.io/Detox/docs/introduction/getting-started) | Tests laufen „on a real device or simulator“ | Gerät/Emulator |
| [Maestro](https://docs.maestro.dev/getting-started/installing-maestro) | „Maestro requires a running target device“ | Gerät/Emulator |
| [quick-crypto: Testing with Jest](https://crypto.margelo.com/docs/guides/testing-with-jest) | Jest läuft in Node, „where the native module … doesn't exist“; das Paket liefert einen Mock, der auf `node:crypto` weiterleitet; `argon2` braucht Node ≥24.7 | Krypto-Tests host-fähig, aber Mock statt native Bindung |

**Empirischer Beleg:** Auf der VPS ohne Android SDK/JDK/ADB liefen `npm test` (Jest), `tsc`, ESLint, `npx expo start` (Metro) und `npx expo export --platform android --no-bytecode` erfolgreich.

### 5.2 Gemessene RN-Host-Workflows

| Workflow | Wall | Peak RSS | Anmerkung |
|---|---:|---:|---|
| `npm install` (1097 Pakete) | **63,8 s** | **1.176 MiB** | Inkl. Jest/ESLint/better-sqlite3; `node_modules` 1,1 GB, npm-Cache 819 MB |
| `npm test` (jest-expo, 2 Tests) | **2,8–3,6 s** (warm) | **211–386 MiB** | Erster Lauf 9,8 s / 676 MiB |
| `npm run test:node` (3 Tests inkl. op-sqlite) | **2,8–3,5 s** | **218–262 MiB** | Node-Env + op-sqlite-Node-Adapter |
| `tsc --noEmit` (kalt) | **20,8–21,4 s** | **690–704 MiB** | 779 Dateien inkl. RN-Typen |
| `tsc --noEmit --incremental` (2. Lauf) | **7,3 s** | 601 MiB | `.tsbuildinfo` |
| ESLint (warm) | **3,1–3,8 s** | **308–348 MiB** | Mit `--cache` 3,1 s |
| `expo export --platform android --no-bytecode --max-workers=2` | **24,6 s** kalt / **4,5 s** warm | **752 MiB** / 316 MiB | 595 Module, 961 KB Bundle; kein Android SDK |
| `expo start --offline` (Metro idle) | — | **279 MiB** | „Waiting on http://localhost:8082“; kein Android SDK |
| quick-crypto Jest-Mock: Argon2id 64 MiB/t=3 | **263 ms** | — | `node:crypto`/OpenSSL 3.5.6, nicht die native JSI-Bindung |

Das RN-Projekt hatte 2–3 Tests; die echte Saldovo-Suite wird bei Jest/`tsc` tendenziell mehr Zeit/RAM brauchen. Die Werte sind eine Größenordnung, kein exaktes Budget.

**RN-Disk (ohne Android SDK):**

| Posten | Größe |
|---|---:|
| `node_modules` | **1,1 GB** (davon `@op-engineering/op-sqlite` 337 MB, `@jest` 71 MB, `hermes-compiler` 47 MB) |
| npm-Cache | 819 MB |
| **Summe** | **ca. 1,9 GB** |

### 5.3 quick-crypto: Jest-Mock ja, native Bindung nein

`react-native-quick-crypto` 1.1.10 liefert einen offiziellen Jest-Mock (`react-native-quick-crypto/jest`), der auf `node:crypto` weiterleitet. Damit laufen **echte** Argon2id-/AES-GCM-Berechnungen in Jest, weil Node dieselbe OpenSSL-Familie nutzt:

```js
jest.mock('react-native-quick-crypto', () => require('react-native-quick-crypto/jest'));
```

Getestet: Argon2id 64 MiB/t=3/p=1 in **263 ms**, AES-256-GCM-Roundtrip, 16-Byte-Tag. Voraussetzung: **Node ≥24.7** (hier 24.16) und die korrekte quick-crypto-Parameter-API (`message`, `nonce`, `parallelism`, `tagLength`, `memory`, `passes`).

**Grenze:** Der Mock testet die **Algorithmen** und die Aufruf-Fassade, aber nicht die native Nitro/JSI-Bindung, das Threading oder die Android-Performance. Dafür braucht es ein Gerät.

### 5.4 op-sqlite: Node-Adapter ja, native JSI nein

`op-sqlite` 19.0.7 hat einen **Node-Adapter** (`exports.node` → `node/dist/index.js`), der intern `better-sqlite3` nutzt. Auf ARM64 installiert `better-sqlite3` ein prebuilt Binary (SQLite **3.53.2**), FTS5 funktioniert. Ein Jest-Test mit `open()`/`execute()`/`SELECT`/`FTS5 MATCH` lief erfolgreich.

**Aber:** Der Node-Adapter ist **nicht** die Android-JSI-Implementierung. Er braucht außerdem eine eigene Jest-Konfiguration:

```js
// jest.node.config.js
module.exports = {
  preset: 'jest-expo',
  testEnvironment: 'node',
  testEnvironmentOptions: {
    customExportConditions: ['node', 'require', 'default'],
  },
  setupFilesAfterEnv: ['<rootDir>/jest.setup.js'],
  testMatch: ['**/__tests__/**/*.test.ts'],
};
```

```bash
NODE_OPTIONS=--experimental-vm-modules npx jest -c jest.node.config.js --maxWorkers=2
```

Ohne diese Konfiguration scheitert der Import im Standard-Jest an ESM/React-Native-Export-Conditions. Außerdem blockiert npm 12 standardmäßig die Install-Scripts von `better-sqlite3`; auf der VPS musste `better-sqlite3` freigegeben/rebuildet werden:

```bash
npm install-scripts approve better-sqlite3
npm rebuild better-sqlite3
```

Das ist machbar, aber ein zusätzlicher Setup-Schritt, den Flutter mit `drift`/`sqlite3` nicht hat.

### 5.5 ARM64: Node/Jest laufen, Hermes nicht

- Node 24.16, Jest 30.5, TypeScript 6.0, ESLint und Metro laufen nativ auf ARM64. `better-sqlite3` und `quick-crypto`-Mock funktionieren.
- **Hermes-Bytecode:** `hermesc` im `hermes-compiler`-Paket ist ein **x86-64**-ELF-Binary. `expo export` ohne `--no-bytecode` bricht auf ARM64 ab (`Exec format error`). Für Host-Checks `--no-bytecode` verwenden; Release-Builds laufen auf dem lokalen x86_64-Rechner.
- **npm 12:** Install-Scripts sind standardmäßig blockiert; `better-sqlite3` muss freigegeben werden, sonst fehlt das native Binding.
- **Android SDK:** Für Jest/tsc/ESLint/Metro nicht nötig; `expo run:android`/`prebuild`+Gradle brauchen es (lokal).

### 5.6 Was auf dem Host nicht geht

- Echte native Modul-Integration: `op-sqlite` JSI, `quick-crypto` Nitro, Biometrie, SecureStore, File Picker, Share, Screen Capture.
- Detox/Maestro/E2E und App-Start auf dem Gerät.
- Release-Build inkl. Hermes-Bytecode, Manifest-Surgery, 16-KB-Pages, Signierung.
- Der Node-Adapter von `op-sqlite` ist eine **Test-Fassade**, keine Garantie für das Android-Verhalten.

---

## 6. Test-Fidelity für SQLite und Krypto

| Bereich | Flutter auf dem VPS | React Native auf dem VPS | Bewertung |
|---|---|---|---|
| **SQLite-Engine** | `drift` + `sqlite3` 3.9.3, prebuilt Linux-arm64 (SQLite **3.54.1**), FTS5=1 | `op-sqlite`-Node-Adapter + `better-sqlite3` (SQLite **3.53.2**), FTS5; **nicht** die Android-JSI-Engine | Flutter: gleiche Paketversion wie Android, nur Plattform-Binary; RN: andere Engine/Driver, näher an „SQL-Logik“ als an „App-Verhalten“ |
| **SQLite-Test im Standard-Runner** | `flutter test` kann `NativeDatabase.memory()` direkt nutzen | Standard-Jest kann `op-sqlite` nicht laden; separater Node-Config/ESM-Flag nötig | Flutter: ein Runner; RN: zwei Konfigurationen |
| **Krypto** | `cryptography` 2.9.0 pure Dart: Argon2id + AES-GCM, 64 MiB/t=3 in **1,46 s** | `quick-crypto`-Jest-Mock → `node:crypto`/OpenSSL: Argon2id + AES-GCM, 64 MiB/t=3 in **263 ms** | Flutter: Produktions-Fallback-Implementierung; RN: gleiche Algorithmen, andere Bindung |
| **Native Bindung** | Nicht getestet (Host ist Dart) | Nicht getestet (Mock/Node-Adapter) | Beide brauchen für die echte Bindung ein Gerät |
| **Plattform-Plugins** | `local_auth`, Secure Storage, File Picker, Share, Screen Capture: Mock/Platform-Channel | `expo-local-authentication`, `expo-secure-store`, `expo-document-picker`, `expo-sharing`: `jest-expo`-Mock | Beide: echtes Verhalten nur auf dem Gerät |
| **Backup-/Restore-Roundtrip** | Auf Host mit echtem SQLite + pure-Dart-Krypto testbar (Format/Parameter/Testvektoren); Datei-/Keystore-/Biometrie-Anteile mocken | Mit Node-Adapter + Node-Krypto teilweise testbar; native Datei-/Keystore-/Biometrie-Anteile mocken | Flutter deckt mehr des kritischen Pfads im Host-Test ab |

**Die Annahme „RN kann SQLite/Krypto nur mocken“ ist zu grob.** `quick-crypto` mockt auf `node:crypto` (echte Argon2id-/AES-GCM-Berechnungen), und `op-sqlite` hat einen Node-Adapter (echtes SQLite/FTS5). Aber: Die native JSI-/Nitro-Bindung, das Android-Threading, die Android-Compile-Options und die Plattform-Performance bleiben ungetestet; dafür braucht es ein Gerät. Flutter testet dagegen die Produktions-Bibliotheken direkt auf dem Host (`drift`/`sqlite3` + `cryptography`), was die Suite näher an die App bringt.

**Was das für die Testsuite bedeutet:**

- **Flutter** kann auf der VPS eine breite Suite aus Domänenlogik, Widgets, **echten SQLite-/FTS5-Tests** und **echten Argon2id/AES-GCM-Tests** in einem `flutter test` ausführen. Das ist genau der Kern von Saldovo (Ledger, Budgets, Reports, Backup-Format).
- **RN** kann auf der VPS Domänenlogik, Components, SQL (über Node-Adapter) und Krypto (über Node-Mock) testen, aber:
  - der Standard-Jest-Runner braucht für SQL eine zweite Konfiguration,
  - die native JSI-/Nitro-Bindung wird nicht getestet,
  - die SQLite-Engine ist eine andere (better-sqlite3 statt op-sqlite/Android),
  - echte native Modul-Tests bleiben Gerät/Emulator.
- Für Saldovo ist die **Flutter-Testsuite auf der VPS näher an der Produktion** und einfacher zu betreiben. RN ist nicht „untestbar“, aber die Host-Suite Deckung ist geringer und der Konfigurationsaufwand höher.

---

## 7. Footprint und Tuning auf 2 Kernen/4 GB

### 7.1 Disk

| | Flutter | React Native |
|---|---:|---:|
| SDK/Toolchain | 1,2 GB Flutter + 246 MB pub-Cache | 1,1 GB `node_modules` + 819 MB npm-Cache |
| Projekt | 67–94 MB | ca. 20 MB (ohne `node_modules`) |
| Android SDK/Gradle/NDK | **0 GB** (nicht installiert) | **0 GB** (nicht installiert) |
| **Summe** | **ca. 1,5 GB** | **ca. 1,9 GB** |

Beide passen auf die 38-GB-Disk mit 16 GB frei. Flutter ist im reinen Code+Test-Betrieb **etwas kleiner**; RN hat den größeren Cache-/`node_modules`-Anteil (op-sqlite 337 MB, Jest 71 MB). Ohne Android SDK/Gradle/NDK entfällt der frühere große gemeinsame Posten.

### 7.2 RAM/CPU/Zeit (gemessen)

| Workflow | Wall | Peak RSS | 4-GB-Bewertung |
|---|---:|---:|---|
| Flutter `analyze` | 20,0 s | 993 MiB | knapp, aber machbar; Agent/Monitoring vorher stoppen |
| Flutter `test --concurrency=1` | 13,3–15,3 s | 894–900 MiB | empfohlen; erste Widget-Runs bis 1,1 GB |
| Flutter Unit-only `--no-test-assets` | 9,2–9,4 s | 830–840 MiB | schnellste Flutter-Schleife |
| Flutter `pub get` | 0,7 s | 86 MiB | unkritisch |
| RN `npm test` (Jest) | 2,8–3,6 s | 211–386 MiB | sehr leicht |
| RN `npm run test:node` (op-sqlite) | 2,8–3,5 s | 218–262 MiB | leicht, aber Zusatz-Config |
| RN `tsc --noEmit` kalt | 20,8–21,4 s | 690–704 MiB | vergleichbar mit Flutter analyze |
| RN `tsc --incremental` 2. Lauf | 7,3 s | 601 MiB | empfohlen |
| RN ESLint | 3,1–3,8 s | 308–348 MiB | leicht |
| RN Metro `expo export --no-bytecode` | 24,6 s kalt / 4,5 s warm | 752 / 316 MiB | kalt ok, warm schnell |
| RN Metro Dev-Server idle | — | 279 MiB | leicht |

**Einordnung:** RN ist bei den **reinen Host-Tests** (Jest/ESLint/Metro) deutlich leichter als Flutter (ca. 0,2–0,4 GB vs. 0,9–1,0 GB). Flutter ist bei `analyze`/`test` schwerer, aber **unter 1 GB** und damit auf einem dedizierten 4-GB-Test-VPS machbar. `tsc` kalt ist mit 20 s/0,7 GB vergleichbar mit Flutter `analyze`; RN hat also keinen durchgängig kleineren Footprint. Beide brauchen keine Android-SDK-/Gradle-/JVM-Reserven.

### 7.3 Flutter-Tuning

```bash
# Flutter-SDK auf ARM64: Snap oder Quellbaum, kein Android SDK
git clone --depth 1 -b stable https://github.com/flutter/flutter.git ~/flutter
export PATH="$HOME/flutter/bin:$PATH"
flutter config --no-analytics
flutter --version          # lädt Dart-SDK + Linux-arm64-Engine-Artefakte
```

```bash
# Code+Test-Schleife
flutter pub get
flutter analyze
flutter test --concurrency=1
flutter test --concurrency=1 --no-test-assets test/unit/   # nur Unit-Tests
```

| Einstellung | Wirkung |
|---|---|
| `flutter test --concurrency=1` | begrenzt parallele Testprozesse auf 2 Kernen/4 GB |
| `flutter test --no-test-assets` | überspringt das Test-Asset-Bundle für reine Unit-Tests |
| `flutter test test/...` | nur relevante Dateien statt ganzer Suite |
| `flutter analyze` einmal pro Push | 20 s/1 GB; nicht parallel zu Tests/Builds |
| `flutter pub get --offline` | nach Warm-up ohne Netz |
| Agent/Monitoring stoppen | 2,3 GiB Idle-Belegung auf der VPS; sonst kein RAM für 1-GB-Peaks |
| Kein Android Studio, kein Emulator, kein NDK | spart >8 GB Disk und JVM-/Gradle-RAM |

### 7.4 React-Native-Tuning

```bash
nvm use 24
npm ci

# Unit/Component-Tests (native Module via jest-expo/quick-crypto-Mock)
NODE_OPTIONS=--max-old-space-size=1024 npx jest --maxWorkers=2

# DB-Tests über op-sqlite-Node-Adapter
NODE_OPTIONS='--max-old-space-size=1024 --experimental-vm-modules' \
  npx jest -c jest.node.config.js --maxWorkers=2

# Typecheck / Lint
npx tsc --noEmit --incremental --tsBuildInfoFile .tsbuildinfo
npx eslint . --cache

# Metro-Host-Check (kein Android SDK, kein Hermes-Bytecode)
npx expo export --platform android --no-bytecode --max-workers=2
```

| Einstellung | Wirkung |
|---|---|
| `NODE_OPTIONS=--max-old-space-size=1024` | begrenzt Node-Heap; reicht für Jest/tsc auf der VPS |
| `jest --maxWorkers=2` | max. 2 Worker auf 2 Kernen |
| `testEnvironment: 'node'` + `customExportConditions: ['node', …]` | aktiviert op-sqlite-Node-Adapter |
| `--experimental-vm-modules` | nötig für ESM-Import des op-sqlite-Node-Adapters in Jest |
| `tsc --incremental` | 20 s kalt → 7 s warm |
| `eslint --cache` | 3–4 s warm |
| `expo export --no-bytecode` | Host-Bundle ohne x86-64-`hermesc` (ARM64) |
| `npm install-scripts approve better-sqlite3` | sonst fehlt das native Binding für den Node-Adapter |
| Kein `expo run:android`/`prebuild` | braucht Android SDK + Gerät; lokal bauen |

### 7.5 4-GB-Budget

Auf der gemessenen VPS belegten Agent/Monitoring ca. 2,3 GiB. Damit ist ein Flutter-`analyze`/`test` mit ~1 GB Peak **knapp**, aber möglich; `MemAvailable` fiel auf 578–735 MiB. Für einen dedizierten Code-/Test-VPS:

- **4 GB:** Flutter mit `--concurrency=1` und ohne parallele Läufe; RN mit `--maxWorkers=2`/1024 MB Heap. Agent/Monitoring/IDE auf dem VPS stoppen.
- **8 GB:** komfortabel für beide; empfohlen, wenn gleichzeitig Editor/Sprachendienst läuft.
- **Swap:** 4 GB als Sicherheitsnetz; kein RAM-Ersatz.
- **Reihenfolge:** immer nur ein schwerer Lauf (Flutter analyze/test, tsc, Metro) gleichzeitig; `flock`/Lock-Datei.

---

## 8. Mythen-Check

| Mythos | Realität | Beleg |
|---|---|---|
| „Flutter braucht für Tests das Android SDK.“ | `flutter pub get`, `analyze` und `test` laufen mit Flutter/Dart-SDK allein; `flutter doctor` meldet fehlendes Android SDK, die Tests laufen trotzdem. | §4.1/§4.2; offizielle Docs |
| „RN braucht für Jest/tsc/Metro das Android SDK.“ | Jest, `tsc`, ESLint und Metro laufen mit Node + `node_modules`; Android SDK erst für `expo run:android`/Gradle. | §5.1/§5.2; Expo-Docs |
| „Ohne Android SDK kann man keine App-Logik testen.“ | Domänenlogik, Widgets/Components, SQL und Krypto lassen sich host-seitig testen; nur die native Bindung/Plattform bleibt Gerät. | §3/§6 |
| „RNs native Module sind in Jest automatisch testbar.“ | `quick-crypto` braucht den offiziellen Jest-Mock; `op-sqlite` braucht den Node-Adapter + ESM-Config; die native JSI-Bindung bleibt ungetestet. | §5.3/§5.4 |
| „Flutter läuft nicht auf ARM64.“ | Offizielles Archiv ist x86_64, aber Snap/Quellbaum arm64 funktionieren; `flutter_tester`/`impellerc` sind arm64, Tests laufen. | §4.3 |
| „RN ist auf der VPS deutlich leichter.“ | Jest/Metro sind leichter, aber `tsc` kalt ist mit Flutter `analyze` vergleichbar; Disk ist RN sogar etwas größer. Der Unterschied ist nicht entscheidend. | §7.1/§7.2 |
| „Flutter braucht NDK für SQLite.“ | `sqlite3` 3.x lädt ein prebuilt Linux-arm64-Binary; kein NDK/Compiler/System-`libsqlite3`. | §4.3/§4.4 |
| „RN-Jest-Tests ersetzen Gerätetests.“ | Sie ersetzen weder die native JSI-/Nitro-Bindung noch Biometrie/Keystore/File-Picker; dafür braucht es ein Gerät. | §5.6/§6 |
| „Ein Wechsel lohnt sich, weil der VPS sonst überlastet.“ | Ohne Android SDK/Gradle passen beide Workflows auf 4 GB; der Stack ist nicht mehr der Ressourcen-Hebel. | §7 |
| „Flutter kann kein iOS, RN schon.“ | Flutter unterstützt iOS ebenfalls; RN hat keinen exklusiven iOS-Vorteil. | Flutter supported platforms |

---

## 9. Messplan für die echte Saldovo-Suite (kurz)

Die Wegwerf-Messung zeigt die Größenordnung. Für die Entscheidung sollte die **echte** Testsuite einmal auf der VPS laufen — ohne Android SDK.

### 9.1 Flutter

```bash
cd <saldovo-flutter>
flutter pub get
/usr/bin/time -v flutter analyze
/usr/bin/time -v flutter test --concurrency=1
/usr/bin/time -v flutter test --concurrency=1 --no-test-assets test/unit/
```

Erfassen: Wall, Peak-RSS (`/usr/bin/time -v` oder `ps`-Sampling), `MemAvailable` min, Swap, Disk. Akzeptanz: `flutter test` ≤ 2 GB Peak, keine OOM mit 4 GB + 4 GB Swap; `analyze` ≤ 1,5 GB.

### 9.2 React Native

```bash
cd <saldovo-rn>
npm ci
NODE_OPTIONS=--max-old-space-size=1024 npx jest --maxWorkers=2
NODE_OPTIONS=--max-old-space-size=1024 npx tsc --noEmit --incremental
npx eslint . --cache
npx expo export --platform android --no-bytecode --max-workers=2
# optional, DB-Fidelity:
NODE_OPTIONS='--max-old-space-size=1024 --experimental-vm-modules' npx jest -c jest.node.config.js --maxWorkers=2
```

Erfassen: dieselben Metriken; Akzeptanz: Jest ≤ 1 GB Peak, `tsc` ≤ 1,5 GB, Metro ≤ 1,5 GB, keine OOM.

### 9.3 Gerät/lokaler Rechner (nicht VPS)

- Flutter `integration_test`/`flutter drive` auf physischem Gerät.
- RN Detox/Maestro + `expo run:android` auf physischem Gerät/Emulator.
- Release-Build (Flutter `flutter build apk`, RN `gradlew assembleRelease`) auf dem lokalen x86_64-Rechner.
- Native Modul-Integration (Biometrie, SecureStore, File Picker, Share, op-sqlite/quick-crypto) auf dem Gerät.

### 9.4 Entscheidungsregel

- Wenn beide Suiten ohne Android SDK auf 4 GB laufen und Flutter ≤ 2 GB Peak bleibt, ist der Ressourcen-Treiber **neutral**. Die Entscheidung fällt dann über Team-Fit, Ökosystem, Test-Fidelity und Wartung — nicht über den VPS.
- Wenn Flutter auf 4 GB OOMt, ist die Antwort **8 GB**, nicht RN: RNs Host-Vorteil ist zu klein, um den Rewrite zu rechtfertigen.

---

## 10. Empfehlung an Ticket 21

### 10.1 Trägt der Ressourcen-Treiber den RN-Wechsel noch?

**Nein.** Nach der Präzisierung (kein Android SDK/Gradle auf dem VPS) ist der ursprüngliche Haupttreiber entfallen:

- Beide Stacks brauchen für Code + Host-Tests **kein Android SDK**.
- Beide passen mit Tuning auf 4 GB; Flutter liegt bei ~0,9–1,0 GB Peak, RN bei ~0,2–0,7 GB (Jest/ESLint/Metro) bzw. ~0,7 GB (`tsc`).
- RN ist bei den reinen Host-Tests etwas leichter, aber der Unterschied ist **nicht entscheidend** und wird durch zusätzliche Jest-Konfiguration, Mocks/Node-Adapter und geringere native Test-Fidelity erkauft.
- Wenn das **einzige** Kriterium „minimaler RAM auf 4 GB“ wäre, hätte RN bei Jest/Metro einen messbaren Vorteil; er ist aber zu klein, um Rewrite, Fidelity-Verlust und Zusatz-Config zu rechtfertigen.
- Flutter hat die **höhere Test-Fidelity** (echtes drift/sqlite3 + cryptography), **eine** Testsuite und die bereits vorhandene technische Arbeit.
- Flutter kann iOS ebenfalls; RN hat keinen exklusiven iOS-Vorteil.

**Empfehlung:** **Flutter behalten**, Android SDK/Gradle/NDK weiterhin nur auf dem lokalen Build-Rechner. Der VPS wird zum reinen Code-/Host-Test-Host.

### 10.2 Wenn RN trotzdem gewählt wird

Dann nur aus einem belegbaren Team-/Ökosystem-Grund, nicht wegen der VPS-Ressourcen. Die Host-Konfiguration müsste zusätzlich:

- zwei Jest-Konfigurationen (`jest-expo` für Components, `node` für op-sqlite) und `--experimental-vm-modules`,
- den offiziellen quick-crypto-Jest-Mock,
- `better-sqlite3` freigeben/rebuilden,
- `expo export --no-bytecode` für Host-Bundles,
- Gerätetests für die native Bindung einplanen.

Das ist machbar, aber mehr Moving Parts als Flutters ein `flutter test`.

### 10.3 Konkrete VPS-Konfiguration (beide Stacks, ohne Android SDK)

| | Flutter | React Native |
|---|---|---|
| Runtime | Flutter 3.50.2 + Dart 3.14.2 (Snap/Quellbaum auf ARM64) | Node 24.16 + npm 12 |
| Android SDK | **nicht installieren** | **nicht installieren** |
| JDK/Gradle/NDK | **nicht installieren** | **nicht installieren** |
| Disk | ca. 1,5 GB | ca. 1,9 GB |
| RAM-Tuning | `flutter test --concurrency=1`; `--no-test-assets` für Unit | `NODE_OPTIONS=--max-old-space-size=1024`; Jest `--maxWorkers=2`; `tsc --incremental`; ESLint `--cache`; Metro `--max-workers=2` |
| Host-Checks | `pub get`, `analyze`, `test` | `npm test`, `tsc`, ESLint, `expo start`, `expo export --no-bytecode` |
| Gerät/Build | lokal x86_64 | lokal x86_64 |
| 4 GB | machbar, ein schwerer Lauf; 8 GB empfohlen | machbar, ein schwerer Lauf; 8 GB empfohlen |

### 10.4 Nächster Schritt

1. Die **echte** Saldovo-Testsuite (nicht nur Wegwerf-Tests) einmal auf der VPS mit den Befehlen aus §9 laufen lassen.
2. Prüfen, ob `flutter test --concurrency=1` und `flutter analyze` unter 2 GB bleiben; wenn nicht, 8 GB RAM oder Test-Splitting, nicht Stack-Wechsel.
3. Ticket 21 mit dem Ergebnis „Ressourcen-Treiber neutral/entkräftet; Flutter bleibt“ füttern; die Entscheidung ist dann eine Team-/Ökosystem-Frage.
4. `map.md` und andere Tickets aktualisiert der Hauptagent; diese Research ändert nur Ticket 22.

---

## 11. Anhang: Android-Builds bleiben lokal (Randnotiz)

Die frühere Research hatte den Android-Release-Build auf der VPS untersucht. Das ist für die neue Fragestellung **nicht mehr relevant**, aber als Randnotiz:

- Die gemessene VPS ist ARM64; `aapt2`, `zipalign`, `adb` und der stabile NDK sind x86_64-only. Ein offizieller Android-Build auf dieser VPS ist daher ohnehin nicht möglich.
- Das ist jetzt **kein Stack-Kriterium**, sondern ein Grund, Builds auf dem lokalen x86_64-Rechner zu lassen. Android SDK, Gradle, JDK und NDK werden auf der VPS **nicht installiert**.
- Das spart ca. 0,4–0,5 GB Android-SDK (ohne NDK), mehrere GB mit NDK sowie die Gradle-/JVM-Reserven. Für den Code+Test-Betrieb ist das der richtige Trade-off.
- Falls jemand doch auf der VPS bauen will: nicht den Stack wechseln, sondern einen x86_64-Build-Host verwenden (lokal oder kleine x86_64-VM). RN wäre auf ARM64 sogar schlechter baubar (Hermes/NDK), aber das ist außerhalb des neuen Scopes.

---

## 12. Quellen

### 12.1 Flutter

- [Flutter Testing Overview](https://docs.flutter.dev/testing/overview) — Unit/Widget vs. Integration; Integration auf Gerät/Emulator.
- [Flutter Integration Tests](https://docs.flutter.dev/testing/integration-tests) — `flutter drive` auf physischem Gerät/Emulator.
- [Flutter CLI](https://docs.flutter.dev/reference/flutter-cli) — `analyze`, `test`, `pub`.
- [Flutter: Android Setup](https://docs.flutter.dev/platform-integration/android/setup) — Android SDK für Run/Build/Deploy von Android-Apps.
- [Flutter: Install manually](https://docs.flutter.dev/install/manual) — offizielles Linux-Archiv.
- [Flutter: Supported platforms](https://docs.flutter.dev/reference/supported-platforms) — Android/iOS/Desktop-Ziele; iOS ist auch mit Flutter möglich.
- [Flutter Snap](https://snapcraft.io/flutter) — arm64-Channel.
- [Flutter #45216](https://github.com/flutter/flutter/issues/45216) — ARM64-Host: Quellbaum/Snap statt offiziellem x86_64-Archiv.
- Flutter `flutter test -h` — `--concurrency`, `--no-test-assets` (lokal ausgeführt).
- [Drift: Testing](https://drift.simonbinder.eu/testing/) — `NativeDatabase.memory()` für Host-Tests.
- [sqlite3 auf pub.dev](https://pub.dev/packages/sqlite3) — prebuilt Linux aarch64.
- [sqlite3 Upgrade Notes](https://github.com/simolus3/sqlite3.dart/blob/main/UPGRADING_TO_V3.md) — prebuilt SQLite über Hooks.
- [cryptography auf pub.dev](https://pub.dev/packages/cryptography) — pure-Dart-Fallback, Argon2id/AES-GCM.

### 12.2 React Native / Expo

- [RN Testing Overview](https://reactnative.dev/docs/testing-overview) — Jest, native Module mocken, E2E auf Gerät/Emulator.
- [Expo: Unit Testing with Jest](https://docs.expo.dev/develop/unit-testing/) — `jest-expo` mockt den nativen Teil.
- [Expo: Local App Development](https://docs.expo.dev/guides/local-app-development/) — `expo run:android` mit Android SDK; danach `expo start` nur Metro.
- [quick-crypto: Testing with Jest](https://crypto.margelo.com/docs/guides/testing-with-jest) — Mock auf `node:crypto`, Argon2 ab Node 24.7.
- [op-sqlite npm](https://www.npmjs.com/package/@op-engineering/op-sqlite) — „with node.js support“; Node-Adapter.
- [op-sqlite Node-Adapter](https://github.com/OP-Engineering/op-sqlite/blob/main/node/dist/database.js) — `better-sqlite3`.
- [Detox](https://wix.github.io/Detox/docs/introduction/getting-started) — echtes Gerät/Simulator.
- [Maestro](https://docs.maestro.dev/getting-started/installing-maestro) — laufendes Zielgerät.
- [Jest CLI](https://jestjs.io/docs/cli) — `--maxWorkers`.
- [Node crypto](https://nodejs.org/api/crypto.html) — `crypto.argon2`/`argon2Sync` (Node ≥24.7).
- [TypeScript `incremental`](https://www.typescriptlang.org/tsconfig/#incremental) — `.tsbuildinfo`.
- [ESLint `--cache`](https://eslint.org/docs/latest/use/command-line-interface#--cache) — Lint-Cache.

### 12.3 Eigene Messungen (reproduzierbar)

| Messung | Befehl/Setup | Ergebnis |
|---|---|---|
| VPS | `nproc`, `uname -m`, `free -h`, `df -h /` | 2 vCPU, aarch64, 3,7 GiB, 16 GB frei |
| Flutter-SDK | Git-Clone stable + `flutter --version` | 50,1 s, 1.393 MiB Peak, 1,2 GB Disk |
| Flutter-Tests | `flutter test --concurrency=1` | 13,3–15,3 s, 894–900 MiB |
| Flutter-Analyze | `flutter analyze` | 20,0 s, 993 MiB |
| Flutter-Host-SQLite | `drift`/`sqlite3` `NativeDatabase.memory()` | SQLite 3.54.1, FTS5=1 |
| Flutter-Host-Krypto | `cryptography` Argon2id 64 MiB/t=3 | 1,46 s, AES-GCM-Roundtrip ok |
| RN-Install | `npm install` | 63,8 s, 1.176 MiB, 1,1 GB `node_modules` |
| RN-Jest | `jest --maxWorkers=2` | 2,8–3,6 s, 211–386 MiB |
| RN-tsc | `tsc --noEmit` / `--incremental` | 20,8–21,4 s / 7,3 s; 690–704 / 601 MiB |
| RN-ESLint | `eslint . --cache` | 3,1–3,8 s, 308–348 MiB |
| RN-Metro | `expo export --no-bytecode --max-workers=2` | 24,6 s kalt / 4,5 s warm; 752/316 MiB |
| RN-op-sqlite | Node-Adapter + `better-sqlite3` | SQLite 3.53.2, FTS5 ok; Jest-Node-Config |
| RN-quick-crypto | offizieller Jest-Mock | Argon2id 64 MiB/t=3 in 263 ms |
| ARM64-Binaries | `file` auf `flutter_tester`, `impellerc`, `libsqlite3.so` | alle ARM aarch64 |
| Hermes | `hermesc/linux64-bin/hermesc` | x86-64 → `expo export` ohne `--no-bytecode` bricht ab |

---

## 13. Fazit in einem Satz

**Ohne Android SDK auf dem VPS ist der Stack für Code + Host-Tests keine Ressourcenfrage mehr: Flutter und RN passen beide auf 4 GB, Flutter liefert aber die höhere Test-Fidelity (echtes SQLite/FTS5 + pure-Dart-Krypto) und die bereits vorhandene technische Arbeit — deshalb bleibt Flutter die günstigere Wahl.**

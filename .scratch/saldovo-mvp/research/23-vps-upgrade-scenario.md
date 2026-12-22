# VPS-Upgrade-Szenario: x86_64, 4 vCPU, 8 GB RAM

- **Datum:** 9. Dezember 2026
- **Ticket:** [`23-vps-upgrade-scenario.md`](../issues/23-vps-upgrade-scenario.md)
- **Entscheidung:** [Ticket 21](../issues/21-stack-decision-react-native.md) (HITL)
- **Kontext:** Lokales Android-Kern-MVP, Android-only v1, minSdk 26, 50k Buchungen/10 Jahre, SQLite inkl. FTS5, Argon2id + AES-256-GCM, Biometrie/App-Sperre, CSV-Import und verschlüsseltes Backup, deutsche UI, GPL-3.0, keine Telemetrie, Release ohne `INTERNET`-Permission, lokale CI ohne Hosted-CI.
- **Methode:** Ist-Messung der aktuellen VPS (Shell, `free`, `df`, Node/npm; Detailmessungen aus [Ticket 22](22-build-resources-vps.md)), Primärquellen (Flutter-Release-Metadaten, Flutter-Gradle-Plugin 3.50.2, Android-SDK-Repository, Gradle-/Jest-/Flutter-/RN-Dokumentation) und klar markierte Extrapolationen für x86_64/4C/8GB. Keine Produktimplementierung, keine Commits/Branches/PRs. Der Messplan in §9 ersetzt die Extrapolationen durch echte Zahlen.
- **Abgrenzung:** E2E-Tests und Emulator auf dem VPS sind **nicht** Teil dieses Tickets; sie werden separat in [Ticket 24](../issues/24-e2e-tests-on-vps.md) untersucht. Szenario C betrachtet ausschließlich Android-Builds, keine Emulator-Nutzung.

---

## 1. Kurzfazit

**Das Upgrade löst den ARM64-Build-Blocker und macht Code+Tests komfortabel — es ändert die Stack-Empfehlung aber nicht: Flutter bleibt die günstigere Wahl.**

Fünf Befunde bestimmen das Ergebnis:

1. **x86_64 ist die offizielle Host-Architektur.** Das Flutter-Linux-SDK 3.50.2 existiert offiziell nur als x86_64-Archiv (1,52 GB); Android `aapt2`, `zipalign`, `adb`, der stabile NDK und `hermesc` sind x86-64-Binaries. Auf x86_64 laufen sie nativ; die `Exec format error`-Klasse aus Ticket 22 verschwindet. Das Ziel-ABI der App bleibt arm64 — das ist korrekt und unverändert.
2. **Code+Tests funktionieren schon auf 2C/4GB — aber nur mit Tuning.** Ticket 22 hat auf dieser VPS gemessen: Flutter `analyze` 20,0 s/993 MiB, `flutter test --concurrency=1` 13,3–15,3 s/894–900 MiB; RN Jest 2,8–3,6 s/211–386 MiB, `tsc` 20,8–21,4 s/690–704 MiB. Beide passen, aber unter Agent-/Monitoring-Last fiel `MemAvailable` auf 578–735 MiB, und es läuft immer nur ein schwerer Prozess. Auf 4C/8GB bleiben bei gleicher Idle-Last ca. 5,5–6 GiB frei; 3–4 Test-Worker sind möglich, der Swap wird zum Sicherheitsnetz.
3. **4 vCPU/8 GB reichen für Android-Release-Builds.** Flutter: kalt ca. 4–7 min, inkrementell 20–60 s, Peak ca. 3,5–4,5 GB. RN mit `op-sqlite`/`quick-crypto`: kalt ca. 8–15 min, inkrementell 1–3 min (JS) bzw. 2–5 min (nativ), Peak ca. 5–6,5 GB. Ein ABI, ein Build zur Zeit, 4 GB Swap, 80 GB Disk — dann ist das realistisch. Erster Build inkl. Downloads: 15–40 min Wandzeit.
4. **Korrektur für Szenario C: Flutter braucht für Android-Builds NDK/CMake.** Flutter 3.50.2 ruft im Gradle-Plugin `forceNdkDownload` auf und setzt bei fehlendem nativen Build einen leeren CMake-`externalNativeBuild`-Pfad, nur damit AGP den NDK (28.2.13676358, 722 MB Download) provisioniert. Flutter kompiliert damit keinen Saldovo-C++-Code, aber NDK/CMake sind Teil des Build-Setups. Ticket 22s „kein NDK“ gilt für Code+Tests ohne Android SDK, nicht für Builds. Der Disk-Vorteil von Flutter gegenüber RN ist dadurch kleiner als früher angenommen; der CPU-/Zeit-Vorteil bleibt, weil RN SQLite und OpenSSL tatsächlich kompiliert.
5. **Es bleibt kein Ressourcen-Grund für RN.** Der Ressourcen-Treiber ist bereits auf 4 GB neutral (Ticket 22); das Upgrade verstärkt das nur. Flutter ist beim Build-CPU-Aufwand leichter, beim Disk-Bedarf für Code+Tests sogar kleiner (1,5 GB vs. 1,9 GB gemessen) und bei der Host-Test-Fidelity besser: `drift`/`sqlite3` und `cryptography` laufen als Produktionsbibliotheken, RN testet SQL über den `op-sqlite`-Node-Adapter und Krypto über den `quick-crypto`-Jest-Mock, aber nicht die native JSI-/Nitro-Bindung.

**Empfehlung:** **Auf x86_64, 4 vCPU, 8 GB RAM und 80 GB Disk upgraden** (z. B. Hetzner CX32 oder äquivalent), 4 GB Swap, CLI-only, kein Android Studio — **wenn** Komfort und/oder Builds auf dem VPS gewünscht sind. Für Code+Tests allein ist das Upgrade nicht zwingend; 2C/4GB reichen mit `--concurrency=1`/`--maxWorkers=2` und ohne parallele schwere Läufe. **Bei Flutter bleiben** — mit und ohne Upgrade. Wenn das Budget nur eine Änderung erlaubt: zuerst x86_64 (öffnet Builds), dann 8 GB (Komfort), dann 4 vCPU (Geschwindigkeit), dann 80 GB (Builds). „Beides“ ist nur als kurzzeitiger Migrations-Fallback sinnvoll.

### 1.1 Was das für Ticket 21 bedeutet

- Der Ressourcen-Treiber für RN ist **bereits auf dem aktuellen 2C/4GB-Profil neutral** (Ticket 22); das Upgrade macht die Umgebung komfortabler und öffnet optional Szenario C. Es ändert die Stack-Empfehlung nicht.
- Die Stack-Entscheidung bleibt eine **Nicht-Ressourcen-Entscheidung**: Team-Fit, gemeinsame Codebasis, Hiring oder ein RN-only-Ökosystem. Ohne einen solchen belegbaren Grund bleibt Flutter die Wahl.
- RN bleibt auf dem Upgrade-Host technisch machbar (Expo Prebuild + RN 0.88 + op-sqlite 19 + quick-crypto 1.1.10). Es ist dort aber **nicht leichter** als Flutter, sondern beim ersten Build und bei nativen Änderungen schwerer. Der Spike S1–S5 aus Ticket 20 bleibt die Voraussetzung für ein RN-Go.

### 1.2 Die kurze Antwort auf die Ausgangsfrage

> Was ändert sich, wenn der VPS auf x86_64, 4 vCPU und 8 GB upgegradet wird?

**Der ARM64-Build-Blocker verschwindet, Code+Tests werden von „machbar mit Tuning“ zu „komfortabel“, und Android-Builds auf dem VPS werden realistisch.** **Was bleibt:** Android SDK/Gradle/JDK kosten weiterhin RAM, CPU und Disk; Builds brauchen Tuning; E2E/Emulator wird separat in Ticket 24 geprüft. **Was sich für den Stack ändert:** Nichts Grundsätzliches. Flutter ist schon auf 4 GB für Code+Tests die günstigere Wahl; auf x86_64/8GB wird es nur deutlicher. RN verliert seinen kleinen Host-Test-RAM-Vorteil, nicht einen entscheidenden Ressourcenvorteil.

---

## 2. Ausgangslage und Zielprofil

### 2.1 Ist-Zustand (gemessen am 9. Dezember 2026)

| Merkmal | Wert | Quelle |
|---|---|---|
| Host | Debian GNU/Linux 13 (trixie), Kernel 6.12.63+deb13-arm64 | `uname -a` |
| Architektur | **aarch64** (ARM64) | `uname -m` |
| CPU | **2 vCPU**, ARM Neoverse-N1 | `nproc`, `lscpu` |
| RAM | **3,7 GiB** total; **2,1 GiB belegt**; **1,7 GiB verfügbar** | `free -h` |
| Swap | **4,0 GiB** total; **2,7 GiB belegt**; 1,3 GiB frei | `free -h` |
| Disk | **38 GB** total; **26 GB belegt**; **11 GB frei** (72 %) | `df -h /` |
| JDK | nicht installiert | `java -version` |
| Flutter/Dart | **nicht dauerhaft installiert**; Ticket 22 hat Flutter 3.50.2 (Dart 3.14.2) aus dem Quellbaum auf ARM64 gemessen und danach entfernt | `which flutter`; Ticket 22 §4.3 |
| Android SDK/ADB | nicht installiert | `which adb`, `echo $ANDROID_HOME` |
| Gradle | nicht installiert | `which gradle` |
| Node/npm | Node **v24.16.0**, npm **12.2.3** | `node --version`, `npm --version` |

Ticket 22 hat auf derselben Maschine die Code+Test-Pfade gemessen: Flutter `analyze` 20,0 s/993 MiB, `flutter test --concurrency=1` 13,3–15,3 s/894–900 MiB; RN Jest 2,8–3,6 s/211–386 MiB, `tsc --noEmit` 20,8–21,4 s/690–704 MiB, ESLint 3,1–3,8 s/308–348 MiB, Metro 24,6 s kalt/752 MiB; `npm install` 63,8 s/1.176 MiB; `node_modules` 1,1 GB; npm-Cache 819 MB. Die VPS war dabei nicht leer: Agent-/Monitoring-Prozesse belegten 2,1–2,4 GiB, `MemAvailable` fiel auf 578–735 MiB. **Beide Workflows passen mit Tuning auf 4 GB, aber nur ein schwerer Lauf zur Zeit.** Das ist die reale Ausgangslage, kein dedizierter Build-Host.

**Wichtig:** Die 26 GB Disk-Belegung ist bereits vor jeder Android-Toolchain erreicht. Für Code+Tests brauchen Flutter ca. 1,5 GB und RN ca. 1,9 GB (Ticket 22, gemessen) — das passt noch. Für Szenario C kommen Android SDK/NDK/Gradle/Build mit ca. 10–14 GB dazu; dann sind die 11 GB Rest zu knapp. Das ist der eigenständige Grund für die 80-GB-Disk.

### 2.2 Zielprofil

| Merkmal | Empfehlung |
|---|---|
| Architektur | **x86_64** (zwingend für die offiziellen Flutter-/Android-Tools) |
| CPU | **4 vCPU** (2 vCPU x86_64 wäre Minimum, 4 ist der Alltags-Sweetspot) |
| RAM | **8 GB** (Minimum für komfortable Code+Tests; 16 GB nur für parallele Builds/Monitoring) |
| Swap | **4 GB** (8 GB, wenn Agent/Monitoring parallel zum Build läuft) |
| Disk | **80 GB SSD**, mind. 5 GB Reserve |
| OS | Debian 13 / Ubuntu 24.04 |
| IDE | VS Code Remote; **kein Android Studio** |
| Gerät | physisches Android-Gerät via ADB (Install/Manuell); E2E/Emulator siehe Ticket 24 |
| Provider-Beispiel | Hetzner **CX32**: 4 vCPU, 8 GB, 80 GB, x86_64 |

### 2.3 Delta-Tabelle: aktuell vs. Upgrade

| Dimension | ARM64, 2C/4GB (aktuell) | x86_64, 4C/8GB (Upgrade) | Wirkung |
|---|---|---|---|
| Architektur | aarch64 | x86_64 | Löst den offiziellen Toolchain-Blocker |
| Flutter-SDK | offizielles Archiv nur x86_64; auf ARM64 via Snap/Quellbaum lauffähig (Ticket 22) | offizielles 1,52-GB-Archiv, Standardinstallation | Flutter wird first-class |
| Android-Tools | `aapt2`/`zipalign`/`adb`/`hermesc` x86-64 → `Exec format error` | laufen nativ | Android-Builds werden möglich |
| CPU | 2 vCPU | 4 vCPU | 1,5–2× Build-Durchsatz; 3–4 Test-Worker |
| RAM | 3,7 GiB, 2,1–2,4 belegt, 2,3–2,7 Swap; Code+Tests passen mit Tuning | 8 GB, ca. 2 belegt, Swap ≈ 0 | Komfort statt Ein-Lauf-Zwang |
| Disk | 38 GB, 26 belegt, 11 frei; Code+Tests 1,5–1,9 GB | 80 GB, nach Toolchain ca. 35–40 belegt, 40–45 frei | Toolchain + NDK + Caches passen |
| Code+Tests | Flutter ~0,9–1,0 GB Peak, RN ~0,2–0,7 GB; `-j 1`/`--maxWorkers=2`; ein schwerer Lauf | Flutter `-j 2` default/`-j 4`, Jest 3 Worker; Editor/Agent parallel möglich | Deutlich komfortabler |
| Android-Build | praktisch blockiert | Flutter 4–7 min, RN 8–15 min (Projektion) | Szenario C wird realistisch |
| Emulator/E2E | nicht Teil dieses Tickets | nicht Teil dieses Tickets | Ticket 24 |

---

## 3. Was das Upgrade löst — und was nicht

### 3.1 Der ARM64-Blocker

Die Architekturfrage ist kein Performance-Detail, sondern eine Binärkompatibilitätsfrage. Ticket 22 hat sie auf der aktuellen Maschine belegt:

- Das Flutter-Release-JSON listet für stable 3.50.2 nur `stable/linux/flutter_linux_3.50.2-stable.tar.xz` (1.520.225.096 Bytes); ein `linux-arm64`-Pfad existiert nicht.
- Android Build-Tools r36 (`aapt2`, `zipalign`), Platform-Tools r37 (`adb`) und der Hermes-Compiler (`hermesc`) sind x86-64-ELF-Binaries und scheitern auf ARM64 mit `Exec format error`.
- Der stabile Android-NDK hat keinen Linux-aarch64-Host; NDK r31 Beta1 wäre der erste arm64-Host, ist aber Beta.
- Android Studio für Linux unterstützt laut offizieller Anforderungsseite **keine ARM-CPUs**.

Auf x86_64 verschwindet diese ganze Klasse von Problemen: Flutter, Android SDK, NDK, CMake und Hermes laufen nativ. Es braucht kein qemu, kein Snap-Workaround und keine inoffiziellen Patches. Das Ziel-ABI der App bleibt `arm64-v8a`; der Host ist x86_64, das Ziel ARM64 — das ist der normale Android-Build-Fall.

**Wichtig:** Flutter **läuft** auf ARM64 via Snap oder Quellbaum; Ticket 22 hat `pub get`, `analyze` und `test` auf dieser VPS erfolgreich gemessen. Der Unterschied ist first-class **Setup** und Build-Fähigkeit, nicht „Flutter ist auf ARM64 unbenutzbar“. Für Code+Tests ist das Upgrade daher Komfort, kein Blocker; für Android-Builds ist x86_64 der Blocker-Löser.

### 3.2 RAM, CPU und Disk

- **RAM:** 8 GB sind der größte einzelne Komfort-Hebel. Die aktuelle VPS hat 1,3–1,7 GiB verfügbar und 2,3–2,7 GiB Swap belegt; unter Agent-/Monitoring-Last fiel `MemAvailable` in den Ticket-22-Messungen auf 578–735 MiB. Code+Tests passen mit Tuning (`--concurrency=1`, `--maxWorkers=2`, ein schwerer Lauf), aber ohne Luft für Editor/Agent. Auf 8 GB bleiben bei gleicher Idle-Last ca. 5,5–6 GiB; der Swap wird vom Engpass zum Notfallnetz.
- **CPU:** 4 vCPU beschleunigen Builds und Test-Suiten nicht linear, aber spürbar: Android-Builds sind teilweise parallel (Kotlin/Java, Ressourcen, C++), Tests sind über Dateien hinweg gut parallelisierbar. Realistisch 1,5–2× bei Builds und 2–3× bei Tests gegenüber 2 vCPU, zusätzlich weniger Swap-Effekt.
- **Disk:** 80 GB sind für Szenario C die entspannte Wahl. Aktuell sind 26 GB belegt; Code+Tests brauchen nur ca. 1,5–1,9 GB, aber Flutter inkl. NDK/CMake/Gradle/Build braucht ca. 10–13 GB, RN ca. 11–14 GB. Auf 40 GB bliebe nach Toolchain und Builds kaum Reserve.

**Caveat:** Hetzner CX32 ist shared vCPU. Die Zahlen sind Richtwerte; Nachbar-Last kann Builds um 20–50 % verlangsamen. Der Messplan in §9 mittelt über mehrere Läufe.

### 3.3 Was das Upgrade nicht löst

- **Android SDK/Gradle/JDK bleiben teuer.** Sie dominieren RAM/CPU/Zeit in beiden Stacks. Das Upgrade macht sie bezahlbar, nicht kostenlos.
- **Disk kann weiter volllaufen.** Gradle-Caches, `build/`, `.cxx`, NDK-Versionen und alte APKs brauchen Pflege; 5 GB Reserve einplanen.
- **Emulator/E2E wird hier nicht bewertet.** Diese Frage wird separat in Ticket 24 untersucht; in Szenario C wird kein Emulator eingeplant.
- **Team-Fit lässt sich nicht kaufen.** Wenn das Team einen belegbaren RN-Grund hat, ändert das Upgrade daran nichts.
- **RN wird nicht leichter.** Der NDK-/C++-/Metro-Aufwand von RN bleibt; er wird nur auf einem Host mit mehr RAM/CPU erträglicher.

---

## 4. Szenario B — Code+Tests ohne Android SDK

### 4.1 Was ohne Android SDK läuft

| Aufgabe | Flutter | React Native |
|---|---|---|
| Abhängigkeiten | `flutter pub get` (Flutter/Dart, kein SDK) | `npm ci` (Node, kein SDK) |
| Statische Analyse | `flutter analyze` (Dart Analysis Server) | `tsc --noEmit`, ESLint |
| Unit-/Widget-Tests | `flutter test` (Flutter Tester, Host) | Jest + RNTL (Node) |
| Echte DB-Tests | drift + `sqlite3` (prebuilt Host-SQLite) | `op-sqlite` ist nativ → in Jest gemockt |
| Echte Krypto-Tests | `cryptography` (pure Dart) | `quick-crypto` ist nativ → in Jest gemockt |
| Dev-Server | Dart Analysis Server; kein Metro | Metro (nur Dev/Bundle; nicht für Jest/tsc) |
| E2E | `integration_test` braucht Gerät/Emulator | Detox/Maestro braucht Gerät/Emulator |

**Wichtig:** Ohne Android SDK laufen in beiden Stacks die schnellen Checks. Der Unterschied liegt in der **Test-Fidelity**: Flutter kann die für Saldovo kritischen DB- und Krypto-Pfade auf dem Host echt testen; RN kann sie in Jest nur mocken. E2E/Emulator ist Ticket 24 und wird hier nicht bewertet.

Quellen: Flutter-Testkommando (Flutter Tester als Desktop-Embedder), RN-Testing-Übersicht (Jest/Node; native Module müssen gemockt werden; E2E auf Gerät/Emulator), Ticket 20/22.

### 4.2 Footprint und sinnvolle Parallelität

| Kriterium | Flutter | React Native |
|---|---|---|
| Disk (Code+Tests) | SDK 1,52 GB Download, ca. 3–4 GB entpackt; Pub-Cache 0,5–1 GB; Projekt 0,5–1 GB → **ca. 5–6 GB** | Node ca. 0,1 GB; `node_modules` **789 MB** gemessen; npm-Cache **628 MB**; Jest-Cache 0,1–0,3 GB → **ca. 2–3 GB** |
| Analyse-RAM | Dart Analysis Server, für eine Saldovo-große App ca. 0,3–0,8 GB (Projektion; 131 MiB bei 120 Mini-Dateien gemessen) | `tsc` 245 MiB bei Mini-Projekt gemessen; real ca. 0,4–0,8 GB; ESLint 0,3–0,6 GB |
| Test-RAM | pro Testprozess ca. 0,2–0,5 GB; `-j 4` ca. 1,5–2,5 GB | pro Jest-Worker ca. 0,3–0,5 GB; 3 Worker ca. 1,5–2 GB inkl. Main |
| Default-Parallelität | **max(1, Kerne/2)** → 2 auf 4C (1 auf 2C) | **Kerne−1** → 3 auf 4C (1 auf 2C) |
| Empfohlen auf 4C/8GB | `flutter test -j 4` für Unit-Tests; `-j 2` für schwere Widget-/Golden-Tests | `jest --maxWorkers=3` (4 bei leichten Tests); `--workerIdleMemoryLimit=512MB` |
| Peak gesamt | ca. 3–4 GB | ca. 3–4 GB |
| Aktuell 2C/4GB | `-j 1`, Swap, Analyse+Test nicht parallel | 1 Worker, `npm install` mit 2,6 GiB Swap-Peak |
| Upgrade 4C/8GB | Standard, `-j 2` default, `-j 4` möglich, kein Swap | 3 Worker default, kein Swap |

Die Defaults sind wichtig: `flutter test` nutzt **nicht** alle Kerne, sondern die Hälfte (Dart-`package:test`: `max(1, Platform.numberOfProcessors ~/ 2)`). Auf 2C bedeutet das 1 Testprozess; auf 4C nur 2. Wer die 4 Kerne nutzen will, muss `-j 4` explizit setzen. Jest nutzt auf 4C standardmäßig 3 Worker; auf 2C nur 1. Das erklärt einen großen Teil des aktuellen „alles ist langsam“-Gefühls.

### 4.3 Flutter-Konfiguration (Szenario B)

```bash
# Kein Android SDK nötig.
export PUB_CACHE="$HOME/.pub-cache"

flutter config --no-analytics
flutter config --no-enable-ios --no-enable-web --no-enable-linux \
  --no-enable-windows --no-enable-macos

flutter pub get
flutter analyze

# Unit-Tests: 4 Kerne nutzen; bei Widget-/Golden-Schwerpunkt auf 2 reduzieren.
flutter test -j 4
# Alternativ:
flutter test -j 2
```

Empfehlungen:

- `flutter analyze` und `flutter test` **sequenziell** laufen lassen; parallel konkurrieren sie um CPU und RAM, ohne den Gesamtdurchsatz zu erhöhen.
- Bei `-j 4` ca. 2–3 GB für Testprozesse einplanen; mit Editor/Agent bleibt genug Reserve auf 8 GB.
- `dart format --set-exit-if-changed .` und `flutter analyze` sind die schnellen Gates; die Test-Suite danach.
- Kein `flutter precache --android` in Szenario B; das würde Android-Artefakte ziehen, die hier nicht gebraucht werden.

### 4.4 React-Native-Konfiguration (Szenario B)

```bash
npm ci --prefer-offline

npx tsc --noEmit
npx eslint .

# Jest: 3 Worker auf 4C; bei Speicherdruck 2.
npx jest --maxWorkers=3 --workerIdleMemoryLimit=512MB

# Metro nur für Dev/Bundle, nicht für Jest/tsc:
npx expo start
# oder:
npx expo export --platform android
```

Empfehlungen:

- `NODE_OPTIONS=--max-old-space-size=4096` setzen, damit der Hauptprozess bei großen Projekten nicht zu früh OOM geht.
- `--workerIdleMemoryLimit=512MB` recycelt Worker und verhindert schleichendes Wachstum.
- `tsc` und ESLint sind Einzelkern-Arbeit; sie profitieren nicht von 4 Kernen, aber von mehr RAM und keinem Swap.
- Metro ist kein Test-Tool; es läuft nur für Dev/Bundle. Die gemessenen 471 MiB/14 s für 595 Module sind auf 8 GB unkritisch.

### 4.5 Wie viel komfortabler ist das?

Die aktuelle VPS ist kein „langsamer, aber funktionierender“ Host, sondern ein **Swap-heavy Single-Task-Host**:

- 2,1–2,4 GiB Idle-Belegung, 1,3–1,7 GiB verfügbar, 2,3–2,7 GiB Swap belegt.
- `npm install` allein: `MemAvailable` 862 MiB, Swap-Peak 2,6 GiB.
- Flutter-Tests laufen mit `-j 1`; Jest mit 1 Worker; Analyse und Tests gleichzeitig sind riskant.
- 11 GB Disk frei; ein Flutter-SDK passt knapp, Android-Toolchain nicht.

Auf 4C/8GB:

- ca. 5,5–6 GiB verfügbar bei gleicher Idle-Last; kein Swap im Normalbetrieb.
- 3–4 Test-Worker; Test-Suiten realistisch 2–3× schneller als heute.
- Analyse + Tests + Editor + Agent können parallel existieren (wenn auch sequenziell oft schneller).
- 80 GB Disk: Toolchain, Caches und Builds passen mit Reserve.

Der Sprung ist subjektiv größer als „doppelt so viel RAM“: Er beendet den Modus „eine Sache zur Zeit, alles swappt“. Für die tägliche Arbeit ist das der Unterschied zwischen beengt und normal.

**Was RN auf der aktuellen VPS leichter macht:** Node/npm läuft bereits auf ARM64; `node_modules` und npm-Cache sind kleiner als das Flutter-SDK; Jest ist reines Node. Das ist ein echter Setup-Vorteil auf **dieser** Maschine. Auf x86_64/80 GB verschwindet er: Flutter installiert sich offiziell, und der Disk-Unterschied von ca. 3 GB ist bei 80 GB irrelevant.

---

## 5. Szenario C — Android-Builds auf dem VPS

### 5.1 Machbarkeit

**4 vCPU/8 GB sind für einen Release-Build zur Zeit ausreichend** — mit folgenden Randbedingungen:

- **Ein ABI:** `arm64-v8a` für lokale Builds; keine x86/x86_64-ABIs (kein Emulator).
- **Ein Build zur Zeit:** `flock` oder Lock-Datei; keine parallelen Flutter-/RN-/Release-/E2E-Builds.
- **4 GB Swap:** Sicherheitsnetz für Gradle + Kotlin + CMake/Linker; bei parallel laufendem Agent/Monitoring eher 8 GB.
- **80 GB Disk:** Toolchain + NDK + Gradle-Caches + Build-Artefakte; 40 GB sind zu knapp, wenn die aktuelle Belegung mitwandert.
- **Kein Android Studio, kein Emulator:** CLI + VS Code Remote; Emulator/E2E ist Ticket 24.

Der **erste** Build ist kein reiner Compile: Er lädt Android SDK/Build-Tools/Platform, NDK, CMake, Gradle-Distribution und Maven-Abhängigkeiten. Realistisch 15–25 min Wandzeit bei Flutter, 20–40 min bei RN (netzabhängig). Der **zweite** Build ist der eigentliche Kaltvergleich; inkrementelle Builds danach sind deutlich schneller.

### 5.2 Korrektur zu Ticket 22: Flutter braucht NDK/CMake für Builds

Ticket 22 kam zu dem Schluss, der Saldovo-Flutter-Stack brauche keinen NDK, weil `sqlite3` prebuilt ist, `local_auth` Kotlin und `cryptography` Dart sind. Für **App-Code** stimmt das; für den **Android-Build** nicht. Die Primärquelle Flutter 3.50.2 zeigt:

- `FlutterPlugin.kt` ruft für App-Projekte `FlutterPluginUtils.forceNdkDownload(project, flutterRootPath)` auf.
- `FlutterExtension.ndkVersion` ist `28.2.13676358` (NDK r28c); das App-Template setzt `ndkVersion = flutter.ndkVersion`.
- Wenn kein natives Build konfiguriert ist, setzt `configureSyntheticExternalNativeBuildFallback` einen leeren CMake-`externalNativeBuild`-Pfad, „only tricks AGP into downloading the NDK“. AGP benötigt dafür CMake.
- Der NDK-28.2-Linux-Download ist **722.261.334 Bytes (722 MB)**; CMake 3.22.1 Linux ist **22.308.647 Bytes (22 MB)**. Entpackt sind das mehrere GB (NDK ca. 2,5–3,5 GB).

**Konsequenz:** Flutter kompiliert zwar keinen Saldovo-C++-Code, provisioniert aber NDK + CMake und nutzt den NDK zum Strippen der nativen Libraries. Der Disk-/Setup-Vorteil gegenüber RN ist damit kleiner als in Ticket 22 dargestellt. Der **Build-CPU-Vorteil** bleibt: RN kompiliert `sqlite3.c` (9,1 MB) plus C++-Adapter und `quick-crypto` (~50 C++-Dateien, OpenSSL statisch); Flutter baut nur ein leeres CMake-Projekt und strippt.

**Für die Praxis:** NDK 28.2 und CMake 3.22.1 im Flutter-Setup einplanen; nicht von „kein NDK nötig“ ausgehen. Wenn der NDK bereits aus einem früheren Build vorhanden ist, entfällt der Download, nicht der Disk-Platz.

### 5.3 Build-Vergleich (Projektion)

Die folgenden Werte sind **Projektionen** aus Ticket 22 (2C/4GB), den offiziellen Defaults und Community-Vergleichen; auf x86_64/4C/8GB wurden sie in dieser Research nicht gemessen. Der Messplan in §9 ersetzt sie.

| Kriterium | Flutter | React Native (Expo Prebuild, op-sqlite/quick-crypto) |
|---|---|---|
| Kalt-Release, 4C/8GB | **ca. 4–7 min** | **ca. 8–15 min** |
| Kalt inkl. Downloads (erster Build) | ca. 15–25 min Wandzeit | ca. 20–40 min Wandzeit |
| Inkrementell | **ca. 20–60 s** | JS-only ca. 1–3 min; native Änderung ca. 2–5 min |
| Peak-RAM | **ca. 3,5–4,5 GB** | **ca. 5–6,5 GB** |
| Gradle-Heap | 3 GB (statt Template-8G) | 3 GB |
| NDK/CMake | NDK 28.2 + CMake (Provisionierung/Strip, leerer CMake-Build) | NDK 27.1 + CMake (SQLite/OpenSSL-C++-Kompilierung) |
| Disk Toolchain+Build | ca. **10–13 GB** | ca. **11–14 GB** |
| OOM-Risiko | niedrig mit 8 GB + 4 GB Swap, ein ABI | mittel; 8 GB + 4 GB Swap, 3–4 Worker |
| ABI | `arm64` only | `arm64-v8a` only |
| Emulator | nicht Teil dieses Tickets | nicht Teil dieses Tickets |

**Warum diese Größenordnung plausibel ist:**

- Ticket 22 extrapoliert für 2C/4GB: Flutter 6–12 min kalt, RN 15–30+ min; inkrementell Flutter 30–90 s, RN 1–3 min. 4C plus kein Swap verkürzt das um ca. 1,5–2,5×.
- Der RN-Community-Vergleich aus Ticket 22 nennt für typische 4C-Maschinen Flutter 2–4 min und RN 5–10+ min clean; ein VPS mit shared vCPU und langsamerem Disk ist eher am oberen Ende.
- RN dokumentiert selbst, dass ein ABI statt vier ca. 75 % der nativen Build-Zeit spart; `reactNativeArchitectures=arm64-v8a` ist auf dem VPS Pflicht.
- Flutter baut mit `--target-platform android-arm64` nur eine AOT-Architektur statt drei; das ist der wichtigste Flutter-Build-Hebel.

### 5.4 Gradle-/Kotlin-Daemon und Speicher

Auf 8 GB darf der Gradle-Daemon eingeschaltet bleiben — er spart bei wiederholten Builds 10–20 s JVM-Start. Wichtig ist, ihn zu begrenzen:

- **Gradle:** `-Xmx3g`, `MaxMetaspaceSize=768m` bis `1g`, `ReservedCodeCacheSize=256m`. Nicht Flutters Template `-Xmx8G -XX:MaxMetaspaceSize=4G` übernehmen; das ist für 8 GB zu groß.
- **Kotlin-Daemon:** `kotlin.daemon.jvmargs=-Xmx1g`. Der Kotlin-Daemon läuft separat; ohne Cap kann er zusätzlich 2 GB belegen.
- **Worker:** `org.gradle.workers.max=4`, `org.gradle.parallel=true`. Bei RN mit vielen Subprojekten (React Native, Expo-Module, op-sqlite, quick-crypto) hilft parallel; bei Flutter ist der Effekt kleiner.
- **Caches:** `org.gradle.caching=true`, `org.gradle.configuration-cache=true`. RN unterstützt Configuration Cache seit 0.79; Flutter/AGP im Projekt testen, bei Problemen abschalten.
- **Daemon-Idle:** `org.gradle.daemon.idletimeout=1800000` (30 min), damit der Speicher nach der Arbeit freigegeben wird. Alternativ `./gradlew --stop`.
- **CI/full:** `--no-daemon`, `--max-workers=4`, nach Warm-up `--offline`. Das gibt den Speicher nach dem Lauf frei; für interaktive Builds ist der Daemon besser.

Wenn es trotzdem OOM gibt: zuerst Heap auf 2,5 GB senken, Worker auf 3, ein ABI, Swap prüfen — **nicht** den Stack wechseln. Ein OOM ist ein Speicher-/Konfigurationsproblem, kein Flutter-vs-RN-Argument.

### 5.5 Disk, Swap und ABI

**Disk-Budget (Projektion):**

| Posten | Flutter | React Native |
|---|---|---|
| Flutter SDK | 3–4 GB | – |
| Node/`node_modules`/npm-Cache | – | ca. 1,5 GB |
| Android SDK minimal (cmdline/build-tools/platform/platform-tools) | ca. 0,5 GB | ca. 0,5 GB |
| NDK + CMake | ca. 2,5–3,7 GB | ca. 2,5–3,7 GB |
| JDK/Gradle/Caches | ca. 3–4 GB | ca. 3–5 GB |
| Projekt/Build-Artefakte | ca. 1–2 GB | ca. 2–3 GB |
| **Summe Toolchain+Build** | **ca. 10–13 GB** | **ca. 11–14 GB** |
| OS/Repo/Logs/Reserve | ca. 5–10 GB | ca. 5–10 GB |
| **Empfohlene Disk** | **80 GB** | **80 GB** |

- 40 GB wären auf einem frischen Host für Code+Tests machbar, aber nicht mit der aktuellen 26-GB-Belegung und Szenario C. 80 GB sind die entspannte Wahl.
- 5 GB Reserve halten; `flutter clean`, `./gradlew clean`, `android/app/.cxx`, alte APKs und Gradle-Caches regelmäßig aufräumen.
- **Swap:** 4 GB als Sicherheitsnetz; 8 GB, wenn Agent/Monitoring parallel zum Build läuft. `vm.swappiness=10`, `vm.vfs_cache_pressure=50`. Swap ist kein RAM-Ersatz; ein stark swappender Build wird 2–10× langsamer.
- **ABI:** lokal nur `arm64`. Flutter: `--target-platform android-arm64`; für Verteilung `--split-per-abi`. RN: `reactNativeArchitectures=arm64-v8a` bzw. `-PreactNativeArchitectures=arm64-v8a`. Keine x86-ABIs ohne Emulator.

### 5.6 Flutter-Konfiguration (Szenario C)

`android/gradle.properties`:

```properties
# Ersetzt Flutters Template-Default (-Xmx8G, MaxMetaspace 4G).
org.gradle.jvmargs=-Xmx3g -XX:MaxMetaspaceSize=768m -XX:ReservedCodeCacheSize=256m -Dfile.encoding=UTF-8
org.gradle.workers.max=4
org.gradle.parallel=true
org.gradle.daemon=true
org.gradle.daemon.idletimeout=1800000
org.gradle.caching=true
org.gradle.configuration-cache=true
org.gradle.vfs.watch=true

kotlin.daemon.jvmargs=-Xmx1g

android.useAndroidX=true
android.enableJetifier=false
```

Build:

```bash
# Einmalig: Android SDK + NDK/CMake (Flutter 3.50.2 nutzt NDK 28.2.13676358)
sdkmanager --install "platform-tools" "platforms;android-36" \
  "build-tools;36.0.0" "ndk;28.2.13676358" "cmake;3.22.1"
yes | sdkmanager --licenses

# Release für ein Gerät / Sideload: nur arm64
flutter build apk --release --target-platform android-arm64

# Verteilung an mehrere ABI-Geräte (selten auf dem VPS):
flutter build apk --release --split-per-abi

# Inkrementell: derselbe Befehl; Gradle-Cache/Daemon warm
```

Für die lokale CI:

```bash
# fast: analyze + test, kein Android-Build
flutter analyze
flutter test -j 4

# full: seriell, mit Lock
flock /tmp/saldovo-build.lock bash -c '
  flutter build apk --release --target-platform android-arm64
  aapt dump permissions build/app/outputs/flutter-apk/app-release.apk
'
```

`--target-platform android-arm64` beschränkt die AOT-Kompilierung auf eine Architektur. `--split-per-abi` erzeugt drei APKs für die Verteilung; für den täglichen Build auf dem VPS ist das unnötig.

### 5.7 React-Native-Konfiguration (Szenario C)

`android/gradle.properties`:

```properties
org.gradle.jvmargs=-Xmx3g -XX:MaxMetaspaceSize=768m -XX:ReservedCodeCacheSize=256m -Dfile.encoding=UTF-8
org.gradle.workers.max=4
org.gradle.parallel=true
org.gradle.daemon=true
org.gradle.daemon.idletimeout=1800000
org.gradle.caching=true
org.gradle.configuration-cache=true
org.gradle.vfs.watch=true

kotlin.daemon.jvmargs=-Xmx1g

reactNativeArchitectures=arm64-v8a
hermesEnabled=true
newArchEnabled=true
```

Build:

```bash
npx expo prebuild --platform android --no-install

cd android

# C++-Parallelität und ccache vor dem Build setzen
export CMAKE_BUILD_PARALLEL_LEVEL=4
export CMAKE_C_COMPILER_LAUNCHER=ccache
export CMAKE_CXX_COMPILER_LAUNCHER=ccache

./gradlew :app:assembleRelease \
  -PreactNativeArchitectures=arm64-v8a \
  --max-workers=4
```

NDK/CMake für RN 0.88 (aus Ticket 20):

```bash
sdkmanager --install "ndk;27.1.12297006" "cmake;3.22.1"
```

**Wichtig:** `reactNativeArchitectures=arm64-v8a` ist der größte RN-Build-Hebel. Ohne diese Einstellung baut das Expo-Template alle vier ABIs und kostet ca. 75 % mehr native Build-Zeit. `ccache` hilft bei wiederholten nativen Builds; beim ersten Build und bei sauberem CI-Lauf ist es weniger relevant. Configuration Cache ist seit RN 0.79 unterstützt und spart die Konfigurationsphase.

### 5.8 Emulator/E2E-Abgrenzung

Emulator und E2E-Tests auf dem VPS werden in **Ticket 24** untersucht. Dieses Ticket plant sie nicht ein und trifft dazu keine abschließende Empfehlung. Szenario C betrachtet nur den Build-Pfad; ein physisches Gerät via ADB bleibt für Install/Manuell der naheliegende Weg, ist aber nicht Gegenstand der Entscheidung hier.

---

## 6. Vergleichstabelle: Code+Tests und Builds

| Kriterium | ARM64, 2C/4GB (aktuell) | x86_64, 4C/8GB (Szenario B) | x86_64, 4C/8GB (Szenario C, Builds) |
|---|---|---|---|
| Flutter-SDK | kein offizielles arm64-Archiv | offiziell, 1,52 GB Download | offiziell |
| Flutter `pub get`/`analyze`/`test` | nur Workaround; `-j 1`; Swap | Standard; `-j 2` default, `-j 4` möglich; kein Swap | zusätzlich Android SDK/NDK/CMake |
| RN `npm`/`tsc`/Jest | funktioniert; 1 Worker; npm-Swap | 3 Worker default; kein Swap | zusätzlich NDK/CMake/Metro |
| Peak RAM Code+Tests | 3,5–4 GB (am Limit) | 3–4 GB von 8 GB | – |
| Android-Build | blockiert (x86-64-Tools) | – | Flutter 4–7 min, RN 8–15 min (Projektion) |
| Inkrementell | – | – | Flutter 20–60 s; RN 1–3 min JS / 2–5 min nativ |
| Disk | 38 GB, 11 frei | 80 GB, ca. 5–6 GB Toolchain | 80 GB, ca. 10–14 GB Toolchain+Build |
| Swap | 2,3–2,7 GB belegt | ca. 0 | 0–1 GB, 4 GB als Netz |
| Emulator/E2E | nicht Teil dieses Tickets | nicht Teil dieses Tickets | nicht Teil dieses Tickets (Ticket 24) |

---

## 7. Entscheidungswirkung

### 7.1 Bleibt ein Ressourcen-Grund für RN?

**Nein.** Nach dem Upgrade gilt:

- **Code+Tests:** Beide Stacks passen komfortabel in 8 GB. RN ist auf Disk ca. 3 GB kleiner, aber das ist bei 80 GB ohne Entscheidungsrelevanz. Flutter ist bei der Host-Test-Fidelity besser, weil drift/`sqlite3` und `cryptography` echt laufen; RN mockt die nativen Module.
- **Builds:** Flutter ist leichter und schneller, weil kein App-C++ kompiliert wird. RN braucht NDK/CMake für `op-sqlite` (SQLite-Amalgamation) und `quick-crypto` (~50 C++-Dateien, OpenSSL statisch), dazu Metro/Hermes. Der erste RN-Build ist deutlich teurer.
- **Setup:** Auf ARM64 war RN der pragmatischere Weg, weil Node bereits lief und Flutter kein offizielles SDK hatte. Auf x86_64 ist dieser Vorteil weg.

Damit ist der ursprüngliche Treiber aus Ticket 21 („Flutter + Android SDK ist auf 2 Kernen/4 GB zu ressourcenhungrig“) sowohl auf der **Architektur**- als auch auf der **RAM**-Achse entkräftet.

### 7.2 Wird Flutter die klar günstigere Wahl?

**Ja — aus Ressourcen- und Umsetzungssicht.** Flutter ist auf x86_64 first-class, die technische Arbeit aus 03/04/07/08/09/17 ist bereits darauf ausgelegt, und der Build-Pfad ist leichter als der RN-Pfad mit NDK-C++. RN bleibt nur dann sinnvoll, wenn ein **belegbarer Nicht-Ressourcen-Grund** vorliegt:

1. Das Team hat deutlich mehr RN- als Flutter-Erfahrung und dadurch messbar geringeres Delivery-Risiko.
2. Saldovo soll später mit einer bestehenden RN-Codebasis/Design-System/Team geteilt werden.
3. Es gibt einen konkreten RN-only-Ökosystem-Grund.

„RN ist moderner“, „größeres JS-Ökosystem“ oder „vielleicht später iOS“ sind keine ausreichenden Gründe, solange iOS out of scope ist und Flutter die harten Kriterien erfüllt. Das ist die HITL-Frage für Ticket 21.

### 7.3 Empfehlung an Ticket 21

| Option | Bewertung |
|---|---|
| **A: Flutter behalten, VPS auf x86_64/4C/8GB/80GB upgraden** | **Empfohlen** |
| B: RN Expo Prebuild, VPS upgraden | Nur bei belegbarem Team-/Ökosystem-Grund; Ressourcen-Treiber entfällt; Spike S1–S5 bleibt Pflicht |
| C: RN bare | Nicht empfohlen; gleiche oder höhere Native-Kosten, kein Ressourcenvorteil |
| D: ARM64/4GB behalten, Stack wechseln | Nicht empfohlen; löst den Architektur-/RAM-Blocker nicht |
| E: Beides (ARM64 + x86_64) | Nur als kurzzeitiger Migrations-Fallback; dauerhaft unnötige Kosten/Teilung |

**Nächster Schritt:** Upgrade durchführen, Messplan §9 in 1–2 Stunden auf der neuen VM laufen lassen, Zahlen in Ticket 21 als Kommentar festhalten. Wenn die Messwerte die Schwellen aus §9.4 reißen, zuerst RAM/Heap/Worker tunen — nicht den Stack wechseln.

---

## 8. Host- und Toolchain-Konfiguration

### 8.1 Host

| Merkmal | Empfehlung |
|---|---|
| Provider/Beispiel | Hetzner **CX32** (4 vCPU, 8 GB, 80 GB, x86_64) oder äquivalent |
| OS | Debian 13 (trixie) / Ubuntu 24.04 LTS |
| Swap | 4 GB; 8 GB bei parallelem Agent/Monitoring |
| Disk | 80 GB SSD; 5 GB Reserve |
| IDE | VS Code Remote; **kein Android Studio** (8 GB Minimum, aber unnötiger RAM-Verbrauch) |
| Gerät | physisches Android-Gerät via ADB; Emulator/E2E siehe Ticket 24 |
| Monitoring | `free -h`, `ps -eo pid,rss,comm --sort=-rss`, `df -h /`; Build mit `nice`/`ionice` |

### 8.2 Basis-Setup

```bash
sudo apt-get update
sudo apt-get install -y curl git unzip xz-utils zip libglu1-mesa \
  openjdk-17-jdk-headless build-essential ccache

# Flutter 3.50.2 (x86_64) nach ~/develop entpacken
export PATH="$HOME/develop/flutter/bin:$PATH"
flutter config --no-analytics
flutter config --no-enable-ios --no-enable-web --no-enable-linux \
  --no-enable-windows --no-enable-macos
flutter doctor -v

# Android SDK nur für Szenario C
export ANDROID_HOME="$HOME/Android/Sdk"
mkdir -p "$ANDROID_HOME/cmdline-tools"
# commandlinetools-linux-*.zip nach $ANDROID_HOME/cmdline-tools/latest entpacken
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"
sdkmanager --install "platform-tools" "platforms;android-36" "build-tools;36.0.0"
yes | sdkmanager --licenses
```

Swap:

```bash
sudo fallocate -l 4G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
sudo sysctl vm.swappiness=10
sudo sysctl vm.vfs_cache_pressure=50
```

### 8.3 Toolchain-Pins

| Komponente | Version |
|---|---|
| Flutter | 3.50.2 (Dart 3.14.2) |
| JDK | 17 (Temurin/OpenJDK headless) |
| Android SDK | Platform 36, Build-Tools 36.0.0, Platform-Tools |
| Android NDK (Flutter) | 28.2.13676358 (r28c) |
| Android NDK (RN) | 27.1.12297006 (r27b) |
| CMake | 3.22.1 |
| Node/npm (nur RN) | Node 24.16.0 / npm 12.2.3 |
| RN/Expo (nur RN) | RN 0.88 / Expo SDK 58 |
| op-sqlite / quick-crypto | 19.0.7 / 1.1.10 |

Für den Saldovo-Flutter-Stack nur NDK 28.2 + CMake installieren. Für einen RN-Vergleich zusätzlich NDK 27.1; beide NDKs zusammen belegen mehrere GB.

### 8.4 Disk-Budget

| Posten | Größe |
|---|---|
| OS + Basispakete | 3–5 GB |
| Repo + Git | < 1 GB |
| Flutter SDK | 3–4 GB |
| Android SDK | 0,5 GB |
| NDK + CMake | 2,5–3,7 GB |
| JDK + Gradle + Caches | 3–4 GB |
| Projekt/Build | 1–3 GB |
| **Summe** | **ca. 13–19 GB** |
| Reserve/Logs/Backups | 5–10 GB |
| **80 GB** | komfortabel |

---

## 9. Messplan (x86_64/4C/8GB, 1–2 Stunden, kein Produktcode)

Ziel: Die Projektionen aus §4/§5 durch echte Zahlen auf **derselben** x86_64-Maschine ersetzen. Der Plan ist bewusst klein, löschbar und braucht keinen Produktcode.

### 9.1 Aufbau

1. Frische x86_64-VM mit **4 vCPU/8 GB/80 GB**, Debian 13/Ubuntu 24.04, 4 GB Swap; **kein** Agent/Monitoring/IDE.
2. JDK 17, Flutter 3.50.2, Node 24.16.0; Android SDK/Build-Tools/Platform/NDK/CMake für Szenario C.
3. `flutter create bench_flutter`; `flutter pub add drift sqlite3 cryptography` (nur um echte Host-DB-/Krypto-Pfade zu triggern; kein Produktcode). 40–60 triviale Testdateien anlegen, damit die Parallelität messbar ist.
4. `npx create-expo-app bench_rn --template blank-typescript`; `npm install @op-engineering/op-sqlite react-native-quick-crypto react-native-nitro-modules`; `npx expo prebuild --platform android --no-install`. 40–60 triviale Jest-Tests; native Module mocken.
5. Beide Projekte getrennt halten; vor jedem Lauf `free -h`, `df -h /`, `sync`.
6. Messung: `/usr/bin/time -v` plus `/proc/meminfo`-Sampler (0,5 s) für `MemAvailable`/Swap; 3 Läufe, Median.

### 9.2 Szenario B — Code+Tests

```bash
# Flutter
/usr/bin/time -v flutter pub get
/usr/bin/time -v flutter analyze
/usr/bin/time -v flutter test -j 1
/usr/bin/time -v flutter test -j 2
/usr/bin/time -v flutter test -j 4

# React Native
/usr/bin/time -v npm ci --prefer-offline
/usr/bin/time -v npx tsc --noEmit
/usr/bin/time -v npx eslint .
/usr/bin/time -v npx jest --maxWorkers=1
/usr/bin/time -v npx jest --maxWorkers=2
/usr/bin/time -v npx jest --maxWorkers=3
/usr/bin/time -v npx expo export --platform android
```

Erfassen: Wandzeit, `Maximum resident set size`, `MemAvailable` min., Swap-Peak, Disk-Delta, CPU-Auslastung. Wichtig: `-j 1` vs. `-j 4` und `--maxWorkers=1` vs. `3` vergleichen, nicht nur den Default.

### 9.3 Szenario C — Builds

```bash
# Flutter: erster Build (inkl. NDK/CMake-Download) und warmer Build
/usr/bin/time -v flutter build apk --release --target-platform android-arm64
/usr/bin/time -v flutter build apk --release --target-platform android-arm64

# Flutter: Variante mit einem anderen Heap/Worker
# android/gradle.properties: -Xmx2560m, workers.max=3; erneut messen

# React Native
npx expo prebuild --platform android --no-install
cd android
/usr/bin/time -v ./gradlew :app:assembleRelease \
  -PreactNativeArchitectures=arm64-v8a --max-workers=4
/usr/bin/time -v ./gradlew :app:assembleRelease \
  -PreactNativeArchitectures=arm64-v8a --max-workers=4
```

Erfassen: Wandzeit, Peak-RSS, `MemAvailable` min., Swap-Peak, Disk-Delta, Gradle-`--profile`/Build-Scan, NDK-/CMake-Zeit, Hermes-/Metro-Zeit. Jeweils 3× wiederholen; den ersten Lauf (Downloads) separat ausweisen.

### 9.4 Abnahmekriterien

| Kriterium | Ziel | Konsequenz |
|---|---|---|
| Code+Tests Peak | < 5 GB (beide Stacks) | 8 GB reichen; kein Swap im Normalbetrieb |
| Flutter `-j 4` vs. `-j 1` | ≥ 2× schneller | 4C/8GB rechtfertigt die Parallelität |
| Jest 3 vs. 1 Worker | ≥ 1,8× schneller | dito |
| Flutter Kalt-Release | ≤ 7 min, Peak ≤ 4,5 GB | 8 GB reichen für Builds |
| RN Kalt-Release | ≤ 15 min, Peak ≤ 6,5 GB | 8 GB + 4 GB Swap reichen; sonst 16 GB prüfen |
| Inkrementell | Flutter ≤ 90 s; RN ≤ 3 min | alltagstauglich |
| Kein OOM | mit 4 GB Swap, ein ABI | sonst Heap/Worker senken, nicht Stack wechseln |
| Disk Toolchain+Build | ≤ 14 GB | 80 GB reichen; 40 GB wären knapp |

**Entscheidungsregel:** Wenn beide Stacks die Code+Test-Schwellen reißen und Flutter beim Build gleich schnell oder schneller ist, ist der Ressourcen-Treiber für RN endgültig widerlegt. Wenn RN überraschend deutlich besser wäre, nur dann den Ressourcen-Treiber neu bewerten — nach den bisherigen Daten (NDK/C++, Metro) ist das unwahrscheinlich.

### 9.5 Was der Messplan nicht beweist

- Keine Produkt-Performance (50k, FTS5, 60 fps, Cold Start) — das ist der Spike aus Ticket 20/21.
- Keine E2E-/Emulator-Frage — Ticket 24.
- Keine Release-Signierung, Play-Compliance, 16-KB-Pages.
- Keine Team-Fit-Bewertung; die bleibt HITL.
- Keine Langzeit-Wartung; nur Build-/Test-Ressourcen.
- Shared-vCPU-Rauschen: 3 Läufe, Median, keine Einzelmessung als Wahrheit.

---

## 10. Quellen

### 10.1 Offizielle Docs, Templates und Metadaten

- [Flutter Linux Releases JSON](https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json) — stable 3.50.2, `stable/linux/flutter_linux_3.50.2-stable.tar.xz`, 1.520.225.096 Bytes; kein `linux-arm64`-Archiv.
- [Flutter 3.50.2 `FlutterPlugin.kt`](https://github.com/flutter/flutter/blob/3.50.2/packages/flutter_tools/gradle/src/main/kotlin/FlutterPlugin.kt) — `forceNdkDownload` für App-Projekte.
- [Flutter 3.50.2 `FlutterPluginUtils.kt`](https://github.com/flutter/flutter/blob/3.50.2/packages/flutter_tools/gradle/src/main/kotlin/FlutterPluginUtils.kt) — `forceNdkDownload`, `configureSyntheticExternalNativeBuildFallback`.
- [Flutter 3.50.2 `FlutterExtension.kt`](https://github.com/flutter/flutter/blob/3.50.2/packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt) — `ndkVersion = "28.2.13676358"`.
- [Flutter-Android-Template `build.gradle.kts.tmpl`](https://github.com/flutter/flutter/blob/3.50.2/packages/flutter_tools/templates/app/android-kotlin.tmpl/app/build.gradle.kts.tmpl) — `ndkVersion = flutter.ndkVersion`.
- [Flutter-3.50.2-Template `gradle.properties.tmpl`](https://github.com/flutter/flutter/blob/3.50.2/packages/flutter_tools/templates/app/android.tmpl/gradle.properties.tmpl) — `-Xmx8G -XX:MaxMetaspaceSize=4G`.
- [Expo-Bare-Template `gradle.properties`](https://github.com/expo/expo/blob/sdk-58/templates/expo-template-bare-minimum/android/gradle.properties) — `-Xmx2048m`, `parallel=true`, vier ABIs.
- [Android SDK Repository XML](https://dl.google.com/android/repository/repository2-3.xml) — NDK 28.2 Linux 722.261.334 Bytes; NDK 27.1 Linux 663.976.775 Bytes; CMake 3.22.1 Linux 22.308.647 Bytes.
- [Android Studio: Install](https://developer.android.com/studio/install) — Linux ARM nicht unterstützt; 8 GB Studio-Minimum, 16 GB mit Emulator.
- [Android Emulator: Requirements](https://developer.android.com/studio/run/emulator) — 16 GB RAM.
- [Gradle Build Environment](https://docs.gradle.org/current/userguide/build_environment.html) — Default `-Xmx512m`, `MaxMetaspaceSize=384m`, `workers.max` = CPU-Anzahl, `parallel=false`, `daemon=true`.
- [Jest CLI: `--maxWorkers`](https://jestjs.io/docs/cli#--maxworkersnumstring) — Single-Run default Kerne−1, Watch halbe Kerne.
- [Dart `package:test` Default-Concurrency](https://github.com/dart-lang/test/blob/master/pkgs/test_core/lib/src/runner/configuration/values.dart#L14) — `max(1, Platform.numberOfProcessors ~/ 2)`.
- [React Native: Build Speed](https://reactnative.dev/docs/build-speed) — vier ABIs, ~75 % Ersparnis mit einem ABI, Configuration Cache, ccache.
- [React Native: Testing Overview](https://reactnative.dev/docs/testing-overview) — Jest/Node; native Module mocken; E2E auf Gerät/Emulator.
- [Flutter: Testing Overview](https://docs.flutter.dev/testing/overview) — Unit/Widget schnell, Integration auf Gerät/Emulator.
- [GitHub-hosted Runners](https://docs.github.com/en/actions/reference/runners/github-hosted-runners) — `ubuntu-latest` 4 vCPU/16 GB; privates Linux 2 vCPU/8 GB.
- [Hetzner CX32 (Spezifikation)](https://sparecores.com/server/hcloud/cx32) — 4 vCPU, 8 GiB, 80 GB, x86_64.

### 10.2 Projektinterne Quellen

- [Ticket 22: Build-Ressourcen auf dem VPS](22-build-resources-vps.md) — Ist-Messungen, ARM64-Blocker, Extrapolationen.
- [Ticket 20: React-Native-Machbarkeit](20-react-native-feasibility.md) — empfohlene RN-Variante, NDK 27.1/CMake 3.22.1.
- [Ticket 03: SQLite/drift-Performance bei 50k](../issues/03-sqlite-performance-50k.md) — Host-Benchmark, drift/SQLite-Strategie.
- [Ticket 07: Architektur & Teststrategie](../issues/07-architecture-testing.md) — lokale CI, Testpyramide, E2E-Abgrenzung.
- [Ticket 21: Stack-Entscheidung](../issues/21-stack-decision-react-native.md) — HITL-Entscheidung, Ressourcen-Treiber.
- [Ticket 24: E2E-Tests auf dem VPS](../issues/24-e2e-tests-on-vps.md) — separate Untersuchung, hier ausgeklammert.

---

## 11. Anhang: Antworten auf die fünf Fragen

| Frage | Antwort |
|---|---|
| **1. Löst das Upgrade die ARM64-Probleme aus Ticket 22?** | **Ja.** x86_64 ist die offizielle Host-Architektur für Flutter, Android Build-Tools, NDK und Hermes. `aapt2`/`zipalign`/`adb`/`hermesc`/NDK laufen nativ; kein qemu, kein Snap-Workaround. Das Ziel-ABI bleibt arm64. |
| **2. Bleibt ein Ressourcen-Grund für RN?** | **Nein.** Code+Tests sind auf 4C/8GB in beiden Stacks komfortabel; Flutter ist beim Build leichter und bei Host-Tests testnäher. RN ist nur bei einem belegbaren Nicht-Ressourcen-Grund (Team, Ökosystem, gemeinsame Codebasis) sinnvoll. |
| **3. Reichen 4 vCPU/8 GB für Code+Tests? Für Builds? Disk/Swap?** | **Code+Tests: ja, komfortabel.** **Builds: ja, mit einem ABI, einem Build zur Zeit, 4 GB Swap, 80 GB Disk.** Flutter 4–7 min kalt, RN 8–15 min kalt (Projektion). 40 GB sind zu knapp; 80 GB empfohlen. |
| **4. Upgrade, behalten oder beides? Welche Stack-Entscheidung?** | **Upgrade auf x86_64/4C/8GB/80GB; nicht beides.** **Flutter behalten**, solange kein belegbarer Nicht-Ressourcen-Grund für RN vorliegt. Der Ressourcen-Treiber ist nach dem Upgrade entkräftet. |
| **5. Minimaler Messplan?** | §9: frische 4C/8GB-x86_64-VM, Flutter/Node + je 40–60 triviale Tests, `flutter test -j 1/2/4`, `jest --maxWorkers=1/2/3`, je ein kalter/warmer Release-Build, Peak-RSS/`MemAvailable`/Swap/Disk messen, 3 Läufe. |

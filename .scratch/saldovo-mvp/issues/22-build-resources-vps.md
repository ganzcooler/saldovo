# Code- und Test-Ressourcen auf dem VPS: Flutter vs. React Native

Type: research
Status: resolved
Blocked by:

## Question

Welcher Stack ist auf einem VPS mit 2 vCPU und 4 GB RAM für **Code schreiben und Host-Tests ohne Android SDK** realistisch — Flutter oder React Native —, und welche Toolchain-/Test-Konfiguration minimiert RAM-, CPU- und Disk-Bedarf?

## Kontext (Präzisierung 2026-12-09)

Der VPS ist **nur für Code schreiben und Testsuites** gedacht. Android-Builds, Emulator und App-Ausführung laufen auf einem starken lokalen Rechner. Auf dem VPS soll **kein Android SDK** installiert werden, wenn es nicht wirklich nötig ist. Die frühere Frage „Android-Release-Build auf dem VPS“ ist für die Entscheidung nicht mehr relevant; die ARM64/x86_64-Build-Tool-Recherche ist nur noch eine Randnotiz.

## Research brief

Prüfen und mit Quellen/Messwerten belegen:

1. **Flutter ohne Android SDK:** Braucht der VPS für `flutter pub get`, `flutter analyze`, `flutter test` (Unit/Widget) das Android SDK — oder nur das Flutter-/Dart-SDK?
2. **RN ohne Android SDK:** Braucht der VPS für `npm test`/Jest, `tsc`, ESLint, Metro das Android SDK — oder nur Node + `node_modules`?
3. **Testarten:** Welche Tests laufen ohne Android SDK, welche brauchen zwingend Gerät/Emulator (Flutter `integration_test`, RN Detox/Maestro, native Module)?
4. **Test-Fidelity SQLite/Krypto:** Können Flutter `drift`/`sqlite3` + `cryptography` auf dem Host getestet werden, während RN `op-sqlite`/`quick-crypto` in Jest nur gemockt werden? Was bedeutet das für die Testsuite auf dem VPS?
5. **Footprint und Tuning:** Flutter SDK + Dart Analysis Server vs. Node + TypeScript-Server + Jest/Metro; RAM/CPU/Disk auf 2 Kernen/4 GB; konkrete Einstellungen (`flutter test --concurrency=1`, `NODE_OPTIONS`, Jest `--maxWorkers=2`, etc.).
6. **Empfehlung:** Trägt der VPS-Ressourcen-Treiber den RN-Wechsel noch, wenn Android SDK/Gradle auf dem VPS komplett entfallen? Oder bleibt Flutter die günstigere Wahl, weil die technische Arbeit schon steht und Flutter ebenfalls iOS kann?
7. **ARM64:** Laufen Flutter/Dart und Node/Jest ohne Android SDK? Gibt es ARM-spezifische Fallstricke (Flutter-Archiv, `sqlite3`-Host-Library, Flutter-Tester-Artefakte, Node/Jest, `better-sqlite3`)?

Output: `.scratch/saldovo-mvp/research/22-build-resources-vps.md` mit Aufgabenmatrix, Messwerten/Quellen, konkreter VPS-Konfiguration, Mythen-Check und Empfehlung. Keine App-Implementierung; Wegwerf-Tests sind okay.

## Answer

Research-File: [22-build-resources-vps.md](../research/22-build-resources-vps.md)

**Android SDK ist für beide Host-Workflows nicht nötig.** Flutter `pub get`/`analyze`/`test` laufen auf der ARM64-VPS mit Flutter/Dart-SDK allein; `flutter doctor` meldet „Android SDK missing“, die Tests laufen trotzdem. RN `npm test`/Jest, `tsc`, ESLint, Metro und `expo export --no-bytecode` laufen mit Node + `node_modules` allein. `expo run:android`, Flutter `integration_test`, Detox/Maestro und echte native Modul-Tests brauchen Gerät/Emulator bzw. den lokalen Build-Rechner.

**Test-Fidelity:** Flutter kann `drift`/`sqlite3` (prebuilt Linux-arm64, SQLite 3.54.1, FTS5) und `cryptography` (Argon2id 64 MiB/t=3 in 1,46 s, AES-GCM) direkt im Host-Test ausführen — echte SQLite-/Krypto-Pfade ohne Android SDK. RN kann `quick-crypto` über den offiziellen Jest-Mock (`node:crypto`) und `op-sqlite` über den Node-Adapter (`better-sqlite3`) testen, aber nur mit zusätzlicher Jest-Konfiguration (`testEnvironment: node`, `customExportConditions`, `--experimental-vm-modules`) und ohne die native JSI-Bindung; echte native Modul-Tests brauchen ein Gerät.

**Ressourcen (Wegwerf-Projekt, echte Suite kann höher liegen):** Flutter `analyze` ~1,0 GB Peak/20 s, `test --concurrency=1` ~0,9 GB/13–15 s (erste Widget-Runs bis ~1,1 GB). RN Jest ~0,2–0,4 GB/3 s, `tsc` ~0,7 GB/7–21 s, ESLint ~0,35 GB/3–4 s, Metro ~0,3–0,75 GB/5–25 s. Beide passen mit Tuning auf 4 GB; RN ist bei den reinen Host-Tests etwas leichter, Flutter hat die höhere Test-Fidelity und weniger Konfigurationsaufwand.

**Empfehlung:** **Flutter behalten.** Der VPS-Ressourcen-Treiber trägt den RN-Wechsel **nicht mehr**: Ohne Android SDK/Gradle ist der große Flutter-Nachteil weg, beide Workflows passen auf 4 GB, und RNs kleinerer Host-Test-RAM-Vorteil wiegt die Rewrite-/Fidelity-/Konfigurationskosten nicht auf. Flutter kann iOS ebenfalls; RN hat keinen exklusiven iOS-Vorteil. Android SDK/Gradle/NDK bleiben auf dem lokalen Rechner, auf dem VPS wird nichts davon installiert.

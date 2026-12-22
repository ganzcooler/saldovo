# VPS-Upgrade im Hinblick auf die Flutter-App-Entwicklung

Type: research
Status: resolved
Blocked by:

## Question

Wie sehr lohnt sich ein Upgrade des aktuellen VPS (ARM64, 2 vCPU, 4 GB RAM, 40 GB SSD) auf x86_64 mit 4 vCPU, 8 GB RAM und 160 GB SSD im Hinblick auf die Entwicklung der Saldovo-Flutter-App?

## Research brief

Kontext: Der Stack ist entschieden — Flutter ([ADR 0005](../../../docs/adr/0005-flutter-for-the-android-mvp.md), [Ticket 21](../../saldovo-mvp/issues/21-stack-decision-react-native.md)). Die bestehende Research [Ticket 22](../../saldovo-mvp/issues/22-build-resources-vps.md), [Ticket 23](../../saldovo-mvp/issues/23-vps-upgrade-scenario.md) und [Ticket 24](../../saldovo-mvp/issues/24-e2e-tests-on-vps.md) hat das Upgrade auf x86_64/4 vCPU/8 GB RAM/80 GB SSD bereits aus Stack-Sicht bewertet; [Ticket 24](../../saldovo-mvp/issues/24-e2e-tests-on-vps.md) hat E2E/Emulator auf dem VPS wegen fehlendem KVM verworfen. Dieses Ticket doppelt diese Arbeit nicht, sondern prüft die **Flutter-Entwicklungsperspektive** und den geänderten Disk-Kandidaten **160 GB** (heute 20 GB von 38 GB belegt, 16 GB frei; `aarch64`, 2 vCPU, 4 GB RAM, 4 GB Swap).

Prüfen und mit Quellen/Messwerten belegen:

1. **x86_64-Umstieg:** Welche konkreten Flutter-/Android-Workflows werden dadurch erst möglich oder verlässlich (offizielles Flutter-SDK, `aapt2`/`zipalign`/`adb`/`hermesc`, NDK/CMake, Android-Builds), und was bringt er für reine Code-/Test-Arbeit auf dem VPS?
2. **CPU/RAM (2C/4GB → 4C/8GB):** Was bedeutet der Delta für die tägliche Flutter-Entwicklung — `flutter pub get`, `flutter analyze`, `flutter test -j …`, Codegen (`build_runner`), Editor/Sprachdienst/Agent parallel, optionale Android-Release-Builds? Wie viel ist Komfort vs. echte neue Fähigkeit? Wo bleibt der aktuelle Engpass (Swap, ein schwerer Lauf zur Zeit)?
3. **Disk (40 GB → 160 GB, besonders 16 GB frei):** Disk-Budget für Flutter-SDK, Pub-Cache, Android SDK/NDK/CMake/JDK/Gradle, Build-Artefakte und Caches; wie viel Reserve bleibt gegenüber dem in Ticket 23 empfohlenen 80-GB-Ziel? Ist 160 GB sinnvoll, überdimensioniert oder für spätere Builds/Emulator-/Gerätearbeit nützlich?
4. **Grenzen und Risiken:** Shared vCPU, Build-OOM/Heap/Worker-Tuning, Migration des bestehenden VPS (ARM64 → x86_64 ist kein In-Place-Upgrade), Preis-/Aufwandsfrage; E2E/Emulator bleibt out of scope (Ticket 24), aber klar benennen, was das Upgrade diesbezüglich nicht löst.
5. **Priorisierung:** Falls nicht alles auf einmal gekauft wird: Welche Achse (x86_64, RAM, CPU, Disk) bringt für die Flutter-App-Entwicklung den meisten Hebel? Reicht 2C/4GB weiterhin für Code+Tests mit Tuning, oder ist das Upgrade faktisch notwendig?
6. **Empfehlung:** Klare Antwort auf „Wie sehr lohnt sich der Wechsel?“ mit Nutzen-/Kosten-Einordnung, sinnvoller Mindestkonfiguration und Messplan für die echte Flutter-Suite, sobald App-Code existiert.

Output: `.scratch/saldovo-vps-upgrade/research/01-vps-upgrade-flutter-entwicklung.md` mit Ist-vs.-Ziel-Vergleichstabelle, Flutter-Workflow-/Budget-Matrix, Quellen/Messwerten, Grenzen und Empfehlung. Keine App-Implementierung, keine Server-Migration, keine Commits/Branches/PRs.

## Answer

Research-File: [01-vps-upgrade-flutter-entwicklung.md](../research/01-vps-upgrade-flutter-entwicklung.md)

**Kurz:** Das Upgrade lohnt sich für die tägliche Flutter-Entwicklung **moderat bis deutlich** — aber **nicht wegen 160 GB** und nur bedingt wegen x86_64 allein. Empfohlen ist **x86_64, 4 vCPU, 8 GB RAM, 80 GB SSD**, 4 GB Swap (8 GB bei schwerem Agent/Monitoring), CLI-only; 160 GB nur bei Bedarf/Preisvorteil.

- **2C/4GB reicht für Code+Host-Tests mit Tuning weiterhin** (`flutter test --concurrency=1`, `--no-test-assets`, ein schwerer Lauf zur Zeit, Agent/Monitoring stoppen). Es gibt keinen ARM64-Blocker für `pub get`/`analyze`/`test`; der reale Engpass ist der fragile RAM-/Swap-Druck auf 4 GB (gemessen: 3,7 GiB RAM, 1,4 GB Swap belegt, 16 GB Disk frei, kein Flutter/JDK, kein `/dev/kvm`).
- **Größter täglicher Hebel: RAM 4 → 8 GB**, dann **CPU 2 → 4 vCPU**, dann **x86_64** (für Code+Tests Komfort/offizielles SDK; **Gatekeeper für optionale Android-Builds**), zuletzt **Disk**. Auf 4C/8GB: ca. 5,5–6 GiB frei, Default-Test-Worker 1 → 2, `flutter test -j 4` möglich, projiziert 1,5–3× schnellere Suite; Codegen/Editor/Analyzer + Agent passen parallel (Projektion, echte Suite fehlt noch).
- **160 GB sind für Flutter überdimensioniert:** 80 GB reichen für Code+Tests (~4–6 GB zusätzlich) und optionale Builds (~10–13 GB Toolchain+Build) mit 40–45 GB Reserve; 40 GB wäre mit Builds zu knapp. Hetzner-Listenpreis 22.12.2026: CX33 (4C/8GB/80GB) 8,99 €/Monat vs. CPX32 (4C/8GB/160GB) 30,49 €/Monat (+21,50 €); bei 160-GB-Wunsch eher CX43 (8C/16GB/160GB, 16,49 €) vergleichen.
- **Grenzen:** E2E/Emulator bleibt ohne KVM unpraktikabel (Ticket 24); ARM64 → x86_64 ist kein In-Place-Rescale, sondern eine neue VM inkl. Daten-/Config-/Docker-Migration; shared vCPU streut; Preise vor Buchung prüfen. Laut ADR 0005 bleiben Android-Builds standardmäßig lokal — x86_64 lohnt dafür nur, falls Builds/Release-Checks doch auf dem VPS laufen sollen.
- **Nächster Schritt:** Sobald App-Code existiert, den Messplan in §9 des Research-Dokuments auf der echten Flutter-Suite (inkl. `build_runner` und Codegen) laufen lassen; bis dahin sind die 4C/8GB-/Disk-/Build-Zahlen Projektionen.

## Comments

- 2026-12-22: Research abgeschlossen; Ticket auf `resolved` gesetzt und Ergebnis in die Map übernommen.

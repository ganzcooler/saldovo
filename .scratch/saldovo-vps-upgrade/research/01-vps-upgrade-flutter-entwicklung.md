# VPS-Upgrade für die Flutter-App-Entwicklung: x86_64, 4 vCPU, 8 GB RAM, 160 GB SSD

- **Datum:** 22. Dezember 2026
- **Ticket:** [`01-vps-upgrade-flutter-entwicklung.md`](../issues/01-vps-upgrade-flutter-entwicklung.md)
- **Kontext:** Flutter ist durch [ADR 0005](../../../docs/adr/0005-flutter-for-the-android-mvp.md) gesetzt; die technischen Leitplanken stehen in [Ticket 07](../../saldovo-mvp/issues/07-architecture-testing.md). Die frühere Research [Ticket 22](../../saldovo-mvp/research/22-build-resources-vps.md), [Ticket 23](../../saldovo-mvp/research/23-vps-upgrade-scenario.md) und [Ticket 24](../../saldovo-mvp/research/24-e2e-tests-on-vps.md) wird nicht wiederholt; geprüft werden die **Flutter-Entwicklungsperspektive** und der Delta **160 GB statt 80 GB**.
- **Methode:** Read-only-Ist-Messung der aktuellen VPS am 22.12.2026 (Shell, `/proc`, `du`, Tool-Präsenz) plus Primärquellen (offizielle Flutter-/Dart-/Android-Docs, Flutter-Release-Metadaten, Quellcode von Flutter 3.50.2 und build_runner 2.17.2, Hetzner-Docs/Preisseiten). Projektionen und Extrapolationen sind als **(P)** markiert; eigene Messungen als **(M)**. Es gibt noch keinen Flutter-App-Code; deshalb sind alle Aussagen zur echten Saldovo-Suite und zu `build_runner` Projektionen, bis der Messplan (§9) sie ersetzt.
- **Abgrenzung:** Kein erneuter Stack-Vergleich (Flutter bleibt), keine App-Implementierung, keine Server-Migration, keine Commits/Branches/PRs. E2E/Emulator auf dem VPS bleibt laut [Ticket 24](../../saldovo-mvp/research/24-e2e-tests-on-vps.md) ohne KVM unpraktikabel und wird hier nur als Grenze benannt.

---

## 1. Kurzfazit und Empfehlung

**Das Upgrade lohnt sich für die tägliche Flutter-Entwicklung deutlich — aber nicht wegen der 160 GB und nur bedingt wegen x86_64 allein. Der größte Hebel ist 8 GB RAM plus 4 vCPU; x86_64 ist der Gatekeeper für optionale Android-Builds und first-class Tooling, kein Blocker für `pub get`/`analyze`/`test`. 160 GB sind für die Flutter-Entwicklung überdimensioniert.**

### 1.1 Die kurze Antwort

> Wie sehr lohnt sich ein Upgrade des aktuellen VPS (ARM64, 2 vCPU, 4 GB RAM, 40 GB SSD) auf x86_64 mit 4 vCPU, 8 GB RAM und 160 GB SSD im Hinblick auf die Entwicklung der Saldovo-Flutter-App?

**Für Code + Host-Tests lohnt es sich als Komfort- und Robustheits-Upgrade (moderat bis deutlich), aber nicht als harte Notwendigkeit heute.** Flutter `pub get`, `analyze` und `test` laufen bereits auf der aktuellen ARM64-VPS mit Tuning ([Q1]); es gibt keinen ARM64-Blocker für den täglichen Code+Test-Loop. Der reale Engpass ist **RAM-/Swap-Druck auf 4 GB**, sobald Editor-/Sprachdienst, Agent, Codegen (`build_runner`) und Tests parallel oder mit einer echten Suite laufen. 8 GB beenden den „eine schwere Sache zur Zeit“-Modus; 4 vCPU verdoppeln die Default-Test-Parallelität (2 statt 1) und ermöglichen `-j 4`.

**x86_64 ist für Flutter-Code+Tests kein neuer Fähigkeitsgewinn, aber es macht die Toolchain offiziell und verlässlich** (offizielles Linux-Archiv ist x86_64-only; auf ARM64 wird der Quellbaum/Snap-Workaround benutzt) **und öffnet die optionale Android-Build-Pipeline auf dem VPS** (`aapt2`, `zipalign`, `adb`, NDK/CMake, APK-Build, Manifest-Check). Das ist nur relevant, wenn Builds auf dem VPS gewünscht sind; laut ADR 0005 bleiben Builds standardmäßig lokal.

**160 GB sind kein Hebel für die Flutter-App-Entwicklung.** 80 GB reichen für Code+Tests und sogar für optionale Android-Builds mit Reserve ([Q2]); 160 GB bringt nur mehr Disk-Headroom (mehrere SDK-/NDK-Versionen, Docker, Artefakte). Beim Hetzner-Listenpreis ist der 4C/8GB/160GB-Tarif (CPX32, 30,49 €/Monat) **21,50 €/Monat teurer** als der 4C/8GB/80GB-Tarif (CX33, 8,99 €/Monat) — für Flutter-Entwicklung nicht gerechtfertigt ([Q19], [Q20]).

### 1.2 Empfehlung in einem Satz

**Auf x86_64, 4 vCPU, 8 GB RAM, 80 GB SSD upgraden (CX33-Klasse, 8,99 €/Monat Listenpreis), 4 GB Swap (8 GB bei weiterhin schwerem Agent/Monitoring), CLI-only; 160 GB nur nehmen, wenn der Tarif ohnehin günstiger/besser ist oder der gemessene Disk-Bedarf es später verlangt.** Falls 160 GB gewünscht sind: nicht CPX32 für 30,49 €, sondern z. B. CX43 (8 vCPU/16 GB/160 GB, 16,49 €) als Preis-Leistungs-Vergleich prüfen — für Flutter-Code+Tests ist das aber Overkill ([Q19]).

### 1.3 Was das Upgrade löst — und was nicht

| Achse | Für Flutter-Entwicklung | Verdikt |
|---|---|---|
| **x86_64** | Offizielles Flutter-Archiv, native Android-Tools, optionale Builds; für Host-Tests nicht nötig | **Gatekeeper für Builds**, Komfort für Toolchain |
| **4 vCPU** | Default `flutter test` 1 → 2 Worker; `-j 4` möglich; Builds schneller; weniger Swap-Stalls | **Komfort + Speed**, kein Blocker |
| **8 GB RAM** | Codegen + Analyse + Agent + Tests passen parallel; kein Swap-Thrashing | **Größter täglicher Hebel** |
| **160 GB Disk** | 80 GB reichen für Code+Tests und Builds; 160 GB = Reserve | **Überdimensioniert für Flutter allein** |
| **E2E/Emulator** | Bleibt ohne KVM/`/dev/kvm` unpraktikabel; Hetzner Cloud bietet kein Nested Virtualization | **Wird durch Upgrade nicht gelöst** ([Q3], [Q21]) |

---

## 2. Ist-Zustand vs. Zielprofil

### 2.1 Ist-Zustand (gemessen am 22.12.2026, read-only) (M)

| Merkmal | Wert | Quelle |
|---|---|---|
| Host / OS | Debian GNU/Linux 13 (trixie), Kernel `6.12.63+deb13-arm64` | `uname -a`, `/etc/os-release` |
| Architektur | **aarch64** (ARM64) | `uname -m` |
| CPU | **2 vCPU**, ARM Neoverse-N1, 1 Thread/Core | `nproc`, `lscpu` |
| RAM | **3,7 GiB total**, **1,9 GiB used**, **1,8 GiB available**, 1,9 GiB buff/cache | `free -h` |
| Swap | **4,0 GiB total**, **1,4 GiB belegt**, 2,6 GiB frei (`/swapfile`) | `free -h`, `/proc/swaps` |
| Disk | **38 GB total**, **21 GB belegt**, **16 GB frei** (58 %) | `df -h /` |
| Disk-Top-Posten | `~/.local/share/docker` 7,2 GB (`.local` gesamt 7,8 GB), `.nvm` 2,1 GB, `/usr` 1,9 GB, `.cache` 710 MB, `data` 543 MB, `.openclaw` 486 MB, Repo 20 MB | `du -sh` (lesend) |
| Flutter/Dart | **nicht installiert** (`flutter`, `dart` nicht gefunden) | `command -v` |
| Android/JDK | Java, javac, adb, gradle, sdkmanager **nicht installiert**; `ANDROID_HOME` leer | `command -v`, Env |
| Compiler/Tools | kein clang/gcc/cmake/make; **`unzip` fehlt**; git vorhanden; Node **v24.16.0**, npm **12.2.3** | `command -v`, `node --version` |
| KVM | `/dev/kvm` fehlt; kein `vmx`/`svm`; `systemd-detect-virt` = `kvm` | `ls`, `/proc/cpuinfo` |
| Repo | nur Planung/Docs; **kein Flutter-App-Code**, kein `pubspec.yaml`, kein `lib/` | Repo-Inspektion |
| Flutter-Referenzmessung | Ticket 22 (9.12.2026): Flutter **3.50.2**, Dart **3.14.2** per Git-Clone auf dieser ARM64-VPS; Toolchain danach entfernt | [Q1] §2/§4 |

**Aktueller Stable-Stand (22.12.2026):** Flutter **3.50.4** (Dart **3.14.4**, Release 21.12.2026); Linux-Archiv weiterhin nur `x64` ([Q6]). Ticket 22/23 messen mit 3.50.2; für reproduzierbare Vergleiche wird die Flutter-Version gepinnt (Ticket 07 nennt FVM/Version-File) ([Q4]).

**Wichtig:** Die 21 GB Belegung stammen überwiegend aus Agent-/Docker-/NVM-Umgebung, nicht aus App-Code. Ein Umstieg jetzt ist günstiger als später, weil weder Flutter-/Android-Toolchain noch App-Daten migriert werden müssen; die ops-Umgebung (Docker-Images, Agent, Monitoring) muss aber neu aufgesetzt oder übertragen werden.

### 2.2 Zielprofil und Delta

| Dimension | Ist (ARM64, 2C/4GB/40GB) | Ziel (x86_64, 4C/8GB/160GB) | Empfohlene Variante |
|---|---|---|---|
| Architektur | aarch64; offizielles Flutter-Archiv fehlt | x86_64; offizielles Flutter-Archiv + Android-Tools | **x86_64** |
| CPU | 2 vCPU | 4 vCPU | **4 vCPU** |
| RAM | 3,7 GiB, 1,4–2,7 GiB Swap belegt | 8 GiB, ca. 5,5–6 GiB frei bei gleicher Idle-Last (P) | **8 GB** |
| Disk | 38 GB, 16 GB frei | 160 GB | **80 GB reicht**; 160 GB optional |
| Swap | 4 GB | 4 GB (8 GB bei schwerem Agent/Builds) | **4–8 GB** |
| Android-Toolchain | nicht möglich (x86-64-Binaries) | möglich, aber optional | nur bei Build-Wunsch |
| E2E/Emulator | nicht möglich (ARM64 + kein KVM) | weiterhin nicht praktikabel (kein KVM) | lokal am physischen Gerät |

---

## 3. Delta-Analyse der Achsen

### 3.1 x86_64-Umstieg: Was wird möglich oder verlässlich?

| Flutter-/Android-Workflow | Auf aktueller ARM64-VPS | Auf x86_64 | Bewertung für Flutter-App-Entwicklung |
|---|---|---|---|
| Offizielles Flutter-SDK installieren/upgraden | Nur Git-Clone/Snap-Workaround; das offizielle `flutter_linux_*-stable.tar.xz` ist x86_64-only ([Q1], [Q6], [Q7]) | Offizielles Archiv, Standardpfad, dokumentierte Voraussetzungen | **First-class Setup**, weniger Update-/Tooling-Überraschungen |
| `flutter pub get` | läuft mit Flutter/Dart-SDK; gemessen 0,7 s / 86 MiB warm im Wegwerfprojekt ([Q1]) | läuft; kaum Unterschied | **Kein neuer Workflow** |
| `flutter analyze` | läuft auf ARM64; gemessen 20,0 s / 993 MiB ([Q1]) | läuft; offiziell identisch | **Kein neuer Workflow**, nur Komfort/CPU |
| `flutter test` (Unit/Widget) | läuft nativ mit ARM64-`flutter_tester`/`impellerc`; gemessen 13–15 s / ~0,9 GB ([Q1]) | läuft; Standard | **Kein neuer Workflow** |
| Host-SQLite/Krypto (`drift`/`sqlite3`, `cryptography`) | läuft echt; prebuilt `libsqlite3.so` für Linux aarch64; SQLite 3.54.1, FTS5=1 ([Q1] §4.3/§4.4) | läuft; x86_64-prebuilt verfügbar | **Kein Fidelity-Gewinn** durch Architektur |
| `build_runner` (freezed, drift_dev, riverpod_generator, go_router_builder) | läuft mit Dart-SDK; **nicht gemessen** | läuft; **nicht gemessen** | Codegen ist architekturunabhängig; RAM/CPU zählen |
| `flutter build apk` / Android-Build | **praktisch blockiert**: Build-Tools/Platform-Tools/NDK/CMake stabile Linux-Hosts sind x86_64-only; auf ARM64 `Exec format error` bzw. kein NDK-Host ([Q2] §3.1/§5.2) | **möglich**: `aapt2`, `zipalign`, `adb`, NDK 28.2 + CMake 3.22.1 laufen nativ; Ziel-ABI bleibt `arm64-v8a` ([Q2] §5.2/§5.6) | **Echte neue Fähigkeit** — aber optional, nicht für Code+Tests nötig |
| Release-Manifest-Check (`aapt dump permissions`) | blockiert, weil `aapt2` fehlt | möglich, wenn Android SDK installiert | ermöglicht `tool/ci.sh full` auf dem VPS (Ticket 07) ([Q4]) |
| `adb`/Gerät | x86_64-Binary inkompatibel; VPS hat kein USB-Gerät | Binary läuft, Gerät weiterhin lokal/per WLAN-ADB fragil | **Kein E2E-Gewinn** |
| `hermesc` | x86-64-only, auf ARM64 `Exec format error` ([Q1] §5.5) | läuft | **RN-spezifisch, für Flutter irrelevant** |

**Fazit x86_64:** Für pure Flutter-Code+Host-Tests ist der Umstieg **Komfort und Risikoreduktion**, kein neuer Funktionsumfang. Für Android-Builds/Release-Checks auf dem VPS ist x86_64 der **notwendige Gatekeeper**. Das Ziel-ABI der App bleibt ARM64; der x86_64-Host ist der normale Build-Host, kein Widerspruch ([Q2] §3.1).

**Wichtige Einschränkung — kein In-Place-Umstieg:** Hetzner Cloud erlaubt „Rescale“ nur zwischen Plänen derselben Architektur; Backups/Snapshots sind ebenfalls architekturgebunden ([Q21]). ARM64 → x86_64 erfordert eine **neue VM, Daten-/Config-Migration und Neuinstallation der Toolchains**; die alte VM sollte bis zur Verifikation parallel laufen (kurzzeitiger Migrations-Fallback). Laut Ticket 23 ist „beides“ dauerhaft unnötige Kosten, als Übergang aber sinnvoll ([Q2] §7.3).

### 3.2 CPU/RAM: 2C/4GB → 4C/8GB

#### Gemessene Basis (Ticket 22, Flutter 3.50.2, Wegwerfprojekt mit 5 Tests) (M)

| Workflow | Wall | Peak RSS | Einordnung auf 2C/4GB |
|---|---:|---:|---|
| `flutter pub get` (warm) | 0,7 s | 86 MiB | unkritisch |
| `flutter analyze` | 20,0 s | 993 MiB | knapp, weil Idle-Agent 2,1–2,4 GiB belegte |
| `flutter test --concurrency=1` | 13,3–15,3 s | 894–900 MiB | empfohlen; nur ein schwerer Lauf |
| `flutter test` nur Unit, `--no-test-assets` | 9,2–9,4 s | 830–840 MiB | schnellste Schleife |
| `flutter test` erster Widget-Lauf | 19,1 s | 1.129 MiB | Shader-/Impeller-Build |
| `drift` SQLite in-memory | 3,9 s | 411 MiB | Host-Test ohne Android SDK |
| Argon2id 64 MiB/t=3 | 1,46 s | — | pure Dart, Host-Test |

Quelle: [Q1] §4.2. In denselben Messungen fiel `MemAvailable` unter Agent-Last auf **578–735 MiB**; das ist kein dedizierter Testhost ([Q1] §2/§7.5).

#### Was 4C/8GB konkret ändert

- **Test-Parallelität:** `flutter test` nutzt per Default `max(1, Platform.numberOfProcessors ~/ 2)` Testprozesse ([Q11], [Q12]). Auf 2 vCPU = **1**, auf 4 vCPU = **2**; mit `-j 4` sind bis zu 4 Prozesse möglich (bei Unit-Tests sinnvoll, bei schweren Widget-/Golden-Tests eher `-j 2`). Projektion: **1,5–3× schnellere Suite** auf einem realen, dateibasiert parallelisierbaren Testbestand; der Default verdoppelt sich bereits von 1 auf 2 ([Q2] §4.2) (P).
- **RAM-Komfort:** Auf 8 GB bleiben bei gleicher Idle-Last ca. **5,5–6 GiB frei** statt 1,3–1,8 GiB; kein Swap im Normalbetrieb ([Q2] §4.5, [Q3]). Damit passen **Editor/Sprachdienst + Agent + `flutter test -j 4` + Codegen** gleichzeitig in den Speicher, ohne dass `MemAvailable` kollabiert (P; konkrete Budgets §5.1).
- **Codegen (`build_runner`):** `build_runner` kompiliert Build-Scripts (AOT, wenn möglich) und nutzt den Dart Analyzer; die Auflösung ist in der Quelle überwiegend auf `Pool(1)` begrenzt — ein großer Teil ist seriell und skaliert **nicht linear** mit 4 Kernen ([Q15] `resolvers_impl.dart`, `analysis_driver_model.dart`) (P). RAM-seitig ist `build_runner` der wahrscheinlichste neue Engpass auf 4 GB, sobald freezed + drift_dev + riverpod_generator + go_router_builder + custom_lint aktiv sind; 8 GB entschärfen das (P, **nicht gemessen**).
- **Editor/Sprachdienst/Agent:** VS Code Remote betreibt VS Code Server und Erweiterungen (inkl. Dart/Flutter-Extension → Dart Analysis Server) auf der Remote-Maschine ([Q18]). Der Analyzer-Cache liegt in `~/.dartServer` ([Q17]) (auf der Ist-VPS bereits 101 MB vorhanden, obwohl Flutter fehlt (M)). Ein echter Saldovo-Workspace mit Analyzer + Agent ist auf 4 GB nur sequenziell sicher; 8 GB macht den Alltag komfortabel (P).
- **`flutter analyze` vs. IDE-Analyzer:** Beide starten eigene Analyzer-Prozesse; parallel verdoppeln sie grob CPU/RAM. Auf 8 GB möglich, aber für Durchsatz/Feedback bleibt **sequenziell häufig schneller** ([Q2] §4.3); `flutter analyze` sollte nicht gleichzeitig mit Tests/Builds laufen, wenn Latenz zählt.
- **Android-Builds (optional):** 4C/8GB reichen laut Ticket 23 für einen Release-Build zur Zeit mit einem ABI (`arm64`), 4 GB Swap und 80 GB Disk; Projektion **4–7 min kalt, 20–60 s inkrementell, Peak 3,5–4,5 GB** ([Q2] §5.3). Auf 2C/4GB ist das nicht realistisch; 4C/8GB macht es möglich, nicht kostenlos.
- **Was CPU nicht beschleunigt:** `flutter pub get` ist überwiegend Netzwerk/IO; `dart format` und große Teile von `build_runner` sind seriell/analyzer-limitiert; `flutter analyze` skaliert begrenzt. Der 4C-Nutzen liegt primär in Tests, Builds und Reaktionsfähigkeit unter Agent/Editor.

**Shared vCPU:** CX/CPX/CAX sind Shared-Resource-Pläne; CPU wird unter Nachbarn verteilt mit Baseline und Burst ([Q21]). CX-Pläne können Intel oder AMD sein, vom Anbieter nach Verfügbarkeit zugewiesen ([Q21]). Zeiten können um 20–50 % streuen; Mehrfachmessung/Median einplanen ([Q2] §3.2/§9.5). Dedizierte CPU (CCX) ist teurer und für Flutter-Code+Tests nicht nötig.

### 3.3 Disk: 40 GB → 160 GB (der eigentliche Delta-Fall)

#### Disk-Budget für Flutter (Projektion, basierend auf Messungen aus Ticket 22/23)

| Posten | Größe | Beleg/Annahme |
|---|---:|---|
| Flutter SDK (x86_64, offizielles Archiv) | **1,52 GB Download**; entpackt ca. **3–4 GB** (P) | 3.50.2: 1.520.225.096 Bytes; 3.50.4: 1.523.115.192 Bytes ([Q6]); Ticket 23 §4.2/§8.4. Auf ARM64-Git-Clone gemessen: 1,2 GB ([Q1] §4.2) — daher Bandbreite 1,2–4 GB. |
| Pub-Cache (`$HOME/.pub-cache`) | **0,25–1 GB** | 246 MB für 3 Pakete gemessen ([Q1]); echte Saldovo-Paketliste 0,5–1 GB (P) ([Q2] §4.2). |
| Projekt + `.dart_tool` + `build/` + `.dart_server`-Cache | **0,5–1 GB** (Code+Tests); **1–2 GB** mit Android-Build | Ticket 23 §4.2/§5.5; `build_runner` nutzt `.dart_tool/build` für interne Artefakte ([Q15]); Analyzer-Cache `~/.dartServer` ([Q17]). |
| FVM / gepinnte Flutter-Version(en) | **+1,5–4 GB pro zusätzlicher SDK-Version** (P) | Ticket 07 pinnt die Flutter-Version ([Q4]); jede zusätzliche Version ist ein weiteres SDK. |
| **Summe Code+Tests (ohne Android SDK)** | **ca. 4–6 GB** | Ticket 23 §4.2: ca. 5–6 GB; Ticket 22 gemessen ~1,5 GB für Mini-Setup. |
| Android SDK minimal (platform-tools, build-tools, platform) | ca. 0,5 GB | Ticket 23 §5.5; x86_64-Binaries. |
| NDK 28.2 + CMake 3.22.1 | ca. 2,5–3,7 GB | Flutter 3.50.2 provisioniert NDK/CMake auch ohne App-C++ ([Q2] §5.2); NDK-Download 722 MB. |
| JDK 17 + Gradle/Maven-Caches | ca. 3–4 GB | Ticket 23 §5.5. |
| Projekt/Build-Artefakte (Android) | ca. 1–2 GB | Ticket 23 §5.5. |
| **Summe Toolchain+Build (inkl. Flutter/Projekt)** | **ca. 10–13 GB** | Ticket 23 §5.5 (ohne Swap/OS); mit Pub-Cache ggf. 11–14 GB. |
| Swapfile | **4 GB** (8 GB bei Agent/Build-Parallelität) | aktuell 4,0 GB `/swapfile` belegt (M); Swap ist Disk. |

**Was das für 40/80/160 GB bedeutet (Szenario „bestehende 21 GB werden mitgenommen“; frischer Host ist kleiner):**

| Posten | 40 GB (aktuell) | 80 GB (Ticket-23-Ziel) | 160 GB (Kandidat) |
|---|---:|---:|---:|
| Bestehende Belegung (OS, Agent, Docker, NVM, Swap) (M) | 21 GB | 21 GB | 21 GB |
| Flutter Code+Tests (4–6 GB) (P) | 4–6 GB → **25–27 GB belegt, 11–13 GB frei** | 4–6 GB → **25–27 GB belegt, 53–55 GB frei** | 4–6 GB → **25–27 GB belegt, 133–135 GB frei** |
| Optional Android-Build-Toolchain (+7–10 GB zusätzlich, bzw. 10–13 GB gesamt) (P) | **32–40 GB belegt, 0–6 GB frei** → knapp/zu voll | **35–40 GB belegt, 40–45 GB frei** → komfortabel | **35–40 GB belegt, 120–125 GB frei** |
| Reserveziel (10 GB bzw. ~15 %) | verfehlt bei Builds | erfüllt | sehr großzügig erfüllt |

Quellen: aktuelle Belegung (M) §2.1; Toolchain-/Build-Budget [Q2] §5.5/§8.4; 80-GB-Empfehlung [Q2]/[Q3]. Hinweis: Ein frischer minimaler Host ohne die 7,2-GB-Docker-Last und ohne 2,1-GB-NVM spart mehrere GB; die 21 GB sind Umgebungs-, nicht App-Last.

**Bewertung 160 GB:**

- **Für Code+Tests:** klar **überdimensioniert**. Selbst mit mehreren Flutter-SDK-Versionen (FVM) und Pub-Cache bleiben auf 80 GB >35 GB frei.
- **Für optionale Android-Builds:** 80 GB reichen laut Ticket 23 (10–13 GB Toolchain+Build + OS/Reserve). 160 GB ist nur sinnvoll für **mehrere NDK-/Platform-Versionen, mehrere ABIs/Build-Varianten, große Gradle-Caches, Docker-Images, viele Worktrees/Artefakte** oder Bequemlichkeit (nicht aufräumen).
- **Für E2E/Emulator:** Ticket 24 empfiehlt 160 GB nur im Kontext eines KVM-fähigen Emulator-Hosts (System-Images + AVD-Snapshots 20–35 GB) ([Q3] §3.3/§9.2). Dieser Kontext entfällt hier: ohne KVM kein nutzbarer Emulator; 160 GB „für späteren Emulator“ ist auf dem geplanten Hetzner-Cloud-Host kein Argument ([Q3], [Q21]).
- **Kosten:** CX33 (4C/8GB/80GB) 8,99 € vs. CPX32 (4C/8GB/160GB) 30,49 € Listenpreis/Monat (exkl. USt.) — **+21,50 €/Monat für +80 GB** ([Q19], [Q20]). Das ist der schlechteste Hebel im Vergleich zu RAM/CPU/x86_64.

---

## 4. Flutter-Workflow-Matrix: aktuell vs. Upgrade

Legende: **(M)** gemessen auf aktueller VPS (Ticket 22, Wegwerfprojekt) · **(P)** Projektion/Extrapolation, nicht gemessen.

| Flutter-Workflow | ARM64, 2C/4GB (aktuell) | x86_64, 4C/8GB (Ziel) | Nutzen durch Upgrade | Neue Fähigkeit oder Komfort? |
|---|---|---|---|---|
| `flutter pub get` | läuft; 0,7 s / 86 MiB warm (M) ([Q1]) | läuft; ähnlich schnell, offizielles SDK | gering | Komfort/Setup-Standard |
| `flutter analyze` (Batch) | 20,0 s / 993 MiB (M), unter Agent-Last knapp | ca. 10–20 s (P), luftiger; parallel mit Editor/Agent möglich | mittel | Komfort/Robustheit |
| Dart Analysis Server im Editor (VS Code Remote) | läuft, konkurriert mit Agent um 1,8 GiB frei | eigener Prozess auf 8 GB unkritisch; 4C hilft Reaktionszeit | hoch im Alltag | Komfort |
| `flutter test` Default | `-j 1` (2C/2), 13–15 s / 0,9 GB (M) für 5 Tests | Default `-j 2`, `-j 4` möglich; 1,5–3× schneller bei realer Suite (P) | hoch bei wachsender Suite | Speed/Komfort; 3–4 Worker sind neue Parallelität |
| `flutter test --no-test-assets` (Unit) | 9,2–9,4 s / 830–840 MiB (M) | schneller, kein Asset-Bundle; auf 4 GB mit Tuning weiter nutzbar | mittel | Komfort |
| `dart run build_runner build` / `watch` (Codegen) | läuft; **nicht gemessen**; auf 4 GB riskant neben Analyzer/Agent (P) | komfortabel auf 8 GB; 4C hilft begrenzt (Analyzer-lastig, teils `Pool(1)`) (P) | hoch (RAM) / niedrig–mittel (CPU) | Robustheit für Pflicht-Codegen (freezed, drift, riverpod, go_router) |
| `flutter gen-l10n`, `dart format` | läuft; leicht | läuft; leicht | gering | Komfort |
| Editor/Agent + Tests parallel | nur mit Disziplin; `MemAvailable` fiel auf 578–735 MiB (M) | ca. 5,5–6 GiB frei; paralleler Betrieb realistisch (P) | **hoch** | echte neue Fähigkeit (Parallelität ohne Swap) |
| Optionale Android-Release-Builds (`flutter build apk --target-platform android-arm64`) | **blockiert** (x86-64-Tools/NDK/CMake) ([Q2]) | **möglich**; 4–7 min kalt, 20–60 s inkrementell, Peak 3,5–4,5 GB (P); 10–13 GB Disk + JDK/NDK/CMake nötig | bei Build-Wunsch hoch | **echte neue Fähigkeit** (nur mit x86_64 + Toolchain) |
| `tool/ci.sh fast` (format, analyze, Unit/Widget) | läuft mit Tuning ([Q4], [Q1]) | komfortabel, schneller | mittel | Speed/Komfort |
| `tool/ci.sh full` (APK-Build + Manifest-Check) | nicht auf VPS möglich (kein aapt2/x86) | möglich, wenn Android SDK installiert | optional | neue Fähigkeit (optional) |
| `integration_test`/E2E/Emulator | nicht praktikabel (ARM64 + kein KVM) | **weiterhin nicht praktikabel** (kein KVM bei Hetzner Cloud) | keiner | **Grenze bleibt** ([Q3], [Q21]) |

---

## 5. Konkrete Budgets, Engpässe und Tuning

### 5.1 RAM-Budget (Projektion auf 8 GB)

| Posten | Bedarf | Quelle/Hinweis |
|---|---:|---|
| OS + SSH + Systemdienste | 0,4–0,8 GB | typisch Debian minimal; aktuelle Idle-Belegung 1,9 GiB inkl. Agent/Docker (M) |
| Agent/Monitoring/OpenCode/Paseo | 1–1,5 GB | Ist-Messung: Top-Prozesse `opencode.exe` ~579 MB RSS, Paseo Daemon ~402 MB, dockerd ~102 MB u. a. (M); Idle 1,9 GiB used |
| Dart Analysis Server / VS Code Remote | 0,5–1,5 GB (P) | ein Analyzer pro Workspace; `flutter analyze` ist Batch und separat |
| `flutter test -j 4` (4 Testprozesse + Runner) | ca. 1,5–3 GB (P) | Ticket 23 §4.2: 1,5–2,5 GB; aus gemessen ~0,2–0,5 GB/Prozess und 0,9 GB Basis; 3 GB als konservative Reserve |
| `build_runner build/watch` | 1–2 GB (P) | nicht gemessen; Analyzer + Build-Script + Builder-Isolate |
| Android-Release-Build (optional) | 3,5–4,5 GB Peak (P) | Ticket 23 §5.3, Gradle `-Xmx3g` |
| **Code+Tests parallel (Editor + Agent + Test -j4)** | **ca. 4–6 GB** (P) | passt auf 8 GB mit 2–4 GB Reserve; auf 4 GB nicht |
| **Build + Editor + Agent** | **ca. 6–7,5 GB** (P) | auf 8 GB knapp, aber mit einem Build zur Zeit und 4 GB Swap machbar; Build/Agent besser serialisieren |

**Auf 4 GB (aktuell):** 1,9 GiB used (M) → ~1,8 GiB available; ein `flutter analyze`/`test` mit 0,9–1,1 GB Peak lässt nur 0,7–0,9 GiB Reserve und drückt ins Swap; `build_runner` + Analyzer + Agent gleichzeitig ist nicht sicher. **Auf 8 GB:** größter praktischer Unterschied ist nicht „mehr Rohleistung“, sondern **kein Single-Task-Zwang und kein Swap-Thrashing**.

### 5.2 Tuning für den Flutter-Code+Test-Betrieb

```bash
# Basis (Debian 13; kein Android SDK für Code+Tests nötig)
sudo apt-get update
sudo apt-get install -y curl git unzip xz-utils zip libglu1-mesa

# Flutter x86_64 (Version pinnen, z. B. per FVM oder festes Archiv)
export PATH="$HOME/develop/flutter/bin:$PATH"
flutter config --no-analytics
flutter config --no-enable-ios --no-enable-web --no-enable-linux \
  --no-enable-windows --no-enable-macos
flutter --version
flutter doctor -v          # Android-Toolchain fehlt -> für Code+Tests ok

cd <saldovo-flutter>
flutter pub get
flutter analyze
flutter test --concurrency=2          # Default auf 4C; für leichte Unit-Suite auf -j 4 erhöhen
flutter test --concurrency=1          # bei Speicherdruck/Widget-Schwermasse
flutter test --concurrency=1 --no-test-assets test/unit/
dart format --set-exit-if-changed .

# Codegen (freezed/drift/riverpod/go_router)
dart run build_runner build
dart run build_runner watch           # im Dev-Loop; im Hintergrund RAM beobachten
dart run build_runner build --build-filter="lib/**"   # partieller Build
dart run build_runner clean           # Build-Cache leeren
```

| Einstellung | Wirkung | Quelle |
|---|---|---|
| `flutter test -j N` / `--concurrency` | Anzahl paralleler Testprozesse; Default `max(1, CPUs ~/ 2)`; bei Integrationstests ignoriert | [Q11], [Q12] |
| `flutter test --no-test-assets` | überspringt Asset-Bundle vor Tests; für reine Unit-Tests | [Q11] |
| `flutter test test/unit/` | nur relevante Dateien | [Q2] |
| `dart run build_runner build --build-filter=...` | limitiert, welche Dateien gebaut werden; spart Zeit/RAM bei Teiländerungen | [Q15] |
| `dart run build_runner watch` | inkrementelle Rebuilds bei Dateiänderungen; dauerhafter Prozess | [Q14], [Q15] |
| `flutter analyze` sequenziell zu Tests/Builds | vermeidet doppelte Analyzer-Last | [Q2] |
| `flutter config --no-enable-*` | deaktiviert nicht benötigte Targets; kein `precache --android` in Szenario B | [Q2] |
| `PUB_CACHE` auf eigene Pfad-/Größenkontrolle | Pub-Cache liegt per Default in `~/.pub-cache`; separat haltbar | [Q16] |

**Hinweis zu build_runner 2.17.2:** Frühere Flags wie `--low-resource-mode` und `--delete-conflicting-outputs` sind in der aktuellen Quelle nur noch als versteckte Kompatibilitätsoptionen (`removedOptions`) deklariert; die dokumentierten Kommandos sind `dart run build_runner build` und `watch`, plus `--build-filter` ([Q14], [Q15]). Nicht auf alte Tuning-Flags verlassen.

### 5.3 Tuning für optionale Android-Builds (nur falls gewünscht)

Nicht Teil des Standard-Saldovo-Flutter-Workflows auf dem VPS (ADR 0005: Builds lokal) ([Q5]); Details und Quellen in [Ticket 23](../../saldovo-mvp/research/23-vps-upgrade-scenario.md) §5.4/§5.6. Die für die Entscheidung relevanten Punkte:

- Android SDK cmdline-tools/platform-tools/build-tools 36/platform 36, **JDK 17**, **NDK 28.2.13676358**, **CMake 3.22.1** ([Q2] §5.2/§8.3). Flutter provisioniert NDK/CMake auch ohne Saldovo-C++-Code (Korrektur aus Ticket 23 §5.2).
- `android/gradle.properties`: `-Xmx3g`, `MaxMetaspaceSize=768m`, `org.gradle.workers.max=4`, `kotlin.daemon.jvmargs=-Xmx1g`, Daemon-Idle-Timeout; Flutter-Template-Default `-Xmx8G -XX:MaxMetaspaceSize=4G` **nicht** übernehmen ([Q2] §5.4/§5.6).
- Nur ein ABI: `flutter build apk --release --target-platform android-arm64`; ein Build zur Zeit (`flock`), 4 GB Swap (8 GB bei parallelem Agent), 80 GB Disk ([Q2] §5.5).
- Auf 8 GB bleibt es Grenzbetrieb für Build + Agent; OOM zuerst über Heap/Worker/`--no-daemon`/`gradlew --stop` lösen, nicht über Stack oder 160 GB.

---

## 6. Grenzen und Risiken

1. **Shared vCPU, kein Performance-SLA:** CX/CPX/CAX sind shared resource plans mit Baseline/Burst; CPU-Typ kann variieren ([Q21]). Zeiten sind Richtwerte, keine Garantie; 3 Läufe/Median im Messplan.
2. **RAM bleibt der Engpass, auch auf 8 GB:** Build (3,5–4,5 GB) + Agent + Editor + Tests gleichzeitig können 8 GB ausreizen. Regel: **ein schwerer Lauf zur Zeit** (Build, `flutter analyze`, `flutter test -j 4`, `build_runner`), 4–8 GB Swap als Netz; `vm.swappiness=10`, `vm.vfs_cache_pressure=50` ([Q2] §5.5).
3. **Migration ARM64 → x86_64 ist kein Rescale:** neue VM nötig; Snapshots/Backups nur gleiche Architektur; Hetzner erlaubt keinen Architekturwechsel per Rescale ([Q21]). Aufwand: VM provisionieren, Debian 13 + Agent/Monitoring/Docker/NVM neu aufsetzen oder Daten migrieren, Toolchains installieren, Primary IP ggf. übertragen (Hetzner Docs: alte Server löschen/neu zuweisen) ([Q21]). Kein App-Code/Flutter-Toolchain zu migrieren (M), aber ops-Umgebung (Docker 7,2 GB, Agent) schon. Kurzzeitig alte VPS parallel halten als Fallback ([Q2] §7.3).
4. **OOM/Heap/Worker-Tuning:** Flutter-Hostprozesse haben keine zentrale Heap-Option; Begrenzung über `-j`, `--no-test-assets`, `--build-filter`, keine parallelen Analyzer, Agent-Sessions begrenzen. Android-Builds über Gradle-Heap/Worker wie §5.3. Bei OOM zuerst Konfiguration/Serialisierung ändern ([Q2] §5.4).
5. **Disk kann weiter volllaufen:** `.dart_tool/build`, Gradle-Caches, NDK-/Platform-Versionen, FVM-SDK-Versionen, Docker-Images, `build/`, `.dartServer`. `flutter clean`, `dart run build_runner clean`, `./gradlew clean`, `gradle --stop`, alte SDKs/NDKs entfernen; **10 GB Reserve** einplanen ([Q2] §5.5). 80 GB ist mit diesen Regeln ausreichend; 160 GB kaschiert nur fehlende Pflege.
6. **Kosten:** Hetzner-Listenpreise (exkl. USt., Stand 22.12.2026) ([Q19], [Q20]):
   - CAX11 (aktuell, 2C/4GB/40GB ARM): **6,49 €/Monat**
   - CX33 (4C/8GB/80GB x86): **8,99 €/Monat** (+2,50 € vs. aktuell)
   - CAX21 (4C/8GB/80GB ARM): **10,99 €/Monat** — teurer als CX33 x86; kein Grund, bei ARM zu bleiben
   - CPX32 (4C/8GB/160GB x86): **30,49 €/Monat** (HEL1; NBG1 35,99 €) — **+21,50 € vs. CX33**
   - CX43 (8C/16GB/160GB x86): **16,49 €/Monat** — besseres Preis-Leistungs-Verhältnis als CPX32; für Flutter-Code+Tests überdimensioniert, aber sinnvoller, falls 160 GB/mehr Headroom gewünscht sind.
   Preise/Verfügbarkeit sind dynamisch und standortabhängig; vor Buchung prüfen. Ein 160-GB-Aufpreis von 21,50 €/Monat (258 €/Jahr) für Flutter-Entwicklung ist schwer zu rechtfertigen.
7. **E2E/Emulator bleibt außen vor:** Die aktuelle VPS hat kein `/dev/kvm`; Hetzner Cloud bietet keine nested virtualization; ohne KVM ist der Android-Emulator unbrauchbar (Boot 13–27 min, viele ANRs) ([Q3], [Q21]). Auch 4C/8GB/160GB ändern daran nichts. E2E bleibt lokal am physischen Gerät (ADR 0005/Ticket 24).
8. **Toolchain-/Android-Kosten bleiben:** Android SDK/Gradle/JDK/NDK kosten auch auf x86_64 RAM/CPU/Zeit/Disk; das Upgrade macht sie bezahlbar, nicht kostenlos ([Q2] §3.3).
9. **Reifegrad der Projektionen:** Es gibt noch keinen Saldovo-Flutter-Code; echte Testsuite, `custom_lint`/`riverpod_lint` und `build_runner` (freezed + drift + riverpod + go_router) können deutlich über dem Wegwerfprojekt aus Ticket 22 liegen. Der Messplan §9 ist Pflicht, bevor 4C/8GB/160GB final bewertet werden.
10. **Flutter-Version:** Aktuell stable 3.50.4 vs. gemessen 3.50.2; gepinnte Version (FVM/Version-File, Ticket 07) reduziert Reproduktions-/Golden-Risiken und kostet zusätzlichen Disk-Platz pro Version ([Q4], [Q6]).

---

## 7. Priorisierung der Achsen

Falls nicht alles auf einmal gekauft wird — getrennt nach Ziel:

### 7.1 Nur tägliche Flutter-Entwicklung (Code + Host-Tests)

| Rang | Achse | Warum | Neue Fähigkeit vs. Komfort |
|---:|---|---|---|
| 1 | **RAM 4 → 8 GB** | Beseitigt Swap-/OOM-Fragilität; ermöglicht Editor/Analyzer + Agent + Codegen/Tests parallel; einzige Achse, die den Alltag durchgehend entspannt | Komfort + Robustheit; Parallelität wird praktisch neu |
| 2 | **CPU 2 → 4 vCPU** | Default-Test-Worker 1→2, `-j 4` möglich; 1,5–3× bei suite-lastiger Arbeit (P); 4C hilft auch Agent/Editor | Speed; 3–4 parallele Testprozesse neu |
| 3 | **x86_64** | Offizielles Flutter-SDK, weniger Workaround-Risiko; **kein** Blocker für Host-Tests (ARM64 läuft nachweislich) | Setup-Komfort; für Builds Gatekeeper |
| 4 | **Disk 40 → 160 GB** | 80 GB reicht für Code+Tests + Reserve; 160 GB nur Headroom. 40 → 80 GB ist sinnvoll gegen Volllaufen, 80 → 160 GB nicht | Reserve, keine neue Fähigkeit |

### 7.2 Wenn optionale Android-Builds auf dem VPS dazukommen

| Rang | Achse | Warum |
|---:|---|---|
| 1 | **x86_64** | Ohne x86_64 keine x86-64-Android-Tools/NDK/CMake → Builds blockiert |
| 2 | **RAM 8 GB** | Build-Peak 3,5–4,5 GB + OS/Agent; 4 GB reicht nicht |
| 3 | **CPU 4 vCPU** | Kalt/inkrementell 1,5–2× schneller; 4 Worker |
| 4 | **Disk 80 GB** | Toolchain+Build 10–13 GB + OS/Reserve; 160 GB nur für viele Versionen/Artefakte |

**Reicht 2C/4GB weiterhin für Code+Tests mit Tuning?** **Ja — für die heutige Situation und mit strikter Disziplin** (`flutter test --concurrency=1`, `--no-test-assets`, sequenzielle schwere Läufe, Agent/Monitoring anhalten, 4 GB Swap) ([Q1]). Es ist aber ein **Single-Task-Host mit knappem RAM**; sobald die echte Suite, Codegen und paralleler Editor/Agent dazukommen, ist 8 GB der sinnvolle nächste Schritt. **Für Android-Builds reicht 2C/4GB nicht** und ARM64 blockiert sie ohnehin. Die Empfehlung ist daher: **Upgrade auf x86_64/4C/8GB/80GB ist für die Flutter-Entwicklung empfohlen, aber nicht erst heute zwingend; wenn Budget nur für eine Änderung ist, zuerst RAM/CPU-Komfort (4C/8GB), x86_64 bei Build-Wunsch; 160 GB zuletzt.**

---

## 8. Empfehlung

### 8.1 Klare Empfehlung

**Ja zum Upgrade auf x86_64, 4 vCPU, 8 GB RAM, aber mit 80 GB SSD statt 160 GB — sofern der Aufwand der Neu-VM vertretbar ist.** Der Nutzen für die tägliche Flutter-Entwicklung ist **moderat bis hoch** (RAM/CPU-Komfort, erste echte Parallelität, kein Swap-Thrashing, optionale Android-Builds und offizielles SDK); die **160-GB-Achse** bringt für die Flutter-App-Entwicklung **kaum Mehrwert** und kostet bei Hetzner im 4C/8GB-Profil unverhältnismäßig viel (+21,50 €/Monat). Wenn 160 GB gewünscht sind, ist CX43 (8C/16GB/160GB, 16,49 €) das bessere Angebot als CPX32 — aber auch das ist für Code+Tests mehr als nötig.

### 8.2 Mindest- und Zielkonfiguration

| Komponente | Mindestkonfiguration (empfohlen) | Komfort/optional |
|---|---|---|
| Architektur | **x86_64** | — |
| CPU | **4 vCPU** (shared reicht) | 6–8 vCPU nur mit Builds/mehreren Agenten |
| RAM | **8 GB** | 16 GB nur bei parallelen Builds/mehreren Agenten (CX43) |
| Disk | **80 GB SSD**, 10 GB Reserve | 160 GB nur bei nachgewiesenem Bedarf/Preisvorteil |
| Swap | **4 GB** (8 GB bei Build + Agent) | — |
| OS | Debian 13 (trixie) | Ubuntu 24.04 LTS |
| IDE | VS Code Remote; **kein Android Studio** | — |
| Code+Tests | Flutter/Dart-SDK + `unzip` etc.; **kein Android SDK** | — |
| Optionale Builds | JDK 17, Android SDK 36, NDK 28.2, CMake 3.22.1 (nur bei Bedarf) | Android SDK auf VPS vermeiden, wenn lokal gebaut wird |
| E2E | lokal am physischen Gerät | kein VPS-Emulator (kein KVM) |

**Toolchain-Pins (Vorschlag, an Ticket 22/23 ausgerichtet):** Flutter stable **3.50.2** (gemessene Basis) oder aktuelles **3.50.4** mit FVM gepinnt ([Q4], [Q6]); Dart entsprechend 3.14.2/3.14.4; bei Builds JDK 17, Android Platform 36, Build-Tools 36.0.0, NDK 28.2.13676358, CMake 3.22.1 ([Q2] §8.3). `sqlite3`/`drift` und `cryptography` bleiben host-testbar; `sqlite3` liefert prebuilt Linux-Binaries ([Q1]).

### 8.3 Migrationshinweise (Planung, nicht Umsetzung)

- Neue x86_64-VM in derselben Region/Projekt anlegen; **nicht** versuchen, die ARM64-VM zu rescalen oder ein ARM64-Snapshot auf x86_64 zu spielen ([Q21]).
- Daten/Configs getrennt migrieren (Repo, Docs, `.scratch`, Agent-/SSH-Konfiguration, ggf. Docker-Volumes); Toolchains auf x86_64 neu installieren. Docker-Images müssen x86_64-kompatibel neu gebaut/gezogen werden.
- Alte VM erst nach Verifikation löschen; Primary IP ggf. erst nach Lösen vom alten Server auf die neue VM umziehen (Hetzner FAQ) ([Q21]).
- Danach §9-Messplan auf der echten App ausführen; 160 GB erst nachrüsten, wenn `df`/Wachstum es belegen.

---

## 9. Messplan für die echte Flutter-Suite (sobald App-Code existiert)

Ziel: Die Projektionen durch echte Zahlen auf der gepinnten Saldovo-Flutter-Suite ersetzen; Entscheidung über 4C/8GB/160GB und Tuning datenbasiert treffen. Kein Produktcode; läuft auf Wegwerf- oder echter App-Suite, auf **Baseline (ARM64 2C/4GB)** und **Kandidat (x86_64 4C/8GB)** mit derselben Flutter-/Dart-Version und ohne parallel laufende Builds.

### 9.1 Vorbereitung

1. Beide Hosts mit gepinnter Flutter-Version (FVM) und identischem `pubspec.lock`; `flutter --version`, `flutter doctor -v` festhalten.
2. Auf dem Kandidaten: `free -h`, `df -h /`, `nproc`, `uname -m`, `/proc/swaps` vor jedem Lauf; Agent/Monitoring einmal **an** (realistisch) und einmal **aus** (dediziert) messen.
3. Metriken: Wall-Zeit (`/usr/bin/time -v` plus Prozessbaum-Sampler für `MemAvailable`, Swap, RSS; 0,5 s-Intervall), Disk-Delta (`df -h /`, `du -sh`), Exit-Code/OOM. 3 Läufe, Median; Kaltlauf (Cache leeren) separat ausweisen.
4. Codegen real ausführen (freezed/drift_dev/riverpod_generator/go_router_builder) sowie `custom_lint`/`riverpod_lint` in `flutter analyze` aktivieren, sobald das App-Skelett steht.

### 9.2 Messungen

```bash
cd <saldovo-flutter>

# Baseline-Loop
/usr/bin/time -v flutter pub get
/usr/bin/time -v flutter analyze
/usr/bin/time -v flutter test -j 1
/usr/bin/time -v flutter test -j 2        # auf 2C ggf. langsam, auf 4C Default
/usr/bin/time -v flutter test -j 4        # auf 4C: Parallelitätsgewinn messen
/usr/bin/time -v flutter test -j 1 --no-test-assets test/unit/
/usr/bin/time -v dart run build_runner clean
/usr/bin/time -v dart run build_runner build
/usr/bin/time -v dart run build_runner build   # inkrementell/warm
# watch-Modus 2–5 min laufen lassen und RSS/MemAvailable messen
# paralleler Alltagstest: Editor(Sprachdienst) + Agent + `flutter test -j 4`
# bzw. `build_runner watch` + `flutter test -j 2`; MemAvailable min/Swap-Peak erfassen

# Optional nur bei Build-Ziel:
/usr/bin/time -v flutter build apk --release --target-platform android-arm64
/usr/bin/time -v flutter build apk --release --target-platform android-arm64  # warm/inkrementell
# Manifest-Check (falls Release ohne INTERNET validiert wird):
aapt dump permissions build/app/outputs/flutter-apk/app-release.apk

# Disk-Budget
du -sh ~/develop/flutter ~/.pub-cache . .dart_tool build android ~/.gradle 2>/dev/null
df -h /
```

### 9.3 Abnahmekriterien und Entscheidungsregeln

| Kriterium | Ziel/Schwelle | Konsequenz |
|---|---|---|
| Kein OOM, kein Swap-Thrash im Code+Test-Loop | `MemAvailable` min ≥ 1 GiB trotz Editor/Agent; Swap-Zuwachs < 0,5 GiB; Exit 0 | 8 GB reicht komfortabel |
| `flutter analyze` | Peak ≤ 1,5 GB, warm ≤ 30 s (P; Baseline 20 s/993 MiB am Mini-Projekt) | sonst zuerst sequenzieren/Agent begrenzen |
| `flutter test` real | Peak ≤ 2 GB, `-j 4` vs. `-j 1` ≥ 2× schneller (Median) | wenn < 1,5×: 4C bringt für Tests wenig; 4C bleibt für Builds/Agent sinnvoll |
| `build_runner` | Clean/inkrementell ohne OOM; Peak ≤ 2 GB (P); watch stabil | wenn auf 4 GB Swap > 1 GiB/OOM: 8 GB ist Pflicht |
| Optionaler Flutter-Release-Build | kalt ≤ 7 min, inkrementell ≤ 90 s, Peak ≤ 4,5 GB, 4 GB Swap | sonst Heap/Worker senken, ein ABI, ein Build; nicht Stack/Architektur wechseln |
| Disk | Code+Tests ≤ 6 GB, Build-Toolchain ≤ 14 GB zusätzlich; **≥ 10 GB frei** dauerhaft | 80 GB erfüllt; 160 GB nur wenn `df`-Trend oder mehrere SDKs/NDKs es verlangen |
| 4 GB-Baseline | wenn `flutter test -j 1`/`analyze` auf echter Suite > 2 GB Peak oder wiederholt OOM/Swap-Kollaps | 8 GB ist faktisch notwendig; sonst Upgrade = Komfort |

**Entscheidungsregel:** Wenn die echte Suite auf 2C/4GB mit `-j 1`/`--no-test-assets` und ohne parallelen Agent stabil unter 2 GB bleibt, ist das Upgrade für Code+Tests **Komfort, nicht Blocker**. Sobald Codegen/Editor/Agent parallel genutzt werden oder Android-Builds auf dem VPS gewünscht sind, ist **x86_64/4C/8GB** die richtige Zielbasis; **160 GB** wird nur bei nachweislichem Disk-Bedarf gewählt.

---

## 10. Offene Unsicherheiten und neue Fragen

- **Echte Suite-/Codegen-Werte fehlen:** RAM/Wall von `flutter analyze`, `flutter test`, `build_runner` (freezed + drift_dev + riverpod_generator + go_router_builder) und `custom_lint` auf dem realen Saldovo-Code sind unbekannt; §9 schließt die Lücke. Bis dahin bleiben 4C/8GB-Erwartungen Projektionen.
- **Build-Ziel auf VPS unentschieden:** ADR 0005 hält Builds lokal. Falls `tool/ci.sh full` (APK + Manifest-Check) auf dem VPS laufen soll, wird x86_64 + Android-Toolchain (10–13 GB Disk, JDK 17, NDK 28.2, CMake 3.22.1) Pflicht; sonst bleibt x86_64 vor allem Toolchain-Komfort.
- **Provider-/Tarifentscheidung:** Listenpreise vom 22.12.2026 (exkl. USt.) sind Momentaufnahme; Verfügbarkeit, Standortpreise und ggf. IPv4-Kosten vor Buchung prüfen. CX43 (8C/16GB/160GB, 16,49 €) ist derzeit günstiger als CPX32 (4C/8GB/160GB, 30,49 €) und sollte bei 160-GB-Wunsch verglichen werden.
- **Ops-Migration:** Wie viel der bestehenden 21 GB (Docker 7,2 GB, NVM 2,1 GB, Agent/Monitoring) muss wirklich mit? Wenn die neue VM schlanker aufgesetzt wird (ohne alte Docker-/NVM-Last), sinkt der Disk-Bedarf deutlich und 80 GB reichen noch entspannter.
- **FVM/Version-Pinning:** Ob mehrere Flutter-Versionen parallel vorgehalten werden (z. B. Stable + Upgrade-Test), bestimmt Zusatz-Disk (1,5–4 GB pro Version) und spricht eher für 160 GB oder regelmäßiges Aufräumen.
- **Einzelkern-Performance ARM vs. x86:** Neoverse-N1 (2C) vs. Hetzner shared AMD/Intel (4C) wurde nicht gebenchmarkt; die 4C-Gewinne sind aus Parallelität/Default-Concurrency abgeleitet, nicht aus Single-Core-Messungen. §9 misst auf derselben Suite.

---

## 11. Quellen

### 11.1 Primärquellen (extern)

- **[Q6]** Flutter Linux Release Metadata: <https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json> — stable 3.50.4 (Dart 3.14.4, 2026-12-21), 3.50.2 (Dart 3.14.2); Archive `stable/linux/flutter_linux_3.50.2-stable.tar.xz` (1.520.225.096 Bytes) und 3.50.4 (1.523.115.192 Bytes); `dart_sdk_arch: x64`; kein `linux-arm64`-Archiv. Größen per HTTP-HEAD am 22.12.2026 geprüft.
- **[Q7]** Flutter Docs: *Install Flutter manually* — Linux-Voraussetzungen (`curl`, `git`, `unzip`, `xz-utils`, `zip`, `libglu1-mesa`), offizielles `.tar.xz`-Archiv: <https://docs.flutter.dev/install/manual> (Stand 2026-12-21).
- **[Q8]** Flutter Docs: *Supported deployment platforms* — Flutter 3.50, Debian/Ubuntu-Ziele x64/Arm64 (Zielplattformen, nicht Host-SDK): <https://docs.flutter.dev/reference/supported-platforms>.
- **[Q9]** Flutter Docs: *flutter CLI* — `analyze`, `test`, `pub`, `gen-l10n`, `clean`, `precache`, `doctor`: <https://docs.flutter.dev/reference/flutter-cli>.
- **[Q10]** Flutter Docs: *Set up Android development* — Android SDK/Tools für Run/Build/Deploy; Emulator/VM acceleration: <https://docs.flutter.dev/platform-integration/android/setup>.
- **[Q11]** Flutter 3.50.2 Quellcode: `packages/flutter_tools/lib/src/commands/test.dart` — Optionen `--concurrency`/`-j` und `--test-assets`/`--no-test-assets`; Integrationstests ignorieren `-j`: <https://github.com/flutter/flutter/blob/3.50.2/packages/flutter_tools/lib/src/commands/test.dart>.
- **[Q12]** Dart `package:test`: `pkgs/test_core/lib/src/runner/configuration/values.dart` — `defaultConcurrency = max(1, Platform.numberOfProcessors ~/ 2)`: <https://github.com/dart-lang/test/blob/master/pkgs/test_core/lib/src/runner/configuration/values.dart>.
- **[Q13]** Flutter Docs: *Testing Flutter apps* — Unit/Widget vs. Integration (läuft auf realem Gerät/OS-Emulator): <https://docs.flutter.dev/testing/overview>.
- **[Q14]** Dart Docs: *build_runner* — `build`, `watch`, Builder, Codegen: <https://dart.dev/tools/build_runner>.
- **[Q15]** build_runner 2.17.2 (pub.dev, 16.12.2026) README/Quellcode — `.dart_tool/build`, `--build-filter`, `build`/`watch`, entfernte Kompatibilitätsoptionen (`low-resources-mode`, `delete-conflicting-outputs` in `removedOptions`), Analyzer-`Pool(1)` in `resolvers_impl.dart`/`analysis_driver_model.dart`: <https://pub.dev/packages/build_runner> und Quellarchiv `build_runner-2.17.2.tar.gz` (lokal geprüft).
- **[Q16]** Dart Docs: *Configuring pub environment variables* — `PUB_CACHE`, Default `~/.pub-cache`: <https://dart.dev/tools/pub/environment-variables>.
- **[Q17]** Dart Docs: *Troubleshoot analyzer performance* — Analyzer-Cache `~/.dartServer`, Dart Analysis Server: <https://dart.dev/tools/analyzer-performance>.
- **[Q18]** VS Code Docs: *Remote Development overview* — VS Code Server und Erweiterungen laufen auf der Remote-Maschine: <https://code.visualstudio.com/docs/remote/remote-overview>.
- **[Q19]** Hetzner Cloud: *Cost-Optimized* — CAX11 (2C/4GB/40GB, 6,49 €), CX33 (4C/8GB/80GB, 8,99 €), CAX21 (4C/8GB/80GB, 10,99 €), CX43 (8C/16GB/160GB, 16,49 €); Preise exkl. USt., Stand 22.12.2026: <https://www.hetzner.com/cloud/cost-optimized/>.
- **[Q20]** Hetzner Cloud: *Regular Performance* — CPX32 (4C/8GB/160GB, 30,49 € in HEL1 / 35,99 € in NBG1), Shared Resources: <https://www.hetzner.com/cloud/regular-performance/>.
- **[Q21]** Hetzner Cloud Docs: *FAQ* (Last change 2026-12-16) — Shared-Resource-Pläne, CPU-Typ-Wahl, Architektur-Grenzen bei Rescale/Backup/Snapshot/ISO, kein Nested Virtualization, IP-Übertragung/Server-Reinstall: <https://docs.hetzner.com/cloud/servers/faq/>; *Servers Overview* — Shared vs. Dedicated: <https://docs.hetzner.com/cloud/servers/overview/>.
- **[Q22]** Flutter 3.50.2 Android-Gradle-Plugin und Android-SDK-Metadaten (bereits in Ticket 23 belegt): `FlutterPlugin.kt` (`forceNdkDownload`), `FlutterPluginUtils.kt`, `FlutterExtension.kt` (`ndkVersion = 28.2.13676358`), Android-SDK-Repository-XML (NDK 28.2 Linux 722.261.334 Bytes, CMake 3.22.1 Linux 22.308.647 Bytes), Android Studio Install (Linux ARM nicht unterstützt): <https://github.com/flutter/flutter/blob/3.50.2/packages/flutter_tools/gradle/src/main/kotlin/FlutterPlugin.kt>, <https://dl.google.com/android/repository/repository2-3.xml>, <https://developer.android.com/studio/install>.

### 11.2 Projektinterne Quellen

- **[Q1]** [Ticket 22: Build- und Test-Ressourcen auf dem VPS](../../saldovo-mvp/research/22-build-resources-vps.md) — gemessene Flutter-Host-Workflows, ARM64-Fallstricke, Tuning, Disk.
- **[Q2]** [Ticket 23: VPS-Upgrade-Szenario x86_64/4C/8GB](../../saldovo-mvp/research/23-vps-upgrade-scenario.md) — Architektur-Blocker, CPU/RAM/Default-Parallelität, Android-Builds/NDK-Korrektur, Disk-Budget, Gradle-Tuning, Messplan.
- **[Q3]** [Ticket 24: E2E-Tests auf dem VPS](../../saldovo-mvp/research/24-e2e-tests-on-vps.md) — KVM-Gatekeeper, Hetzner Cloud kein Nested Virtualization, Emulator ohne KVM unbrauchbar, Disk 160 GB nur im KVM-Kontext.
- **[Q4]** [Ticket 07: Architektur & Teststrategie](../../saldovo-mvp/issues/07-architecture-testing.md) — Flutter-Pipeline `fast`/`full`, `build_runner` (freezed, drift, riverpod_generator, go_router_builder), `custom_lint`/`riverpod_lint`, FVM/Version-Pinning, E2E lokal.
- **[Q5]** [ADR 0005: Flutter for the local Android MVP](../../../docs/adr/0005-flutter-for-the-android-mvp.md) — Flutter gesetzt; x86_64/4C/8GB/80GB optional für Komfort/Builds; E2E lokal am Gerät.

### 11.3 Eigene Messungen (22.12.2026) (M)

| Messung | Befehl/Quelle | Ergebnis |
|---|---|---|
| Host/Architektur/OS | `uname -a`, `uname -m`, `/etc/os-release` | Debian 13 trixie, 6.12.63+deb13-arm64, aarch64 |
| CPU | `nproc`, `lscpu` | 2 vCPU, ARM Neoverse-N1 |
| RAM/Swap | `free -h`, `/proc/swaps` | 3,7 GiB total, 1,9 GiB used, 1,8 GiB available; Swap 4,0 GiB, 1,4 GiB used |
| Disk | `df -h /`, `du -sh` | 38 GB total, 21 GB used, 16 GB frei (58 %); Docker 7,2 GB, `.nvm` 2,1 GB, `/usr` 1,9 GB, `.cache` 710 MB |
| Toolchains | `command -v` | flutter/dart/java/adb/gradle/sdkmanager/clang/gcc/cmake/make/unzip fehlen; git, Node 24.16.0, npm 12.2.3, docker vorhanden |
| KVM | `/dev/kvm`, `/proc/cpuinfo`, `systemd-detect-virt` | kein `/dev/kvm`, kein vmx/svm, `kvm` |
| Repo | `git status`, Verzeichnisprüfung | nur Docs/Planung; kein Flutter-App-Code; `.scratch`, `docs`, `GLOSSARY.md` u. a. |
| Flutter-Metadaten | JSON/HEAD von `releases_linux.json` | stable 3.50.4 (Dart 3.14.4), 3.50.2 (Dart 3.14.2); Archive 1,520 GB / 1,523 GB; x64-only |
| build_runner-Quelle | Pub-Archiv 2.17.2 | `build`/`watch`, `.dart_tool/build`, `--build-filter`; `low-resources-mode`/`delete-conflicting-outputs` als entfernte Optionen deklariert |

**Hinweis:** Die Flutter-Messwerte (0,7 s/86 MiB `pub get`, 20,0 s/993 MiB `analyze`, 13–15 s/894–900 MiB `test --concurrency=1` usw.) stammen aus Ticket 22 (9.12.2026, Flutter 3.50.2) und wurden am 22.12.2026 nicht neu erhoben, weil Flutter auf der VPS nicht installiert ist. Sie sind auf der aktuellen Maschine reproduzierbar, aber ein Wegwerfprojekt (5 Tests), keine Saldovo-Suite.

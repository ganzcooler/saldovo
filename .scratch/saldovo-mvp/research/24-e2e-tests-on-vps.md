# E2E-Tests auf dem VPS: Flutter vs. React Native

- **Datum:** 9. Dezember 2026
- **Ticket:** [`24-e2e-tests-on-vps.md`](../issues/24-e2e-tests-on-vps.md)
- **Entscheidung:** [Ticket 21](../issues/21-stack-decision-react-native.md) (HITL)
- **Kontext:** Lokales Android-Kern-MVP, Android-only v1, minSdk 26, keine Telemetrie, lokale CI ohne Hosted-CI. Die aktuelle VPS ist ARM64 (2 vCPU/4 GB, CAX11-Klasse), ohne Android SDK und ohne `/dev/kvm`. Ein Upgrade auf **x86_64, 4 vCPU, 8 GB RAM** ist eine Option; E2E-Tests auf dem VPS wären ein „Game Changer“ für die Stack-Entscheidung.
- **Methode:** Primärquellen (offizielle Android-/Flutter-/Detox-/Maestro-Docs, Provider-FAQs, Kernel-/Cloud-Docs), Ist-Prüfung der aktuellen VPS (Shell), sowie klar markierte Dritt-Benchmarks. Keine App-Implementierung, keine Commits/Branches/PRs.

---

## 1. Kurzfazit & Empfehlung

### 1.1 Die kurze Antwort

**Das vorgeschlagene Upgrade auf x86_64/4 vCPU/8 GB RAM ermöglicht allein keine zuverlässigen Android-E2E-Tests auf dem VPS.** Der Gatekeeper ist nicht RAM oder CPU, sondern **KVM/`/dev/kvm`**. Ein typischer Cheap-Cloud-VPS ist selbst eine VM; ohne nested virtualization gibt es kein `/dev/kvm`, und der Android-Emulator fällt auf softwarebasierte CPU-Emulation (QEMU TCG) zurück. Das ist laut Google „not supported and very slow“ und in der Praxis unbrauchbar: Ein aktueller Emulator (API 34–36) bootet in **13–27 Minuten**, ein Tap dauert **~19 Sekunden**, ein 4-MB-APK-Install **~2 Minuten** (Benchmarks, §2.4).

**Mit KVM** ist 4 vCPU/8 GB RAM das **absolute Minimum**, nicht der Komfortfall: Der Emulator allein belegt ~3,1–3,3 GB RSS, Gradle/Kotlin/R8 je nach Stack 2,5–4 GB, dazu OS/Agent 1–2 GB. Build und Emulator müssen strikt serialisiert laufen, 4–8 GB Swap und 80 GB Disk sind Pflicht. Zuverlässig und alltagstauglich wird es ab **4 vCPU/16 GB** oder **6 vCPU/24 GB**.

**Empfehlung:**

1. **E2E bleibt vorerst auf dem starken lokalen Rechner** — mit physischem Android-Gerät (beste Wahl) oder lokalem Emulator. Das ist billiger, schneller und realitätsnäher als jeder 4C/8GB-VPS ohne KVM.
2. **Das VPS-Upgrade trotzdem erwägen, wenn Code + Tests + Builds darauf laufen sollen** (Ticket 23): x86_64 hilft Builds und Toolchains, aber es löst E2E nicht.
3. **Wenn E2E auf dem VPS ein hartes Muss ist:** KVM-fähigen Host mit 16 GB+ RAM und 160 GB Disk wählen. Konkret: **Contabo Cloud VDS S** (6C/24 GB/180 GB, ~54 €/Monat, monatlich kündbar) als bestes Preis-Leistungs-Profil; **Hetzner AX42** (8C/64 GB, ~99 €/Monat + 49 € Setup) als Hetzner-Alternative; **GCE/AWS/Azure** mit nested virtualization (~140 $/Monat) wenn Cloud-Elastizität zählt. **Nicht** Hetzner Cloud, Netcup oder Contabo VPS.
4. **Kein Stack-Grund:** Flutter vs. React Native ändert die KVM-Anforderung nicht. Flutter `integration_test` ist beim E2E-Setup etwas einfacher und robuster; RN Detox ist schwerer und flakier; Maestro ist stack-agnostisch, aber black-box. E2E ist zu ~80–90 % eine Infrastrukturfrage.

### 1.2 Was das für Ticket 21 bedeutet

- **E2E ist kein Go-Grund für React Native.** Wenn RN gewählt wird, dann wegen Team-Fit, gemeinsamer Codebasis, Hiring oder eines RN-only-Ökosystems — nicht wegen E2E.
- **Das Upgrade allein erfüllt den „Game Changer“ nicht.** Es macht die VPS x86_64-fähig, aber ohne KVM bleibt der Emulator unbrauchbar. Der Game Changer wäre ein anderer Host-Typ (KVM + 16 GB), nicht nur mehr RAM.
- **Die Stack-Entscheidung sollte E2E als Host-/CI-Frage behandeln.** Die Frage „Flutter oder RN?“ ist für E2E nachrangig; die Frage „Habe ich KVM und genug RAM?“ ist entscheidend.

### 1.3 Die fünf wichtigsten Befunde

1. **KVM ist der Gatekeeper.** Hetzner Cloud bietet nested virtualization auf keinem Cloud-Plan (CX/CPX/CAX/CCX); die FAQ sagt explizit „No, this is not possible on cloud server.“ Ein 4C/8GB-Upgrade bei Hetzner (CX33, 8,99 €/Monat) ändert daran nichts.
2. **Ohne KVM ist der Emulator 10–30× langsamer.** API 34–36 bootet in 13–27 Minuten; Tests laufen in Timeouts. API 26 bootet zwar in ~3 Minuten, ist aber instabil (ANRs) und nicht repräsentativ.
3. **4C/8GB ist mit KVM das Minimum.** Ein Emulator + Gradle + OS passen nur serialisiert; 16 GB sind die empfohlene Größe, 6C/24GB der komfortable Sweet Spot.
4. **Flutter ist der einfachere E2E-Pfad.** `integration_test` ist first-party, ein APK, In-Process-Zugriff auf DB/Krypto, Platform-Channel-Mocks; RN Detox braucht App- + Test-APK, NDK-Build und mehr Moving Parts. Maestro funktioniert für beide, ist aber black-box und langsamer.
5. **Physisches Gerät am lokalen Rechner bleibt die beste Alternative.** Kein KVM nötig, echte Hardware, schnell, einmalig 150–300 €. Remote-ADB/USB-over-IP ist für unbeaufsichtigte CI fragil.

---

## 2. KVM-/Virtualisierungs-Realität

### 2.1 Warum KVM der Gatekeeper ist

Der Android-Emulator führt ein vollständiges Android-Gastsystem in QEMU aus. Auf x86_64-Hosts kann er die Gast-CPU nur dann direkt auf der Host-CPU ausführen, wenn der Host Hardware-Virtualisierung bereitstellt — auf Linux ist das **KVM**. Ohne KVM übersetzt QEMU jede Gastinstruktion per **TCG** (Tiny Code Generator) in Host-Instruktionen. Das funktioniert prinzipiell für jede Gast-/Host-Kombination, ist aber um Größenordnungen langsamer. [Android: Configure hardware acceleration](https://developer.android.com/studio/run/emulator-acceleration), [Android Emulator Internals: CPU Acceleration](https://aospbooks.github.io/android-emulator-internal-book/05-cpu-acceleration/)

Die offiziellen Emulator-Anforderungen nennen **16 GB RAM und 16 GB Disk** für den „best experience“; ohne diese Ausstattung „might still run but not smoothly“, und Google verweist auf ein physisches Gerät. [Android: Run apps on the emulator](https://developer.android.com/studio/run/emulator#requirements)

Ein VPS ist selbst eine virtuelle Maschine. Damit der Emulator in dieser VM KVM nutzen kann, muss der Provider **nested virtualization** freischalten: die VMX-/SVM-CPU-Flags und `/dev/kvm` an den Gast durchreichen. Das ist eine separate Entscheidung des Providers und hat nichts mit dem Marketing-Begriff „KVM-VPS“ zu tun (der nur besagt, dass der Host KVM verwendet). [Linux Kernel: Running nested guests with KVM](https://docs.kernel.org/virt/kvm/x86/running-nested-guests.html)

Zusätzlich: **Googles Linux-Emulator-Binary ist x86_64-only.** Es gibt kein offizielles linux-aarch64-Emulator-Build; ein ARM64-VPS kann den Emulator daher gar nicht lokal ausführen, selbst mit KVM. [Android Emulator Container Scripts: Requirements](https://github.com/google/android-emulator-container-scripts/blob/master/README.md), [AutoMobile #18991: no linux-aarch64 emulator](https://github.com/auto-mobile-oss/auto-mobile/issues/18991)

### 2.2 Wie man KVM prüft

```bash
# 1. Gibt es das KVM-Gerät?
ls -l /dev/kvm

# 2. Reicht die CPU Virtualisierungs-Flags durch?
grep -m1 -oE 'vmx|svm' /proc/cpuinfo

# 3. Läuft der Host selbst als VM oder Container?
systemd-detect-virt

# 4. Sind KVM-Module geladen?
lsmod | grep -i kvm

# 5. Bequemer Check (Paket cpu-checker)
sudo apt-get install -y cpu-checker
sudo kvm-ok

# 6. Android-Emulator-Check
$ANDROID_HOME/emulator/emulator -accel-check
```

Interpretation:

| `/dev/kvm` | CPU-Flag | `systemd-detect-virt` | Bedeutung |
|---|---|---|---|
| vorhanden | `vmx`/`svm` | `kvm` | Volle Hardwarebeschleunigung; Emulator nutzbar. |
| fehlt | `vmx`/`svm` | `kvm` | Echte VM, aber der Provider hat Nesting aus; nur der Provider kann es freischalten. |
| fehlt | keins | `openvz`/`lxc` | Container; KVM dauerhaft unmöglich. |
| fehlt | keins | `kvm` | VM mit versteckten Flags; typisch bei oversellten Hosts. |

Quelle: [Android: emulator-acceleration](https://developer.android.com/studio/run/emulator-acceleration), [OS Installer: Does your VPS support KVM?](https://osinstaller.cloud/does-your-vps-support-kvm/)

**Ist-Zustand der aktuellen VPS (9.12.2026, gemessen):**

```
uname -m                  → aarch64
ls -l /dev/kvm            → No such file or directory
grep vmx|svm /proc/cpuinfo → kein Treffer
systemd-detect-virt       → kvm
lsmod | grep kvm          → keine Module
free -h                   → 3,7 GiB total, 1,6 GiB available, 4 GiB Swap (2,7 GiB belegt)
df -h /                   → 38 GB total, 11 GB frei
```

Die aktuelle VPS ist also **doppelt blockiert**: ARM64 (kein x86_64-Emulator-Build) und keine nested virtualization (kein `/dev/kvm`). Sie kann weder Android-x86_64-Builds noch E2E erzeugen. Das deckt sich mit Ticket 22.

### 2.3 Provider-Matrix

Stand 9. Dezember 2026. „Nested“ bedeutet: `/dev/kvm` und VMX/SVM werden an den Gast durchgereicht; der Emulator kann KVM nutzen. Die Angaben sind, wo möglich, aus Provider-Dokumentation; sonst klar als „nicht dokumentiert“ markiert.

| Provider/Profil | Nested/KVM | Beleg und Einschränkung |
|---|---|---|
| **Hetzner Cloud** (CX/CPX/CAX/CCX) | **Nein** | „No, this is not possible on cloud server.“ Gilt laut Hetzner für alle Cloud-Server; auch CCX (dedizierte vCPU) ist betroffen. [Hetzner Cloud FAQ](https://docs.hetzner.com/cloud/servers/faq/) |
| **Hetzner Dedicated** (AX/EX) | **Ja** | Bare Metal; KVM-Module laufen direkt auf der Hardware. [Hetzner Dedicated](https://www.hetzner.com/dedicated-rootserver/) |
| **Netcup VPS/Root Server** | **Nein** | SVM/AMD-V ist deaktiviert und „cannot be activated“; auch Root Server sind KVM-Gäste. [Netcup FAQ](https://www.netcup.com/en/helpcenter/documentation/server/faq) |
| **Contabo VPS** | **Nein** | „You cannot set up nested virtualization with Contabo Virtual Private Servers.“ [Contabo Help](https://help.contabo.com/en/support/solutions/articles/103000271595-can-i-setup-nested-virtualization-on-my-server-) |
| **Contabo VDS** (Cloud VDS) | **Ja** | „Nested virtualization: Supported — Proxmox VE, KVM, XenServer.“ [Contabo Max Performance VPS](https://docs.contabo.com/docs/servers-hosting/max-performance-vps/) |
| **DigitalOcean Droplets** | **Nicht offiziell garantiert** | Die Live-Migration-Doku setzt nested VMs voraus („you need to restart any nested VMs after a live migration“), aber es gibt keine offizielle Support-Zusage pro Plan. Als unbestätigt behandeln. [DigitalOcean Live Migrations](https://docs.digitalocean.com/products/droplets/details/live-migration/) |
| **OVHcloud Public Cloud** | **Eingeschränkt** | KVM kann starten, aber bei Live-Migration „may panic“; die FAQ antwortet „yes and no“. Für CI nicht verlässlich. [OVHcloud FAQ (US)](https://support.us.ovhcloud.com/hc/en-us/articles/22118850832787-Public-Cloud-FAQ), [Plori-Vergleich](https://plori.ai/blog/firecracker-host-cost-comparison) |
| **Vultr VX1** | **Ja** | „Vultr VX1 supports nested virtualization.“ Nur VX1, nicht die Regular-/High-Performance-Pläne. [Vultr Blog](https://blogs.vultr.com/cpus-workhorse-agentic-ai-infrastructure) |
| **AWS EC2** (m7i/m8i/c7i/c8i/r7i/r8i u. a.) | **Ja, opt-in** | Nested virtualization seit 2026 auf vielen virtuellen Typen; `--cpu-options NestedVirtualization=enabled`; kein Aufpreis. [AWS Docs](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/amazon-ec2-nested-virtualization.html) |
| **Google Compute Engine** | **Ja, opt-in** | Linux-KVM in der L1-VM; **nicht** auf E2, ARM, memory-optimized; AMD nur N4D. [GCE Nested Virtualization](https://cloud.google.com/compute/docs/instances/nested-virtualization/overview) |
| **Azure** | **Ja, opt-in** | Dv5/Dsv5/Dasv5/Dsv6/Dasv6/Dadsv6 u. a.; Security Type „Standard“ (nicht Trusted Launch). [Azure Dsv5](https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/general-purpose/dsv5-series), [Azure Dasv5](https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/general-purpose/dasv5-series) |
| **Scaleway Instances** | **Nicht dokumentiert** | Keine offizielle Zusage; nicht als verfügbar annehmen. [Scaleway Datasheet](https://www.scaleway.com/en/docs/instances/reference-content/instances-datasheet/) |
| **Akamai/Linode** | **Nein/nicht dokumentiert** | Keine aktuelle offizielle Zusage; Community sagt nein. [Linode Community](https://www.linode.com/community/questions/25027/kvm-not-available) |
| **Bare Metal (allgemein)** | **Ja** | Kein Nesting nötig; `/dev/kvm` ist real. |

**Wichtig für die aktuelle Situation:** Wenn die VPS bei Hetzner Cloud steht — wovon Ticket 22 mit dem CAX11-Profil ausgeht —, ist das geplante Upgrade auf x86_64/4C/8GB (CX33 oder CPX32) **kein KVM-fähiger Host**. Die Provider-Matrix ist damit der entscheidende Punkt: Nicht „mehr RAM“, sondern „anderer Host-Typ“.

### 2.4 Was ohne KVM passiert

Google dokumentiert `-accel off` explizit als „not supported and very slow“; seit Emulator 37 muss die Software-Emulation zusätzlich mit `ANDROID_I_WANT_MY_TCG=yes` freigeschaltet werden, sonst startet der Emulator gar nicht. [Android: emulator-commandline](https://developer.android.com/studio/run/emulator-commandline)

Dritt-Benchmarks (klar als solche markiert):

| Messung | Mit KVM | Ohne KVM (`-accel off` + TCG) |
|---|---:|---:|
| Kaltstart bis erster Screenshot | **50 s** (p90 50,3 s) | **13,5 min** (1 von 2 Boots; der zweite schaffte es nicht in 15 min) |
| Tap bis Screenshot | 1,04 s | **18,7 s** |
| `adb install` eines 4-MB-APK | 6,1 s | **2,1 min** |
| Runner-Minuten für einen Smoke-Test | >2 min | >14 min, wenn er bootet |

Quelle: [Mobilebox: Android emulator on CI without KVM vs a cloud phone](https://mobilebox.dev/blog/android-emulator-ci-vs-cloud-phone), 22.11.2026, GitHub-hosted Runner, API 34 `google_apis` x86_64.

Eine zweite Messreihe auf einem 4-vCPU-Host ohne KVM zeigt die API-Abhängigkeit:

| API | Boot bis `sys.boot_completed` | Ergebnis des Smoke-Tests |
|---:|---:|---|
| 25 | 125 s | 4/8 Schritte |
| 26 | 196 s | 3/8 Schritte, 1 ANR |
| 29 | 236 s | 5/8 Schritte |
| 30 | 499 s | 5/8 Schritte, 7 ANRs |
| 31 | 463 s | keine Session, 8 ANRs |
| 33 | 669 s | keine Session, 11 ANRs |
| 34 | 817 s | keine Session, 13 ANRs |
| 35 | **1039 s (~17 min)** | keine Session, 20 ANRs |
| 36 | **1641 s (~27 min)** | keine Session |

Quelle: [AutoMobile #18991, Kommentar mit API-25–37-Matrix](https://github.com/auto-mobile-oss/auto-mobile/issues/18991), 22.11.2026, 4 vCPU/2–3 GB, Emulator 37.3.10. Die ANR-Zahlen sind ein starkes Signal: Es ist nicht nur langsam, sondern auch instabil.

**Konsequenz:** Ohne KVM ist E2E für Saldovo (API 35/36, minSdk 26) **praktisch unbrauchbar**. API 26 bootet zwar in ~3 Minuten, aber die Tests laufen nicht zuverlässig durch, und ein API-26-Emulator testet nicht das Ziel-Android. Ein ARM64-Image als Fallback gibt es auf x86_64 nicht: Emulator 37 lehnt ARM-Systemimages auf x86_64-Hosts ab („System image must match the host architecture“). [AutoMobile #18991](https://github.com/auto-mobile-oss/auto-mobile/issues/18991)

### 2.5 Nested virtualization vs. Bare Metal

- **Nested** ist der Normalfall für einen VPS: Der Emulator läuft in einer L1-VM, die selbst KVM bereitstellt. Google Compute Engine nennt „10 % or greater decrease in performance“ für CPU-bound nested workloads; für einen Emulator ist das akzeptabel, aber es ist ein zusätzlicher Overhead. [GCE Nested Virtualization: Performance](https://cloud.google.com/compute/docs/instances/nested-virtualization/overview)
- **Live-Migration** kann nested VMs beeinträchtigen: DigitalOcean verlangt einen Neustart der nested VMs nach einer Migration; OVHcloud warnt vor Kernel-Panics. Für einen CI-Host, der ohnehin pro Lauf neu bootet, ist das weniger kritisch — aber es ist ein Stabilitätsrisiko. [DigitalOcean](https://docs.digitalocean.com/products/droplets/details/live-migration/), [OVHcloud FAQ](https://support.us.ovhcloud.com/hc/en-us/articles/22118850832787-Public-Cloud-FAQ)
- **Bare Metal** ist die robusteste Variante: kein Nesting, keine Live-Migration, volle CPU. Aber teurer und weniger flexibel. Für Saldovo reicht ein KVM-fähiger VDS/Cloud-VM; Bare Metal ist nur bei hoher CI-Last oder Maximalzuverlässigkeit sinnvoll.

---

## 3. Android-Emulator auf 4 vCPU / 8 GB RAM

### 3.1 Offizielle Anforderungen vs. CI-Realität

Google nennt **16 GB RAM und 16 GB Disk** als Empfehlung für den Emulator in Android Studio. Für CI ist das keine harte Untergrenze, aber eine klare Richtung: 8 GB sind **unter** der offiziellen Empfehlung. Der Emulator „might still run but not smoothly“, und Google verweist auf ein physisches Gerät. [Android: Emulator requirements](https://developer.android.com/studio/run/emulator#requirements)

In der CI-Praxis lässt sich der Emulator mit 8 GB betreiben, wenn:

- nur **ein** Emulator läuft,
- der AVD **2 GB RAM** und **2 Kerne** bekommt,
- **headless** mit Software-GPU (`-gpu swiftshader_indirect`/`swiftshader`/`swangle`) gerendert wird,
- **kein** Android Studio/IDE auf dem Host läuft,
- Build und Emulator **serialisiert** werden,
- 4–8 GB **Swap** vorhanden sind.

Das ist ein fragiler Grenzbetrieb, kein „set and forget“.

### 3.2 RAM-Budget

Die folgenden Werte sind teils gemessen, teils aus Ticket 22 extrapoliert; sie sind als Planungsbudget zu lesen, nicht als exakte Garantie.

| Posten | RAM-Bedarf | Quelle/Hinweis |
|---|---:|---|
| OS + SSH/Agent | 0,5–1,0 GB | Debian minimal, ohne IDE |
| Android-Emulator (API 35, 2-GB-AVD) | **2,5–3,3 GB** | Dritt-Benchmark: 3,12–3,29 GB Peak für API 36 x86_64 auf 4 vCPU/8 GB. [Simee-Benchmark](https://github.com/kaeawc/simee) |
| Gradle + Kotlin + R8 (Flutter) | 2,5–3,5 GB | Ticket 22, Flutter-CI >2,5 GiB; `-Xmx`-Tuning nötig |
| Gradle + NDK/CMake (RN) | 3–4+ GB | Ticket 22; `op-sqlite`/`quick-crypto` kompilieren C/C++ |
| Metro/Node (RN, falls aktiv) | 0,3–0,5 GB | Ticket 22: Metro-Bundle 471 MiB Peak |
| IDE/Analysis (optional) | 0,5–1,5 GB | Dart Analysis Server 131 MiB Baseline; echte App höher; VS Code Remote |
| Page Cache/Sonstiges | 0,5 GB | — |

**Summen:**

- **Build ohne Emulator:** 3–4,5 GB → auf 8 GB komfortabel.
- **Test mit gebautem APK, Gradle beendet:** 3,5–4,5 GB → auf 8 GB komfortabel.
- **Build + Emulator gleichzeitig:** 6–8+ GB → auf 8 GB **OOM-Gefahr**; auf 16 GB komfortabel.
- **RN Detox Build + Emulator + Metro:** 7–9+ GB → auf 8 GB **nicht empfehlenswert**.

Die entscheidende Zahl: Der Emulator allein belegt ~3,1 GB. Wenn `flutter test` den Gradle-Build parallel zum laufenden Emulator ausführt, sind 8 GB schnell exhausted. Bei RN Detox lassen sich `detox build` und `detox test` trennen — das ist auf 8 GB ein Vorteil, kostet aber durch den NDK-Build mehr Zeit.

### 3.3 CPU, Disk, Swap

**CPU:** 4 vCPU sind für einen Emulator + einen Build ausreichend, aber nicht üppig. Der Emulator nutzt typischerweise 2 Kerne; Gradle nutzt 2–4. Bei paralleler Ausführung konkurrieren beide um dieselben 4 Kerne, die Boot- und Testzeiten steigen. Auf 2 vCPU ist E2E zwar möglich, aber deutlich langsamer; 4 vCPU sind das sinnvolle Minimum, 6–8 vCPU sind komfortabler.

**Disk:**

| Posten | Größe |
|---|---:|
| Android SDK (cmdline-tools, platform-tools, build-tools, platform) | 1–2 GB |
| Emulator-Binary | ~1 GB |
| System-Image API 35 `google_apis;x86_64` | ~1,5–3 GB |
| AVD-Userdata/Cache (2–8 GB konfigurierbar) | 4–8 GB |
| Gradle-Caches + Build-Output | 2–5 GB |
| Projekt + `node_modules`/pub-Cache | 1–3 GB |
| OS + Reserven | 5–10 GB |
| **Summe** | **20–35 GB** |

**Empfehlung:** 80 GB Disk minimum, **160 GB empfohlen**. 40 GB sind zu knapp, sobald zwei System-Images, Snapshots und Build-Caches dazukommen.

**Swap:** 4–8 GB. Swap ist ein Sicherheitsnetz, kein RAM-Ersatz; ein stark swappender Emulator wird unbrauchbar langsam. `vm.swappiness=10`, `vm.vfs_cache_pressure=50`. Auf 8 GB besser 8 GB Swap; auf 16 GB reichen 4 GB.

### 3.4 Boot-Zeit und Stabilität

| Szenario | Boot-Zeit | Bewertung |
|---|---:|---|
| KVM, Kaltstart, API 34/35, headless | **50–120 s** | CI-tauglich; Snapshot 20–40 s |
| KVM, Snapshot/Quick Boot | 20–40 s | schnell, aber stateful; Snapshot nach App-Install neu erzeugen |
| TCG (`-accel off`), API 26 | ~196 s | grenzwertig; ANRs |
| TCG, API 30 | ~499 s | unbrauchbar |
| TCG, API 35 | ~1039 s | unbrauchbar |
| TCG, API 36 | ~1641 s | unbrauchbar |

Quellen: KVM-Zeit [Mobilebox](https://mobilebox.dev/blog/android-emulator-ci-vs-cloud-phone); TCG-Zeiten [AutoMobile #18991](https://github.com/auto-mobile-oss/auto-mobile/issues/18991).

**Stabilität:** Auf 8 GB ist der Emulator selbst stabil, solange er allein läuft; die Instabilität kommt von RAM-Druck und Parallelität. Auf 16 GB sind die Flake-Raten deutlich niedriger. Wichtige Maßnahmen:

- **Ein Emulator pro Host** (4C/8GB). Keine zwei AVDs parallel.
- **Keine Google-Play-Store-Images** (schwer, viele Dienste); `google_apis` oder `aosp` verwenden. Detox empfiehlt ausdrücklich AOSP-Images, weil Play Services und Gboard Flakiness erzeugen. [Detox: Android Dev Environment](https://wix.github.io/Detox/docs/guide/android-dev-env)
- **Animationen deaktivieren** (`window_animation_scale`, `transition_animation_scale`, `animator_duration_scale` = 0).
- **AOSP ATD** (Automated Test Device) testen: weniger Apps/Dienste, kein Hardware-Rendering, ~20–33 % schneller. ATD ist laut Google für instrumentierte Tests optimiert, aber nicht für jede API-Version/Play-Services verfügbar. [Android: Build-managed devices/ATD](https://developer.android.com/studio/test/managed-devices), [Google Blog: ATD](https://android-developers.googleblog.com/2021/10/whats-new-in-scalable-automated-testing.html)

### 3.5 Headless-Konfiguration

```bash
# Toolchain (Beispiel)
export ANDROID_HOME="$HOME/Android/Sdk"
sdkmanager --install \
  "platform-tools" "emulator" "platforms;android-35" \
  "build-tools;36.0.0" "system-images;android-35;google_apis;x86_64"
yes | sdkmanager --licenses

# AVD anlegen
echo no | avdmanager create avd \
  --name saldovo_e2e \
  --package "system-images;android-35;google_apis;x86_64" \
  --device pixel_6

# AVD-RAM/CPU anpassen (config.ini)
#   hw.ramSize=2048
#   hw.cpu.ncore=2
#   disk.dataPartition.size=6G
#   vm.heapSize=256

# Headless starten
$ANDROID_HOME/emulator/emulator @saldovo_e2e \
  -no-window -no-audio -no-boot-anim -no-snapshot \
  -gpu swiftshader_indirect \
  -memory 2048 -cores 2 \
  -netdelay none -netspeed full
```

Hinweise:

- `-no-window` ist Pflicht auf einem Server ohne Display; `-no-audio` vermeidet Audio-Treiber-Probleme; `-no-boot-anim` spart Boot-Zeit. [Android: emulator-commandline](https://developer.android.com/studio/run/emulator-commandline)
- `-gpu swiftshader_indirect` ist der verbreitete CI-Wert. Neuere Emulatoren (37.x) akzeptieren ihn teilweise nicht mehr und fallen auf `auto` zurück; dann `-gpu swiftshader` oder `-gpu swangle` verwenden. [AutoMobile #18991, Kommentar](https://github.com/auto-mobile-oss/auto-mobile/issues/18991)
- `-no-snapshot` erzwingt einen sauberen Kaltstart. Für Speed kann man mit Snapshot arbeiten, muss den Snapshot aber nach App-Install/State-Änderungen neu erzeugen; für Release-Gating lieber `-no-snapshot` + `-wipe-data`.
- `-memory` akzeptiert 1536–8192 MB; 2048 MB ist ein guter Default für eine Finanz-App, 3072–4096 MB bei schweren UI-Tests. [Android: emulator-commandline](https://developer.android.com/studio/run/emulator-commandline)
- `-cores 2` passt zu 4 vCPU; bei 6–8 vCPU kann man 2–4 Kerne geben. Der Emulator selbst skaliert nicht linear mit Kernen.

### 3.6 Reichen 8 GB? Die ehrliche Antwort

**Ja, aber nur als Minimum mit KVM und strikter Serialisierung.** Konkret:

- 8 GB + KVM + ein Emulator + `flutter test` (Build + Test): **grenzwertig**, wegen Gradle/Emulator-Overlap; mit `--no-daemon`, `gradlew --stop` und ggf. vorgebautem APK machbar.
- 8 GB + KVM + RN Detox: **machbar**, wenn `detox build` und `detox test` getrennt laufen; der NDK-Build ist der teuerste Teil.
- 8 GB + KVM + zwei Emulatoren oder parallele Jobs: **nein**.
- 8 GB ohne KVM: **nein**, unabhängig von der Stack-Wahl.

**16 GB sind die empfohlene Größe** für einen entspannten E2E-Host: Build und Emulator können parallel laufen, die Flake-Rate sinkt, und man kann zwei Emulatoren für getrennte Suiten betreiben (bei 4 vCPU allerdings mit CPU-Konkurrenz). **6C/24GB** ist der komfortable Sweet Spot, wenn der Host auch Builds und mehrere Jobs abdecken soll.

---

## 4. Flutter-E2E

### 4.1 Wie es funktioniert

Flutter `integration_test` ist ein first-party-Paket. Der Testcode läuft **im App-Prozess** auf dem Gerät/Emulator, mit echtem Router, echter DB und echter Krypto. Plattformränder (Dateiauswahl, Biometrie, Share) lassen sich über Platform-Channel-Mocks ersetzen. Das ist genau das Modell, das Ticket 07 für die 12 E2E-Reisen beschreibt. [Flutter: Integration tests](https://docs.flutter.dev/testing/integration-tests), [`integration_test` README](https://github.com/flutter/flutter/tree/main/packages/integration_test)

Ablauf:

1. `flutter test integration_test/app_test.dart -d emulator-5554` baut ein Debug-APK, installiert es und startet die Instrumentation.
2. Der Test läuft in-process; `IntegrationTestWidgetsFlutterBinding` stellt die Verbindung.
3. Für Screenshots/Artefakte nutzt man `flutter drive` mit einem Driver-Skript (`integrationDriver`).

### 4.2 Kommandos und CI

```bash
# Dependency
flutter pub add "dev:integration_test:{sdk: flutter}"

# Direkt auf dem Emulator (baut + installiert + testet)
flutter test integration_test/app_test.dart -d emulator-5554

# Oder mit Driver (Screenshots/Artefakte)
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/app_test.dart \
  -d emulator-5554
```

In CI:

```bash
# Emulator starten (siehe §6), dann:
flutter test integration_test -d emulator-5554
```

Flutter-Tests liefern standardmäßig keinen JUnit-XML-Report. Für CI kann man `--machine` (JSON) verwenden und mit einem Converter nach JUnit wandeln, oder den Exit-Code + eigene Artefakte (Screenshot, Logcat) auswerten. Wichtig ist ein **deterministischer Exit-Code** und ein **klarer Fehlerpfad**.

### 4.3 Zeit- und RAM-Bedarf

| Phase | 4 vCPU/8 GB (KVM) | 4 vCPU/16 GB (KVM) |
|---|---:|---:|
| Gradle Cold Build (Debug) | 5–10 min | 4–8 min |
| Gradle inkrementell | 1–3 min | 1–2 min |
| APK-Install | 10–30 s | 10–30 s |
| Testlauf (12 Reisen, einzeln) | 3–10 min | 3–8 min |
| **Gesamt pro Lauf (warm)** | **5–15 min** | **4–12 min** |

Die Werte sind Extrapolationen aus Ticket 22 (Flutter-Build 2,5–3,5 GB Peak, 2–4 min Clean auf typischen Maschinen) plus Emulator-/Testzeiten. Sie sind bewusst konservativ; der Messplan (§10) ersetzt sie durch echte Zahlen.

**RAM:** Gradle 2,5–3,5 GB, Emulator 3,1 GB, Flutter-Tool/Dart 0,2–0,5 GB. Auf 8 GB ist der kritische Moment der `flutter test`-Lauf, weil Gradle und Emulator gleichzeitig aktiv sind. Auf 16 GB ist das unkritisch.

### 4.4 Gradle-Build + Emulator gleichzeitig

Das ist der wichtigste Unterschied zu RN Detox: `flutter test integration_test` **baut und testet in einem Kommando**. Auf 8 GB bedeutet das:

- Gradle-JVM startet, während der Emulator schon 3,1 GB belegt.
- R8/D8/Kotlin können kurzzeitig 1–2 GB zusätzlich ziehen.
- Ohne Tuning kommt es zu Swap-Thrashing oder OOM.

Gegenmaßnahmen:

1. **Gradle klein halten:** `org.gradle.jvmargs=-Xmx1536m -XX:MaxMetaspaceSize=512m`, `org.gradle.workers.max=2`, `org.gradle.parallel=false`, `org.gradle.daemon=false`.
2. **APK vorab bauen** und den Emulator erst danach booten; wenn `flutter test` keinen „nur installieren“-Modus bietet, `flutter drive --use-application-binary` prüfen (Flag je nach Flutter-Version) oder den Test über `adb shell am instrument` starten.
3. **Gradle-Daemon stoppen** (`./gradlew --stop`) vor dem Emulator-Boot.
4. **Emulator-RAM auf 2048 MB** begrenzen, nicht 4096.
5. **Swap 8 GB**, aber Swap nicht als Lösung für zu wenig RAM betrachten.

### 4.5 Retries und Artefakte

- **Retry:** maximal 1×, nur bei Testfehlern (nicht bei Boot-Timeout/ADB-Fehler). Vor dem Retry Screenshot + Logcat sichern.
- **Screenshots:** `binding.convertFlutterSurfaceToImage()` + `binding.takeScreenshot('name')`; Driver speichert die Bytes. Zusätzlich `adb exec-out screencap -p` als Fallback.
- **Logs:** `adb logcat -d > logcat.txt`; bei Flutter zusätzlich `flutter logs`/VM-Service.
- **Video:** `adb shell screenrecord /sdcard/run.mp4` (max. 180 s), danach `adb pull`.
- **Testreport:** Exit-Code + optional JSON/JUnit; pro Reise eine Datei (Ticket 07), damit Fehler zuordenbar sind.

### 4.6 Flakiness

Flutter-E2E ist first-party und vergleichsweise deterministisch, aber nicht flake-frei:

- Animationen/`pumpAndSettle`-Timeouts,
- Tastatur-/Fokus-Zustände,
- asynchrone DB-/Krypto-Operationen,
- Emulator-Timing auf langsamen Hosts.

Gegenmaßnahmen: Animationen deaktivieren, feste Uhr injizieren (Ticket 07), `pumpAndSettle` mit Timeout, keine echten Wartezeiten, Platform-Channels mocken, pro Test frischer App-State (`clearState`/`-wipe-data`).

**Testtiefe:** hoch. Flutter kann DB, Router und Krypto im Prozess ansprechen und Plattformränder mocken — ideal für die Saldovo-Reisen 10 (Backup/Restore) und 12 (App-Sperre). Das ist ein echter Vorteil gegenüber black-box-Tools.

---

## 5. React-Native-E2E

### 5.1 Detox

Detox ist ein **Gray-Box**-Framework für React Native. Es baut eine App-APK und eine Test-APK, nutzt Espresso auf Android und synchronisiert sich mit JS-/Native-Operationen. [Detox: Getting Started](https://wix.github.io/Detox/docs/introduction/getting-started)

```bash
detox build --configuration android.emu.debug
detox test --configuration android.emu.debug --headless
```

Eigenschaften:

- **AOSP-Images empfohlen**, nicht Google-APIs/Play Store; Gboard und Play Services erzeugen Flakiness. [Detox: Android Dev Environment](https://wix.github.io/Detox/docs/guide/android-dev-env)
- **Zwei APKs:** App + Test; der Build ist teurer als bei Flutter.
- **NDK:** `op-sqlite` und `quick-crypto` kompilieren C/C++ über CMake/Ninja; auf 4 vCPU kostet der erste Build 10–20+ min und 3–4 GB RAM. [Ticket 22](../research/22-build-resources-vps.md), [op-sqlite CMakeLists](https://github.com/OP-Engineering/op-sqlite/blob/main/android/CMakeLists.txt), [quick-crypto CMakeLists](https://github.com/margelo/react-native-quick-crypto/blob/main/android/CMakeLists.txt)
- **Metro:** Debug-Builds brauchen Metro; für CI besser ein Release-/Bundled-Build oder `detox test` mit gebündeltem JS, damit Metro nicht zusätzlich RAM zieht.
- **Flakiness:** mittel. Detox synchronisiert zwar, aber Animationen, native Module und Timing können Flakes erzeugen; `disableSynchronization()` ist ein Notfallhammer, kein Default.

### 5.2 Maestro

Maestro ist ein **Black-Box**-UI-Testtool mit YAML-Flows. Es funktioniert für Flutter und RN, braucht keine Test-APK und keine Instrumentation. [Maestro: QuickStart](https://docs.maestro.dev/get-started/quickstart), [Maestro CLI](https://docs.maestro.dev/maestro-cli/maestro-cli-commands-and-options)

```bash
maestro test flow.yaml --device emulator-5554
maestro test flows/ --format=JUNIT --test-output-dir artifacts/
```

Eigenschaften:

- **Kein Test-Build:** nur die App-APK; das spart Build-Zeit und RAM.
- **Accessibility-Baum:** Flutter muss `Semantics`/Labels exponieren; RN braucht `accessibilityLabel`/`testID`. Ohne saubere Labels findet Maestro nichts.
- **API-Support:** dokumentiert API 29–34; API 35/36 waren für Q2 2026 angekündigt. Vor dem Einsatz die installierte Maestro-Version und das Ziel-API prüfen. [Maestro QuickStart](https://docs.maestro.dev/get-started/quickstart)
- **Tempo:** pro Aktion langsamer als Detox, weil black-box und mit Wartezeiten; für eine Smoke-Suite okay, für 12 komplexe Reisen zäh.
- **Tiefe:** gering. Keine DB-/Krypto-Interna, keine Platform-Channel-Mocks; Dateiauswahl/Biometrie müssen echt oder gar nicht getestet werden.
- **CI:** `--format=JUNIT`, `--test-output-dir`, Screenshots; `--shards` nur mit mehreren Geräten (auf 4C/8GB nicht).

### 5.3 Detox vs. Maestro

| Kriterium | Detox | Maestro |
|---|---|---|
| Ansatz | Gray-Box, JS-/Native-Synchronisation | Black-Box, UI/Accessibility |
| Build | App-APK + Test-APK | nur App-APK |
| Native Module | werden mitgebaut (NDK) | irrelevant |
| Geschwindigkeit | schneller pro Aktion | langsamer pro Aktion |
| Testtiefe | hoch (JS-Interna, Mocks) | niedrig (nur UI) |
| Flakiness | mittel | niedrig–mittel |
| Setup-Aufwand | hoch | niedrig |
| Stack | RN-only | Flutter + RN |
| Für Saldovo | RN-Full-Suite | Smoke/Cross-Stack |
| 4C/8GB | machbar, aber NDK-Build teuer | machbar, weniger Build-Last |

### 5.4 Metro und native Module

- **Metro** ist im Debug-Betrieb ein zusätzlicher Node-Prozess (0,3–0,5 GB). Für CI sollte man einen gebündelten Build verwenden oder Metro explizit starten und überwachen.
- **`op-sqlite`** baut SQLite + C++ über CMake; **`quick-crypto`** baut ~50 C++-Dateien und linkt OpenSSL statisch. Beide brauchen den NDK; auf 4 vCPU ist der erste Build der teuerste Teil. [Ticket 22 §5.3](../research/22-build-resources-vps.md)
- **ABI:** Für den Emulator nur `x86_64` bauen (`reactNativeArchitectures=x86_64`), nicht alle vier ABIs. Das spart ~75 % der nativen Build-Zeit. [RN: Build Speed](https://reactnative.dev/docs/build-speed)
- **ccache** für C++-Rebuilds; `CMAKE_BUILD_PARALLEL_LEVEL=2` auf 4 vCPU.

### 5.5 Zeit, RAM, Flakiness

| Phase | 4 vCPU/8 GB (KVM) | 4 vCPU/16 GB (KVM) |
|---|---:|---:|
| `npm ci` | 1–2 min | 1–2 min |
| NDK-/Gradle-Cold-Build (x86_64) | 10–20+ min | 8–15 min |
| Inkrementeller Build | 2–5 min | 1–3 min |
| Detox-Testlauf | 3–10 min | 2–8 min |
| **Gesamt (warm)** | **10–25 min** | **8–18 min** |

Die Zahlen sind Extrapolationen aus Ticket 22 (RN-Cold 15–30+ min auf 2 vCPU, 3–4+ GB Peak) und den Detox-/Gradle-Docs. Sie sind klar als Schätzung markiert; der Messplan (§10) prüft sie.

**RAM:** RN-Build 3–4+ GB, Emulator 3,1 GB, Metro 0,3–0,5 GB. Auf 8 GB ist der Build der Engpass; `detox build` und `detox test` sollten getrennt laufen. Auf 16 GB ist es komfortabel.

**Flakiness:** mittel. Detox ist empfindlich gegenüber Animationen, native Modulen und Timing; Maestro ist robuster im Setup, aber langsamer und weniger tief. Für Saldovo mit Krypto/Backup/App-Sperre ist Detox die tiefere, aber aufwändigere Wahl.

### 5.6 CI

```bash
npm ci --prefer-offline
npx expo prebuild --platform android --no-install
cd android
./gradlew :app:assembleDebug :app:assembleAndroidTest \
  -PreactNativeArchitectures=x86_64 --no-daemon --max-workers=2
cd ..
# Emulator starten, dann:
detox test --configuration android.emu.debug --headless
```

Für Release-nahe Tests kann man `android.emu.release` verwenden; dann entfällt Metro, aber der Build ist länger. Artefakte: Detox `--record-logs all`, `--take-screenshots failing`, JUnit-Reporter.

---

## 6. Automatisierung

### 6.1 Ablauf

Ein E2E-Lauf auf dem VPS sollte immer dieselbe Sequenz haben:

1. **Lock** setzen (`flock`), damit nie zwei Läufe parallel starten.
2. **KVM prüfen** (`emulator -accel-check`); bei Fehler sofort abbrechen.
3. **Emulator starten** (headless, sauberer Zustand).
4. **Auf Boot warten** (`sys.boot_completed`), Screen unlocken, Animationen aus.
5. **App bauen** (oder vorgebautes APK installieren).
6. **Tests ausführen**.
7. **Artefakte sichern** (Screenshot, Logcat, Report).
8. **Emulator beenden** (`adb emu kill`), Lock freigeben.

### 6.2 Skript-Skizze

```bash
#!/usr/bin/env bash
set -euo pipefail

LOCK=/tmp/saldovo-e2e.lock
ARTIFACTS=${ARTIFACTS:-artifacts/e2e-$(date +%Y%m%d-%H%M%S)}
mkdir -p "$ARTIFACTS"

flock "$LOCK" bash -c '
  set -euo pipefail
  cleanup() {
    adb emu kill >/dev/null 2>&1 || true
    pkill -f "emulator.*saldovo_e2e" >/dev/null 2>&1 || true
  }
  trap cleanup EXIT

  emulator -accel-check

  $ANDROID_HOME/emulator/emulator @saldovo_e2e \
    -no-window -no-audio -no-boot-anim -no-snapshot \
    -gpu swiftshader_indirect -memory 2048 -cores 2 \
    >"$ARTIFACTS/emulator.log" 2>&1 &

  adb wait-for-device
  for i in $(seq 1 90); do
    [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d "\r")" = "1" ] && break
    sleep 2
  done
  [ "$(adb shell getprop sys.boot_completed | tr -d "\r")" = "1" ] || {
    echo "Emulator boot timeout"; exit 1;
  }

  adb shell input keyevent 82
  adb shell settings put global window_animation_scale 0
  adb shell settings put global transition_animation_scale 0
  adb shell settings put global animator_duration_scale 0

  if ! flutter test integration_test -d emulator-5554; then
    adb exec-out screencap -p >"$ARTIFACTS/failure.png" || true
    adb logcat -d >"$ARTIFACTS/logcat.txt" || true
    exit 1
  fi
'
```

Hinweise:

- `adb wait-for-device` wartet nur auf `adbd`, **nicht** auf einen vollständigen Boot. Immer `sys.boot_completed` pollen.
- `adb shell input keyevent 82` entsperrt den Lockscreen (kein PIN im Test-AVD setzen).
- `svc power stayon true` und ein hoher `screen_off_timeout` verhindern, dass der Bildschirm während des Tests ausgeht.
- Der Trap muss auch bei SIGINT/SIGTERM aufräumen; sonst bleibt ein Emulator hängen und blockiert den nächsten Lauf.

### 6.3 Artefakte

| Artefakt | Kommando/Tool |
|---|---|
| Screenshot bei Fehler | `adb exec-out screencap -p > failure.png` |
| Logcat | `adb logcat -d > logcat.txt` |
| Emulator-Log | stdout/stderr in Datei |
| Testreport | Flutter JSON/JUnit; Detox JUnit; Maestro `--format=JUNIT` |
| Video (optional) | `adb shell screenrecord /sdcard/run.mp4` + `adb pull` |
| App-Screenshot im Test | Flutter `binding.takeScreenshot`; Detox `device.takeScreenshot`; Maestro `takeScreenshot` |

**Keine Finanzdaten in Logs.** Testdaten sind synthetisch; echte Backups/Accounts gehören nicht in E2E-Artefakte (Ticket 07/ADR 0004).

### 6.4 Retries

- **Maximal 1 Retry** pro Test/Reise.
- **Nur Testfehler retryen**, nicht Infrastrukturfehler (Boot-Timeout, `adb offline`, OOM). Infrastrukturfehler sind ein Host-/Kapazitätsproblem und werden durch Retry nicht besser.
- **Vor dem Retry Artefakte sichern**, sonst ist der erste Fehler verloren.
- **Flaky-Test-Quarantäne:** Wenn eine Reise >5 % Flake-Rate hat, aus dem Smoke-Set nehmen und separat untersuchen; Retries dürfen keine echten Bugs maskieren.

### 6.5 Caching

- **Gradle-Cache** (`~/.gradle/caches`), **pub-Cache** (`~/.pub-cache`), **npm-Cache** (`~/.npm`), **ccache** für RN-NDK.
- **AVD-Snapshot** für schnelle Boots; nach App-Install/State-Änderung neu erzeugen. Für Release-Gating lieber `-no-snapshot`.
- **Docker-Image** mit gepinnter Toolchain (JDK 17, Android SDK, Flutter/Node); Caches als Volumes.
- **Nicht** Build-Outputs zwischen Branches teilen; dependencies ja, Artefakte nein.

### 6.6 Zeitbudget

| Stack | Emulator-Boot | Build | Test | Gesamt (warm) |
|---|---:|---:|---:|---:|
| Flutter | 1–2 min | 1–5 min | 3–10 min | **5–15 min** |
| RN Detox | 1–2 min | 2–5 min (inkrementell) | 3–10 min | **10–25 min** |
| Maestro | 1–2 min | 1–3 min | 5–15 min | **10–20 min** |

Auf 4C/8GB eher am oberen Ende; auf 4C/16GB am unteren. Ein vollständiger 12-Reisen-Lauf kann länger dauern; die Ticket-07-Smoke-Reisen (2, 10, 11) sind der sinnvolle CI-Einstieg.

### 6.7 Parallele Jobs vermeiden

- **Ein Emulator pro 4C/8GB-Host.** Zwei Emulatoren + Gradle sprengen RAM und CPU.
- **Ein Job pro Host**; `flock` oder eine Lock-Datei.
- **Kein paralleles Flutter + RN** auf demselben Host.
- Auf 6C/24GB kann man zwei Emulatoren betreiben, aber nur wenn die CPU-Last kontrolliert ist; für Saldovo reicht ein Job.

---

## 7. Ohne KVM

### 7.1 Software-Emulation

`-accel off` ist offiziell „not supported and very slow“ und muss mit `ANDROID_I_WANT_MY_TCG=yes` freigeschaltet werden. [Android: emulator-commandline](https://developer.android.com/studio/run/emulator-commandline)

Messwerte (§2.4): API 35 bootet in ~17 min, API 36 in ~27 min; Tap ~19 s; 4-MB-APK-Install ~2 min; viele ANRs. Für einen CI-Lauf mit mehreren Reisen ist das unbrauchbar. API 26 bootet in ~3 min, ist aber instabil und testet nicht das Ziel-Android.

**Verdikt:** Software-Emulation ist nur für einen einmaligen Debug-Versuch sinnvoll, nicht für automatisierte E2E-Tests.

### 7.2 Physisches Gerät via ADB

**USB am lokalen Rechner:** Die beste Option. Kein KVM, echte Hardware, schnell, realistische Sensorik/GPU. `adb devices`, dann `flutter test -d <serial>` bzw. `detox test -c android.att.device`. Ein Midrange-Gerät kostet einmalig 150–300 €.

**WLAN-ADB (Android 11+):** Wireless Debugging mit Pairing-Code; danach `adb connect <ip>:<port>`. Das funktioniert für Entwicklung, ist aber für unbeaufsichtigte CI fragil: Nach Reboot, WLAN-Wechsel oder Pairing-Ablauf ist manuelle Interaktion nötig. [Android: adb over Wi-Fi](https://developer.android.com/tools/adb#wireless-android11-command-line)

**USB-over-IP:** Ein USB-Gerät an einem Remote-Host betreiben (z. B. `usbip` oder ein USB-Device-Server). Latency, Kernel-Module, Stromversorgung und Reconnect-Handling machen das für CI unzuverlässig. Kein Primärpfad.

**Gerät am VPS:** Ein Rechenzentrums-VPS hat keinen USB-Anschluss; Colocation eines Telefons ist impractical. Damit bleibt nur WLAN-ADB oder USB-over-IP — beides fragil.

### 7.3 Cloud-Device-Farm

| Anbieter | Modell | Preis | E2E-Support |
|---|---|---|---|
| **Firebase Test Lab** | Virtuelle/physische Geräte | **1 $/h virtuell, 5 $/h physisch**; 60/30 min frei pro Tag | Flutter `integration_test` dokumentiert; Android-Instrumentation; Detox nur indirekt |
| **Maestro Cloud** | Maestro-Flows | Plans/Usage | Flutter + RN, aber Flows black-box |
| **BrowserStack App Automate** | Physische Geräte | Abo/Usage | Appium/Detox/Flutter? Framework-abhängig |
| **AWS Device Farm** | Physische Geräte | Usage | Appium/Instrumentation |

Quelle Firebase: [Firebase Test Lab Pricing](https://firebase.google.com/docs/test-lab/usage-quotas-pricing) (30 min physisch, 60 min virtuell frei pro Tag; danach 5 $/h bzw. 1 $/h).

**Trade-offs:** Kein KVM nötig, aber der APK/Test-APK wird hochgeladen, die Daten verlassen die Maschine, man ist vom Netz und vom Anbieter abhängig, und die Testtiefe/ Framework-Unterstützung ist eingeschränkt. Für Saldovo („lokal, keine Telemetrie“) ist das ein Bruch mit dem Prinzip — jedenfalls für echte Daten. Mit rein synthetischen Testdaten ist es technisch vertretbar, aber es ist eine bewusste Ausnahme, keine Default-Lösung.

### 7.4 Trade-offs

| Option | KVM | Kosten | Speed | Zuverlässigkeit | Datenhoheit | Verdikt |
|---|---|---|---|---|---|---|
| Lokaler Emulator (starker Rechner) | ja | Hardware | schnell | hoch | lokal | gut, wenn Rechner stark genug |
| Lokales physisches Gerät | n/a | 150–300 € einmalig | am schnellsten | am höchsten | lokal | **beste Gesamtwahl** |
| VPS-Emulator mit KVM | ja | 54–99 €/Monat | mittel | mittel–hoch | lokal | nur mit 16 GB+ |
| VPS-Emulator ohne KVM | nein | 9–30 €/Monat | 10–30× langsamer | unbrauchbar | lokal | **nein** |
| Remote-ADB (WLAN/USB-IP) | n/a | Gerät + Netz | mittel | fragil | lokal-ish | kein CI-Default |
| Cloud-Device-Farm | n/a | 1–5 $/h | schnell | hoch | Daten verlassen die Maschine | Fallback |

### 7.5 Vereinbarkeit mit „keine Telemetrie/lokal“

Die App selbst hat keine Telemetrie und im Release keine `INTERNET`-Permission. Ein Cloud-Testlabor ist **Testinfrastruktur**, nicht App-Telemetrie. Solange nur synthetische Testdaten und ein Debug-APK hochgeladen werden, ist das datenschutzrechtlich unkritisch; es widerspricht aber dem projektweiten „lokale CI“-Prinzip aus Ticket 07. Wenn Cloud genutzt wird, dann:

- ausschließlich synthetische Daten,
- kein Produktions-Backup, keine echten Konten,
- dokumentierte Ausnahme, kein stiller Default,
- APK/Test-APK nach dem Lauf löschen.

---

## 8. Technologieunabhängigkeit

### 8.1 Infrastruktur vs. Stack

Beide Stacks brauchen am Ende dasselbe:

- x86_64-Host (oder ARM64-Host mit ARM64-Emulator, den es für Linux nicht gibt),
- KVM/`/dev/kvm`,
- Android SDK, JDK 17, Gradle,
- einen Emulator oder ein physisches Gerät,
- eine CI-Schleife mit Boot, Install, Test, Artefakten.

Der Stack ändert **wie** gebaut und getestet wird, nicht **ob** KVM nötig ist. Die E2E-Fähigkeit ist daher primär eine Infrastrukturfrage. Das ist der Kern der Antwort auf die Ausgangsfrage.

### 8.2 Flutter vs. RN im Vergleich

| Kriterium | Flutter | React Native |
|---|---|---|
| E2E-Framework | `integration_test` (first-party) | Detox (Gray-Box) / Maestro |
| Build-Artefakte | 1 Debug-APK | App-APK + Test-APK (Detox) |
| Native Build | **kein NDK** für Saldovo (sqlite3 prebuilt, local_auth Kotlin, cryptography Dart) | **NDK** für `op-sqlite`/`quick-crypto` |
| Cold E2E-Zeit (4C) | 5–15 min | 10–25 min |
| RAM-Peak Build | 2,5–3,5 GB | 3–4+ GB |
| Emulator-RAM | ~3,1 GB | ~3,1 GB |
| Metro/Node | nein | ja (Debug) |
| Flakiness | niedrig–mittel | mittel |
| Testtiefe | hoch (in-process, Channel-Mocks) | hoch mit Detox, niedrig mit Maestro |
| CI-Komplexität | niedrig | hoch |
| Stack-agnostisch | nein (Flutter-only) | Detox RN-only; Maestro beide |
| E2E-Fazit | einfacher, billiger, robuster | machbar, teurer, flakier |

### 8.3 Testtiefe

- **Flutter:** Der Test läuft im App-Prozess. Er kann die echte DB, den echten Router und die echte Krypto verwenden, die Uhr injizieren und Plattformkanäle (Dateiauswahl, Biometrie, Share) mocken. Damit sind die Saldovo-Reisen 10 (Backup/Restore) und 12 (App-Sperre) tief testbar. [Ticket 07](../issues/07-architecture-testing.md)
- **RN Detox:** Gray-Box, Zugriff auf JS-Interna und Synchronisation; native Module und Platform Edges sind aufwändiger. Detox kann mocking, aber die Integration mit `op-sqlite`/`quick-crypto` und dem Android-Dateisystem ist mehr Arbeit.
- **Maestro:** Black-Box, nur UI/Accessibility. Für Smoke/Onboarding/Navigation gut, für Krypto-/Backup-/Biometrie-Edges nicht ausreichend.

### 8.4 Verdikt

**E2E ist zu ~80–90 % Infrastruktur.** Wenn der Host KVM und genug RAM hat, funktionieren beide Stacks. Flutter ist der **günstigere und robustere** E2E-Pfad; RN ist machbar, aber mit mehr Build-/Flakiness-Aufwand. Keiner der beiden Stacks ist ein „Game Changer“ für E2E — der Game Changer ist der Host.

---

## 9. Host-Empfehlung & Kosten

### 9.1 4C/8GB vs. 4C/16GB

| Profil | Eignung | Bemerkung |
|---|---|---|
| **4C/8GB, KVM** | **Minimum** | Ein Emulator + serialisierter Build; 4–8 GB Swap; 80 GB Disk; 10–25 min/Lauf; OOM-Risiko bei Overlap. |
| **4C/16GB, KVM** | **Empfohlen** | Build + Emulator parallel möglich; 160 GB Disk; 8–18 min/Lauf; deutlich weniger Flakes. |
| **6C/24GB, KVM** | **Komfortabel** | Zwei Emulatoren oder Build + Test parallel; 180 GB Disk; bester Preis-Leistungs-Sweet-Spot (Contabo VDS S). |
| **8C/32GB+, KVM** | Overkill für einen Emulator | Sinnvoll für parallele Suiten/mehrere Geräte; Bare Metal oder große Cloud-VM. |
| **4C/8GB, kein KVM** | **Nicht geeignet** | Software-Emulation unbrauchbar; nur Code/Tests/Builds. |

### 9.2 Disk und Swap

- **Disk:** 80 GB minimum, **160 GB empfohlen**. Toolchain + AVD + Caches + Builds belegen 20–35 GB; Snapshots und mehrere System-Images kommen dazu. 10 GB Reserve halten.
- **Swap:** 4–8 GB; `vm.swappiness=10`; auf 8 GB besser 8 GB. Swap ist Sicherheitsnetz, kein RAM-Ersatz.
- **Monitoring:** `free -h`, `vmstat 1`, `ps -eo pid,rss,comm --sort=-rss | head`; bei OOM zuerst `-Xmx` senken, Emulator-RAM reduzieren, Job serialisieren — nicht den Stack wechseln.

### 9.3 Provider-Profile und Preise

Preise sind Listenpreise, Stand 9.12.2026, ohne USt., und können sich ändern; **Verfügbarkeit und tagesaktuelle Preise vor der Buchung prüfen.** Die Hetzner-Preise sind excl. USt.; Contabo-Preise sind ohne USt. angegeben (24-Monats-Rabatt).

| Profil | Specs | KVM | Preis | E2E? |
|---|---|---|---|---|
| **Hetzner CAX11** (aktuell) | 2C/4 GB/40 GB, ARM64 | nein | 6,49 €/Monat | **nein** (ARM64 + kein KVM) |
| **Hetzner CX33** | 4C/8 GB/80 GB, x86_64 | **nein** | **8,99 €/Monat** | **nein** (kein KVM) |
| **Hetzner CPX32** | 4C/8 GB/160 GB, x86_64 | **nein** | **30,49 €/Monat** | **nein** (kein KVM) |
| **Contabo Cloud VDS S** | 6C/24 GB/180 GB, x86_64 | **ja** | **54 €/Monat** (24 Monate: 43,20 €) | **ja, komfortabel** |
| **Hetzner AX42** | 8C/64 GB/2×512 GB NVMe | **ja** | **99 €/Monat + 49 € Setup** | **ja, overkill** |
| **Vultr VX1** | 2C/8 GB/120 GB | **ja** | **~55 $/Monat** | **ja, Minimum** |
| **GCE n2-standard-4** | 4C/16 GB | **ja** (opt-in) | **~140 $/Monat** | **ja** |
| **AWS m7i.xlarge** | 4C/16 GB | **ja** (opt-in) | **~147 $/Monat** | **ja** |
| **Azure D4as_v5** | 4C/16 GB | **ja** (opt-in) | **~140 $/Monat** | **ja** |
| **Firebase Test Lab** | virtuelles Gerät | n/a | **1 $/h** (60 min/Tag frei) | **ja, Cloud** |
| **Physisches Gerät** | Midrange-Android | n/a | **150–300 € einmalig** | **ja, lokal** |

Quellen: [Hetzner Cloud Cost-Optimized](https://www.hetzner.com/cloud/cost-optimized/), [Hetzner Regular Performance](https://www.hetzner.com/cloud/regular-performance/), [Contabo VDS](https://contabo.com/en-us/vps-dedicated/), [Vultr/Plori](https://plori.ai/blog/firecracker-host-cost-comparison), [Firebase Test Lab](https://firebase.google.com/docs/test-lab/usage-quotas-pricing). GCE/AWS/Azure-Preise sind Näherungen aus den in §11 genannten Listenpreisen/Plori; vor Buchung aktuelle Preise prüfen.

**Das entscheidende Delta:** Das geplante 4C/8GB-Upgrade bei Hetzner kostet **8,99 €/Monat** (CX33) bzw. **30,49 €/Monat** (CPX32) — aber es hat **kein KVM**. Ein KVM-fähiger Host kostet **54–99 €/Monat** (Contabo/Hetzner) bzw. **~140 $/Monat** (Hyperscaler). Der Game Changer kostet also nicht 2,50 € mehr, sondern **45–90 € mehr pro Monat** — oder man bleibt beim lokalen Gerät.

### 9.4 Konkrete Konfiguration

**Empfohlen: Contabo Cloud VDS S (6C/24GB, 180GB, KVM)**

```bash
# Host: Debian 13, 6 vCPU, 24 GB RAM, 180 GB NVMe, 8 GB Swap
# JDK 17, Android cmdline-tools, platform-tools, emulator, platform 35/36
sdkmanager --install \
  "platform-tools" "emulator" "platforms;android-35" \
  "build-tools;36.0.0" "system-images;android-35;google_apis;x86_64"

# Gradle (Flutter): großzügig, aber nicht 8G
# org.gradle.jvmargs=-Xmx3072m -XX:MaxMetaspaceSize=768m
# org.gradle.workers.max=4
# org.gradle.parallel=false
# org.gradle.daemon=false

# Emulator: 4 GB AVD, 2 Kerne
emulator @saldovo_e2e -no-window -no-audio -no-boot-anim -no-snapshot \
  -gpu swiftshader_indirect -memory 4096 -cores 2
```

**Minimum: Vultr VX1 (2C/8GB, KVM)**

- 8 GB RAM, 2 vCPU, 120 GB Disk.
- Nur ein Emulator, Build und Test strikt serialisiert.
- 8 GB Swap; AVD 2 GB; Gradle `-Xmx1536m`.
- Erwartung: 10–25 min/Lauf, gelegentliche Flakes.

**Hyperscaler: GCE n2-standard-4 (4C/16GB, nested)**

```bash
gcloud compute instances create saldovo-e2e \
  --machine-type=n2-standard-4 \
  --enable-nested-virtualization \
  --image-family=debian-13 --image-project=debian-cloud \
  --boot-disk-size=160GB
```

- Nach dem Boot: `ls /dev/kvm`, `emulator -accel-check`.
- 4C/16GB ist komfortabel; 8 GB Swap, 160 GB Disk.

**Nicht empfohlen: Hetzner CX33/CPX32 für E2E**

- Kein KVM; der Emulator fällt auf TCG zurück.
- Gut für Code, Tests und Builds (Ticket 23), aber nicht für E2E.
- Wenn Hetzner, dann Dedicated (AX42) oder ein KVM-fähiger VDS bei einem anderen Provider.

### 9.5 Reicht das Upgrade allein?

**Nein.** Das Upgrade auf x86_64/4C/8GB ist eine **notwendige, aber nicht hinreichende** Bedingung:

- **Notwendig:** x86_64, weil es kein linux-aarch64-Emulator-Build gibt.
- **Nicht hinreichend:** KVM fehlt bei Hetzner Cloud/Netcup/Contabo VPS; ohne KVM ist der Emulator unbrauchbar.
- **Nicht hinreichend:** 8 GB sind das Minimum; für zuverlässige CI sind 16 GB+ empfohlen.

**Was das Upgrade tatsächlich liefert:** schnellere Code-/Test-Läufe und Android-Builds auf x86_64 (Ticket 23). **Was es nicht liefert:** E2E auf dem VPS.

### 9.6 Kosten-Zusammenfassung

| Szenario | Monatliche Kosten | E2E auf VPS? |
|---|---:|---|
| Aktuell (CAX11, ARM64) | 6,49 € | nein |
| Upgrade CX33 (4C/8GB, x86_64) | 8,99 € | **nein** (kein KVM) |
| Upgrade CPX32 (4C/8GB, x86_64) | 30,49 € | **nein** (kein KVM) |
| Contabo VDS S (6C/24GB, KVM) | 54 € | **ja** |
| Hetzner AX42 (8C/64GB, KVM) | 99 € + 49 € Setup | **ja** |
| GCE/AWS/Azure (4C/16GB, nested) | ~140 $ | **ja** |
| Firebase Test Lab | 1 $/h (60 min/Tag frei) | **ja, Cloud** |
| Physisches Gerät lokal | 150–300 € einmalig | **ja, lokal** |

---

## 10. Messplan

Ziel: Die Extrapolationen durch echte Zahlen auf **derselben** x86_64-Maschine ersetzen — einmal 4C/8GB ohne KVM, einmal 4C/8GB mit KVM (falls verfügbar), optional 4C/16GB. Kein Produktcode; nur Wegwerf-Apps.

### 10.1 Vorbereitung

1. **Host A (Baseline):** aktuelle ARM64-VPS; `uname -m`, `ls /dev/kvm`, `emulator -accel-check` (falls installiert). Erwartung: kein Emulator.
2. **Host B (Upgrade ohne KVM):** x86_64 4C/8GB (Hetzner CX33 oder CPX32), Debian 13, 8 GB Swap, 80 GB Disk. `emulator -accel-check` muss fehlschlagen; optional **ein** TCG-Boot mit `ANDROID_I_WANT_MY_TCG=yes` und `-accel off`, um die Unbrauchbarkeit zu dokumentieren (API 35, Timeout 20 min).
3. **Host C (KVM):** Contabo VDS S (6C/24GB) oder GCE n2-standard-4 (4C/16GB) mit nested; Debian 13; 8 GB Swap; 160 GB Disk.
4. **Toolchain:** JDK 17, Android cmdline-tools, platform-tools, emulator, platform 35, build-tools 36.0.0, system image `system-images;android-35;google_apis;x86_64`.
5. **Wegwerf-Apps:**
   - Flutter: `flutter create e2e_probe` + `integration_test` + ein Test (Launch, Tap, Assert).
   - RN: `npx create-expo-app e2e_probe_rn --template blank-typescript` + Detox **oder** Maestro + ein Flow.
6. **Messung:** `/usr/bin/time -v`, `free -h`, `vmstat 1`, `ps -eo pid,rss`, `df -h`, `du -sh`; 3 Läufe, Median/p90.

### 10.2 Messungen

| Messung | Methode |
|---|---|
| KVM vorhanden | `ls -l /dev/kvm`, `emulator -accel-check`, `grep vmx|svm /proc/cpuinfo` |
| Boot-Zeit | Zeitstempel vor Emulator-Start bis `sys.boot_completed=1` |
| Emulator-Peak-RSS | `/usr/bin/time -v` um den Emulator-Prozess; `ps`-Sampling |
| Build-Peak-RSS | `/usr/bin/time -v` um `flutter build apk` / `gradlew assembleDebug` |
| Test-Wandzeit | `/usr/bin/time -v` um `flutter test` / `detox test` |
| Host-MemAvailable min | `/proc/meminfo` alle 0,5 s |
| Swap-Peak | `/proc/meminfo` (`SwapTotal` − `SwapFree`) |
| Disk-Delta | `df -h /` und `du -sh` vor/nach |
| Erfolgsquote | 3/3 Läufe; Flakes notieren |

### 10.3 Abnahmekriterien

| Kriterium | Ziel |
|---|---|
| KVM | `/dev/kvm` vorhanden; `emulator -accel-check` OK |
| Boot | ≤120 s kalt; ≤60 s mit Snapshot |
| Flutter E2E | ≤15 min warm auf 4C/8GB; ≤12 min auf 4C/16GB |
| RN Detox E2E | ≤25 min warm auf 4C/8GB; ≤18 min auf 4C/16GB |
| Peak-RAM | ≤7 GB auf 8 GB (serialisiert); ≤14 GB auf 16 GB |
| Swap | <2 GB während eines Laufs |
| Disk | ≤40 GB belegt |
| Stabilität | 3/3 Läufe erfolgreich, keine OOM-Kills |

### 10.4 Entscheidungsregel

1. **Kein KVM?** → E2E auf diesem VPS nicht weiter verfolgen; lokales Gerät/Emulator bleibt.
2. **KVM, aber 8 GB OOM oder Swap >2 GB?** → 16 GB sind Pflicht; 4C/8GB ist kein tragfähiger CI-Host.
3. **KVM + 8 GB erfüllt die Ziele?** → 4C/8GB ist das Minimum; 16 GB bleibt die Empfehlung für Zuverlässigkeit.
4. **KVM + 16 GB erfüllt die Ziele?** → Host für E2E geeignet; Kosten gegen lokales Gerät abwägen.
5. **Kein KVM, aber Cloud-Farm akzeptabel?** → Firebase Test Lab/Maestro Cloud als Fallback; Datenhoheit und Framework-Grenzen prüfen.

---

## 11. Quellen

### 11.1 Android-Emulator und KVM

- [Android: Run apps on the emulator](https://developer.android.com/studio/run/emulator) — 16 GB RAM, 16 GB Disk; physisches Gerät als Alternative.
- [Android: Configure hardware acceleration](https://developer.android.com/studio/run/emulator-acceleration) — KVM, VT-x/AMD-V, EPT/RVI, `kvm-ok`, `-accel-check`.
- [Android: Start the emulator from the command line](https://developer.android.com/studio/run/emulator-commandline) — `-no-window`, `-memory`, `-no-snapshot`, `-wipe-data`, `-accel off`, `ANDROID_I_WANT_MY_TCG`.
- [Android: Build-managed devices / ATD](https://developer.android.com/studio/test/managed-devices) — ATD, headless, weniger CPU/RAM.
- [Google Blog: Automated Test Device](https://android-developers.googleblog.com/2021/10/whats-new-in-scalable-automated-testing.html) — ATD-Design.
- [Android Emulator Internals: CPU Acceleration](https://aospbooks.github.io/android-emulator-internal-book/05-cpu-acceleration/) — KVM vs. TCG, `-accel off`.
- [Linux Kernel: Nested guests with KVM](https://docs.kernel.org/virt/kvm/x86/running-nested-guests.html) — L0/L1/L2, `nested=1`.
- [Android Emulator Container Scripts](https://github.com/google/android-emulator-container-scripts/blob/master/README.md) — KVM/nested requirements; Linux x86_64.
- [Smolmachines: Android Emulator in a Machine](https://smolmachines.com/docs/guides/android-emulator) — nested KVM, headless, `-gpu swiftshader_indirect`.

### 11.2 Provider und Nested Virtualization

- [Hetzner Cloud FAQ](https://docs.hetzner.com/cloud/servers/faq/) — „No, this is not possible on cloud server.“
- [Hetzner Cloud Cost-Optimized](https://www.hetzner.com/cloud/cost-optimized/) — CX33 4C/8GB/80GB, 8,99 €/Monat; CAX11 6,49 €/Monat.
- [Hetzner Cloud Regular Performance](https://www.hetzner.com/cloud/regular-performance/) — CPX32 4C/8GB/160GB, 30,49 €/Monat.
- [Hetzner AX42](https://www.hetzner.com/dedicated-rootserver/matrix-ax/) — 8C/64GB, 99 €/Monat + 49 € Setup.
- [Contabo: Can I set up nested virtualization?](https://help.contabo.com/en/support/solutions/articles/103000271595-can-i-setup-nested-virtualization-on-my-server-) — VPS nein, VDS/Dedicated ja.
- [Contabo Max Performance VPS](https://docs.contabo.com/docs/servers-hosting/max-performance-vps/) — VDS S 6C/24GB/180GB, nested supported.
- [Contabo VDS Pricing](https://contabo.com/en-us/vps-dedicated/) — 54 €/Monat (24 Monate: 43,20 €).
- [Netcup FAQ](https://www.netcup.com/en/helpcenter/documentation/server/faq) — SVM deaktiviert, nested nicht verfügbar.
- [Vultr Blog: VX1 nested virtualization](https://blogs.vultr.com/cpus-workhorse-agentic-ai-infrastructure) — VX1 supports nested.
- [AWS EC2 Nested Virtualization](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/amazon-ec2-nested-virtualization.html) — supported types, opt-in, no extra cost.
- [GCE Nested Virtualization](https://cloud.google.com/compute/docs/instances/nested-virtualization/overview) — restrictions, performance.
- [Azure Dsv5](https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/general-purpose/dsv5-series), [Azure Dasv5](https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/general-purpose/dasv5-series) — nested supported; Security Type Standard.
- [DigitalOcean Live Migrations](https://docs.digitalocean.com/products/droplets/details/live-migration/) — nested VMs after migration; no official plan guarantee.
- [OVHcloud Public Cloud FAQ](https://support.us.ovhcloud.com/hc/en-us/articles/22118850832787-Public-Cloud-FAQ) — nested „yes and no“, live migration risk.
- [Plori: Nested virtualization cost comparison](https://plori.ai/blog/firecracker-host-cost-comparison) — provider matrix, Vultr VX1 price.
- [Botperch: Nested virtualisation](https://botperch.com/capabilities/nested-virt/) — provider status (checked 29.10.2026).
- [OS Installer: Does your VPS support KVM?](https://osinstaller.cloud/does-your-vps-support-kvm/) — check commands, provider table.

### 11.3 Flutter

- [Flutter: Integration tests](https://docs.flutter.dev/testing/integration-tests) — `integration_test`, `flutter test`, `flutter drive`, Firebase Test Lab.
- [`integration_test` README](https://github.com/flutter/flutter/tree/main/packages/integration_test) — Android instrumentation, screenshots, Firebase.
- [Ticket 07: Architektur & Teststrategie](../issues/07-architecture-testing.md) — 12 E2E-Reisen, Smoke-Split, lokale CI.
- [Ticket 22: Build-Ressourcen auf dem VPS](../research/22-build-resources-vps.md) — Flutter/RN-Build-RAM, Gradle-Tuning, x86_64.

### 11.4 React Native / Detox / Maestro

- [Detox: Getting Started](https://wix.github.io/Detox/docs/introduction/getting-started) — Gray-Box, RN-only.
- [Detox: Preparing for CI](https://wix.github.io/Detox/docs/introduction/preparing-for-ci) — `detox build`/`detox test`, `--headless`.
- [Detox: Android Dev Environment](https://wix.github.io/Detox/docs/guide/android-dev-env) — AOSP images, snapshots, Test Butler.
- [Maestro: QuickStart](https://docs.maestro.dev/get-started/quickstart) — API 29–34, Android Emulator.
- [Maestro CLI commands](https://docs.maestro.dev/maestro-cli/maestro-cli-commands-and-options) — `--device`, `--format=JUNIT`, `--test-output-dir`, `--shards`.
- [Ticket 20: React-Native-Machbarkeit](../research/20-react-native-feasibility.md) — RN-Variante, native Module, Testing.

### 11.5 Benchmarks und Preise

- [Mobilebox: Emulator CI without KVM vs cloud phone](https://mobilebox.dev/blog/android-emulator-ci-vs-cloud-phone) — KVM 50 s, TCG 13,5 min, Tap 18,7 s, Install 2,1 min.
- [AutoMobile #18991](https://github.com/auto-mobile-oss/auto-mobile/issues/18991) — API-25–37-TCG-Matrix, Emulator 37, ARM-Images abgelehnt.
- [Simee: Android on Linux without KVM](https://github.com/kaeawc/simee) — Emulator-Peak 3,12–3,29 GB, TCG-Boot 2302 s.
- [Firebase Test Lab Pricing](https://firebase.google.com/docs/test-lab/usage-quotas-pricing) — 1 $/h virtuell, 5 $/h physisch, 60/30 min frei.
- [Android: adb over Wi-Fi](https://developer.android.com/tools/adb#wireless-android11-command-line) — Pairing, `adb connect`, Fragilität.
- [RN: Build Speed](https://reactnative.dev/docs/build-speed) — `--active-arch-only`, ABI-Reduktion.
- [Gradle: Build Environment](https://docs.gradle.org/current/userguide/build_environment.html) — Heap/Worker.

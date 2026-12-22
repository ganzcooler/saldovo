# E2E-Tests auf dem VPS: Flutter vs. React Native

Type: research
Status: resolved
Blocked by:

## Question

Können auf einem x86_64-VPS mit 4 vCPU und 8 GB RAM Android-E2E-Tests (Flutter `integration_test`, React Native Detox/Maestro) automatisiert und zuverlässig laufen — mit oder ohne KVM —, und ist das technologieunabhängig?

## Research brief

Kontext: Die aktuelle VPS ist ARM64 mit 2 Kernen/4 GB; Android-Builds, Emulator und App-Ausführung laufen bisher auf einem starken lokalen Rechner. Ein Upgrade auf **x86_64, 4 vCPU, 8 GB RAM** ist eine Option. Wenn danach **E2E-Tests automatisch auf dem VPS** laufen könnten — unabhängig davon, ob Flutter oder React Native gewählt wird —, wäre das ein Game Changer für die Stack-Entscheidung. Dieses Ticket prüft genau das; [Ticket 23](23-vps-upgrade-scenario.md) betrachtet Code+Tests und Builds, nicht E2E.

Prüfen und mit Quellen/Messwerten belegen:

1. **Virtualisierung:** Setzt der VPS `/dev/kvm` und nested virtualization voraus? Wie prüft man das (`/dev/kvm`, `vmx`/`svm`, `kvm-ok`)? Welche Provider/Profile bieten es, welche nicht? Was passiert ohne KVM?
2. **Android-Emulator:** Systemanforderungen, Headless-Betrieb (`-no-window`, `-gpu swiftshader_indirect`), AVD-RAM/Kerne, API-Level, Boot-Zeit, Stabilität auf 4 vCPU/8 GB. Reichen 8 GB, oder braucht es 16 GB? Disk/Swap.
3. **Flutter-E2E:** `integration_test`/`flutter drive` auf dem Emulator, headless, CI-Automatisierung; RAM/Zeit; gleichzeitiger Gradle-Build + Emulator; Abbruch-/Retry-Verhalten.
4. **React-Native-E2E:** Detox vs. Maestro auf dem Emulator; Metro/Build; native Module (`op-sqlite`, `quick-crypto`); RAM/Zeit; Stabilität; CI-Automatisierung.
5. **Automatisierung:** Emulator starten, auf Boot warten, Tests ausführen, Artefakte (Screenshots/Logs) sichern, Retries, Caching; Zeitbudget pro Lauf; parallele Jobs vermeiden.
6. **Ohne KVM:** Software-Emulation, physisches Gerät via `adb connect`/USB-over-IP, Cloud-Device-Farm; Trade-offs und ob das für Saldovo (keine Telemetrie, lokal) akzeptabel ist.
7. **Technologieunabhängigkeit:** Ist die E2E-Fähigkeit primär eine Infrastrukturfrage (KVM/Emulator), oder gibt es echte Unterschiede zwischen Flutter und RN bei Aufwand, Flakiness, Geschwindigkeit und Testtiefe?
8. **Host-Empfehlung:** Minimum/Empfehlung für 4C/8GB vs. 4C/16GB; Disk/Swap; Provider-Features; konkrete Emulator-/CI-Konfiguration.
9. **Messplan:** Wegwerf-App, Emulator booten, einen E2E-Test laufen lassen; Peak-RSS, Wandzeit, Disk; kein Produktcode.

Output: `.scratch/saldovo-mvp/research/24-e2e-tests-on-vps.md` mit Kurzfazit, Vergleichstabelle Flutter vs. RN, KVM-/Emulator-Realität, konkreter Host-/CI-Konfiguration, Kosten und klarer Empfehlung. Keine App-Implementierung; keine Commits/Branches/PRs.

## Answer

**Ergebnis:** E2E auf dem VPS ist primär eine KVM-/Host-Frage, keine Stack-Frage.

- **Upgrade allein reicht nicht:** Das geplante x86_64/4 vCPU/8 GB RAM-Upgrade (z. B. Hetzner CX33, 8,99 €/Monat) ermöglicht **keine** zuverlässigen E2E-Tests, weil Hetzner Cloud auf keinem Cloud-Plan nested virtualization/`/dev/kvm` bietet. Ohne KVM bootet ein aktueller Emulator (API 34–36) in 13–27 Minuten und ist für CI unbrauchbar.
- **Mit KVM:** 4C/8GB ist das absolute Minimum (ein Emulator ~3,1 GB + Gradle 2,5–4 GB, Build/Test serialisiert, 4–8 GB Swap); 16 GB sind empfohlen, 6C/24GB komfortabel.
- **Flutter vs. RN:** Flutter `integration_test` ist der einfachere/robustere E2E-Pfad; RN Detox ist machbar, aber teurer und flakier; Maestro ist stack-agnostisch, aber black-box.
- **Empfehlung:** E2E vorerst lokal auf dem starken Rechner mit physischem Gerät; das VPS-Upgrade nur für Code/Tests/Builds; wenn E2E auf dem VPS zwingend ist, KVM-fähigen Host mit 16 GB+ wählen (Contabo VDS S ~54 €/Monat, Hetzner AX42 ~99 €/Monat, GCE/AWS/Azure nested ~140 $/Monat). Das Upgrade allein erfüllt den „Game Changer“ nicht.

Details, Messwerte, Provider-Matrix, Kosten und Messplan: [Research-Dokument](../research/24-e2e-tests-on-vps.md).

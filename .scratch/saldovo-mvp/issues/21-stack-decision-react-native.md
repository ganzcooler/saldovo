# Stack-Entscheidung: Flutter vs. React Native

Type: grilling
Status: resolved
Blocked by: 20, 22, 23, 24

## Question

Soll Saldovo den technischen Stack von Flutter auf React Native wechseln — und falls ja, in welcher Ausprägung (Expo vs. bare, Datenzugriff, Krypto, UI/Navigation) — unter Abwägung von Produktrisiko, Ökosystem/Team-Fit, Performance, Wartbarkeit und den harten Randbedingungen?

## Decision areas

- **Auslöser/Gewichtung:** Warum kommt RN überhaupt in Betracht? Beim aktuellen Stand ist der primäre Treiber die **Entwicklung auf dem VPS mit 2 Kernen/4 GB RAM**; zu prüfen ist, ob RN dort tatsächlich weniger Ressourcen braucht als Flutter (Ticket 22). Weitere mögliche Treiber: Team-Fit, Ökosystem, iOS-Optionalität, Geschwindigkeit, Hiring.
- **Harte Kriterien:** Android-only v1, minSdk 26, 50k/FTS5, Argon2id + AES-GCM, Biometrie, Datei-Import/-Export, GPL-3.0, keine Telemetrie, Release ohne `INTERNET`-Permission, lokale CI, Cold Start/60fps.
- **Variante:** Expo (managed/prebuild) vs. bare RN; New Architecture; OTA/Updates (oder bewusst kein OTA); Build-Reproduzierbarkeit.
- **Konsequenzen:** Welche bisherigen Entscheidungen werden ersetzt (01 Stack, 03 drift, 04 Flutter-Pakete, 07 Architektur/Test, 08 Material 3), welche bleiben (Scope, Domain, UX, Backup-Format, CSV-Verhalten)?
- **Reihenfolge:** Falls RN: 1,5–2-Tage-Spike S1–S5 als Task-Ticket (SQLite/50k, Krypto/Backup, Android-Sicherheit/No-`INTERNET`, UI-Shell, lokale CI); danach die Revisions-Tickets graduieren und die Spec (Ticket 18) entblocken.
- **Fallback:** Wenn RN die harten Kriterien nicht erfüllt, auf dem VPS nicht leichter ist oder kein belegbarer Team-/Ökosystem-Grund vorliegt: bei Flutter bleiben und die Revision schließen.

## Notes

- Research-Grundlage: [Ticket 20](20-react-native-feasibility.md); Details im [Research-File](../research/20-react-native-feasibility.md).
- **Research-Empfehlung:** No-Go für einen Wechsel in v1, solange kein belegbarer Team-/Ökosystem-Grund vorliegt. RN ist technisch machbar mit **Expo Prebuild + RN 0.88 + Hermes V1 + op-sqlite 19 + react-native-quick-crypto 1.1.10 + React Navigation 7 + eigenem Design-System**; die neuen Risiken liegen bei Backup/DEFLATE, SQLite-Migrationen, Release ohne `INTERNET`, 16-KB-Pages und App-Größe.
- Diese Entscheidung ist HITL; sie wird mit dem Menschen getroffen, nicht allein aus der Research abgeleitet.
- Bei RN-Wechsel werden die technischen Teile von 01/03/04/07/08 sowie 17/18 revidiert; die Produkt-/Domänen-/UX-Entscheidungen bleiben gültig.
- Output: Go/No-Go, gewählte Variante, Liste der zu revidierenden Tickets/Dateien, Begründung.

## Answer

**Entscheidung: Flutter bleibt.** React Native wird für v1 nicht weiterverfolgt.

**Begründung:**

- **Kein Ressourcen-Grund:** Code und Host-Tests brauchen bei keinem der Stacks das Android SDK. Flutter `analyze`/`test` brauchen ~0,9–1,0 GB und laufen auf dem aktuellen ARM64-VPS; RN Jest/`tsc` sind mit ~0,2–0,7 GB etwas leichter, aber der Unterschied rechtfertigt keinen Wechsel. Auf x86_64/4C/8GB ist Flutter beim Release-Build sogar leichter und schneller (4–7 min vs. 8–15 min kalt).
- **Kein E2E-Vorteil:** E2E auf dem VPS ist primär eine KVM-Frage. Das geplante Upgrade (Hetzner Cloud) bietet kein nested virtualization; ohne KVM ist der Emulator unbrauchbar. E2E bleibt lokal am starken Rechner mit physischem Gerät — das funktioniert mit beiden Stacks, Flutter `integration_test` ist der einfachere Pfad.
- **Technisch machbar, aber riskanter:** RN ist mit Expo Prebuild + RN 0.88 + op-sqlite 19 + quick-crypto 1.1.10 + React Navigation 7 machbar. Die neuen Risiken liegen bei Backup/DEFLATE, SQLite-Migrationen ohne drift-Äquivalent, Release ohne `INTERNET` (Expo-Defaults), 16-KB-Pages und höherer Upgrade-Frequenz.
- **Flutter ist für dieses Profil die günstigere Wahl:** bereits evaluierte Pakete (`drift`, `cryptography`, `local_auth`, `share_plus`, `file_picker`), echte Host-Tests für SQLite/Krypto, niedrigere Toolchain-Komplexität und eine bereits entschiedene Architektur/Teststrategie/Design-System.
- **Kein belegbarer Team-/Ökosystem-/Hiring-Grund für RN.** RN-only-Bibliotheken, die für Saldovo entscheidend wären, gibt es nicht. iOS ist mit Flutter ebenfalls möglich; beide brauchen dafür macOS + Xcode.

**Konsequenzen:**

- Die technischen Entscheidungen aus [01](01-scope-und-grundsatzentscheidungen.md), [03](03-sqlite-performance-50k.md), [04](04-encrypted-backup.md), [07](07-architecture-testing.md), [08](08-design-system-navigation.md) und [17](17-sqlite-schema.md) bleiben unverändert gültig. Es werden **keine** RN-Revisions-Tickets angelegt.
- E2E bleibt lokal am starken Rechner mit physischem Android-Gerät; kein E2E-VM, kein Emulator auf dem VPS.
- Das VPS-Upgrade bleibt optional. Wenn ja, dann **x86_64, 4 vCPU, 8 GB RAM, 80 GB Disk** für Komfort und optionale Builds — nicht für E2E.
- [Ticket 17](17-sqlite-schema.md) und [Ticket 18](18-spec-consolidation.md) sind nicht mehr durch diese Entscheidung blockiert.
- Eine spätere RN-Neubewertung braucht einen neuen Effort/ADR und einen belegbaren Team-/Ökosystem-Grund.

Research-Grundlagen: [20](20-react-native-feasibility.md), [22](22-build-resources-vps.md), [23](23-vps-upgrade-scenario.md), [24](24-e2e-tests-on-vps.md).  
ADR: [0005 Flutter for the local Android MVP](../../../docs/adr/0005-flutter-for-the-android-mvp.md).

## Comments

- 2026-12-09: Zwischenstand aus dem Grilling.
  - **Q1 (Treiber):** Primär die Entwicklung auf dem VPS (2 Kerne, 4 GB RAM); Flutter + Android SDK wird als zu ressourcenhungrig empfunden. Präzisierung: Auf dem VPS wird nur Code geschrieben und die Testsuite ausgeführt; Android-Builds, Emulator und App-Ausführung laufen auf einem starken lokalen Rechner, und auf dem VPS soll kein Android SDK installiert werden. Die Annahme „RN braucht weniger“ wird in [Ticket 22](22-build-resources-vps.md) für den Code+Test-Betrieb ohne Android SDK geprüft. Zusätzlich wird in [Ticket 23](23-vps-upgrade-scenario.md) der Upgrade-Fall **x86_64, 4 Kerne, 8 GB RAM** betrachtet (Code+Tests und optional Builds auf dem VPS). [Ticket 24](24-e2e-tests-on-vps.md) prüft, ob nach dem Upgrade **E2E-Tests automatisiert auf dem VPS** laufen können — das wäre ein Game Changer und ist ein zusätzliches Entscheidungskriterium.
  - **Q2 (Entscheidungsmodus):** Noch offen; Begriff „zeitboxige Evaluierung“ muss erklärt werden.
  - **Q3 (iOS):** iOS ist nicht in v1, soll später aber möglich sein; der Stack darf iOS nicht verbauen. v1 bleibt Android-only.
  - **Q4 (was bleibt):** Empfehlung akzeptiert — Scope, Domain, UX, Backup-Format und CSV-Verhalten bleiben; nur technische Entscheidungen werden revidiert.
  - **Q5 (harte Kriterien):** Anforderungen bleiben bestehen; „Release ohne `INTERNET`“ muss noch erklärt werden.
  - **Q6 (Ticketzuschnitt):** Empfehlung akzeptiert — Revisions-Tickets erst nach der Stack-Entscheidung aus dem Fog graduieren.
- 2026-12-09: [Ticket 22](22-build-resources-vps.md) ist resolved. Für Code und Host-Tests braucht keiner der Stacks das Android SDK; Flutter hat die höhere Test-Fidelity, RN ist bei reinen Host-Tests nur marginal leichter. Der VPS-Ressourcen-Treiber trägt den RN-Wechsel nicht mehr.
- 2026-12-09: [Ticket 24](24-e2e-tests-on-vps.md) ist resolved. Das geplante x86_64/4C/8GB-Upgrade ermöglicht keine zuverlässigen E2E-Tests, weil Hetzner Cloud kein KVM/nested virtualization bietet; mit KVM wären 16 GB+ und ein teurerer Host nötig. E2E ist damit kein Game Changer und kein Stack-Grund; Empfehlung bleibt E2E lokal auf dem starken Rechner.
- 2026-12-09: [Ticket 23](23-vps-upgrade-scenario.md) ist resolved. Das Upgrade löst den ARM64-Blocker, macht Code+Tests komfortabel und Android-Builds auf dem VPS realistisch (Flutter 4–7 min kalt, RN 8–15 min kalt; 4 GB Swap, 80 GB Disk). Es bleibt **kein Ressourcen-Grund für RN**; Flutter ist beim Build leichter und bei Host-Tests testnäher. **Alle Research-Blocker sind damit resolved.** Empfehlung: **Flutter behalten**; RN nur bei einem belegbaren Team-/Ökosystem-/Hiring-Grund. Die Entscheidung wird mit dem Menschen final bestätigt.
- 2026-12-09: Q2 (zeitboxige Evaluierung) und Q5 (Release ohne `INTERNET`) wurden erklärt; die Anforderungen bleiben bestätigt. Der Mensch hat **Flutter als Stack gesetzt**. Die Entscheidung steht in `## Answer`; das Ticket ist resolved.

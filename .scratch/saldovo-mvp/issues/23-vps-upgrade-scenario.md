# VPS-Upgrade-Szenario: x86_64, 4 Kerne, 8 GB RAM

Type: research
Status: resolved
Blocked by:

## Question

Wie verändert ein VPS-Upgrade auf **x86_64, 4 vCPU und 8 GB RAM** die Stack-Entscheidung — sowohl für Code+Tests ohne Android SDK als auch optional für Android-Release-Builds auf dem VPS?

## Research brief

Kontext: Die aktuelle VPS ist ARM64 mit 2 Kernen/4 GB; dort laufen nur Code und Testsuites, Android-Builds/Emulator/App-Ausführung übernimmt ein starker lokaler Rechner. [Ticket 22](22-build-resources-vps.md) untersucht dieses aktuelle Profil. Dieses Ticket betrachtet den Upgrade-Fall und den Delta:

- **Szenario B — Upgrade, Code+Tests ohne Android SDK:** x86_64, 4 vCPU, 8 GB RAM. Flutter (Dart Analysis Server, `flutter test`) vs. React Native (Node, TypeScript-Server, Jest/Metro); RAM/CPU/Disk; sinnvolle Parallelität (`flutter test --concurrency`, Jest `--maxWorkers`); wie viel komfortabler als 2 Kerne/4 GB.
- **Szenario C — Upgrade, Android-Builds auf dem VPS:** x86_64, 4 vCPU, 8 GB RAM, Android SDK/Gradle/NDK vorhanden. Ist ein Release-Build realistisch? Erster vs. inkrementeller Build; OOM-Risiko; Disk; Gradle-/Kotlin-Daemon; ABI-Splits; Flutter vs. RN mit `op-sqlite`/`quick-crypto` (NDK/CMake); Swap-Bedarf; Build-Zeiten. Emulator weiterhin nicht einplanen.
- **Vergleich:** Delta zum aktuellen ARM64/2C/4GB-Profil aus Ticket 22. Welche Probleme löst das Upgrade (ARM64-Toolchain, RAM, Parallelität), welche bleiben (Android SDK/Gradle-Kosten, Disk, 2 vs. 4 Kerne)?
- **Entscheidungswirkung:** Ändert das Upgrade die Empfehlung? Wenn RN nur wegen der VPS-Ressourcen in Betracht kam: Bleibt nach dem Upgrade überhaupt ein Grund für RN? Wenn Flutter auf ARM64 der Blocker war: Wird Flutter auf x86_64 die klar bessere Wahl?
- **Host-Empfehlung:** Reichen 4 vCPU/8 GB für Code+Tests? Für Builds? Wie viel Disk/Swap? Konkrete Gradle-/Flutter-/RN-Konfigurationen für beide Szenarien.
- **Messplan:** Minimaler Wegwerf-Benchmark (kein Produktcode), der die Zahlen auf x86_64/4C/8GB bestätigt.

Output: `.scratch/saldovo-mvp/research/23-vps-upgrade-scenario.md` mit Vergleichstabelle (aktuell vs. Upgrade), Messwerten/Quellen, konkreter Host-/Toolchain-Konfiguration und klarer Empfehlung, ob das Upgrade die Stack-Entscheidung ändert. Keine App-Implementierung; keine Commits/Branches/PRs.

## Answer

**Empfehlung: Auf x86_64, 4 vCPU, 8 GB RAM und 80 GB Disk upgraden (z. B. Hetzner CX32), 4 GB Swap, CLI-only; bei Flutter bleiben.** Details: [research/23-vps-upgrade-scenario.md](../research/23-vps-upgrade-scenario.md).

1. **ARM64-Blocker gelöst:** x86_64 ist die offizielle Host-Architektur für Flutter, `aapt2`/`zipalign`/`adb`, den stabilen NDK und `hermesc`. Die `Exec format error`-Klasse aus Ticket 22 entfällt; das Ziel-ABI bleibt arm64.
2. **Code+Tests:** 4C/8 GB sind komfortabel. Die aktuelle VPS hat 2,1–2,4 GiB Idle-Belegung, 1,3–1,7 GiB verfügbar und 2,3–2,7 GiB Swap belegt; auf 8 GB bleiben ca. 5,5–6 GiB, und 4 Kerne erlauben 3–4 Test-Worker statt 1–2.
3. **Builds:** 4C/8 GB reichen für einen Release-Build zur Zeit, wenn nur `arm64` gebaut wird, kein Emulator eingeplant wird, 4 GB Swap und 80 GB Disk vorhanden sind. Projektion: Flutter kalt 4–7 min / Peak 3,5–4,5 GB; RN mit op-sqlite/quick-crypto kalt 8–15 min / Peak 5–6,5 GB; inkrementell Flutter 20–60 s, RN 1–3 min (JS) bzw. 2–5 min (nativ). 40 GB Disk sind zu knapp, 80 GB empfohlen.
4. **Korrektur zu Ticket 22:** Flutter 3.50.2 braucht für Android-Builds doch NDK/CMake. Das Gradle-Plugin ruft `forceNdkDownload` auf und setzt einen leeren CMake-`externalNativeBuild`, damit AGP den NDK 28.2.13676358 (722 MB Download) provisioniert. Flutter kompiliert keinen Saldovo-C++-Code, aber NDK/CMake sind Teil des Build-Setups; der Disk-Vorteil gegenüber RN ist kleiner als in Ticket 22 angenommen. RN bleibt beim Build schwerer, weil es SQLite und OpenSSL tatsächlich kompiliert.
5. **Stack-Entscheidung:** Nach dem Upgrade bleibt **kein Ressourcen-Grund für RN**. Beide Stacks sind für Code+Tests komfortabel; Flutter ist beim Build leichter und bei Host-Tests testnäher (drift/`sqlite3` + `cryptography` echt, RN mockt `op-sqlite`/`quick-crypto`). Flutter bleibt die günstigere Wahl, solange kein belegbarer Nicht-Ressourcen-Grund (Team-Fit, gemeinsame Codebasis, RN-only-Ökosystem) für RN vorliegt. Das Upgrade ändert die Empfehlung damit nicht in Richtung RN, sondern stärkt Flutter.
6. **Abgrenzung:** E2E-Tests/Emulator auf dem VPS sind nicht Teil dieses Tickets und werden in [Ticket 24](24-e2e-tests-on-vps.md) untersucht. Szenario C betrachtet nur Builds.

## Comments

- 2026-12-09: Research abgeschlossen. Die NDK-Korrektur zu Ticket 22 steht in §5.2 des Research-Dokuments; E2E/Emulator ist bewusst Ticket 24.

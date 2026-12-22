# Wayfinder Map: VPS-Upgrade für die Flutter-Entwicklung

## Destination

Entscheidung, ob der aktuelle ARM64-VPS (2 vCPU, 4 GB RAM, 40 GB SSD) auf x86_64 mit 4 vCPU, 8 GB RAM und 160 GB SSD upgegradet wird — mit Fokus auf die tägliche Entwicklung der Saldovo-Flutter-App.

## Notes

- **Planung, keine Umsetzung.** Diese Map endet mit einer begründeten Upgrade-/Nicht-Upgrade-Empfehlung; Server-Migration, Provider-Kauf und Implementierung sind ein separater Schritt.
- **Domäne:** Saldovo, lokales Android-Kern-MVP, UI Deutsch, Code/DB/Glossar Englisch. `GLOSSARY.md` und `docs/adr/` sind die Referenz.
- **Stack ist gesetzt:** Flutter ([ADR 0005](../../docs/adr/0005-flutter-for-the-android-mvp.md)); ein erneuter Stack-Vergleich ist nicht Teil dieser Map.
- **Baut auf bestehender Research auf:** [Ticket 22](../saldovo-mvp/issues/22-build-resources-vps.md), [Ticket 23](../saldovo-mvp/issues/23-vps-upgrade-scenario.md) und [Ticket 24](../saldovo-mvp/issues/24-e2e-tests-on-vps.md) haben die VPS-Ressourcen bereits untersucht. Neu zu prüfen sind der Delta-Fall **160 GB SSD** statt 80 GB und die konkrete Flutter-Entwicklungsperspektive.
- **Ist-Zustand (2026-12-22):** `aarch64`, 2 vCPU, 3,7 GiB RAM, 4 GiB Swap, 38 GB Disk mit 20 GB belegt (16 GB frei).
- **Skills:** `research` für die AFK-Recherche; bei Bedarf `domain-modeling` für Begriffe.

## Decisions so far

- [VPS-Upgrade im Hinblick auf die Flutter-App-Entwicklung](issues/01-vps-upgrade-flutter-entwicklung.md): Upgrade lohnt sich für die tägliche Flutter-Entwicklung moderat bis deutlich (größter Hebel RAM 4→8 GB, dann CPU 2→4 vCPU, x86_64 als Gatekeeper für optionale Builds), aber **80 GB SSD reichen**; 160 GB sind für Flutter überdimensioniert und bei Hetzner unverhältnismäßig teuer. 2C/4GB bleibt für Code+Host-Tests mit Tuning nutzbar; E2E bleibt ohne KVM lokal. Details: [Research](research/01-vps-upgrade-flutter-entwicklung.md).

## Not yet specified

Keine offenen Research-Fragen im Rahmen dieser Map; die Entscheidung über Konfiguration/Kauf liegt beim Menschen. Der Messplan in §9 des Research-Dokuments ersetzt die Projektionen, sobald App-Code existiert.

## Out of scope

- Produktspec, App-Implementierung und Stack-Neuwahl (Flutter bleibt gesetzt).
- E2E-Tests/Emulator auf dem VPS: bereits in [Ticket 24](../saldovo-mvp/issues/24-e2e-tests-on-vps.md) als unpraktikabel ohne KVM bewertet.
- Durchführung der Server-Migration und Provider-Buchung.
- Hosted CI/Cloud-Dienste; die lokale CI-Pipeline aus Ticket 07 bleibt wie beschlossen.

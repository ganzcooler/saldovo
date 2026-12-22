# React-Native-Machbarkeit für Saldovo

Type: research
Status: resolved
Blocked by:

## Question

Welche React-Native-Varianten und -Bibliotheken erfüllen die harten Randbedingungen von Saldovo, und welche Risiken, offenen Punkte und Upgrade-Kosten entstehen gegenüber dem bisherigen Flutter-Stack?

## Research brief

Kontext: Lokales Android-Kern-MVP, Android-only v1 (minSdk 26), 50k Buchungen/10 Jahre, SQLite inkl. FTS5, Argon2id + AES-256-GCM, Biometrie/App-Sperre, Datei-Import/-Export (CSV, verschlüsseltes Backup), deutsche UI, GPL-3.0, keine Telemetrie, Release ohne `INTERNET`-Permission, lokale CI ohne Hosted-CI, Cold Start <2s auf Midrange, Liste 60fps, Speichern <100ms.

Prüfen und mit Quellen/Versionen (Stand Dezember 2026) belegen:

1. **Variante:** Expo (managed/prebuild) vs. bare React Native; New Architecture/Hermes; Auswirkungen auf native Module, Build-Reproduzierbarkeit und Offline-Zwang.
2. **Datenzugriff:** op-sqlite, expo-sqlite, react-native-nitro-sqlite o. ä.; SQLite-Version, FTS5, WAL, Migrationen, Schema-Tooling, Background-Thread/JSI, Transaktions- und Query-Performance bei 50k. Welche Teile der [Research 03](03-sqlite-performance-50k.md) bleiben gültig?
3. **Krypto/Backup:** Argon2id (64 MiB, t=3, p=1), AES-256-GCM, CSPRNG, NFC-Normalisierung, Streaming/Datei-I/O; react-native-quick-crypto, libsodium, WebCrypto-Polyfills, native Bindings. Reifegrad, Auditierbarkeit, Plattformbeschleunigung.
4. **App-Sperre/Sicherheit:** Biometrie/PIN, Keychain/Keystore, `FLAG_SECURE`, Android-Auto-Backup-Abschaltung, FileProvider/Share/SAF, sichere Passphrase-Felder.
5. **UI/Navigation/i18n:** React Navigation/Expo Router, Komponenten-/Theme-Ansatz (Headless/UI-Kit), Fonts/tabellarische Ziffern, Dynamic Type/Accessibility, i18next/react-intl, deutsche Formatierung.
6. **State/Formulare/Validierung:** Zustand/Redux Toolkit/TanStack Query, react-hook-form + zod o. ä.; Testbarkeit.
7. **Testing/CI:** Jest, React Native Testing Library, Detox/Maestro, E2E auf Emulator, Golden-/Screenshot-Tests, lokale Pipeline, TypeScript strict, Linting/Formatierung.
8. **Betrieb:** Release-Build ohne `INTERNET`-Permission (Debug-Dev-Server vs. Release), OTA-/Update-Politik (Expo Updates vs. kein OTA), App-Größe, Cold Start, Hermes, native Upgrades, GPL-3.0-Kompatibilität der Abhängigkeiten, Wartungsrisiko.
9. **Migration:** Da noch kein App-Code existiert: Welche Entscheidungen/Tickets sind nur Flutter-spezifisch, welche bleiben gültig? Welcher Spike würde die Entscheidung am schnellsten absichern?

Output: `.scratch/saldovo-mvp/research/20-react-native-feasibility.md` mit Empfehlung, Vergleichstabelle, Versions-/Quellenangaben, Risiken und einer Liste „must spike before deciding“. Keine App-Implementierung; ein kleines Wegwerf-Benchmark/Spike ist okay, wenn es die Empfehlung stützt.

## Answer

Research-File: [20-react-native-feasibility.md](../research/20-react-native-feasibility.md)

**Empfehlung:** **No-Go für einen Wechsel in v1**, es sei denn, ein konkreter Team-/Ökosystem-Grund (RN-Erfahrung, gemeinsame RN-Codebasis, Hiring) wiegt schwerer. RN ist technisch machbar — alle harten Kriterien sind mit **Expo Prebuild + RN 0.88/Hermes V1 + op-sqlite 19 (FTS5) + react-native-quick-crypto 1.1.10 + React Navigation 7 + eigenem Design-System + i18next/Intl** erfüllbar —, aber der Wechsel bringt ohne iOS-Scope keinen Produktvorteil und erkauft sich neue native Risiken: DEFLATE/Backup-Swap, SQLite-Migrationen ohne drift-Äquivalent, Release ohne `INTERNET` trotz Expo-Defaults, 16-KB-Pages, App-Größe und höhere Upgrade-Frequenz. Die SQLite-Strategie aus Research 03 (WAL, Keyset, partielle Indizes, FTS5, Covering-Indizes, On-the-fly-Aggregate) bleibt auf SQL-Ebene vollständig gültig; Flutter-spezifisch sind drift/Isolate, die Paketwahl aus 04 sowie Architektur/Test/UI aus 07/08/09.

**Kritische Befunde:** (1) op-sqlite 19.0.7 bietet einen dedizierten DB-Thread, FTS5 und `getDbPath()`; der stabile Drizzle-op-sqlite-Treiber ist mit ≥17 defekt (Fix nur 1.0-RC), daher handgeschriebenes SQL + `PRAGMA user_version` + Migrationstests. (2) quick-crypto 1.1.10 liefert Argon2id, AES-256-GCM und CSPRNG nativ (OpenSSL, Audit 2026); DEFLATE braucht ein kleines lokales Kotlin-Modul, weil pure-JS bei 20–30 MB blockiert. (3) Expo/`expo-file-system` setzen `INTERNET` und Storage-/Media-Permissions; ein Release-Source-Set mit `tools:node="remove"` plus `aapt`-CI-Gate löst das. (4) React Navigation 7.5.3 ist stabil, 8 ist Alpha; FlashList v2, TanStack Query/Zustand, RHF/Zod, Jest/RNTL/Maestro und eine lokale `tool/ci.sh`-Pipeline decken UI/State/Test/CI ab. (5) Der kleinste absichernde Schritt ist ein 1,5–2-Tage-Spike auf echtem Midrange-Gerät: 50k/FTS5/60fps/Cold Start/Save-p95, Argon2id/AES-GCM/Backup-Roundtrip, Release ohne `INTERNET` + Auto-Backup/Biometrie/FLAG_SECURE, UI-Shell und lokale CI.

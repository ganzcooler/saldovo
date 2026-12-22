# Flutter for the local Android MVP

Saldovo uses **Flutter (stable)** for the local Android MVP: Dart, drift with bundled SQLite, Riverpod, go_router, freezed, intl, local_auth, and cryptography. React Native was evaluated as an alternative and rejected for v1.

The evaluation was triggered by the assumption that React Native would be lighter on a 2-core/4 GB ARM64 VPS. The research showed that code and host tests need no Android SDK in either stack: Flutter `pub get`/`analyze`/`test` run with the Flutter/Dart SDK alone, and RN Jest/`tsc`/ESLint/Metro run with Node alone. Flutter has the higher host-test fidelity because drift/sqlite3 (including FTS5) and cryptography run as real host tests, while RN's native `op-sqlite` and `quick-crypto` can only be mocked or bridged through Node adapters without the native JSI binding. On an upgraded x86_64/4C/8 GB host, Flutter's release build is also lighter and faster than RN with the required native modules. React Native is technically feasible (Expo Prebuild + RN 0.88 + op-sqlite 19 + quick-crypto 1.1.10 + React Navigation 7), but it adds native risk in backup/DEFLATE, SQLite migrations without a drift equivalent, release builds without the `INTERNET` permission, 16-KB page compatibility, and a faster upgrade cadence. E2E tests stay local on a physical Android device; there is no business case for KVM-capable VPS hosting or an emulator in CI.

## Considered Options

- **Flutter (chosen):** One evaluated toolchain, bundled SQLite with drift migrations, real host tests for SQLite and crypto, first-party `integration_test`, and the existing architecture/test/design decisions remain valid. Dart has a smaller ecosystem and hiring pool than TypeScript, and the official Linux SDK is x86_64-only; ARM64 hosts need the Snap or a source build.
- **React Native:** Larger TypeScript/JS ecosystem and hiring pool, native UI views, and possible code sharing with other RN projects. It would require redoing the technical decisions and adds native-module risk exactly where Saldovo is most sensitive: encrypted backup, SQLite migrations, release permissions, and app size. Its resource advantage on the current VPS is marginal and does not survive the removal of the Android SDK from the VPS workflow.
- **Keep the current stack without re-evaluating:** Rejected because the VPS assumption was material to the product planning; the evaluation confirmed Flutter rather than overturning it.

## Consequences

- Scope, domain model, UX, backup format, CSV behavior, performance budgets, and the Flutter-specific technical decisions in Tickets 01/03/04/07/08/17 remain valid. There is no RN revision ticket.
- E2E runs locally on a physical Android device attached to the strong development machine; the VPS is not an E2E host. A VPS upgrade to x86_64/4 vCPU/8 GB/80 GB is optional and only improves code/test comfort or enables Android builds on the VPS.
- The release build still ships without the `INTERNET` permission; debug builds may declare it for tooling. No telemetry, no cloud, GPL-3.0.
- React Native can be re-evaluated only as a new effort with a concrete, evidenced team/ecosystem/hiring reason (or a changed iOS/scope calculus), and then with a fresh ADR and the S1–S5 spike from Ticket 20. It is not a fallback that can be switched mid-spec.

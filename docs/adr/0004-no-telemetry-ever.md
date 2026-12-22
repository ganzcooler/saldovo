# No telemetry, ever

Saldovo collects and transmits no telemetry: no analytics, no crash reporting, no remote logging, no usage metrics, and no third-party SDK that phones home. This is a permanent product constraint, not a v1 scope cut. Diagnostics stay on the device and leave it only when the user explicitly exports them.

## Considered Options

- **Anonymous crash and analytics SDK:** faster bug triage and product insight, but contradicts the product promise and adds a network dependency.
- **Opt-in telemetry:** still requires network permissions and a consent flow; rejected as incompatible with the app's message.
- **No telemetry at all:** slower diagnosis, mitigated by local rotating logs and an on-device diagnostics screen the user can export.

## Consequences

- Bug reports rely on logs the user chooses to share; there is no automatic crash feed.
- Product decisions cannot lean on usage analytics.
- Every dependency is reviewed for outbound data; the release build ships without the `INTERNET` permission unless a future feature genuinely requires it (v1 needs none). Debug builds may declare it for the Flutter tooling.
- Local error logs, diagnostics, backups, and CSV files never leave the device on their own.
- Error logs stay on device: rotating files with a 20 MB total budget, warning/error level, and no financial data (no amounts, titles, payees, or account names). Users can export or delete them from the diagnostics screen.

# Scope & Grundsatzentscheidungen v1.0

Type: grilling
Status: resolved

## Question

Welchen Scope, welche Grundsatzentscheidungen und welche Leitplanken hat das lokale Kern-MVP?

## Answer

**Ziel:** Build-ready Spec für das lokale Android-Kern-MVP; Implementierung ist ein separater Effort. Spec-Artefakt: `.scratch/saldovo-mvp/spec.md`.

**In Scope (v1.0):**

- Manuelle Erfassung von Ausgaben, Einnahmen und Umbuchungen; Bearbeiten/Löschen; Undo.
- Betrag-first-Flow: System-NumPad, Default Typ Ausgabe, Betrag → Bezeichnung → Speichern mit Defaults; Vorschläge/Autocomplete; Last-Used-Defaults; Datum heute.
- Konten: nur Vermögen/Verbindlichkeit; EUR; Anfangsbestand; Archivierung; Umbuchungen.
- Kategorien: flach, Icon/Farbe, Standard-Set, eigene; Ausgaben/Einnahmen.
- Budgets: stehend pro Kategorie (gilt bis zur Änderung), Verbrauch monatlich, kein Rollover, einfache Momentaufnahme.
- Startseite: laufender Monat, Kontostände, einfache Budgets, Kategorienausgaben mit Vergleich, Cashflow, Vermögensdelta, letzte Buchungen.
- Transaktionsliste: Suche, Filter, Gruppierung, Pagination.
- Auswertungen: Monatsrückblick (abgeschlossener Kalendermonat) mit Cashflow, Kategorien, Budget vs. Ist, Vermögensentwicklung inkl. automatischer Prognose; 12-Monats-Trend.
- CSV-Import (Gestaltung offen).
- Verschlüsseltes lokales Backup (Export/Import).
- Optionale App-Sperre.
- Onboarding.
- 3 Bottom-Tabs + FAB; Material 3; Light/Dark.
- Deutsche UI, englischer Code/DB; GPL-3.0; keine Telemetrie.
- Sync-ready Datenmodell (UUIDs, `updated_at`, Soft Deletes), aber keine Sync-Implementierung.

**Out of Scope (v1.1+):**

Cloud-Sync, Premium/IAP, iOS, Notification-Import, Bankverbindungen, wiederkehrende Buchungen, Multi-Währung, Splits, Belege, Investments, Widgets, Web/Desktop, Shared Household, CSV-Export, PDF-Reports, App-Store-Release.

**Entscheidungen:**

- **Buchungsmodell:** Single-Entry. Eine Buchung hat Typ (`expense`/`income`/`transfer`), Betrag in Integer-Cent, Datum, Bezeichnung, Notiz, Konto; Umbuchung zusätzlich Zielkonto. Umbuchung ist eine Buchung und zählt nicht als Einnahme/Ausgabe.
- **Erfassung:** Typ-Default Ausgabe; System-NumPad (kein eigenes Flutter-NumPad); Betrag zuerst; Enter → Bezeichnung; Vorschläge häufig + zuletzt; Auswahl übernimmt Last-Used-Felder; Speichern mit Defaults; Undo-Snackbar; Datum heute (nur Datum in der UI).
- **Startseite:** aktueller Monat; Kontostände prominent; Budgets nur Momentaufnahme, keine Ampel/Hochrechnung; Kategorienausgaben mit Vormonatsvergleich; keine Prognose auf der Startseite.
- **Reports:** Monatsrückblick für letzten abgeschlossenen Kalendermonat (Monat wechselbar); Cashflow, Kategorien vs. Vormonat, Budget vs. Ist, Vermögensentwicklung + automatische Prognose, 12-Monats-Trend. Prognose ohne manuellen Input.
- **Konten:** nur `asset`/`liability`; EUR only; Verbindlichkeiten negativ; Anfangsbestand; Archivierung; Umbuchungen zwischen allen Konten. Keine Giro/Bargeld-Untertypen in v1; Kontonamen sind frei.
- **Sicherheit:** SQLite im App-Sandbox; Android-Auto-Backup für DB deaktivieren; optionale Biometrie/PIN-Sperre; Backup-Datei AES-256-GCM + Argon2id; Restore ersetzt alle Daten nach Bestätigung.
- **Navigation:** Start / Buchungen / Auswertungen; zentraler FAB öffnet Erfassung als Vollbild-Modal.
- **Stack:** Flutter stable, minSdk 26; drift + sqlite3_flutter_libs; Riverpod; go_router; freezed/json_serializable; intl; local_auth; cryptography + argon2.
- **Performance:** 50k Buchungen/10 Jahre; Cold Start <2s (Midrange); Liste 60fps; Monatsreport <300ms; Speichern <100ms.
- **Lizenz/Sprache:** GPL-3.0; deutsche UI; Code/DB englisch; ARB von Tag 1; Englisch später; keine Telemetrie; Produktname Saldovo.

## Comments

- 2026-12-07: Scope-Änderung — wiederkehrende Buchungen sind jetzt in v1 (minimaler Catch-up-Umfang, keine exakte Hintergrundgarantie). Neues Ticket: [19 – Wiederkehrende Buchungen](19-recurring-transactions.md).
- 2026-12-07: Durch [Ticket 06](06-domain-model.md) präzisiert/überholt: Buchungszeitpunkt inkl. Uhrzeit (lokal, keine Future-Dates), Kategorien untypisiert, UI-Bezeichnung „Monatsbericht“, keine Audit-Timestamps/`updated_at` (UUIDv7 + Soft Delete), Payee als optionales externes Feld, Titel Pflicht.
- 2026-12-09: Stack-Revision angestoßen. Die Flutter-Festlegung ist bis zur Entscheidung in [Ticket 21](21-stack-decision-react-native.md) vorläufig; Research-Grundlage: [Ticket 20](20-react-native-feasibility.md). Scope, Domänenmodell, UX und Backup-Format bleiben unberührt.
- 2026-12-09: Stack-Revision abgeschlossen. **Flutter bleibt** ([Ticket 21](21-stack-decision-react-native.md)); React Native ist technisch machbar, aber ohne belegbaren Team-/Ökosystem-Grund verworfen. Scope und Stack aus diesem Ticket gelten unverändert.
- 2026-12-12: Budgetmodell präzisiert: stehender Betrag pro Kategorie statt Monatsdatensatz; der Verbrauch wird monatlich neu berechnet. Details: [Ticket 11](11-budget-model.md), [ADR 0006](../../../docs/adr/0006-standing-category-budgets.md).

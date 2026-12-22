# Produktname, Branding & technische Bezeichner

Type: grilling
Status: resolved
Blocked by:

## Question

Wie ist Saldovo für v1 gebrandet (Farb-/Typografie-Abweichungen, Splash, In-App-Verwendung) und welche offenen technischen Bezeichner (App-Label, finale Paket-/Application-ID) werden festgelegt?

## Notes

- **Aus der Map:** Branding/App-Icon und die letzten offenen Bezeichner sind der letzte offene Nebelpunkt der Map; der Produktname ist entschieden.
- **Bestand:** Produktname ist **Saldovo** (entschieden am 2026-12-21; technischer Slug `saldovo`). Bereits umgestellt und festgelegt sind u. a. Backup-Container-Magic `SALDOVO-BACKUP`, Format-ID `saldovo-data`, Dateiendung `.saldovo`, Dateiname `saldovo-backup-YYYYMMDD-HHmmss.saldovo`, MIME `application/vnd.saldovo.backup+json`, DB-Dateien `saldovo.sqlite`/`saldovo.restore.sqlite`/`saldovo.pre-restore.sqlite`, Paket-ID-Vorschlag `de.saldovo.app` ([Ticket 04](04-encrypted-backup.md), [Ticket 16](16-security-backup-ux.md)), Lizenz GPL-3.0, keine Telemetrie ([ADR 0004](../../../docs/adr/0004-no-telemetry-ever.md)). Android-Anwendungslabel, finale Paket-/Application-ID und App-Icon sind noch offen.
- **Leitplanken:** Material 3/Design-Tokens aus [Ticket 08](08-design-system-navigation.md); Deutsch als UI-Sprache; kein Cloud-/Marken-Zwang; bestehende entschiedene Formate/Tickets nur bei Bedarf und mit expliziter Konsequenz revidieren.
- **Output:** Branding-Richtung (Farben/Typografie nur falls abweichend von Ticket 08), App-Icon-Konzept/Quelle, App-Label/finale Paket-ID-Entscheidung; Konsequenzen für Spec ([Ticket 18](18-spec-consolidation.md)) und ggf. bestehende Tickets.

## Answer

**Ergebnis:** Die offenen Bezeichner und die Branding-Leitlinien für v1 sind festgelegt. Das App-Icon/Logo wurde in ein eigenes Ticket [App-Icon & Logo](28-app-icon-logo.md) ausgelagert und wird in einer separaten Session entschieden.

### 1. App-Label

- Android-Anwendungslabel (`app_name`) ist **„Saldovo“** – Title Case, ohne Untertitel oder Zusatz (nicht „SALDOvO“, nicht „Saldovo Finanzen“).
- Verwendung in Launcher, Recents, Einstellungen und Android-Systemdialogen; in der UI selbst bleibt die Produktbezeichnung **Saldovo**.

### 2. Finale Paket-/Application-ID

- **`de.saldovo.app`** wird final als Android-`applicationId` **und** `namespace` festgelegt (wie bereits in Ticket 04/16/20 vorgeschlagen). Die ID ist nach einer späteren Veröffentlichung unveränderlich.
- Dart-/Flutter-Paketname bleibt **`saldovo`**; der technische Slug bleibt `saldovo`.
- Alle bestehenden technischen Bezeichner (`SALDOVO-BACKUP`, `saldovo-data`, `.saldovo`, `saldovo.sqlite`, `saldovo.restore.sqlite`, `saldovo.pre-restore.sqlite`, `saldovo-backup-YYYYMMDD-HHmmss.saldovo`) bleiben unverändert.

### 3. Farben, Typografie & Wortmarke

- **Keine Abweichung von [Ticket 08](08-design-system-navigation.md):** Die Design-Tokens (Primary `#1E5B45`, Accent `#B4763B`, Positive/Negative, Warm-Neutral-Flächen Light/Dark, System-Sans mit tabellarischen Ziffern) sind der vollständige Brand für v1.
- **Kein eigenes Font-Asset** und **keine separate gezeichnete Wortmarke**: „Saldovo“ wird in der UI als Text in den bestehenden Typografie-Stilen gesetzt.
- Keine neuen Brand-Farben, keine zusätzlichen Design-Tokens.

### 4. Splash Screen

- **Kein eigener Splash Screen:** kein Splash-Plugin, kein zusätzlicher Splash-Screen, keine künstliche Verzögerung oder Extra-Animation – Startperformance und schnelles Laden haben Vorrang.
- Ab Android 12 (API 31) zeigt das System automatisch seinen nicht abschaltbaren Start-Screen mit dem Launcher-Icon auf dem Theme-Hintergrund; er erhält keine eigene Logik und keine zusätzlichen Assets. Auf API 26–30 erscheint bis zum ersten App-Frame der normale Theme-Hintergrund.
- Keine eigene Splash-Gestaltung, kein Splash-Wordmark.

### 5. In-App-Verwendung

- **Onboarding-Willkommensbildschirm** und **„Über“**: App-Icon plus „Saldovo“ als Text (sobald das Icon aus [App-Icon & Logo](28-app-icon-logo.md) entschieden ist); sonst keine Brand-Elemente in der UI.
- Kein Branding in Header, Sheets, Snackbars oder anderen Screens; die ruhige Design-Sprache aus Ticket 08 bleibt unverändert.

### 6. Konsequenzen

- **Spec ([Ticket 18](18-spec-consolidation.md)):** App-Label `Saldovo`, `applicationId`/`namespace` `de.saldovo.app`, Dart-Paket `saldovo`, unveränderte Design-Tokens, kein eigener Splash Screen und die Brand-Einsatzorte (Onboarding, „Über“) aufnehmen. Das finale Icon/Logo kommt aus [App-Icon & Logo](28-app-icon-logo.md), das die Spec-Konsolidierung mit blockiert.
- **Bestehende Tickets:** Keine Format- oder Krypto-Änderungen nötig; Ticket 04/16/20 bleiben gültig.
- **Offen:** Konzept, Quelle, Farbrolle und Android-Adaptive-Aufbau des App-Icons/Logos → [App-Icon & Logo](28-app-icon-logo.md).

## Comments

- 2026-12-21: Produktname auf **Saldovo** entschieden (technischer Slug `saldovo`); Doku, Research, Prototypen und Ordnernamen umbenannt, technische Bezeichner mitgezogen. Offen bleiben App-Label, finale Paket-/Application-ID und App-Icon.
- 2026-12-21: App-Icon/Logo in eigenes Ticket [App-Icon & Logo](28-app-icon-logo.md) (Typ `prototype`) ausgelagert und in separater Session zu entscheiden; alle übrigen Branding-/Bezeichner-Entscheidungen hier abgeschlossen. Splash-Screen-Wunsch: kein eigener Splash (Performance).

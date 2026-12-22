# 20: Einstellungen, Über, Datenschutz & Diagnose

**What to build:** Der vollständige „Mehr“-Hub mit allen Einstellungsgruppen und Statuszeilen sowie die Offline-Seiten Über, Open Source, Datenschutz und Diagnose inklusive Log-Export und -Löschung.

**Blocked by:** 17 Backup wiederherstellen; 19 Alle Daten löschen (Data Reset)

**Status:** ready-for-agent

- [ ] Mehr enthält die Gruppen Verwalten (Konten, Kategorien, Budgets, Wiederkehrende Buchungen), Sicherheit (App-Sperre mit Timeout nur bei aktivierter Sperre, Backup erstellen, Backup wiederherstellen, Statuszeile „Zuletzt gesichert“ mit Datum oder „Noch kein Backup“, Infozeile „Android-Auto-Backup: Deaktiviert“), Daten (CSV-Import, Alle Daten löschen), Darstellung (Design, Textgröße, Infozeile „Farbschema Saldovo Grün · fest“) und Über (Version/Build, Lizenz GPL-3.0, Open Source, Datenschutz, Diagnose).
- [ ] Alle Einträge sind sofort und statisch erreichbar, zeigen Icon, Text und Rolle, haben keine reine Hover-Aktion und Touchziele von mindestens 48 dp; fehlende Statuswerte erscheinen als „—“ und die Karten bleiben bedienbar.
- [ ] Die Statuszeilen in Sicherheit zeigen den letzten Backup-Zeitpunkt aus den gerätegebundenen Einstellungen korrekt an und erklären, dass nur explizite Backups existieren; es gibt keine aktiven Backup-Erinnerungen, Banner, Benachrichtigungen oder Notification-Berechtigungen und keinen separaten Backup-Hub.
- [ ] „Über“ zeigt App-Name „Saldovo“, Version und Build, Lizenz GPL-3.0 sowie „Open Source“ als gebündelte Offline-Lizenzliste der Flutter-/Paketabhängigkeiten mit Ladezustand, Fehler/Retry und Empty State „Keine Lizenzeinträge“; die Liste ist semantisch zeilenweise mit Spaltenlabels zugänglich.
- [ ] „Datenschutz“ ist eine statische deutsche Kurzseite als gebündeltes Asset/In-App-Inhalt: alle Daten bleiben lokal, keine Telemetrie, `FLAG_SECURE`, Backup-Verschlüsselung, keine Cloud. Es gibt keine externen Browser- oder Netzwerkabhängigkeiten in v1; lange Texte scrollen und umbrechen.
- [ ] „Diagnose“ liegt unter Mehr → Über → Diagnose und zeigt Version, Schema-Version, Counts, letzten Fehler sowie Aktionen „Logs exportieren/teilen“ (nur auf ausdrückliche Nutzeraktion über das System-Share) und „Logs löschen“ mit Bestätigung; es enthält keine Finanzdaten.
- [ ] Ohne Logeinträge erscheint „Keine Logeinträge“ mit deaktiviertem Export/Löschen; eingeschränkt verfügbare Werte zeigen „—“; Fehler zeigen Banner/Retry, und ein Löschfehler lässt die Logs unangetastet.
- [ ] Die lokale Logrotation aus dem Grundgerüst ist angebunden: Gesamtbudget 20 MB, älteste Datei wird überschrieben, Debug auf Konsole, Release nur Warnungen/Fehler in Dateien; keine Telemetrie, kein Remote-Logging und keine Finanzdaten.
- [ ] Widget-, Semantik- und Fehlertests belegen Navigation, Statuszeilen, Offline-Lizenz-/Datenschutzinhalt, Log-Export/-Löschung und den Leer-/Fehlerzustand der Diagnose.

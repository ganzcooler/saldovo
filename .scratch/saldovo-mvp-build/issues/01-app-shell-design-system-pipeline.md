# 01: App-Shell, Design-System & lokale Pipeline

**What to build:** Ein installierbares Flutter-Android-Grundgerüst für Saldovo mit verbindlicher visueller Sprache, deutscher Lokalisierung, 5-Slot-App-Shell, gemeinsamen Zustands- und Barrierefreiheitsbausteinen, typisierter Fehler- und Logging-Grundlage sowie lokaler Qualitäts-Pipeline. Nach diesem Ticket startet die App, navigiert durch Start, Buchungen, Auswertungen und Mehr und erfüllt die Sicherheits- und Plattform-Leitplanken.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] Die App heißt „Saldovo“, nutzt `applicationId`/`namespace` `de.saldovo.app` und das Dart-Paket `saldovo`, unterstützt Android ab minSdk 26 und startet im Hochformat; Querformat bleibt benutzbar.
- [ ] Das Release-Manifest enthält keine `INTERNET`-Permission; Screenshots und Recents-Vorschauen sind app-weit über `FLAG_SECURE` blockiert; Android Auto-Backup und Device-Transfer sind vollständig deaktiviert.
- [ ] Die D-Design-Tokens für Light und Dark sind als fester Seed umgesetzt (kein Dynamic Color): Farben inklusive der korrigierten Kontrast-Tokens für Akzenttext, gedämpften Text und rein dekorativen blassen Text, Typografie mit tabellarischen Ziffern, Radien, Abstände und Touchziele von mindestens 48 dp.
- [ ] Kontrasttests belegen mindestens 4,5:1 für normalen Text, 3:1 für großen Text sowie 3:1 für UI-Komponenten, Fokus und Balken in Light und Dark.
- [ ] Deutsche ARB-Lokalisierung ist ab Tag 1 eingerichtet; Zahlen, Datum und Währung werden über `de_DE` formatiert.
- [ ] Die 5-Slot-Shell zeigt Start, Buchungen, einen zentrierten Erfassen-FAB innerhalb der Navigationsleiste, Auswertungen und Mehr; die drei Haupt-Tabs behalten ihren Zustand, und Erfassung öffnet später als Vollbild-Modal über dem Root-Navigator.
- [ ] Der Mehr-Hub ist als Einstieg mit den Gruppen Verwalten, Sicherheit, Daten, Darstellung und Über angelegt; Einträge erscheinen mit dem jeweiligen Feature-Ticket und führen nie zu toten Zielen.
- [ ] Gemeinsame Bausteine existieren und sind getestet: EmptyState in den drei Ausprägungen vollflächig, kompakt und Hinweis; strukturgleiches Skeleton erst nach etwa 150 ms; persistenter Fehlerbanner mit Retry; Fortschrittsanzeige mit Phase/Wert; Reduced Motion deaktiviert nicht-essenzielle Animationen.
- [ ] Semantische Grundregeln sind umgesetzt: dekorative Icons sind von der Semantik ausgeschlossen, Aktionen haben Textlabels und Rollen, Fokusziele sind sichtbar, Sheets und Dialoge führen den Fokus und geben ihn an den Auslöser zurück.
- [ ] Die typisierte `AppFailure`-Hierarchie und zentrale deutsche Fehlermeldungen sind angelegt; unerwartete Fehler werden mit generischer Meldung angezeigt und ohne Finanzdaten geloggt.
- [ ] Debug loggt auf der Konsole; Release schreibt Warnungen und Fehler in rotierende lokale Dateien mit einem Gesamtbudget von 20 MB und überschreibt die älteste Datei. Keine Telemetrie, kein Remote-Logging und keine Finanzdaten in Logs.
- [ ] Die lokale Qualitäts-Pipeline `fast` (Formatprüfung, Analyse mit Lints, Unit- und Widget-Tests) und `full` (zusätzlich E2E, Release-APK und Manifest-Prüfung ohne `INTERNET`) ist lauffähig; der pre-push-Hook führt `fast` aus, und die Flutter-Version ist gepinnt. Kein hosted CI.
- [ ] Komponenten-, Theme-, Semantik- und Pipeline-Checks laufen lokal grün.

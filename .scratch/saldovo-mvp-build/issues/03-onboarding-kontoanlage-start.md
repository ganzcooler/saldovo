# 03: Onboarding, erste Kontoanlage & Start-Grundgerüst

**What to build:** Der erste vollständige Nutzerpfad vom frischen Start bis zu einer einsatzbereiten App: Willkommensbildschirm mit Kontoanlage oder Überspringen, atomare Anlage des ersten Kontos samt optionalem Anfangsbestand und Standardkategorien, danach die Startseite mit Kontenübersicht, Nettovermögen und ehrlichen Empty States.

**Blocked by:** 02 Datenkern, Schema v1 & persistente Darstellung

**Status:** ready-for-agent

- [ ] Bei `onboarding_completed = 0` erscheint der Willkommensbildschirm mit App-Icon und Live-Text „Saldovo“, Erklärung der Lokalität und der Kernbegriffe sowie den Aktionen „Konto anlegen“ und „Überspringen“; der Restore-Einstieg wird mit dem Restore-Ticket ergänzt.
- [ ] Das Kontoformular ist einstufig und enthält: Name (Pflicht, getrimmt nicht leer, case-insensitiv eindeutig über alle Konten inklusive archivierter), Typ als Segmentwahl Vermögenskonto/Verbindlichkeit (Default Vermögenskonto), Icon aus kuratiertem Set mit typspezifischem Default, optionaler signierter Kontostand mit ±-Umschalter (bei Verbindlichkeit Minus vorausgewählt), „Gültig ab“ nur bei Betrag ungleich 0 mit Default heute und gesperrter Zukunft, sowie optionales IBAN-Feld mit Normalisierung, Format-/Mod-97-Prüfung und Eindeutigkeit über alle Konten.
- [ ] Speichern legt atomar in einer Transaktion das Konto, bei Betrag ungleich 0 die Anfangsbestand-Buchung (Titel „Anfangsbestand“, signierter Betrag, gewähltes Datum `T00:00`, keine Kategorie, kein Empfänger), die 16 Standardkategorien und `onboarding_completed = 1` an; ein Fehler lässt die App auf dem Formular, zeigt Banner mit Retry und hinterlässt weder Teilkonto noch Teil-Seed.
- [ ] „Überspringen“ setzt atomar `onboarding_completed = 1` und sät die 16 Standardkategorien, legt aber kein Konto und keine Buchung an; danach öffnet die Startseite im Empty State „Noch keine Konten“ mit CTA „Konto anlegen“.
- [ ] Die 16 Standardkategorien entsprechen exakt der Spec-Liste mit Namen und Material-Symbol, erhalten neue UUIDv7, sind flach und untypisiert; es entstehen keine Standardbudgets, -regeln, -konten oder -buchungen.
- [ ] Der Seed ist idempotent: Er läuft nur beim Onboarding-Abschluss, nie in `onCreate` oder Migrationen, und ein zweiter Tap oder Retry erzeugt keine Duplikate. Archivieren oder Umbenennen aller Kategorien löst kein erneutes Seeding aus.
- [ ] Ohne Konto bleibt die Erfassung blockiert und verweist auf die Kontoanlage; die Kontoanlage aus dem Erfassungs-Empty-State kehrt nach dem Speichern zur Erfassung zurück und wählt das neue Konto vor.
- [ ] Die Startseite zeigt aktive Konten zweispaltig mit Icon, Name und signiertem Kontostand sowie die Nettovermögen-Kachel, die auch archivierte Konten einbezieht; die übrigen Startseiten-Sektionen folgen mit dem Startseiten-Ticket.
- [ ] Ein App-Kill mitten im Onboarding zeigt beim nächsten Start wieder das Onboarding, solange `onboarding_completed` nicht gesetzt ist; nach Abschluss öffnet direkt die Shell.
- [ ] Tests belegen atomare Konto-/Seed-Anlage, Idempotenz, Formularvalidierung inklusive IBAN und die Empty-State-Führung.

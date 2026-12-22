# Empty States, Fehlerzustände & Accessibility der übrigen Screens

Type: grilling
Status: resolved
Blocked by: 08

## Question

Welche übergreifenden Regeln für Empty States, Lade-/Fehlerzustände und Accessibility gelten für die Screens, die noch nicht durch ein eigenes Ticket abgedeckt sind – damit auch Konten-, Kategorien-, Budget-, Import-, Sicherheits-, Einstellungs- und Verwaltungs-Screens konsistent und barrierefrei sind?

## Notes

- **Bereits abgedeckt:** Startseite ([Ticket 12](12-start-page.md)), Monatsbericht ([Ticket 13](13-monthly-report.md)), Buchungsliste ([Ticket 14](14-transaction-list.md)), Sicherheit/Backup ([Ticket 16](16-security-backup-ux.md)), wiederkehrende Buchungen ([Ticket 19](19-recurring-transactions.md)); Design-System/Navigation/App-Shell und globale Accessibility-Tokens aus [Ticket 08](08-design-system-navigation.md).
- **Offen laut Map:** Empty States, Fehlerzustände und Accessibility-Details der übrigen Screens, u. a. Kontenverwaltung/-detail (ergänzend zu [Ticket 10](10-accounts-reconciliation.md)), Kategorienverwaltung, Budgetverwaltung (ergänzend zu [Ticket 11](11-budget-model.md)), CSV-Import (ergänzend zu [Ticket 15](15-csv-import-design.md)), Einstellungen/Über/Lizenz, App-Sperre-/Restore-Ränder sowie globale Fehler (Speicher voll, DB-/Restore-Fehler, unerwarteter Fehler).
- **Leitplanken:** UI Deutsch; Material 3/Design-Tokens aus Ticket 08; Touch-Ziele, Kontrast, TalkBack, Textskala 1,0/1,12/1,24, `prefers-reduced-motion`; keine Telemetrie/Cloud; Fehlermeldungen ohne Finanzdaten in Logs.
- **Output:** Zustandsmatrix (leer/Laden/Fehler/Retry) je Rest-Screen und verbindliche Accessibility-/Fehlerregeln für die Spec ([Ticket 18](18-spec-consolidation.md)).

## Answer

**Ergebnis:** Verbindliche übergreifende Regeln für Empty States, Ladezustände, Fehler/Retry, kritische Fehlerfälle und Accessibility sowie eine Zustandsmatrix für alle noch nicht durch ein eigenes Ticket abgedeckten Screens. Alle Empfehlungen aus Runde 1 und 2 wurden am 2026-12-19 angenommen. Grundlage für die Spec ([Ticket 18](18-spec-consolidation.md)); ergänzt/präzisiert [Ticket 08](08-design-system-navigation.md), [09](09-add-transaction-flow.md), [10](10-accounts-reconciliation.md), [14](14-transaction-list.md), [15](15-csv-import-design.md), [16](16-security-backup-ux.md), [17](17-sqlite-schema.md) und [19](19-recurring-transactions.md).

**Leitentscheidung:** Die App bleibt auch in leeren, ladenden und fehlerhaften Zuständen ruhig, lokal und ehrlich. Kein Zustand endet in einem endlosen Spinner, einem rohen technischen Fehler oder einer Sackgasse; jeder Fehler nennt auf Deutsch, was nicht ging und was der nächste Schritt ist, und lässt vorhandene Daten unverändert. Accessibility ist eine Eigenschaft aller Screens, nicht eine Nachrüstung einzelner Flows.

### 1. Empty-State-System

- **Gemeinsamer `EmptyState`-Baustein:** dezentes Symbol (dekorativ, aus der Semantik ausgeschlossen), kurzer Titel, ein Erklärungssatz, optional genau **eine** primäre CTA (Verb + Objekt) und höchstens **ein** sekundärer Textlink. Keine Illustrationen, Emojis oder Marketingtöne.
- **Drei Ausprägungen:**
  1. **Vollflächig/zentral** in leeren Hauptscreens (Konten, Kategorien, Budgets, Wiederkehrende, ggf. Importverlauf): großzügiger Abstand, klare CTA, sofern eine sinnvolle Aktion existiert.
  2. **Kompakt inline** in Sektionen eines bestehenden Screens (z. B. Buchungsliste im Kontodetail, Batch-Probleme, Verlauf ohne Batches): kein großes Icon-Layout, kein Layoutsprung.
  3. **Reiner Hinweis ohne CTA**, wenn keine sinnvolle Aktion existiert oder die Hauptaktion bereits sichtbar ist (z. B. alle Kategorien archiviert, keine Logeinträge, Verlauf leer bei sichtbarer Kopfaktion).
- **Kein Empty State als Fehlerersatz:** Fehlerzustände sind immer eigene Zustände mit Ursache und Retry (§3); Empty States beschreiben ausschließlich „es gibt noch nichts“.
- **Suche/Filter ohne Treffer** bleiben beim bestehenden Muster aus [Ticket 14](14-transaction-list.md) („Keine Treffer“ + „Suche & Filter zurücksetzen“); kein neues Muster.
- **Blockierte Formulare** (z. B. Budget ohne aktive Kategorie) zeigen keinen großen Empty State, sondern einen Inline-Hinweis mit Textlink zu dem Ort, an dem der Blocker behoben wird (z. B. „Kategorien verwalten“).
- **Farbe allein trägt nie Bedeutung:** Empty-State-Symbol ist rein dekorativ; Status/CTAs sind Text.

### 2. Ladezustände & Skeletons

- **Quelle:** Lokale DB-Streams/Queries sind die Wahrheit; **kein Pull-to-Refresh** nötig. Aktualisierungen nach Datenänderungen erscheinen reaktiv.
- **Kein Flackern:** Beim ersten Laden eines Screens/Abschnitts erscheint ein strukturgleiches Skeleton (Zeilen/Header wie der Zielinhalt) erst, wenn das Laden länger als ~**150 ms** dauert. Schnelle lokale Queries zeigen keinen Spinner.
- **Aktualisieren ohne Sprung:** Bei Filter-, Monats- oder Datenwechsel bleiben vorhandene Inhalte stehen, bis neue Daten da sind; kein Layoutsprung, optional ein dezenter Fortschrittsindikator. Alte Daten werden nicht kurz geleert.
- **Kurze Schreiboperationen** (Speichern, Löschen, Archivieren, Umschalten): Inline-Progress im auslösenden Button/Control; währenddessen Doppel-Tap/Sperre verhindern; Eingaben bleiben erhalten.
- **Lange Operationen:** bestimmter Fortschritt mit Phase und/oder Zähler, wo möglich:
  - CSV: Parsen/Erkennen „Datei wird gelesen…“, Vollvalidierung „Zeilen werden geprüft… X von Y“, Commit „X von Y Zeilen importiert“ (Abbruch nur vor dem Commit gemäß Ticket 15).
  - Backup: „Verschlüsseln…“, „Datei vorbereiten…“ (Abbruch vor Share/SAF möglich).
  - Restore: „Backup wird geprüft…“, Entschlüsseln/Validieren (Abbruch vor Staging/Swap möglich), Swap blockierend und nicht abbrechbar.
  - Daten-Reset: blockierender Fortschritt, nicht abbrechbar.
- **Kein endloser Spinner:** Jeder Ladezustand endet in Inhalt, Empty State oder Fehler mit Retry. Fehler werden nie als dauerhaftes Laden getarnt.
- **Reduced Motion:** Skeletons sind statisch (kein Shimmer); Fortschritt bleibt als Text/Wert verständlich.

### 3. Fehlerhierarchie, Meldungen & Retry

Vier verbindliche Ebenen:

1. **Feld-/Eingabefehler:** inline am Feld/der Zeile, Text + Icon (nicht nur rot), Fokus auf den ersten Fehler, per TalkBack angekündigt und mit dem Feld verknüpft. Validierung beim Tap; der Primärbutton bleibt aktiv (wie in [Ticket 09](09-add-transaction-flow.md), kein Deaktivieren als Validierungsersatz).
2. **Schreibfehler mit unverändertem Formular** (Speichern, Löschen, Archivieren, Budget löschen usw.): Sheet/Formular bleibt offen, Eingaben bleiben erhalten; **persistenter Inline-Banner** oben im Formular/Sheet mit konkreter Meldung und **„Erneut versuchen“** – kein verschwindender Toast. Daten bleiben unverändert.
3. **Lade-/Lesefehler eines Screens/Abschnitts:** Die App-Shell bleibt bedienbar; der betroffene Screen/Abschnitt zeigt einen Inline-Fehlzustand („… konnten nicht geladen werden“) mit **„Erneut versuchen“**. Bei Fehlern nur beim Nachladen bleiben vorhandene Zeilen stehen (Footer-Retry wie in [Ticket 14](14-transaction-list.md)); kein Vollbild-Crash, kein Datenverlust.
4. **App-weite/blockierende Fehler** (Bootstrap/DB, Speicher voll bei kritischem Schreibvorgang, fehlgeschlagener Restore-Swap/Reset): Vollbild-Fehlerseite **ohne Finanzdaten**, mit verständlicher Erklärung, **„Erneut versuchen“** und ggf. erlaubten Folgeaktionen (Speicher freigeben, Diagnose, App neu starten). Destruktive Optionen nur, wo §§4–5 sie ausdrücklich erlauben.

Zusätzliche Regeln:

- **Snackbars** nur für Erfolg, Undo und neutrale Statusmeldungen – nie als einzige Fehleranzeige.
- **Typisierte Fehler:** Alle sichtbaren Fehler kommen aus `AppFailure`s ([Ticket 07](07-architecture-testing.md)) und werden zentral auf Deutsch gemappt. Keine SQL-Fragmente, Stacktraces, Dateipfade, technischen IDs oder Finanzwerte in Nutzertexten; unerwartete Fehler zeigen einen generischen Text („Etwas ist schiefgelaufen. Bitte versuche es erneut.“) und schreiben technische Details ohne Finanzdaten ins Log ([ADR 0004](../../../docs/adr/0004-no-telemetry-ever.md)).
- **Retry ist idempotent:** Er wiederholt genau die fehlgeschlagene Operation, ohne Doppelbuchung, Doppelimport oder doppeltes Seed/Anlegen. Fehler vor Commit/Swap lassen Live-Daten unverändert (gemäß [Ticket 15](15-csv-import-design.md)/[16](16-security-backup-ux.md)); `failed`-Batches werden protokolliert.
- **Meldungsform:** kurzer Titel + ein Satz, was nichts geändert wurde + Handlungsangebot. Keine Schuldzuweisung, kein „Unbekannter Fehler“ ohne Retry-Möglichkeit.

### 4. Speicher voll

- Bei `SQLITE_FULL`/ENOSPC wird die aktive Transaktion sauber zurückgerollt; nichts wird halb geschrieben.
- Die UI zeigt den deutschen Fehler **„Speicher voll“** mit dem Hinweis, dass **nichts gespeichert** wurde, konkreten Schritten (Gerätespeicher freigeben) und **„Erneut versuchen“** nach dem Freigeben.
- **Vorabprüfung:** Vor großen Operationen (CSV-Import, Backup-Export, Restore) läuft eine frühe Speicherplatz-Vorprüfung mit konservativer Schätzung (Dateigröße, dekomprimierte Größe, Temp-Kopie) und blockiert **vor** Beginn; es gelten die Limits aus [Ticket 15](15-csv-import-design.md)/[16](16-security-backup-ux.md).
- **Aufräumen:** App-interne Cache-/Backup-Temp-Dateien werden automatisch aufgeräumt; Nutzerdaten und Logs werden **nie** automatisch gelöscht. Logs können nur über Diagnose (§6) manuell gelöscht werden.
- Kein dauerhaftes globales Speicher-Banner; der Fehler erscheint kontextbezogen und verschwindet nach erfolgreichem Retry.

### 5. Kritische Fehler

- **Bootstrap/DB-Fehler** (DB öffnen, Migration, Integrität): neutraler Vollbild-`failure`-Screen ohne Finanzdaten: **„Daten konnten nicht geöffnet werden“**, **„Erneut versuchen“** und **„Diagnose/Logs exportieren“** (falls das Dateisystem lesbar ist). Keine automatische Reparatur und **kein Reset-/Restore-Einstieg** auf diesem Screen in v1; Live-Daten bleiben unangetastet.
- **Unerwarteter UI-Fehler** (Widget-Build/Render): lokaler Fallback statt rotem Flutter-Fehlerscreen; pro Route/Screen ein freundlicher Fehlerzustand mit **„Erneut versuchen“** und **„Zur Startseite“**; technischer Log ohne Finanzdaten. Kein weißer/roter Screen, kein Absturz der Shell.
- **Restore:**
  - Fehler **vor** dem Swap → Live-Daten unverändert; Meldung im Flow mit Retry/Zurück bzw. anderer Datei.
  - Fehler **während** des Swaps → automatischer Rollback laut [Ticket 16](16-security-backup-ux.md); gelingt er, erscheint dieselbe Fehlermeldung.
  - Scheitert auch der Rollback → blockierender Notfallbildschirm mit **„Erneut versuchen“** (setzt die Journal-Recovery fort) und **„App neu starten“/Diagnose**; beim nächsten Start wird zuerst die Journal-Recovery versucht, bevor Bootstrap/Shell starten.
- **Daten-Reset:** Schlägt der Reset fehl, erscheint ein blockierender Fehlerzustand mit Retry; **nie** wird fälschlich das Onboarding als Erfolg gezeigt. Erst nach erfolgreichem Abschluss startet das Onboarding (§10.3).
- **NotFound:** Ungültige Route/entfernte Entität → freundlicher Zustand **„Nicht gefunden“** mit **„Zurück“/„Zur Startseite“**, kein Crash.

### 6. Über, Lizenzen, Datenschutz & Diagnose

- **Diagnose** liegt als Unterpunkt unter **Mehr → Über → Diagnose** (Ticket 07 definiert den Screen bereits, die Settings-IA aus 08/16 hatte keinen Ort).
- **Inhalt Diagnose:** Version, Schema-Version, Counts, letzter Fehler; **Logs exportieren/teilen** und **Logs löschen** (mit Bestätigung). Keine Finanzdaten. Leer: **„Keine Logeinträge“**, Export/Löschen deaktiviert. Eingeschränkt verfügbare Werte zeigen „—“.
- **Über:** App-Name **Saldovo**/Version/Build, Lizenz **GPL-3.0**, **„Open Source“** (gebündelte Flutter-/Paketlizenzen, offline, mit Ladezustand/Retry) und **„Datenschutz“** (statische deutsche Kurzseite: lokal, keine Telemetrie, `FLAG_SECURE`, Backup-Verschlüsselung, keine Cloud).
- **Keine externen Browser-/Netzwerkabhängigkeiten in v1:** Lizenztexte und Inhalte sind als Asset/in-App gebündelt; keine externen Links nötig.

### 7. Textskalierung, Reflow & Orientierung

- **Effektive Schriftgröße** = Android-System-Textskalierung × App-Preset (**1,0 / 1,12 / 1,24** aus [Ticket 08](08-design-system-navigation.md)), gedeckelt auf maximal **200 %**.
- Layouts müssen bei 100 % und 200 % ohne Abschneiden funktionieren; essenzielle Texte (Beträge, Labels, Buttons, Fehlermeldungen) werden **nie** mit Ellipsis gekürzt. Nur sekundäre lange Texte (z. B. Empfänger/Notiz in Listenzeilen) dürfen ellipsieren und sind im Detail bzw. in der Semantik vollständig.
- Keine festen Höhen für Textcontainer; Formulare und Sheets scrollen; Labels und Buttons brechen um, statt zu clippen. Beträge behalten tabellarische Ziffern und verlieren keine Stellen.
- **Orientierung:** Hochformat ist primär; Querformat wird in v1 **nicht gesperrt** und bleibt scrollbar/benutzbar.

### 8. Kontrast-Tokens & farbunabhängige Information

- **Verbindliche Kontrastregel:** Text ≥ 4,5:1, großer Text ≥ 3:1, UI-Komponenten/Fokusindikatoren/Balken ≥ 3:1 – in Light und Dark.
- Geprüfte D-Tokens aus Ticket 08: `Ink`, `Primary`, `Positive`, `Negative` bestehen AA auf BG/Surface/Surface-2 in Light und Dark.
- **Korrekturen (Präzisierung zu Ticket 08):**
  - Light-`Accent` `#B4763B` erreicht für normalen Text nur 3,36 (BG), 3,75 (Surface) und 3,05 (Surface-2), besteht aber ≥ 3:1 für große Texte, Balken und Grafik. Deshalb neuer Token **`accent-text`** für kleinen Über-Budget-Text (Light z. B. `#8A5526`, ≥ 5,0 auf allen drei Flächen); Dark-`Accent` `#D7A46E` besteht bereits (≥ 5,9). `Accent` bleibt für Balken/Flächen/grafische Elemente erhalten.
  - Light-`Muted` (Prototyp `#68716B`) fällt auf Surface-2 mit 4,09 durch; auf z. B. **`#5F6862`** abdunkeln (≥ 4,68 auf allen drei Flächen).
  - `Faint` (Light `#8B938D`, Dark `#7F8982`) ist **ausschließlich dekorativ** (Icons/Illustration/Trennlinien), nie für Text oder Platzhalter; Platzhalter nutzen `Muted`.
  - Kern-Tokens aus Ticket 08 bleiben sonst unverändert. Kontrast wird per Token-/Widget-Test im Theme abgesichert.
- **Farbe nie als einziger Träger:** Vorzeichen, Icons, Text, Badges sowie „übrig“/„über“/Prozent tragen die Information; Grün/Rot/Warm-Akzent sind nur zusätzlich.

### 9. Semantik, TalkBack, Fokus, Tastatur & Motion

#### 9.1 Semantikrollen & Labels

- Jede ikonische Aktion hat Label + Button-Rolle; dekorative Icons werden von der Semantik ausgeschlossen.
- Zeilen/Listeneinträge sind Buttons mit vollständigem Label (Titel, Kontext, Betrag, Status/Badges); Überschriften haben Header-Semantik; Switches/Checkboxen/Radios melden Rolle + Zustand; Fortschritt hat Progress-Semantik mit Wert.
- **Beträge & Status:** Semantik-Labels sprechen Vorzeichen/Typ und Währung auf Deutsch (z. B. „minus 12,50 Euro, Ausgabe“, „12,50 Euro, Einnahme“); Status und Badges werden als Text genannt.
- **Tabellen/Listen** (CSV-Vorschau, Problemlisten, Lizenzen): semantische Zeilen mit Spaltenlabels; Zusammenfassungen als Kopfzeile; nicht die gesamte Tabelle auf einmal ansagen; keine 2D-Fokusfalle; große Listen bleiben scrollbar/fokussierbar.
- **Sprache/Zahlen:** Semantik-Texte deutsch; Datum/Beträge im `de_DE`-Format mit „Euro“.

#### 9.2 Live-Ansagen, Fortschritt & Undo

- Snackbars, Fehler und Erfolge werden einmalig als LiveRegion angesagt; Ladezustände nicht pro Frame; Debounce-Suche nicht pro Tastendruck; Backoff-Countdown sichtbar, aber nicht sekündlich.
- Bestimmter Fortschritt mit Wert-Semantik; Phasenwechsel und ca. alle 10 % ansagen, nicht pro Zeile/Prozent; Skeletons bleiben stumm.
- **Undo-Zeitfenster:** Standard bleibt **5 s** wie in [Ticket 09](09-add-transaction-flow.md)/[14](14-transaction-list.md). Bei aktiver Bedienungshilfe (TalkBack/Switch Access) bleibt die Undo-Snackbar jedoch stehen, bis die Aktion ausgeführt, sie geschlossen oder durch eine neue Snackbar verdrängt wird; „Rückgängig“ ist fokussierbar und wird angesagt. Das ist eine ausdrückliche Accessibility-Ausnahme zu den 5 s.

#### 9.3 Formulare & Eingaben

- Sichtbare Labels (Platzhalter nie als einziges Label); Labels programmatisch mit dem Feld verknüpft; Hinweise und Fehler dem Feld zugeordnet; Pflicht/Optional angesagt; erster Fehler erhält Fokus.
- Passphrase-/IBAN-Felder mit passender Rolle; Passphrase maskiert, Sichtbarkeits-Toggle mit Label + Zustand; ±-Toggle mit Zustand; Fehlermeldung nie nur rot.
- Touch-Ziele mindestens **48×48 dp** (Hit-Bereich), auch bei visuell kompakten Chips/Icon-Buttons.

#### 9.4 Fokus, Tastatur & Gesten

- Nach Navigation Fokus auf den Screen-Titel; Sheets/Dialoge fokussieren Titel bzw. sinnvollen Startinhalt, halten den Fokus im Modal, Escape/Back schließt und kehrt zum Auslöser zurück; nach Löschen Fokus auf den logischen Nachfolger.
- Keine Geste ist der einzige Weg: Swipe-Löschen hat die Detail-Sheet-Alternative ([Ticket 14](14-transaction-list.md)); Konto-Sortierung per Drag-and-drop bekommt die Menü-Alternative (§10.1).
- Alle Funktionen sind per TalkBack, externer Tastatur und D-Pad/Switch Access erreichbar; sichtbarer Fokusring ≥ 2 dp/≥ 3:1; logische Tab-/D-Pad-Reihenfolge; keine Hover-only-Aktionen.

#### 9.5 Motion

- System-Reduced-Motion deaktiviert nicht-essenzielle Animationen: statisches Skeleton, reduzierte Sheet-/Seitenübergänge, keine Auto-Scroll-Animationen.
- Keine Flackerinhalte; Information nie nur per Animation oder Farbe; `prefers-reduced-motion` gilt auch für Swipe-Transitionen und Skeleton-Shimmer.

### 10. Zustandsmatrix je Rest-Screen

Bereits durch eigene Tickets abgedeckte Screens (Startseite 12, Monatsbericht 13, Buchungsliste 14, Erfassung 09, Sicherheit/Backup-Kern 16, Wiederkehrende-Basis 19, Onboarding-Basis 25) behalten ihre dortigen Zustände; die globalen Regeln aus §§1–9 gelten zusätzlich. Die folgenden Screens werden hier vollständig(er) abgedeckt.

#### 10.1 Verwaltung & Stammdaten

| Screen | Leer | Laden | Fehler + Retry | Details / Accessibility |
|---|---|---|---|---|
| **Kontenverwaltung** | Keine Konten: vollflächig „Noch keine Konten“ / „Lege dein erstes Konto an, um Buchungen zu erfassen.“ / CTA „Konto anlegen“; Abschnitte ausgeblendet. Nur archiviert: kompakter Hinweis „Keine aktiven Konten“ über Abschnitt „Archiviert“; „+“ bleibt. | Skeleton für Abschnitts-Header + Zeilen; Aktualisieren ohne Sprung. | Screen-Fehler „Konten konnten nicht geladen werden“ + „Erneut versuchen“. | DnD bleibt; zusätzlich im Zeilen-Overflow **„Nach oben verschieben“/„Nach unten verschieben“** (nur innerhalb derselben Typgruppe, an den Rändern deaktiviert, neue Position ansagen). Zeilen als Buttons mit Name, Typ, Saldo, Badge „Archiviert“; Touch ≥ 48 dp. |
| **Kontodetail** | Aktives Konto ohne Buchungen: Sektion „Noch keine Buchungen“ / „Buchungen auf diesem Konto erscheinen hier.“ / CTA **„Buchung erfassen“** (öffnet Erfassung mit diesem Konto vorausgewählt). Archiviertes Konto: kompakter Hinweis ohne CTA. | Skeleton für Kopf + Buchungsliste. | Konto nicht ladbar → Screen-Fehler + Retry oder „Nicht gefunden“; nur Buchungsliste betroffen → Sektionsfehler + Retry, Kopf/Aktionen bleiben. | Kopf mit Icon (dekorativ), Name, Typ, großem Saldo, ggf. „Archiviert“; Aktionen gelabelt; Adjustments read-only/Archiv-Regeln laut Ticket 10. |
| **Kontoformular** (anlegen/bearbeiten) | — | Beim Bearbeiten ggf. Skeleton für Initialdaten. | Feldvalidierung inline (Name, IBAN, Betrag, Datum); Speicherfehler → persistenter Inline-Banner oben + Retry, Eingaben bleiben. | Sichtbare Labels, Fehler verknüpft/Fokus erster Fehler; Speichern mit Inline-Progress + Doppel-Tap-Sperre; ±-Toggle mit Zustand; Typ nach Anlage read-only. |
| **Kategorienverwaltung** | Keine Kategorien: vollflächig „Noch keine Kategorien“ / „Kategorien ordnen Ausgaben und Einnahmen.“ / CTA „Kategorie anlegen“. Nur archiviert: kompakter Hinweis „Keine aktiven Kategorien“ + Archiviert-Abschnitt. | Skeleton-Liste. | Screen-Fehler „Kategorien konnten nicht geladen werden“ + Retry; Archivieren/Wiederherstellen-Fehler → Zeile bleibt + Inline-Banner + Retry. | Ort: Mehr → Verwalten → Kategorien. Abschnitte Aktiv/Archiviert alphabetisch (deutsch); Zeile mit dekorativem Icon/Farbe, Name, Badge „Archiviert“; „+“ legt an, Tap bearbeitet; Overflow „Archivieren“ (Bestätigung nennt Anzahl automatisch pausierter Regeln laut Ticket 19) bzw. „Wiederherstellen“; kein Löschen; alphabetisch, kein DnD. |
| **Kategorieformular** (anlegen/bearbeiten) | — | Ggf. Skeleton beim Bearbeiten. | Name inline (Pflicht, getrimmt, case-insensitiv eindeutig über alle inkl. archivierter); Speicherfehler → Banner + Retry, Eingaben bleiben. | Name, Icon (kuratiertes Set, Default `category`), Farbe (feste Palette aus Ticket 08, Default erste Palettenfarbe); kein Typfeld; Farb-/Icon-Auswahl mit Namen, Checkmark und ausgewähltem Zustand; keine freie Farbwahl/Hex-Feld. |
| **Budgetverwaltung** | Vollflächig „Noch keine Budgets“ / „Lege einen Betrag pro Kategorie fest – der Verbrauch wird monatlich neu berechnet.“ / CTA „Budget hinzufügen“. | Skeleton-Liste. | Screen-Fehler „Budgets konnten nicht geladen werden“ + Retry; Löschfehler → Zeile bleibt + Inline-Banner „Budget konnte nicht gelöscht werden“ + Retry (kein falscher Erfolg). | Zeile als Button mit Label „Kategorie, Budget, Ist, übrig/über, Prozent, ggf. Archiviert“; Löschen sofort ohne Dialog/Undo (Ticket 11), Erfolg einmal per LiveRegion „Budget gelöscht“; Über-Budget in Text + Prozent, nicht nur Farbe; archivierte Kategorien mit Badge „Archiviert“ sichtbar/editierbar/löschbar, keine Neuanlage. |
| **Budget-Sheets** (hinzufügen/bearbeiten) | Hinzufügen ohne freie Kategorie: Inline-Hinweis „Alle aktiven Kategorien haben bereits ein Budget“, Betragsfeld deaktiviert, nur Schließen. Keine aktive Kategorie: „Keine aktiven Kategorien“ + Textlink **„Kategorien verwalten“** (schließt Sheet, navigiert). | Kategorienliste ggf. mit Skeleton/Progress. | Betrag > 0 inline; Speicherfehler → Banner + Retry, Eingaben bleiben. | Bearbeiten nur Betrag (Kategorie fixed); Picker-Optionen mit Label; Fokusführung im Sheet. |
| **Wiederkehrende Buchungen** (Verwaltung; ergänzt 19) | Leer laut Ticket 19: „Noch keine wiederkehrenden Buchungen“ + CTA „Regel anlegen“. | Skeleton-Liste. | Screen-Fehler + Retry; Formular-/Skip-/Löschfehler → Banner + Retry, Zustand bleibt; Catch-up: bei App-Start/Resume still + technischer Log + nächster automatischer Trigger; bei Nutzeraktion oder in der Sitzung fortbestehendem Fehler Inline-Banner **„Vorkommen konnten nicht erstellt werden“** + **„Erneut versuchen“** (startet Catch-up idempotent erneut, Banner verschwindet nach Erfolg). | Status-Badges als Text; Overflow-Aktionen gelabelt; Bestätigungsdialoge für Skip/Löschen mit Fokusführung; kein separater kommender-Vorkommen-Screen (Ticket 19). |

#### 10.2 CSV-Import

| Screen | Leer | Laden | Fehler + Retry | Details / Accessibility |
|---|---|---|---|---|
| **CSV-Import Einstieg/Verlauf** | Kopfaktion **„CSV-Datei auswählen“** bleibt immer sichtbar; keine Batches → kompakter Empty State „Noch keine Importe“ / „Importierte CSV-Dateien und ihre Ergebnisse erscheinen hier.“ ohne eigene CTA. | Skeleton der Verlaufsliste. | „Importverlauf konnte nicht geladen werden“ + Retry; Kopfaktion bleibt nutzbar. | Ort: Mehr → Daten → CSV-Import. Dateinamen dürfen in Listen ellipsieren (vollständiger Label/Detail); Status/Zähler als Text + Icon; Batch-Zeilen als Buttons mit Datei, Zeit, Konto, Status. |
| **Batch-Detail** | Keine Probleme → „Keine Probleme“; Mapping-Snapshot read-only. | Skeleton. | „Importdetails konnten nicht geladen werden“ + Retry/Zurück; NotFound-Zustand; Undo-Fehler → Banner + Retry, Batch bleibt `committed`. | Undo nur bei `committed`; Erfolg setzt `undone`, Aktion verschwindet, Status wird angesagt; `failed`/`undone` rein lesbar. Problem-/Mapping-Tabellen semantisch zeilenweise mit Spaltenlabels. |
| **CSV-Wizard (Schritte 1–5)** | Schritt 4 mit 0 importierbaren Zeilen: Importbutton deaktiviert/ausgeblendet + Hinweis „Keine importierbaren Zeilen“; Problem-Tabs bleiben einsehbar, Zurück/Abbrechen möglich. | Parsen/Erkennen „Datei wird gelesen…“ (abbrechbar); Vollvalidierung „Zeilen werden geprüft… X von Y“ (abbrechbar); Commit „X von Y Zeilen importiert“ (nicht abbrechbar); Phasen-/Zähler-Fortschritt. | Blockierende Fehler aus Ticket 15 §10 im Schritt mit Grund + Ausweg (andere Datei / Zuordnung/Format anpassen / Konto wiederherstellen), nie Sackgasse. Unerwarteter Validierungsfehler → Fehlerzustand + „Erneut prüfen“/Zurück. Commit-Fehler → Rollback + `failed`-Batch; Fehlerseite **„Import fehlgeschlagen – keine Buchungen gespeichert“** + **„Erneut versuchen“** (wiederholt Commit mit demselben im Speicher liegenden Entwurf; nach App-Neustart Datei neu wählen, Hashes schützen) + „Zum Importverlauf“. | Picker-Abbruch → zurück ohne Fehler. Abbruch im Wizard verwirft den Entwurf nach Bestätigung (Ticket 15). Schrittwechsel setzt Fokus auf „Schritt X von 5: …“. Fortschritt mit Progress-Semantik/Wert; Zähler nicht pro Zeile/Prozent ansagen; Problem-Tabs mit Tab-Rolle, Label, Anzahl; Vorschautabelle zeilenweise mit Spaltenlabels; Fehler/Warnung/Duplikat/Übersprungen mit Text + Icon, nicht nur Farbe; Rohausschnitt sekundärer Text; Controls ≥ 48 dp. |

#### 10.3 Sicherheit, Backup, Restore, Reset, App-Sperre & Onboarding

| Screen | Leer | Laden | Fehler + Retry | Details / Accessibility |
|---|---|---|---|---|
| **Mehr/Sicherheit** | — | Statische Karten sofort; Status „Zuletzt gesichert“ ggf. „—“; optionale Zähler erst nach Laden. | Kein Screen-Fehler; fehlende Statusdaten → „—“; App-Sperre-Zeile: Verfügbarkeitsprüfung mit Inline-Progress + deaktiviertem Schalter; Authentifizierungsabbruch neutral; Lockout/keine Hardware → Inline-Fehler + Geräte-Fallback (Ticket 16). | Statuszeilen als Label + Wert; Schalter mit Zustand; Touch ≥ 48 dp; keine Zustandsänderung ohne Authentifizierung. |
| **Backup erstellen** (Passphrase/Export) | — | „Stärke wird geprüft…“ nicht blockierend; Exportphasen „Verschlüsseln…“, „Datei vorbereiten…“ mit Abbruch vor Share/SAF (Temp aufräumen, `last_backup_at` unverändert). | Passphrase-/Stärkevalidierung inline; Verschlüsselungs-/Schreib-/Speicherfehler → Fehlerzustand/Banner + Retry; Abbruch im Share-Sheet/SAF ist kein Fehler und setzt keinen Status. | Passphrase-Feld maskiert mit Label „Passphrase“ und Sichtbarkeits-Toggle inkl. Zustand; Eingaben bleiben bis zum Verlassen erhalten, nie geloggt; Generator zeigt Passphrase einmal; Fortschritt/Phasen semantisch. |
| **Backup wiederherstellen** | — | Vorschau-Laden; Entschlüsseln/Validieren mit Fortschritt, abbrechbar vor Staging/Swap (Staging/Temp verwerfen, kein Datenwechsel); Swap blockierend. | Picker-Abbruch neutral; Kopfdaten-Lesefehler → andere Datei/Retry; falsche Passphrase → generische Meldung inline + Backoff-Countdown (Button deaktiviert); übrige Fehler gemäß Ticket 16; Swap-Fehler gemäß §5 (Rollback/Notfall). | Fokusführung; Countdown sichtbar/nicht sekündlich angesagt; Fehlermeldung generisch; Counts-Übersicht semantisch; Erfolg aus Onboarding → Onboarding übersprungen, Shell mit wiederhergestellten Daten; Fehler vor Swap im Onboarding → zurück zum Willkommensbildschirm, Live-Daten unverändert. |
| **Daten löschen/Reset** | — | Blockierender Fortschritt, nicht abbrechbar. | Blockierende Seite **„Löschen konnte nicht abgeschlossen werden“** + Retry (idempotent) + Diagnose; nie Shell mit halb gelöschtem Zustand. | Geräte-lokale Markierung **`reset_pending`** in SharedPreferences (nicht exportiert/gesichert, nicht im Backup): setzen → alle Daten/Settings inkl. App-Sperre löschen → frische DB/Onboarding herstellen → Markierung entfernen. Bei unterbrochenem Reset setzt der nächste Start den Reset vor Shell/Onboarding fort. Warnseite mit Pflicht-Checkbox + destruktivem Button; Checkbox-Zustand semantisch; Erfolg → Onboarding. |
| **Sperrbildschirm** | — | — | Lockout/keine Hardware → verständliche Textmeldung + Geräte-Fallback (Ticket 16), kein Bypass. | Neutraler Vollbild-Screen ohne Finanzdaten in Semantik/Recents; „Entsperren“-Button gelabelt; Systemdialog übernimmt; Fehler/Lockout werden als Text gemeldet und angesagt; `FLAG_SECURE` app-weit. |
| **Onboarding** | Willkommensbildschirm statisch (Ticket 25). | „Konto anlegen“/„Überspringen“ mit Inline-Progress. | Scheitert Kontoanlage/Skip atomar → auf dem Screen bleiben, Banner + Retry, kein Teil-Seed/Teil-Konto; Restore-Fehler wie oben. | Fokus auf Titel/erste Aktion; Erklärungstexte zugänglich; Touch ≥ 48 dp. |

#### 10.4 Einstellungen, globale Screens & Sonstiges

| Screen | Leer | Laden | Fehler + Retry | Details / Accessibility |
|---|---|---|---|---|
| **Mehr** | — | Statische Navigation sofort. | Kein Screen-Fehler; Statuswerte ggf. „—“; Karten bleiben bedienbar. | Alle Einträge mit Icon + Text + Rolle; keine Hover-only-Aktionen. |
| **Darstellung** | — | Kein Laden; Änderungen wirken sofort und werden persistiert. | Schreibfehler → vorherige Auswahl wiederherstellen + Inline-Banner + Retry. | Optionen wie im D-Prototyp: Design **System · Hell · Dunkel** (Default System), Textgröße **Standard · Groß · Sehr groß** (1,0/1,12/1,24), Infozeile **Farbschema Saldovo Grün · fest** (nicht wählbar). Segmented Controls als Auswahlgruppe mit ausgewähltem Zustand zugänglich. |
| **Über / Lizenz / Open Source / Datenschutz** | Open Source ohne Einträge: Hinweis „Keine Lizenzeinträge“; sonst statisch. | Open-Source-Lizenzen mit Skeleton. | Lizenzliste: Fehler + Retry; statische Seiten ohne Fehlerzustand. | App-Name/Version/Build, GPL-3.0, gebündelte Lizenzen offline, Datenschutz-Kurzseite (lokal, keine Telemetrie, `FLAG_SECURE`, Backup-Verschlüsselung, keine Cloud); keine Netzwerk-/Browserabhängigkeit; lange Texte scrollen/umbrechen; Lizenzliste semantisch zeilenweise. |
| **Diagnose** | Keine Logs → „Keine Logeinträge“, Export/Löschen deaktiviert. | Skeleton/Platzhalter für Counts/Version/letzter Fehler („—“). | Fehler + Banner/Retry; Löschen-Fehler → Banner + Retry, Logs bleiben. | Ort: Mehr → Über → Diagnose. Version, Schema-Version, Counts, letzter Fehler; Logs exportieren/teilen (System-Share) und löschen (mit Bestätigung); keine Finanzdaten. |
| **Auswertungen-Tab** | — | Kein eigener Ladezustand. | Kein eigener Fehlerzustand. | Statischer Einstieg mit Aktion **„Monatsbericht“**; der Bericht selbst nutzt die globalen Skeleton-/Retry-Regeln und Ticket 13. |
| **Bootstrap/Splash** | — | Splash/Bootstrap-State-Machine (`starting → locked → ready`). | `failure`: Vollbild „Daten konnten nicht geöffnet werden“ + „Erneut versuchen“ + „Diagnose/Logs exportieren“; keine automatische Reparatur, kein Reset/Restore-Einstieg v1; Live-Daten unangetastet. | Kein schwarzer Screen; Fehler werden sichtbar; Logs ohne Finanzdaten. |
| **NotFound** | — | — | Ungültige Route/entfernte Entität → „Nicht gefunden“ + „Zurück“/„Zur Startseite“. | Fokus auf Titel; kein Crash. |

### 11. Konsequenzen für andere Tickets

- **Ticket 08 (Design-System/Navigation):** Accessibility-Präzisierung der Tokens: neuer `accent-text`-Token für kleinen Über-Budget-Text, Light-`Muted` abdunkeln (z. B. `#5F6862`), `Faint` nur dekorativ; Textskalierung = System × App-Preset mit Cap bei 200 %; Darstellungsoptionen des D-Prototyps (Design/Textgröße/Farbschema-Info) gelten verbindlich; Kontrastregel per Token-/Widget-Test.
- **Ticket 07 (Architektur/Teststrategie):** Test-/Abnahmekatalog um die gemeinsamen Zustandskomponenten, Semantik-/Fokus-Tests, Token-Kontrasttest, Textskalen 1,0/1,12/1,24 und 200 %, Reduced-Motion, Fehlerinjektion (Speicher voll, DB/Bootstrap, Restore-Rollback, unterbrochener Reset) und die A11y-Checkliste erweitern. Diagnose liegt unter Über; keine neue Netzwerkabhängigkeit.
- **Ticket 09 (Erfassung):** Kontodetail-Empty-State-CTA öffnet die Erfassung mit dem Konto vorausgewählt; Undo-Snackbar hat die Accessibility-Ausnahme (bei aktiver Bedienungshilfe kein Auto-Dismiss bis Aktion/Schließen/Verdrängen). Übrige Erfassungsregeln bleiben unverändert.
- **Ticket 10 (Konten):** Kontenverwaltung/-detail/-formular um die Zustände aus §10.1 ergänzen; DnD-Sortierung bekommt die Menü-Alternative „Nach oben verschieben“/„Nach unten verschieben“ (innerhalb der Typgruppe, Ränder deaktiviert, Ansage); Kontodetail-Empty-State mit CTA „Buchung erfassen“ (Konto vorausgewählt für aktive Konten); archivierte Konten ohne CTA.
- **Ticket 14 (Buchungsliste):** Undo-Snackbar erhält dieselbe Accessibility-Ausnahme wie Ticket 09; globale Fehler-/Fokus-/Semantikregeln gelten zusätzlich zu den dortigen Zuständen.
- **Ticket 15 (CSV-Import):** Zustände aus §10.2 präzisieren: Verlauf-Empty-State ohne eigene CTA bei sichtbarer Kopfaktion; Batch-Detail-Fehler/NotFound; 0 importierbare Zeilen → deaktivierter/hidden Importbutton mit Hinweis; Validierungs- und Commit-Fehlerpfade inkl. „Erneut versuchen“ mit demselben Entwurf; Problem-Tabs/Preview-Semantik.
- **Ticket 16 (Sicherheit/Backup/Restore UX):** Randfälle aus §10.3 ergänzen: App-Sperre-Verfügbarkeit/Fehler, Backup-Export-Abbruch/Fehler, Restore-Abbruch vor Swap/Backoff-Countdown, Reset-Fehler + `reset_pending`-Wiederaufnahme, Passphrase-Feld-Semantik; Datenschutz-/Diagnose-Inhalte gemäß §6.
- **Ticket 17 (SQLite-Schema):** `reset_pending` ist eine geräte-lokale Betriebsmarkierung in SharedPreferences (analog zu den device-gebundenen Einstellungen), **nicht** exportiert/gesichert, nicht im Backup; keine DB-Schemaänderung. Keine neuen Tabellen/Spalten durch dieses Ticket.
- **Ticket 19 (Wiederkehrende Buchungen):** Catch-up-Fehler bleiben bei Start/Resume still (Log + nächster Trigger), werden aber bei Nutzeraktion bzw. fortbestehendem Sitzungsfehler als nicht-blockierender Inline-Banner in der Regelverwaltung mit „Erneut versuchen“ sichtbar; Catch-up bleibt idempotent und blockiert keine anderen Regeln.
- **Ticket 18 (Spec-Konsolidierung):** §§1–11 als Kapitel „Zustände & Accessibility“ übernehmen (Empty-State-System, Lade-Policy, Fehlerhierarchie, Speicher voll, kritische Fehler, Diagnose/Über, Textskalierung, Kontrast-Tokens, Semantik/Fokus/Motion, Zustandsmatrix, Konsequenzen). Die Korrekturen zu Ticket 08 sowie die Ergänzungen zu 09/10/14/15/16/17/19 dort einarbeiten. Glossar: keine neuen Domänenbegriffe nötig; ADRs 0001–0007 bleiben unverändert.

### 12. Tests & Abnahme

- **Widget-/Komponententests:** gemeinsamer EmptyState (drei Ausprägungen, CTA-Regel), Skeleton (verzögertes Erscheinen > 150 ms, kein Layoutsprung), Fehlerzustände (Inline-Banner, Screen-Fehler, Footer-Retry), Fortschrittsphasen.
- **Semantik-/Accessibility-Tests:** Rollen/Labels für Icon-Buttons, Zeilen, Toggles, Checkboxen; LiveRegion-Ansagen; Fokusführung in Sheets/Dialogen und Rückkehr zum Auslöser; Fokus auf ersten Fehler; Fokussierung auf Screen-Titel/Schrittüberschrift; Undo-Snackbar-Verhalten bei aktiver Bedienungshilfe.
- **Kontrasttest:** Token-Paare in Light/Dark gegen 4,5:1/3:1; `accent-text`, `muted`, `faint`-Nutzung; kein Text in `faint`.
- **Skalierung/Reflow:** Screens bei 100 %, 1,12, 1,24, System-200 % und Querformat ohne Clipping; Beträge/Labels/Buttons/Fehler nie abgeschnitten; Sheets/Formulare scrollen.
- **Fehlerinjektion/Integration:** `SQLITE_FULL`/ENOSPC (Rollback, nichts halb gespeichert, Retry), Bootstrap-/DB-Fehler, unerwarteter UI-Fehler, Restore-Fehler vor/während Swap inkl. Rollback-Fehler + Journal-Recovery, unterbrochener Reset mit `reset_pending`, Catch-up-Fehlerbanner; Idempotenz von Retries (keine Doppelbuchungen/-importe).
- **Manuelle A11y-Checkliste:** TalkBack-Durchlauf der Rest-Screens, externe Tastatur/Switch Access, Reduced Motion, Farbunabhängigkeit, 48-dp-Touchziele, Passphrase-/IBAN-Felder, Tabellen-/Listenansagen.
- **E2E-Erweiterung (Ticket 07):** Empty States (Skip-Onboarding, leere Konten/Kategorien/Budgets/Importverlauf), 0-importierbare-Zeilen-Fall, Fehlerfall-Retry bei Speichern, unterbrochener Reset (soweit deterministisch testbar).

### 13. Nicht in v1 / Grenzen

- Keine automatische Reparatur, kein Reset-/Restore-Rettungsflow auf dem Bootstrap-Fehlerbildschirm.
- Kein Pull-to-Refresh, keine manuellen Wiederholungs-Screens für gesunde lokale Streams.
- Keine Illustrationen/Emojis in Empty States; keine Marketing-Texte.
- Keine freie Kategorien-Farbwahl; nur feste Palette.
- Keine externen Browser-/Netzwerkabhängigkeiten für Über/Lizenzen/Datenschutz/Diagnose.
- Keine zusätzlichen Benachrichtigungen/Toasts als Fehlerersatz; kein globales Speicher-Banner.
- Kein Orientation-Lock; kein neues Undo-Fenster außer der Accessibility-Ausnahme.
- Keine Schemaänderungen; `reset_pending` lebt in SharedPreferences.

# Onboarding & Default-Daten

Type: grilling
Status: resolved
Blocked by: 10, 16

## Question

Wie sieht der erste Start der App aus – Begrüßung und Onboarding-Ablauf, einmalige Standardkategorien und optionales Demo-Set –, sodass Nutzer schnell zu einem nutzbaren Konto kommen, ohne dass Daten vorangelegt oder aufgezwungen werden?

## Notes

- **Entschieden und nicht wieder zu öffnen:** Keine vorangelegten Konten, kein Demo-Konto, keine Demo-Buchungen; Kontoanlage mit optionalem Anfangsbestand aus [Ticket 10](10-accounts-reconciliation.md). Kein Default-Konto-Setting. Der Restore-Einstieg „Aus Backup wiederherstellen“ auf dem Willkommensbildschirm ist durch [Ticket 16](16-security-backup-ux.md) entschieden; nach erfolgreichem Restore wird das Onboarding übersprungen.
- **Aus der Map:** erster Start/Begrüßung, Standardkategorien, optionales Demo-Set. Standardkategorien werden nach [Ticket 06](06-domain-model.md) beim ersten Start einmalig und flach/untypisiert geseedet; die exakte Liste ist offen. Onboarding-Status wird als Nutzerpräferenz exportiert ([Ticket 16](16-security-backup-ux.md), [Ticket 17](17-sqlite-schema.md)).
- **Leitplanken:** Lokal, keine Telemetrie, keine Cloud, kein Login; UI Deutsch; bestehende Design-System-/Flow-Entscheidungen aus [Ticket 08](08-design-system-navigation.md) und [Ticket 09](09-add-transaction-flow.md) gelten.
- **Output:** Verbindliche Onboarding-Flow-/Screen-Regeln, Standardkategorienliste falls vorhanden, Demo-Set-Umfang falls vorhanden, Seed-/Idempotenzregeln und Konsequenzen für Schema/Spec ([Ticket 18](18-spec-consolidation.md)).

## Answer

**Ergebnis:** Minimales, lokales Onboarding mit Willkommensbildschirm, Kontoanlage oder Restore, explizitem „Überspringen“ und 16 einmalig gesäten Standardkategorien; kein Demo-Set in v1. Grundlage für die Spec ([Ticket 18](18-spec-consolidation.md)).

### 1. Onboarding-Flow

- **Auslöser:** Nach dem Bootstrap (`ready`) zeigt die App das Onboarding genau dann, wenn `user_preferences.onboarding_completed = 0` ist. Ist es `1`, öffnet direkt die Shell. Ein App-Kill mitten im Onboarding setzt nichts zurück; beim nächsten Start erscheint das Onboarding wieder, solange es nicht abgeschlossen wurde.
- **Willkommensbildschirm:** Ruhiger Vollbild-Screen im Design-System aus [Ticket 08](08-design-system-navigation.md). Inhalt:
  - App-Name **Saldovo** und ein Satz zur Lokalität: alle Daten bleiben auf diesem Gerät, keine Cloud, kein Konto/Login.
  - Einmalige, knappe Erklärung der Kernbegriffe: Vermögenskonto (normalerweise positiv) vs. Verbindlichkeit (normalerweise negativ), Umbuchung zwischen eigenen Konten ist neutral, Ausgaben/Einnahmen nutzen dieselben untypisierten Kategorien.
  - Primäraktion **„Konto anlegen“**, Sekundäraktion **„Aus Backup wiederherstellen“** (gemäß [Ticket 16](16-security-backup-ux.md)), tertiärer Textbutton **„Überspringen“**.
  - Kein mehrseitiges Tutorial/Karussell, kein Login, keine Berechtigungsabfrage, keine Cloud-/Telemetrie-Hinweise über die obige Aussage hinaus.
- **„Konto anlegen“:** Öffnet das einstufige Kontoformular aus [Ticket 10](10-accounts-reconciliation.md) (Name, Typ, Icon, optionaler Kontostand mit ±, ggf. „Gültig ab“). Zurück führt zum Willkommensbildschirm, ohne das Onboarding abzuschließen. Speichern legt atomar in **einer** DB-Transaktion das Konto, ggf. die Anfangsbestand-Adjustment-Buchung, die 16 Standardkategorien und `onboarding_completed = 1` an; danach öffnet die Shell die Startseite. Es werden keine Budgets, Regeln oder weiteren Konten angelegt.
- **„Aus Backup wiederherstellen“:** Öffnet den Restore-Flow aus [Ticket 16](16-security-backup-ux.md). Nach erfolgreichem Replace-all werden die Kategorien/Präferenzen aus dem Backup übernommen; es wird nichts gesät und das Onboarding nicht erneut gezeigt; die Shell öffnet mit den wiederhergestellten Daten. Abbruch oder Fehler vor dem Swap führen zurück zum Willkommensbildschirm; die Live-Daten bleiben unverändert.
- **„Überspringen“:** Nur auf dem Willkommensbildschirm, nicht im Kontoformular; kein Bestätigungsdialog. Setzt atomar `onboarding_completed = 1` und sät die 16 Standardkategorien, legt aber weder Konto noch Buchungen an. Danach öffnet die Shell die Startseite im bestehenden Empty State „Noch keine Konten“ mit CTA „Konto anlegen“ ([Ticket 10](10-accounts-reconciliation.md), [Ticket 12](12-start-page.md)); die Erfassung bleibt bis zur Kontoanlage durch den blockierenden Empty State gesperrt. Ein späteres Kontoanlegen über den Empty State seedet keine Kategorien mehr.
- **Abschluss:** Jeder der drei Wege (Kontoanlage, erfolgreicher Restore, Überspringen) beendet das Onboarding dauerhaft für den aktuellen Datenbestand. Nach „Alle Daten löschen“ ([Ticket 16](16-security-backup-ux.md)) ist `onboarding_completed` wieder `0`, die DB frisch und das Onboarding erscheint erneut.

### 2. Standardkategorien

Alle 16 sind flach, untypisiert (für Ausgaben und Einnahmen nutzbar), gleichberechtigt mit eigenen Kategorien und später umbenennbar/archivierbar; kein Hard Delete. Sie erhalten ein Material-Symbol-Icon und eine Farbe aus der festen Kategorie-Palette (Design-System, [Ticket 08](08-design-system-navigation.md)); keine neuen Design-Tokens. UUIDv7-IDs werden beim Seed normal erzeugt.

| Name | Icon (Material Symbols) |
|---|---|
| Lebensmittel | `shopping_cart` |
| Wohnen | `home` |
| Mobilität | `directions_car` |
| Haushalt | `cleaning_services` |
| Gesundheit | `medical_services` |
| Kleidung | `checkroom` |
| Freizeit & Hobby | `sports_esports` |
| Restaurants & Cafés | `restaurant` |
| Reisen | `flight` |
| Bildung | `school` |
| Versicherungen | `shield` |
| Abos & Verträge | `subscriptions` |
| Geschenke | `card_giftcard` |
| Gehalt | `payments` |
| Erstattungen | `currency_exchange` |
| Sonstiges | `category` |

- **Keine** Standardbudgets, Standardregeln, Standardkonten oder Standardbuchungen. „Sonstiges“ wird nie automatisch zugewiesen; „Ohne Kategorie“ (`null`) bleibt eine gültige eigene Auswahl.
- Beim CSV-Import ([Ticket 15](15-csv-import-design.md)) gelten die gesäten Kategorien als normale aktive Kategorien für Kategorie-Matching und Last-Used.

### 3. Seed-Mechanik & Idempotenz

- Der Seed läuft **nicht** in `onCreate`/Migrationen ([Ticket 17](17-sqlite-schema.md)), sondern im Repository beim Onboarding-Abschluss in derselben Transaktion wie `onboarding_completed = 1` (und ggf. Konto + Anfangsbestand).
- Es gibt keine separate Seed-Flag-Spalte: `onboarding_completed` ist der Schalter. Die Abschluss-Transaktion prüft `onboarding_completed = 0`, bevor sie seedet (Doppel-Tap/Retry idempotent); `name_key`-Uniques schützen zusätzlich.
- Nach einem Restore wird nie gesät; nach Daten-Reset startet die frische DB mit `onboarding_completed = 0` und seedet beim nächsten Abschluss erneut. Archivieren oder Umbenennen aller Kategorien später löst kein erneutes Seeding aus.
- `onboarding_completed` wird als Nutzerpräferenz gesichert/restauriert ([Ticket 16](16-security-backup-ux.md), [Ticket 17](17-sqlite-schema.md)).

### 4. Demo-Set

- In v1 gibt es **kein** nutzersichtbares Demo-Set, keinen Demo-Button und keine Beispieldaten im Produkt-Flow. Beispieldaten existieren nur als Dev-/E2E-/Benchmark-Fixtures außerhalb der ausgelieferten App.
- Zum Ausprobieren dienen CSV-Import und Backup-Restore. Ein „Demo-Daten löschen“-Flow entfällt damit.

### 5. Konsequenzen & Tests

- **Spec ([Ticket 18](18-spec-consolidation.md)):** Onboarding-Kapitel mit Willkommensbildschirm, Skip-Semantik, Standardkategorienliste und Seed-Regeln aufnehmen; Demo-Set als nicht in v1 führen.
- **E2E (Ticket 07):** Reise 1 deckt Kontoanlage mit Anfangsbestand + Seed-Kategorien ab; zusätzlich Skip-Pfad (Onboarding → Startseite ohne Konto → Konto anlegen ohne erneutes Seeden) und Restore-Einstieg im Onboarding prüfen. Nach Daten-Reset erscheint das Onboarding erneut.
- **Keine Schemaänderung:** `onboarding_completed` ist bereits in `user_preferences` aus [Ticket 17](17-sqlite-schema.md) vorhanden; Standardkategorien sind normale `categories`-Zeilen.

## Comments

- 2026-12-19: Fehler-/Ladezustände durch [Ticket 26](26-empty-states-accessibility.md) ergänzt: „Konto anlegen“/„Überspringen“ atomar mit Inline-Progress; Fehler → auf dem Screen bleiben, Banner + Retry, kein Teil-Seed/Teil-Konto; Restore-Fehler vor Swap → zurück zum Willkommensbildschirm, Live-Daten unverändert.

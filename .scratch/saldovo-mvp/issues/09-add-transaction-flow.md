# Betrag-first-Erfassungsflow

Type: prototype
Status: resolved
Blocked by: 06

## Question

Wie funktioniert der Betrag-first-Erfassungsflow im Detail – inklusive System-NumPad, Typ-Default, Bezeichnungsvorschlägen, Last-Used-Defaults, Speichern/Undo und Fehlerfällen –, sodass er schneller als jede andere Haushaltsapp ist?

## Prototype brief

- Vollbild-Modal; Typ-Auswahl Ausgabe/Einnahme/Umbuchung; Default Ausgabe.
- Betragsfeld autofokussiert; System-NumPad (kein eigenes Flutter-NumPad); Dezimalkomma/-punkt; Betrag positiv.
- „Weiter“ → Bezeichnung fokussiert; Vorschläge: häufige + zuletzt genutzte Bezeichnungen; Autocomplete; Auswahl übernimmt Last-Used-Kategorie/Konten/Typ.
- Neue Bezeichnung: Defaults (zuletzt genutzte Kategorie/Konto) sichtbar; Kategorie optional? Entscheidung im Ticket.
- Zusammenfassungszeile (Kategorie, Datum, Konto) antippbar; Detail-Sheet für Änderungen.
- Speichern mit Defaults; Undo-Snackbar; optional „Speichern & Neu“ für Power-User.
- Umbuchung: Zielkonto statt Kategorie; keine Budgetwirkung.
- Datum: heute; Date-Picker; nur Datum in der UI.
- Validierung/Fehlerfälle: Betrag 0, fehlendes Konto, fehlende Kategorie, Doppelbuchung.
- Vorschlagslogik: Häufigkeit/Recency, Normalisierung, Top-N.
- Output: klickbarer Prototyp + Verhaltensregeln; Link im Ticket.

## Prototype

Klickbarer Prototyp: [`prototype/09-add-transaction-flow.html`](../prototype/09-add-transaction-flow.html)  
Lokal öffnen: `python3 -m http.server 8765` in `.scratch/saldovo-mvp/prototype/`, dann <http://localhost:8765/09-add-transaction-flow.html>.

Das Regel-Labor rechts schaltet die offenen Entscheidungen live um: Kategorie optional/Pflicht, Speichern & Neu, Vorschlagsranking und Top-N, Doppelbuchungs-Schutz, Undo-Fenster, Enter speichert, Umbuchungstitel, Typwechsel per Vorschlag und Light/Dark. Schnellszenarien: Duplikat, neue Bezeichnung, Umbuchung, Fehler und fehlendes Konto.

## Answer

**Gewählt:** Der Flow aus [`prototype/09-add-transaction-flow.html`](../prototype/09-add-transaction-flow.html); die **Default-Stellungen des Regel-Labors sind die v1-Regeln**. Die übrigen Labor-Schalter bleiben als Explorationsstand im Prototyp, sind aber nicht Teil von v1.

Der Flow baut auf dem Domänenmodell aus [Ticket 06](06-domain-model.md) auf: Bezeichnung (`title`) ist Pflicht, Kategorie ist nullable, Buchungen sind lokal, zukünftige Buchungen sind verboten, Umbuchungen haben keine Kategorie.

### 1. Einstieg & Typ

- Der zentrale FAB bzw. das Plus öffnet die Erfassung als **Vollbild-Modal** über dem aktuellen Screen.
- **Default-Typ: Ausgabe.** Die drei Typen Ausgabe · Einnahme · Umbuchung stehen als Segmented Tabs oben; der aktive Typ ist unterstrichen.
- Beim Öffnen ist das **Betragsfeld autofokussiert**; das System-Numpad erscheint. Es gibt **kein eigenes Flutter-Numpad**.
- Ein Typwechsel behält Betrag und Bezeichnung. Ist die Bezeichnung leer, werden Kategorie/Konto aus den **Last-Used-Defaults des neuen Typs** gesetzt. Bei Umbuchung wird ggf. der automatische Titel gesetzt (siehe §5).
- Validierungsfehler werden beim Typwechsel geleert.

### 2. Betrag

- Das Feld akzeptiert **Dezimalkomma und Dezimalpunkt**; die Anzeige ist deutsch (`1.234,56 €`), intern wird in **Integer-Cent** gerechnet.
- Der Betrag ist **positiv und > 0**; ein führendes Minus ist nicht möglich. `0`, leer oder unparsebar sind Fehler.
- Eingabe über das **System-Numpad** (`inputmode="decimal"`, Flutter `TextInputType.numberWithOptions(decimal: true)`); `enterkeyhint="next"` bzw. `TextInputAction.next`.
- **Enter/„Weiter“** im Betragsfeld springt zur Bezeichnung. Zusätzlich gibt es einen kleinen „Weiter →“-Link als Maus-/Fallback-Affordance.
- Kein eigener Keypad, keine Währungsauswahl, keine Vorzeichenwahl.

### 3. Bezeichnung & Vorschläge

- Die **Bezeichnung ist Pflicht** (Ticket 06); rein whitespace zählt als leer. UI-Wort ist **Bezeichnung**, Code/DB `title`.
- Unter dem Feld stehen **Vorschläge aus der Historie**: häufige und zuletzt genutzte Bezeichnungen, jeweils mit Typ, Kategorie, Konto und Anzahl/Recency.
- **Normalisierung:** trimmen, case-insensitiv, Mehrfach-Whitespace zusammenfassen, Diakritika für den Match entfernen; angezeigt wird die Original-Schreibweise. Beim Tippen: `startsWith` vor `includes`.
- **Default-Ranking (v1): 2 häufig + 1 zuletzt genutzt, dedupliziert, typ-biased, max. 3 Vorschläge.**
  - „Häufig“ = höchste Nutzungsanzahl; „zuletzt“ = jüngster exakter Nutzungszeitpunkt. Die gerade gespeicherte Bezeichnung rangiert zuerst unter „zuletzt“.
  - Vorschläge des aktuellen Typs stehen vor Vorschlägen anderer Typen.
  - Bei weniger als 3 Treffern wird mit dem Hybrid-Score aufgefüllt; bei Suche sortiert der Hybrid-Score, `startsWith` vor `includes`.
- **Auswahl eines Vorschlags** übernimmt dessen letzten Typ, Kategorie, Konto und ggf. Zielkonto. Betrag und Datum bleiben unverändert. Der Typ-Tab wechselt mit; bei einem Typwechsel zeigt der Vorschlag vorher ein Badge „wechselt zu Einnahme/Ausgabe/Umbuchung“.
- **Typwechsel per Vorschlag ist in v1 erlaubt** (z. B. „Gehalt“ aus der Ausgabe-Erfassung). Die Vorschlagsliste ist typ-biased, nicht typ-gefiltert.
- **Neue Bezeichnung:** Kategorie und Konto kommen aus den Last-Used-Defaults des aktuellen Typs und sind in der Zusammenfassung sichtbar/änderbar. Es gibt keinen zusätzlichen Bestätigungsschritt.
- **Last-Used-Defaults:** pro Typ (Ausgabe/Einnahme/Umbuchung) getrennt. Eine gewählte Bezeichnung überschreibt sie mit ihren letzten Werten. Speichern aktualisiert die Defaults; Undo stellt den Stand vor dem Speichern wieder her.
- Die Vorschlagsliste bleibt unter dem Feld sichtbar; es gibt keinen separaten Such-Screen.

### 4. Zusammenfassung & Detail-Sheets

- Unter der Bezeichnung liegt eine Zusammenfassung mit antippbaren Zeilen: **Kategorie · Konto · Datum** (bei Umbuchung: **Von · Nach · Datum**) sowie **Mehr**.
- Jede Zeile öffnet ein Bottom-Sheet:
  - **Kategorie:** flache Liste inkl. „Ohne Kategorie“; archivierte Kategorien erscheinen nicht.
  - **Konto:** aktive Konten mit Typ und Saldo; archivierte Konten erscheinen nicht.
  - **Datum:** Kalender + „Heute“/„Gestern“; zukünftige Tage sind gesperrt; Monatsnavigation nur bis zum aktuellen Monat.
  - **Mehr:** klappt **Empfänger/Zahlungspartner** (nur Ausgabe/Einnahme) und **Notiz** (alle Typen) inline auf. Payee ist kein Konto.
- **Kategorie ist optional (v1):** Ohne Kategorie ist eine gültige Buchung; sie erscheint in Reports als „Ohne Kategorie“ und zählt nicht in Budgets. Die UI füllt Last-Used vor, erzwingt aber keine Auswahl.
- **Datum:** Default heute; in der UI wird nur das Datum gezeigt, keine Uhrzeit. Gespeichert wird `occurred_at` als lokale Wanduhrzeit (Ticket 06); zukünftige Werte werden blockiert (kleine Clock-Skew-Toleranz ist Implementierungssache).
- Die Detail-Sheets ändern den Zustand sofort; es gibt keinen separaten „Übernehmen“-Schritt.

### 5. Umbuchung

- Bei Typ **Umbuchung** ersetzt **Von/Nach** die Kategorie; ein Zielkonto ist Pflicht und muss sich vom Quellkonto unterscheiden.
- **Keine Kategorie, kein Payee, keine Budgetwirkung**; für das Nettovermögen neutral. Ziel kann auch eine Verbindlichkeit sein (z. B. Kreditkartenzahlung).
- **Titel automatisch, editierbar:** „Umbuchung {Quellkonto} → {Zielkonto}“. Die Bezeichnung erfüllt damit die Pflicht aus Ticket 06, ohne die Umbuchung zu verlangsamen. Sobald der Nutzer den Titel editiert, wird er nicht mehr automatisch überschrieben.
- Wechselt man auf Umbuchung und ist die Bezeichnung leer, wird der automatische Titel gesetzt; wechselt man zurück, wird ein automatisch gesetzter Titel wieder entfernt.

### 6. Speichern, Speichern & Neu, Undo

- **Speichern** ist immer aktiv; validiert wird beim Tap, nicht durch Deaktivieren des Buttons. Bei Erfolg nutzt die Buchung alle sichtbaren Defaults.
- Nach normalem Speichern schließt das Modal; die neue Buchung erscheint oben in der Liste. Eine **Snackbar mit „Rückgängig“** läuft **5 Sekunden** (mit Countdown).
- **Undo** soft-deleted die gerade gespeicherte Buchung (Ticket 06), entfernt sie überall und stellt Vorschlagsverlauf/Last-Used auf den Stand vor dem Speichern zurück. Kein Papierkorb, kein permanentes Löschen.
- **Speichern & Neu** ist als sekundärer Button verfügbar:
  - speichert die aktuelle Buchung und bleibt im Modal;
  - **behält Typ, Kategorie, Konto, Zielkonto und Datum**;
  - leert Betrag, Bezeichnung, Empfänger und Notiz; Fokus zurück auf den Betrag;
  - zeigt eine Inline-Snackbar mit „Rückgängig“ (5 s); die nächste Buchung kann sofort erfasst werden;
  - die Doppelbuchungs-Prüfung gilt auch hier.
- Ein zweiter Save ersetzt die jeweils letzte Undo-Möglichkeit; es gibt keine Undo-Historie für mehrere Buchungen.

### 7. Validierung & Fehlerfälle

Reihenfolge beim Speichern:

1. **Betrag:** leer, `0` oder unparsebar → Inline-Fehler unter dem Betrag, Fokus zurück ins Betragsfeld.
2. **Bezeichnung:** leer/whitespace → Inline-Fehler unter dem Feld, Fokus ins Feld.
3. **Konto:** fehlt (z. B. weil noch kein Konto existiert) → blockierender Empty State „Lege zuerst ein Konto an“ mit CTA; kein Speichern. Bei einer normalen Auswahl bleibt die Kontozeile markiert.
4. **Umbuchung:** Zielkonto fehlt oder ist gleich dem Quellkonto → Fehler an der Nach-Zeile.
5. **Datum:** in der Zukunft → Fehler; der Picker verhindert es bereits.
6. **Doppelbuchung:** nach erfolgreicher Validierung, vor dem Speichern. Heuristik: **gleicher Typ + gleiche normalisierte Bezeichnung + gleicher Betrag + gleiches Datum**, kontounabhängig. Es erscheint ein Sheet „Mögliche Doppelbuchung“ mit „Trotzdem speichern“ und „Zurück zur Buchung“; **Warnen, nicht blockieren**.
- Fehler erscheinen **inline an der betroffenen Zeile/am Feld**, nicht als Toast. Der erste ungültige Punkt bekommt den Fokus; Kategorie-/Konto-/Datumszeilen werden zusätzlich rot markiert.
- Es gibt keine stillen Auto-Korrekturen an Betrag, Datum oder Typ.

### 8. Verbindliche Entscheidungen (Kurzliste)

| Entscheidung | v1 |
|---|---|
| Kategorie | **Optional**; Last-Used füllt vor; „Ohne Kategorie“ ist gültig |
| Vorschläge | **2 häufig + 1 zuletzt**, dedupliziert, typ-biased, max. 3 |
| Vorschlagsauswahl | übernimmt Typ, Kategorie, Konto, Zielkonto; Betrag/Datum bleiben |
| Typwechsel per Vorschlag | **erlaubt**, mit Badge |
| Speichern & Neu | **an**; behält Typ/Kategorie/Konto/Ziel/Datum, leert Betrag/Bezeichnung/Payee/Notiz |
| Doppelbuchung | **warnen**, mit Override; gleicher Typ/Bezeichnung/Betrag/Datum |
| Umbuchungstitel | **automatisch, editierbar** |
| Enter in der Bezeichnung | **speichert** (wenn valide); Doppelbuchungs-Warnung bleibt davor |
| Undo | **5 s**, soft delete, stellt Verlauf/Last-Used wieder her |
| Fehler | inline + Fokus; kein blockierender Validierungsdialog |
| Kein Konto | blockierender Empty State mit „Konto anlegen“ |

### 9. Implementierungsnotizen & Grenzen

- Flutter: `TextField` mit `autofocus`, `keyboardType: TextInputType.numberWithOptions(decimal: true)`, `textInputAction: TextInputAction.next` (Betrag) bzw. `done` (Bezeichnung); kein eigener Keypad-Widget. Eingabe in Cent parsen; Anzeige über `intl` deutsch formatieren.
- Vorschläge werden aus nicht gelöschten Buchungen abgeleitet (Titel, Typ, Kategorie, Konto, Zielkonto, letzter Gebrauch, Anzahl); keine separate Suggestions-Tabelle in v1.
- Der blockierende „Konto anlegen“-Empty State und die exakten Onboarding-Defaults bleiben im Map-Abschnitt **Not yet specified** (Onboarding-Ticket); die Erfassung verweist nur dorthin.
- Die übrigen Labor-Schalter (Kategorie Pflicht, Score-Ranking, Top 5/8, Blockieren, 8/10 s Undo, Enter aus, manueller Umbuchungstitel, Typwechsel gesperrt) sind Explorationsstand und nicht Teil der v1-Regeln; der Hell/Dunkel-Schalter ist nur eine Visualisierungshilfe, Light/Dark selbst ist bereits durch Ticket 08 entschieden.

## Comments

- 2026-12-09: Flow und Verhalten bleiben gültig; die Flutter-spezifischen Eingabehinweise (`TextInputType`, `TextField`) werden bei der Spec-Konsolidierung auf den dann gewählten Stack übertragen.
- 2026-12-09: Revision abgeschlossen. **Flutter bleibt** ([Ticket 21](21-stack-decision-react-native.md)); die Flutter-Eingabehinweise gelten unverändert.
- 2026-12-19: Ergänzung durch [Ticket 26](26-empty-states-accessibility.md): Empty-State-CTA im Kontodetail öffnet die Erfassung mit dem Konto vorausgewählt; Undo-Snackbar bleibt bei aktiver Bedienungshilfe (TalkBack/Switch Access) bis zur Aktion/Schließen/Verdrängen stehen (Accessibility-Ausnahme zu 5 s).

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Saldovo';

  @override
  String get actionBack => 'Zurück';

  @override
  String get actionClose => 'Schließen';

  @override
  String get actionRetry => 'Erneut versuchen';

  @override
  String get actionToHome => 'Zur Startseite';

  @override
  String get navLabel => 'Hauptnavigation';

  @override
  String get tabStart => 'Start';

  @override
  String get tabTransactions => 'Buchungen';

  @override
  String get tabCapture => 'Erfassen';

  @override
  String get tabReports => 'Auswertungen';

  @override
  String get tabMore => 'Mehr';

  @override
  String get captureSemanticsLabel => 'Buchung erfassen';

  @override
  String get startEmptyTitle => 'Noch keine Daten';

  @override
  String get startEmptyDescription =>
      'Deine Übersicht für den laufenden Monat erscheint hier, sobald du ein Konto angelegt hast.';

  @override
  String get transactionsEmptyTitle => 'Noch keine Buchungen';

  @override
  String get transactionsEmptyDescription =>
      'Sobald du eine Buchung erfasst, erscheint sie hier.';

  @override
  String get reportsEmptyTitle => 'Auswertungen';

  @override
  String get reportsEmptyDescription =>
      'Der Monatsbericht und die Prognose werden hier angezeigt, sobald Daten vorhanden sind.';

  @override
  String get captureTitle => 'Erfassen';

  @override
  String get capturePlaceholderTitle => 'Erfassung';

  @override
  String get capturePlaceholderDescription =>
      'Der Betrag-first-Erfassungsflow wird in einem späteren Schritt ergänzt.';

  @override
  String get moreTitle => 'Mehr';

  @override
  String get moreGroupManage => 'Verwalten';

  @override
  String get moreGroupSecurity => 'Sicherheit';

  @override
  String get moreGroupData => 'Daten';

  @override
  String get moreGroupAppearance => 'Darstellung';

  @override
  String get moreGroupAbout => 'Über';

  @override
  String get moreAccounts => 'Konten';

  @override
  String get moreCategories => 'Kategorien';

  @override
  String get moreBudgets => 'Budgets';

  @override
  String get moreRecurring => 'Wiederkehrende Buchungen';

  @override
  String get moreAppLock => 'App-Sperre';

  @override
  String get moreAppLockDetail => 'PIN oder Biometrie';

  @override
  String get moreCreateBackup => 'Backup erstellen';

  @override
  String get moreRestoreBackup => 'Backup wiederherstellen';

  @override
  String get moreLastBackup => 'Zuletzt gesichert';

  @override
  String get moreLastBackupNone => 'Noch kein Backup';

  @override
  String get moreAutoBackup => 'Android-Auto-Backup';

  @override
  String get moreAutoBackupDetail => 'Deaktiviert';

  @override
  String get moreCsvImport => 'CSV-Import';

  @override
  String get moreDeleteAllData => 'Alle Daten löschen';

  @override
  String get moreAppearance => 'Design & Textgröße';

  @override
  String get moreAppearanceDetail => 'Design, Textgröße und Farbschema';

  @override
  String get moreColorScheme => 'Farbschema';

  @override
  String get moreColorSchemeValue => 'Saldovo Grün · fest';

  @override
  String get moreVersion => 'Version';

  @override
  String get moreVersionValue => '—';

  @override
  String get moreLicense => 'Lizenz';

  @override
  String get moreLicenseValue => 'GPL-3.0';

  @override
  String get moreOpenSource => 'Open-Source-Lizenzen';

  @override
  String get morePrivacy => 'Datenschutz';

  @override
  String get moreDiagnostics => 'Diagnose';

  @override
  String get placeholderTitle => 'Noch nicht verfügbar';

  @override
  String get placeholderDescription =>
      'Dieser Bereich wird in einem späteren Schritt ergänzt.';

  @override
  String get notFoundTitle => 'Nicht gefunden';

  @override
  String get notFoundDescription =>
      'Die aufgerufene Seite wurde nicht gefunden.';

  @override
  String get bootstrapOpeningPhase => 'Daten werden geöffnet…';

  @override
  String get bootstrapPreparingPhase => 'Daten werden vorbereitet…';

  @override
  String get bootstrapFailureTitle => 'Daten konnten nicht geöffnet werden';

  @override
  String get bootstrapFailureDescription =>
      'Saldovo konnte die lokalen Daten nicht öffnen. Es wurden keine Daten geändert. Bitte versuche es erneut.';

  @override
  String get bootstrapExportDiagnostics => 'Diagnose/Logs exportieren';

  @override
  String get bootstrapDiagnosticsExported => 'Diagnose wurde exportiert.';

  @override
  String get diagnosticsExportTitle => 'Saldovo Diagnose';

  @override
  String get diagnosticsExportTime => 'Zeit';

  @override
  String get diagnosticsExportSchema => 'Schema';

  @override
  String get diagnosticsExportErrorType => 'Fehlertyp';

  @override
  String get diagnosticsExportNoLogs => 'Keine Logdateien vorhanden.';

  @override
  String get appearanceTitle => 'Darstellung';

  @override
  String get appearanceThemeSection => 'Design';

  @override
  String get appearanceThemeSystem => 'System';

  @override
  String get appearanceThemeLight => 'Hell';

  @override
  String get appearanceThemeDark => 'Dunkel';

  @override
  String get appearanceTextSizeSection => 'Textgröße';

  @override
  String get appearanceTextSizeStandard => 'Standard';

  @override
  String get appearanceTextSizeLarge => 'Groß';

  @override
  String get appearanceTextSizeXLarge => 'Sehr groß';

  @override
  String get appearanceColorSchemeLine => 'Farbschema Saldovo Grün · fest';

  @override
  String get errorValidation =>
      'Die Eingabe ist ungültig. Bitte prüfe deine Angaben.';

  @override
  String get errorNotFound =>
      'Der Eintrag wurde nicht gefunden. Bitte kehre zurück und versuche es erneut.';

  @override
  String get errorCrypto =>
      'Die Daten konnten nicht entschlüsselt werden. Prüfe die Passphrase und versuche es erneut.';

  @override
  String get errorCryptoWrongPassphrase =>
      'Passphrase falsch oder Datei beschädigt.';

  @override
  String get errorCryptoUnsupportedVersion =>
      'Bitte aktualisiere Saldovo, um diese Daten zu öffnen.';

  @override
  String get errorImport =>
      'Der Import konnte nicht abgeschlossen werden. Es wurden keine Buchungen gespeichert. Bitte versuche es erneut.';

  @override
  String get errorStorage =>
      'Die Daten konnten nicht gespeichert werden. Es wurden keine Änderungen übernommen. Bitte versuche es erneut.';

  @override
  String get errorStorageCorrupt =>
      'Die gespeicherten Daten konnten nicht gelesen werden. Bitte versuche es erneut.';

  @override
  String get errorStorageFull =>
      'Speicher voll – nichts wurde gespeichert. Gib Gerätespeicher frei und versuche es erneut.';

  @override
  String get errorUnexpected =>
      'Etwas ist schiefgelaufen. Bitte versuche es erneut.';
}

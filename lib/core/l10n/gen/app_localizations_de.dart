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
  String get actionCancel => 'Abbrechen';

  @override
  String get actionEdit => 'Bearbeiten';

  @override
  String get actionDelete => 'Löschen';

  @override
  String get actionArchive => 'Archivieren';

  @override
  String get actionRestore => 'Wiederherstellen';

  @override
  String get actionMoreActions => 'Weitere Aktionen';

  @override
  String get actionRetry => 'Erneut versuchen';

  @override
  String get actionSave => 'Speichern';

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
  String get onboardingLocality =>
      'Alle Daten bleiben auf diesem Gerät. Keine Cloud, kein Konto, kein Login.';

  @override
  String get onboardingTermsHeading => 'Die wichtigsten Begriffe';

  @override
  String get onboardingTermAsset => 'Vermögenskonto';

  @override
  String get onboardingTermAssetDescription =>
      'Normalerweise positiv – auch ein Dispo ist möglich.';

  @override
  String get onboardingTermLiability => 'Verbindlichkeit';

  @override
  String get onboardingTermLiabilityDescription =>
      'Normalerweise negativ – ein Guthaben ist möglich.';

  @override
  String get onboardingTermTransfer => 'Umbuchung';

  @override
  String get onboardingTermTransferDescription =>
      'Bewegt Geld zwischen eigenen Konten und ist neutral.';

  @override
  String get onboardingTermCategories => 'Kategorien';

  @override
  String get onboardingTermCategoriesDescription =>
      'Ausgaben und Einnahmen nutzen dieselben Kategorien.';

  @override
  String get onboardingCreateAccount => 'Konto anlegen';

  @override
  String get onboardingSkip => 'Überspringen';

  @override
  String get accountFormTitle => 'Konto anlegen';

  @override
  String get accountNameLabel => 'Name';

  @override
  String get accountNameRequired => 'Bitte gib einen Namen ein.';

  @override
  String get accountNameDuplicate =>
      'Ein Konto mit diesem Namen existiert bereits.';

  @override
  String get accountTypeLabel => 'Typ';

  @override
  String get accountTypeAsset => 'Vermögenskonto';

  @override
  String get accountTypeLiability => 'Verbindlichkeit';

  @override
  String get accountIconLabel => 'Icon';

  @override
  String get accountIconBank => 'Bank';

  @override
  String get accountIconSavings => 'Sparkonto';

  @override
  String get accountIconCash => 'Bargeld';

  @override
  String get accountIconCard => 'Karte';

  @override
  String get accountIconLoan => 'Kredit';

  @override
  String get accountIconWallet => 'Geldbeutel';

  @override
  String get accountIconPiggy => 'Sparschwein';

  @override
  String get accountIconSafe => 'Tresor';

  @override
  String get accountIconHome => 'Zuhause';

  @override
  String get accountIconOther => 'Sonstiges';

  @override
  String get accountBalanceLabel => 'Kontostand (optional)';

  @override
  String get accountBalanceHint => 'Leer oder 0 = kein Anfangsbestand.';

  @override
  String get accountBalanceInvalid => 'Bitte gib einen gültigen Betrag ein.';

  @override
  String get accountSignPositive => 'Positiv';

  @override
  String get accountSignNegative => 'Negativ';

  @override
  String get accountOpeningDateLabel => 'Gültig ab';

  @override
  String get accountOpeningDateInvalid => 'Bitte wähle ein Datum bis heute.';

  @override
  String get accountIbanLabel => 'IBAN (optional)';

  @override
  String get accountIbanDisplayLabel => 'IBAN';

  @override
  String get accountIbanInvalid => 'Bitte gib eine gültige IBAN ein.';

  @override
  String get accountIbanDuplicate => 'Diese IBAN wird bereits verwendet.';

  @override
  String get accountEditTitle => 'Konto bearbeiten';

  @override
  String get accountsTitle => 'Konten';

  @override
  String get accountsCreate => 'Konto anlegen';

  @override
  String get accountsSectionAssets => 'Vermögen';

  @override
  String get accountsSectionLiabilities => 'Verbindlichkeiten';

  @override
  String get accountsSectionArchived => 'Archiviert';

  @override
  String get accountsEmptyTitle => 'Noch keine Konten';

  @override
  String get accountsEmptyDescription =>
      'Lege dein erstes Konto an, um Buchungen zu erfassen.';

  @override
  String get accountsOnlyArchivedTitle => 'Keine aktiven Konten';

  @override
  String get accountsOnlyArchivedDescription =>
      'Archivierte Konten zählen weiter zum Nettovermögen.';

  @override
  String get accountsLoadError => 'Konten konnten nicht geladen werden.';

  @override
  String get accountsArchivedBadge => 'Archiviert';

  @override
  String get accountsMoveUp => 'Nach oben verschieben';

  @override
  String get accountsMoveDown => 'Nach unten verschieben';

  @override
  String accountsMovedAnnouncement(int position, int total) {
    return 'Verschoben auf Position $position von $total.';
  }

  @override
  String get accountsArchiveDialogTitle => 'Konto archivieren?';

  @override
  String get accountsArchiveDialogWarning =>
      'Das Konto hat einen Kontostand ungleich 0. Es bleibt im Nettovermögen und in der Historie, verschwindet aber aus der aktiven Verwaltung und allen Auswahlen.';

  @override
  String get accountsDragHandle => 'Sortieren';

  @override
  String get categoriesTitle => 'Kategorien';

  @override
  String get categoriesCreate => 'Kategorie anlegen';

  @override
  String get categoriesSectionActive => 'Aktiv';

  @override
  String get categoriesSectionArchived => 'Archiviert';

  @override
  String get categoriesEmptyTitle => 'Noch keine Kategorien';

  @override
  String get categoriesEmptyDescription =>
      'Kategorien ordnen Ausgaben und Einnahmen.';

  @override
  String get categoriesOnlyArchivedTitle => 'Keine aktiven Kategorien';

  @override
  String get categoriesOnlyArchivedDescription =>
      'Archivierte Kategorien bleiben in Buchungen und Berichten sichtbar.';

  @override
  String get categoriesLoadError => 'Kategorien konnten nicht geladen werden.';

  @override
  String get categoriesArchivedBadge => 'Archiviert';

  @override
  String get categoriesArchiveDialogTitle => 'Kategorie archivieren?';

  @override
  String get categoriesArchiveDialogBody =>
      'Die Kategorie bleibt in Buchungen und Berichten sichtbar, verschwindet aber aus allen Auswahlen und neuen Budgets.';

  @override
  String get budgetsTitle => 'Budgets';

  @override
  String get budgetsAdd => 'Budget hinzufügen';

  @override
  String get budgetsEmptyTitle => 'Noch keine Budgets';

  @override
  String get budgetsEmptyDescription =>
      'Lege einen Betrag pro Kategorie fest – der Verbrauch wird monatlich neu berechnet.';

  @override
  String get budgetsLoadError => 'Budgets konnten nicht geladen werden.';

  @override
  String get budgetsAddSheetTitle => 'Budget hinzufügen';

  @override
  String get budgetsEditSheetTitle => 'Budget bearbeiten';

  @override
  String get budgetsCategoryLabel => 'Kategorie';

  @override
  String get budgetsAmountLabel => 'Betrag';

  @override
  String get budgetsAmountInvalid => 'Bitte gib einen Betrag größer als 0 ein.';

  @override
  String get budgetsCategoryRequired => 'Bitte wähle eine Kategorie.';

  @override
  String get budgetsBudgetLabel => 'Budget';

  @override
  String get budgetsActualLabel => 'Ist';

  @override
  String get budgetsRemainingLabel => 'Verbleibend';

  @override
  String get budgetsPercentLabel => 'Prozent';

  @override
  String get budgetsDeletedMessage => 'Budget gelöscht';

  @override
  String get budgetsDeleteError => 'Budget konnte nicht gelöscht werden';

  @override
  String get budgetsProgressLabel => 'Budgetverbrauch';

  @override
  String get budgetsNoFreeCategories =>
      'Alle aktiven Kategorien haben bereits ein Budget';

  @override
  String get budgetsNoActiveCategories => 'Keine aktiven Kategorien';

  @override
  String get budgetsManageCategories => 'Kategorien verwalten';

  @override
  String get categoryFormTitle => 'Kategorie anlegen';

  @override
  String get categoryEditTitle => 'Kategorie bearbeiten';

  @override
  String get categoryNotFoundDescription =>
      'Die Kategorie wurde nicht gefunden.';

  @override
  String get categoryNameLabel => 'Name';

  @override
  String get categoryNameRequired => 'Bitte gib einen Namen ein.';

  @override
  String get categoryNameDuplicate =>
      'Eine Kategorie mit diesem Namen existiert bereits.';

  @override
  String get categoryIconLabel => 'Icon';

  @override
  String get categoryColorLabel => 'Farbe';

  @override
  String get categoryColorGreen => 'Grün';

  @override
  String get categoryColorOrange => 'Orange';

  @override
  String get categoryColorBlue => 'Blau';

  @override
  String get categoryColorPurple => 'Violett';

  @override
  String get categoryColorRed => 'Rot';

  @override
  String get categoryColorSage => 'Salbeigrün';

  @override
  String get categoryColorOchre => 'Ocker';

  @override
  String get categoryColorGray => 'Grau';

  @override
  String get categoryIconShoppingCart => 'Lebensmittel';

  @override
  String get categoryIconHome => 'Wohnen';

  @override
  String get categoryIconDirectionsCar => 'Mobilität';

  @override
  String get categoryIconCleaningServices => 'Haushalt';

  @override
  String get categoryIconMedicalServices => 'Gesundheit';

  @override
  String get categoryIconCheckroom => 'Kleidung';

  @override
  String get categoryIconSportsEsports => 'Freizeit & Hobby';

  @override
  String get categoryIconRestaurant => 'Restaurants & Cafés';

  @override
  String get categoryIconFlight => 'Reisen';

  @override
  String get categoryIconSchool => 'Bildung';

  @override
  String get categoryIconShield => 'Versicherungen';

  @override
  String get categoryIconSubscriptions => 'Abos & Verträge';

  @override
  String get categoryIconCardGiftcard => 'Geschenke';

  @override
  String get categoryIconPayments => 'Gehalt';

  @override
  String get categoryIconCurrencyExchange => 'Erstattungen';

  @override
  String get categoryIconCategory => 'Sonstiges';

  @override
  String get accountDetailTitle => 'Kontodetail';

  @override
  String get accountDetailNotFoundDescription =>
      'Das Konto wurde nicht gefunden.';

  @override
  String get accountDetailLoadError =>
      'Kontodaten konnten nicht geladen werden.';

  @override
  String get accountDetailReconcile => 'Saldo abgleichen';

  @override
  String get accountDetailTransactions => 'Buchungen';

  @override
  String get accountDetailNoBookingsTitle => 'Noch keine Buchungen';

  @override
  String get accountDetailNoBookingsDescription =>
      'Buchungen auf diesem Konto erscheinen hier.';

  @override
  String get accountDetailArchivedNoBookingsDescription =>
      'Auf archivierten Konten können keine neuen Buchungen erfasst werden.';

  @override
  String get accountDetailCreateBooking => 'Buchung erfassen';

  @override
  String get accountDetailTransactionsLoadError =>
      'Buchungen konnten nicht geladen werden.';

  @override
  String get accountDetailLoadMore => 'Weitere 50 laden';

  @override
  String get accountDetailLoadMoreError =>
      'Weitere Buchungen konnten nicht geladen werden.';

  @override
  String accountDetailAllLoaded(int count) {
    return 'Alle $count Buchungen geladen';
  }

  @override
  String get adjustmentBadge => 'Saldenkorrektur';

  @override
  String get transactionTypeExpense => 'Ausgabe';

  @override
  String get transactionTypeIncome => 'Einnahme';

  @override
  String get transactionTypeTransfer => 'Umbuchung';

  @override
  String get reconcileTitle => 'Saldo abgleichen';

  @override
  String get reconcileCalculatedLabel => 'Berechneter Kontostand';

  @override
  String get reconcileActualLabel => 'Tatsächlicher Kontostand';

  @override
  String get reconcileDateLabel => 'Datum';

  @override
  String get reconcileDifferenceLabel => 'Differenz';

  @override
  String get reconcileSubmit => 'Saldenkorrektur buchen';

  @override
  String get reconcileNoDifference => 'Keine Differenz';

  @override
  String get reconcileSuccess => 'Saldenkorrektur gebucht';

  @override
  String get reconcileActualInvalid => 'Bitte gib einen gültigen Betrag ein.';

  @override
  String get reconcileCalculatedLoadError =>
      'Kontostand konnte nicht berechnet werden.';

  @override
  String get adjustmentEditTitle => 'Saldenkorrektur bearbeiten';

  @override
  String get adjustmentTitleLabel => 'Bezeichnung';

  @override
  String get adjustmentTypeLabel => 'Typ';

  @override
  String get adjustmentTypeValue => 'Saldenkorrektur';

  @override
  String get adjustmentAccountLabel => 'Konto';

  @override
  String get adjustmentAmountLabel => 'Betrag';

  @override
  String get adjustmentAmountInvalid => 'Bitte gib einen gültigen Betrag ein.';

  @override
  String get adjustmentAmountNonZero => 'Der Betrag darf nicht 0 sein.';

  @override
  String get adjustmentDateLabel => 'Datum';

  @override
  String get adjustmentDateInvalid => 'Bitte wähle ein Datum bis heute.';

  @override
  String get adjustmentNoteLabel => 'Notiz (optional)';

  @override
  String get startRunningMonth => 'Laufender Monat';

  @override
  String get startLocalBadge => 'Lokal';

  @override
  String get startNoAccountsTitle => 'Noch keine Konten';

  @override
  String get startNoAccountsDescription =>
      'Lege dein erstes Konto an, um Buchungen zu erfassen.';

  @override
  String get startAccountsSection => 'Konten';

  @override
  String get startNetWorthTitle => 'Nettovermögen';

  @override
  String startNetWorthDelta(String amount, String month) {
    return '$amount im $month';
  }

  @override
  String startHeroMonth(String month) {
    return 'Im $month bisher';
  }

  @override
  String get startBadgeExpenses => 'Ausgaben';

  @override
  String get startBadgeCashflow => 'Cashflow';

  @override
  String startIncomeNotYetRecordedStand(String date) {
    return 'Einnahmen noch nicht erfasst · Stand $date';
  }

  @override
  String startNoBookingsInMonth(String month) {
    return 'Noch keine Buchungen im $month';
  }

  @override
  String get startNoIncomeYet => 'noch keine Einnahmen';

  @override
  String get startIncomeLabel => 'Einnahmen';

  @override
  String get startExpensesLabel => 'Ausgaben';

  @override
  String get startComparisonNew => 'neu';

  @override
  String get startComparisonZero => '0 %';

  @override
  String get startSavingsRateUnavailable => '—';

  @override
  String startHeroCashflowMeta(
    String comparison,
    String period,
    String savings,
  ) {
    return '$comparison vs. $period · $savings';
  }

  @override
  String startSavingsRate(String value) {
    return '$value Sparquote';
  }

  @override
  String startCategoriesSubtitle(String period) {
    return 'Ausgaben pro Kategorie · Vergleich: $period';
  }

  @override
  String get startAll => 'Alle';

  @override
  String get startCategoriesEmptyTitle => 'Noch keine Ausgaben';

  @override
  String get startCategoriesEmptyDescription =>
      'Sobald du eine Ausgabe erfasst, siehst du hier die Top-Kategorien.';

  @override
  String get startCategoriesEmptyAction => 'Erste Ausgabe erfassen';

  @override
  String startBudgetRemaining(String amount) {
    return '$amount übrig';
  }

  @override
  String startBudgetOver(String amount) {
    return '$amount über';
  }

  @override
  String get startRecentTitle => 'Letzte Buchungen';

  @override
  String get startRecentEmptyTitle => 'Noch keine Buchungen';

  @override
  String get startRecentEmptyDescription =>
      'Deine letzte Buchung erscheint hier, sobald du sie erfasst.';

  @override
  String get startActiveAccountsEmpty => 'Keine aktiven Konten';

  @override
  String get startActiveAccountsEmptyDescription =>
      'Archivierte Konten zählen weiter zum Nettovermögen.';

  @override
  String get startLoadError => 'Daten konnten nicht geladen werden.';

  @override
  String get transactionsEmptyTitle => 'Noch keine Buchungen';

  @override
  String get transactionsEmptyDescription =>
      'Sobald du eine Buchung erfasst, erscheint sie hier.';

  @override
  String get transactionsNoResultsTitle => 'Keine Treffer';

  @override
  String get transactionsNoResultsDescription =>
      'Keine Buchungen passen zu den aktiven Filtern.';

  @override
  String transactionsNoResultsForQuery(String query) {
    return 'Keine Buchungen für „$query“.';
  }

  @override
  String transactionsNoResultsForQueryAndFilters(String query) {
    return 'Keine Buchungen für „$query“ mit den aktiven Filtern.';
  }

  @override
  String get transactionsNoResultsReset => 'Suche & Filter zurücksetzen';

  @override
  String get transactionsNoResultsAdjust => 'Filter anpassen';

  @override
  String get transactionsSearchHint => 'Bezeichnung, Notiz, Kategorie, Konto';

  @override
  String get transactionsSearchLabel => 'Buchungen durchsuchen';

  @override
  String get transactionsSearchClear => 'Suche leeren';

  @override
  String get transactionsSearchTooShort =>
      'Mindestens 2 Zeichen für die Suche.';

  @override
  String get transactionsSearchIgnored =>
      'Sonderzeichen werden für die Suche ignoriert.';

  @override
  String get transactionsSearchLoading => 'Suche läuft';

  @override
  String get transactionsFilterTitle => 'Buchungen filtern';

  @override
  String get transactionsFilterButton => 'Filter';

  @override
  String transactionsFilterButtonActive(int count) {
    return 'Filter ($count aktiv)';
  }

  @override
  String get transactionsFilterPeriod => 'Zeitraum';

  @override
  String get transactionsFilterPeriodAll => 'Alle Monate';

  @override
  String get transactionsFilterPeriodThisMonth => 'Dieser Monat';

  @override
  String get transactionsFilterPeriodLastMonth => 'Letzter Monat';

  @override
  String get transactionsFilterPeriodCustom => 'Zeitraum wählen';

  @override
  String get transactionsFilterFrom => 'Von';

  @override
  String get transactionsFilterTo => 'Bis';

  @override
  String get transactionsFilterFromAfterTo =>
      'Das Von-Datum muss vor dem Bis-Datum liegen.';

  @override
  String get transactionsFilterFutureDate =>
      'Das Datum darf nicht in der Zukunft liegen.';

  @override
  String get transactionsFilterAccount => 'Konto';

  @override
  String get transactionsFilterAccountAll => 'Alle Konten';

  @override
  String get transactionsFilterCategory => 'Kategorie';

  @override
  String get transactionsFilterCategoryAll => 'Alle Kategorien';

  @override
  String get transactionsFilterType => 'Typ';

  @override
  String get transactionsFilterTypeAll => 'Alle Typen';

  @override
  String get transactionsFilterTypeExpense => 'Ausgaben';

  @override
  String get transactionsFilterTypeIncome => 'Einnahmen';

  @override
  String get transactionsFilterTypeTransfer => 'Umbuchungen';

  @override
  String get transactionsFilterTypeAdjustment => 'Saldenkorrekturen';

  @override
  String get transactionsFilterDone => 'Fertig';

  @override
  String get transactionsFilterClearAll => 'Alle Filter löschen';

  @override
  String get transactionsClearFilters => 'Alle löschen';

  @override
  String transactionsRemoveFilter(String label) {
    return 'Filter $label entfernen';
  }

  @override
  String get transactionsCreateFirst => 'Erste Buchung erfassen';

  @override
  String get transactionsLoadError => 'Buchungen konnten nicht geladen werden.';

  @override
  String get transactionsLoadMore => 'Weitere 50 laden';

  @override
  String get transactionsLoadMoreError =>
      'Weitere Buchungen konnten nicht geladen werden.';

  @override
  String transactionsLoadedMoreAvailable(int count, int page) {
    return '$count geladen · Seite $page · noch mehr verfügbar';
  }

  @override
  String transactionsAllLoaded(int count) {
    return 'Alle $count Buchungen geladen';
  }

  @override
  String get transactionsRunningMonthBadge => 'laufend';

  @override
  String get transactionsBalance => 'Kontostand';

  @override
  String get transactionsBalanceSource => 'Quelle';

  @override
  String get transactionsBalanceTarget => 'Ziel';

  @override
  String get transactionsSavedMessage => 'Buchung gespeichert';

  @override
  String get transactionsDeletedMessage => 'Buchung gelöscht';

  @override
  String get transactionsRestoredMessage => 'Buchung wiederhergestellt';

  @override
  String get transactionsBalanceLoadError =>
      'Kontostand konnte nicht geladen werden.';

  @override
  String get transactionsDetailTitle => 'Buchungsdetail';

  @override
  String get transactionsDetailLoadError =>
      'Buchung konnte nicht geladen werden.';

  @override
  String get transactionsDetailSourceAccount => 'Quellkonto';

  @override
  String get transactionsDetailTargetAccount => 'Zielkonto';

  @override
  String get transactionsDetailPayee => 'Empfänger';

  @override
  String get transactionsBalanceAfter => 'Kontostand danach';

  @override
  String get transactionsBalanceSourceAfter => 'Kontostand Quellkonto';

  @override
  String get transactionsBalanceTargetAfter => 'Kontostand Zielkonto';

  @override
  String get transactionsAdjustmentNote =>
      'Saldenkorrektur: zählt nicht zu Cashflow, Ausgaben, Budgets oder Prognose. Betrag, Datum und Notiz sind editierbar; Löschen ist nicht möglich.';

  @override
  String get transactionsAdjustmentLockedNote =>
      'Konto ist archiviert – Saldenkorrekturen sind erst nach Wiederherstellen wieder editierbar.';

  @override
  String get transactionsArchivedNote =>
      'Archiviert: Die Buchung bleibt in der Historie sichtbar und kann normal bearbeitet oder gelöscht werden.';

  @override
  String get reportsMonthlyReportAction => 'Monatsbericht';

  @override
  String get reportsEntryDescription =>
      'Ruhiger Rückblick auf abgeschlossene Kalendermonate: Cashflow, Kategorien, Budgets, Vermögen mit Prognose und größte Einzelausgaben.';

  @override
  String get reportLoadError => 'Monatsbericht konnte nicht geladen werden.';

  @override
  String get reportHeaderEyebrow => 'Monatsbericht · abgeschlossen';

  @override
  String get reportLocalBadge => 'lokal';

  @override
  String get reportPreviousMonth => 'Vorheriger Monat';

  @override
  String get reportNextMonth => 'Nächster Monat';

  @override
  String get reportPickMonth => 'Monat wählen';

  @override
  String get reportPickMonthIntro =>
      'Nur abgeschlossene Kalendermonate. Der laufende Monat bleibt auf der Startseite.';

  @override
  String reportMonthRunning(String month) {
    return '$month · laufend';
  }

  @override
  String reportCashflowLabel(String month) {
    return 'Cashflow · $month';
  }

  @override
  String get reportIncome => 'Einnahmen';

  @override
  String get reportExpenses => 'Ausgaben';

  @override
  String get reportCashflow => 'Cashflow';

  @override
  String reportSavingsRateDefined(String value) {
    return '$value Sparquote';
  }

  @override
  String get reportSavingsRateUnavailable => 'Sparquote —';

  @override
  String reportPercentagePoints(String value) {
    return '$value Pp.';
  }

  @override
  String get reportNoPreviousMonth => 'Kein Vormonat';

  @override
  String reportHeroCompare(String comparison, String month) {
    return '$comparison vs. $month';
  }

  @override
  String get reportHeroNoBookings => 'Keine Buchungen im Monat';

  @override
  String get reportComparisonZero => '0 %';

  @override
  String get reportComparisonNew => 'neu';

  @override
  String get reportUnavailableValue => '—';

  @override
  String reportCategorySectionSubtitle(String month) {
    return 'Netto · Ausgaben − Einnahmen · Vergleich: $month';
  }

  @override
  String get reportCategorySectionSubtitleNoPrevious =>
      'Netto · Ausgaben − Einnahmen · kein Vormonat';

  @override
  String get reportCategoriesEmptyTitle => 'Keine Kategorien mit Aktivität';

  @override
  String get reportCategoriesEmptyDescription =>
      'Im gewählten Monat gibt es keine Ausgaben oder Einnahmen.';

  @override
  String get reportIncomeBlock => 'Einnahmen';

  @override
  String reportCategoryPreviousMissing(String month) {
    return '$month —';
  }

  @override
  String reportCategoryPrevious(String month, String amount) {
    return '$month $amount';
  }

  @override
  String reportCategoryPreviousWithChange(String previous, String change) {
    return '$previous · $change';
  }

  @override
  String reportCategorySplit(String expenses, String income) {
    return '$expenses Ausgaben · $income Einnahmen';
  }

  @override
  String reportCategoryIncomeOnly(String income) {
    return '$income Einnahmen';
  }

  @override
  String reportBudgetsSubtitle(String month) {
    return 'Gültig im $month · Vergleich: Ist im Vormonat';
  }

  @override
  String get reportBudgetNewBadge => 'neu';

  @override
  String reportBudgetRemaining(String amount) {
    return '$amount übrig';
  }

  @override
  String reportBudgetOver(String amount) {
    return '$amount über';
  }

  @override
  String get reportBudgetPreviousLabel => 'Vormonat';

  @override
  String get reportWealthTitle => 'Vermögen';

  @override
  String reportWealthSubtitle(String month) {
    return 'Nettovermögen · Ende $month';
  }

  @override
  String reportWealthDeltaInMonth(String amount) {
    return '$amount im Monat';
  }

  @override
  String get reportWealthStart => 'Anfang';

  @override
  String get reportWealthEnd => 'Ende';

  @override
  String get reportWealthCashflowLabel => 'Cashflow';

  @override
  String get reportWealthAdjustmentsLabel => 'Saldenkorrekturen';

  @override
  String get reportWealthDeltaLabel => 'Vermögensdelta';

  @override
  String reportWealthEquationSemantics(
    String cashflow,
    String adjustments,
    String delta,
  ) {
    return 'Cashflow $cashflow + Saldenkorrekturen $adjustments = Vermögensdelta $delta';
  }

  @override
  String get reportForecastTitle => 'Prognose';

  @override
  String get reportForecastProvisional => 'vorläufig';

  @override
  String get reportForecastMethodLabel => 'Prognose-Methode';

  @override
  String reportForecastNoteAvailable(int count, String median) {
    return 'Median der letzten $count Monate: $median/Monat · 12 Monate fortgeschrieben';
  }

  @override
  String reportForecastNoteProvisional(int count, String median) {
    return 'Vorläufig · $median/Monat aus $count Monaten · 12 Monate fortgeschrieben';
  }

  @override
  String reportForecastNoteUnavailable(int count) {
    return 'Noch keine Prognose · $count von mindestens 3 abgeschlossenen Monaten';
  }

  @override
  String get reportChartHistoryLegend => 'Verlauf';

  @override
  String get reportChartForecastLegend => 'Prognose';

  @override
  String get reportChartSinglePoint => 'Erster Monat · noch kein Verlauf';

  @override
  String get reportChartSinglePointForecastHint =>
      'Die Prognose startet ab 3 abgeschlossenen Monaten.';

  @override
  String reportChartForecastEnd(String month, String amount) {
    return '$month: $amount';
  }

  @override
  String reportChartSemantics(
    String start,
    String end,
    String delta,
    String forecast,
  ) {
    return 'Nettovermögen: Anfang $start, Ende $end, Veränderung $delta, Prognose $forecast';
  }

  @override
  String get reportLargestTitle => 'Größte Einzelausgaben';

  @override
  String reportLargestSubtitle(String month) {
    return 'Einzelbuchungen · $month';
  }

  @override
  String get reportLargestEmptyTitle => 'Keine Einzelbuchungen';

  @override
  String get reportLargestEmptyDescription =>
      'Der Monat enthält keine Ausgaben.';

  @override
  String get reportForecastSheetTitle => 'Prognose-Methode';

  @override
  String reportForecastSheetIntro(String month) {
    return 'Median des monatlichen Cashflows der letzten bis zu 6 abgeschlossenen Monate bis einschließlich $month. Der Anker ist das Nettovermögen am Monatsende; fortgeschrieben werden 12 Monate.';
  }

  @override
  String reportForecastStatusAvailable(int count) {
    return 'Verfügbar · $count Monate';
  }

  @override
  String reportForecastStatusProvisional(int count) {
    return 'Vorläufig · $count von 6 Monaten';
  }

  @override
  String reportForecastStatusUnavailable(int count) {
    return 'Keine Prognose · $count von mindestens 3 Monaten';
  }

  @override
  String get reportForecastUsedMonths => 'Verwendete Monate';

  @override
  String get reportForecastNoMonths =>
      'Noch keine abgeschlossenen Monate mit Buchungen.';

  @override
  String reportForecastMedian(String median) {
    return 'Median: $median pro Monat.';
  }

  @override
  String reportForecastAnchor(String anchor, String month, String amount) {
    return 'Anker: $anchor · $month: $amount.';
  }

  @override
  String get reportForecastNoForecastTitle => 'Noch keine Prognose.';

  @override
  String reportForecastNoForecastDescription(int count) {
    return 'Es braucht mindestens 3 abgeschlossene Monate mit Cashflow; aktuell sind es $count.';
  }

  @override
  String get reportForecastExcludedTitle => 'Ausgeschlossen';

  @override
  String get reportForecastExcludedText =>
      'Umbuchungen und Saldenkorrekturen zählen nicht in den Cashflow. Erstattungen zählen als Einnahmen. Es gibt keinen manuellen Input, keine Schätzung und keine Garantie.';

  @override
  String get reportsEntryCardSubtitle => 'Abgeschlossene Monate im Rückblick';

  @override
  String reportForecastAnchorOnly(String anchor) {
    return 'Anker: $anchor.';
  }

  @override
  String get recurringTitle => 'Wiederkehrende Buchungen';

  @override
  String get recurringCreate => 'Regel anlegen';

  @override
  String get recurringCreateTitle => 'Regel anlegen';

  @override
  String get recurringEditTitle => 'Regel bearbeiten';

  @override
  String get recurringEmptyTitle => 'Noch keine wiederkehrenden Buchungen';

  @override
  String get recurringEmptyDescription =>
      'Lege eine Regel an, um wiederkehrende Ausgaben, Einnahmen oder Umbuchungen automatisch zu erfassen.';

  @override
  String get recurringLoadError =>
      'Wiederkehrende Buchungen konnten nicht geladen werden.';

  @override
  String get recurringFormLoadError => 'Regel konnte nicht geladen werden.';

  @override
  String get recurringNotFoundDescription =>
      'Die wiederkehrende Buchung wurde nicht gefunden.';

  @override
  String get recurringSectionActive => 'Aktiv';

  @override
  String get recurringSectionPaused => 'Pausiert';

  @override
  String get recurringSectionEnded => 'Beendet';

  @override
  String get recurringBadgeActive => 'Aktiv';

  @override
  String get recurringBadgePaused => 'Pausiert';

  @override
  String get recurringBadgeEnded => 'Beendet';

  @override
  String get recurringPauseReasonAccount => 'Pausiert – Konto archiviert';

  @override
  String get recurringPauseReasonCategory => 'Pausiert – Kategorie archiviert';

  @override
  String recurringNextDue(String date) {
    return 'Nächste: $date';
  }

  @override
  String recurringPlanMonthly(int day) {
    return 'Monatlich · Tag $day';
  }

  @override
  String recurringPlanYearly(String month, int day) {
    return 'Jährlich · $month · Tag $day';
  }

  @override
  String recurringPlanEveryMonths(int count, String month, int day) {
    return 'Alle $count Monate · $month · Tag $day';
  }

  @override
  String recurringPlanUntil(String plan, String date) {
    return '$plan · bis $date';
  }

  @override
  String get recurringActionPause => 'Pausieren';

  @override
  String get recurringActionResume => 'Fortsetzen';

  @override
  String get recurringActionSkip => 'Nächstes Vorkommen überspringen';

  @override
  String get recurringSkipDialogTitle => 'Nächstes Vorkommen überspringen?';

  @override
  String recurringSkipDialogBody(String date) {
    return 'Der Termin am $date wird übersprungen und nicht als Buchung erzeugt. Das lässt sich nicht rückgängig machen.';
  }

  @override
  String get recurringSkipConfirm => 'Überspringen';

  @override
  String get recurringDeleteDialogTitle => 'Regel löschen?';

  @override
  String get recurringDeleteDialogBody =>
      'Bereits erstellte Buchungen bleiben erhalten. Künftige Vorkommen werden nicht mehr erzeugt.';

  @override
  String get recurringSavedMessage => 'Wiederkehrende Buchung gespeichert';

  @override
  String recurringSavedWithOccurrences(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Buchungen erstellt',
      one: '1 Buchung erstellt',
    );
    return 'Wiederkehrende Buchung gespeichert · $_temp0';
  }

  @override
  String get recurringScheduleHeading => 'Zeitplan';

  @override
  String get recurringTypeLabel => 'Buchungstyp';

  @override
  String get recurringIntervalLabel => 'Turnus';

  @override
  String get recurringIntervalMonthly => 'Monatlich';

  @override
  String get recurringIntervalYearly => 'Jährlich';

  @override
  String get recurringIntervalCustomOption => 'Alle N Monate';

  @override
  String get recurringCustomIntervalLabel => 'Anzahl Monate';

  @override
  String get recurringIntervalInvalid =>
      'Bitte einen Turnus von 1 bis 12 Monaten wählen.';

  @override
  String get recurringDueDayLabel => 'Fälligkeitstag';

  @override
  String get recurringDueDayHint => '31 = Monatsletzter';

  @override
  String get recurringDueDayInvalid =>
      'Bitte einen Fälligkeitstag von 1 bis 31 eingeben.';

  @override
  String get recurringAnchorMonthLabel => 'Ankermonat';

  @override
  String get recurringAnchorMonthInvalid =>
      'Bitte einen Ankermonat von 1 bis 12 wählen.';

  @override
  String get recurringStartDateLabel => 'Startdatum';

  @override
  String get recurringStartDateFixedHint =>
      'Startdatum bleibt nach dem Anlegen unveränderlich.';

  @override
  String get recurringStartDateInvalid =>
      'Bitte wähle ein Startdatum ab heute.';

  @override
  String get recurringEndDateLabel => 'Enddatum (optional)';

  @override
  String get recurringNoEndDate => 'Kein Enddatum';

  @override
  String get recurringClearEndDate => 'Enddatum entfernen';

  @override
  String get recurringEndDateInvalid =>
      'Das Enddatum muss am oder nach dem Startdatum liegen.';

  @override
  String get recurringCategoryInvalid =>
      'Die Kategorie ist nicht verfügbar. Bitte wähle eine aktive Kategorie.';

  @override
  String get recurringResumeArchivedError =>
      'Bitte bearbeite die Regel und wähle aktive Konten und Kategorien, bevor du sie fortsetzt.';

  @override
  String get recurringNoActiveAccountsTitle => 'Keine aktiven Konten';

  @override
  String get recurringNoActiveAccountsDescription =>
      'Lege ein Konto an oder stelle ein archiviertes Konto wieder her.';

  @override
  String get recurringTransactionBadge => 'Wiederkehrend';

  @override
  String get recurringCatchUpError => 'Vorkommen konnten nicht erstellt werden';

  @override
  String recurringArchivePauseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wiederkehrende Regeln werden automatisch pausiert.',
      one: '1 wiederkehrende Regel wird automatisch pausiert.',
      zero: 'Keine wiederkehrenden Regeln werden pausiert.',
    );
    return '$_temp0';
  }

  @override
  String get captureTitle => 'Erfassen';

  @override
  String get capturePlaceholderTitle => 'Erfassung';

  @override
  String get capturePlaceholderDescription =>
      'Der Betrag-first-Erfassungsflow wird in einem späteren Schritt ergänzt.';

  @override
  String get captureNeedsAccountTitle => 'Lege zuerst ein Konto an';

  @override
  String get captureNeedsAccountDescription =>
      'Buchungen brauchen ein Konto. Lege zuerst ein Konto an, um zu erfassen.';

  @override
  String get captureCreateAccount => 'Konto anlegen';

  @override
  String captureSelectedAccount(Object name) {
    return 'Vorausgewähltes Konto: $name';
  }

  @override
  String get captureAccountsLoadError => 'Konten konnten nicht geladen werden.';

  @override
  String get captureLoadError => 'Erfassung konnte nicht geladen werden.';

  @override
  String get captureTypeLabel => 'Buchungstyp';

  @override
  String get captureAmountLabel => 'Betrag';

  @override
  String get captureAmountHint => 'System-Numpad · Komma oder Punkt';

  @override
  String get captureAmountRequired =>
      'Bitte einen Betrag größer als 0 eingeben.';

  @override
  String get captureNext => 'Weiter →';

  @override
  String get captureTitleLabel => 'Bezeichnung';

  @override
  String get captureTitleHint => 'z. B. Rewe, Miete, Gehalt';

  @override
  String get captureTitleRequired => 'Bitte eine Bezeichnung eingeben.';

  @override
  String get captureSuggestionsHeading => 'Häufig & zuletzt';

  @override
  String get captureSuggestionsEmpty =>
      'Neue Bezeichnung. Kategorie und Konto kommen aus deinen letzten Buchungen und bleiben änderbar.';

  @override
  String captureSuggestionCount(int count) {
    return '$count×';
  }

  @override
  String captureSuggestionSwitch(String type) {
    return 'wechselt zu $type';
  }

  @override
  String get captureCategoryLabel => 'Kategorie';

  @override
  String get captureAccountLabel => 'Konto';

  @override
  String get captureSourceLabel => 'Von';

  @override
  String get captureTargetLabel => 'Nach';

  @override
  String get captureDateLabel => 'Datum';

  @override
  String get captureMore => 'Mehr';

  @override
  String get captureLess => 'Weniger';

  @override
  String get captureMoreSummary => 'Empfänger, Notiz';

  @override
  String get captureMoreHideSummary => 'Empfänger & Notiz ausblenden';

  @override
  String get captureWithoutCategory => 'Ohne Kategorie';

  @override
  String get captureWithoutCategorySubtitle =>
      'Buchung erscheint als „Ohne Kategorie“ in Reports';

  @override
  String get captureCategorySubtitle => 'für Ausgaben und Einnahmen';

  @override
  String get capturePayeeLabel => 'Empfänger / Zahlungspartner';

  @override
  String get captureNoteLabel => 'Notiz';

  @override
  String get captureTargetPlaceholder => 'Zielkonto wählen';

  @override
  String get captureAccountRequired => 'Bitte ein Konto wählen.';

  @override
  String get captureAccountArchived =>
      'Das Konto ist archiviert. Bitte wähle ein aktives Konto.';

  @override
  String get captureCategoryArchived =>
      'Die Kategorie ist archiviert. Bitte wähle eine aktive Kategorie.';

  @override
  String get captureTargetRequired => 'Bitte ein Zielkonto wählen.';

  @override
  String get captureTargetArchived =>
      'Das Zielkonto ist archiviert. Bitte wähle ein aktives Konto.';

  @override
  String get captureTargetSameAsSource =>
      'Zielkonto muss sich vom Quellkonto unterscheiden.';

  @override
  String get captureDateFuture => 'Das Datum darf nicht in der Zukunft liegen.';

  @override
  String get captureCategorySheetTitle => 'Kategorie';

  @override
  String get captureAccountSheetTitle => 'Konto';

  @override
  String get captureSourceSheetTitle => 'Quellkonto';

  @override
  String get captureTargetSheetTitle => 'Zielkonto';

  @override
  String get captureCreateAnotherAccount => 'Weiteres Konto anlegen';

  @override
  String get captureOnlyOneAccountHint =>
      'Für eine Umbuchung brauchst du ein zweites aktives Konto.';

  @override
  String get captureDateSheetTitle => 'Datum';

  @override
  String get captureDateToday => 'Heute';

  @override
  String get captureDateYesterday => 'Gestern';

  @override
  String get capturePreviousMonth => 'Vorheriger Monat';

  @override
  String get captureNextMonth => 'Nächster Monat';

  @override
  String get weekdayMondayShort => 'Mo';

  @override
  String get weekdayTuesdayShort => 'Di';

  @override
  String get weekdayWednesdayShort => 'Mi';

  @override
  String get weekdayThursdayShort => 'Do';

  @override
  String get weekdayFridayShort => 'Fr';

  @override
  String get weekdaySaturdayShort => 'Sa';

  @override
  String get weekdaySundayShort => 'So';

  @override
  String get captureDuplicateTitle => 'Mögliche Doppelbuchung';

  @override
  String get captureDuplicateDescription =>
      'Es gibt bereits eine Buchung mit gleicher Bezeichnung, Betrag und Datum. Trotzdem speichern?';

  @override
  String get captureSaveAndNew => 'Speichern & Neu';

  @override
  String get captureSaveAnyway => 'Trotzdem speichern';

  @override
  String get captureBackToBooking => 'Zurück zur Buchung';

  @override
  String captureSavedMessage(String type, String amount) {
    return '$type gespeichert · $amount';
  }

  @override
  String captureSecondsRemaining(int seconds) {
    return '$seconds s';
  }

  @override
  String get actionUndo => 'Rückgängig';

  @override
  String get captureDiscardedMessage => 'Eingabe verworfen.';

  @override
  String get captureUndoFailed => 'Rückgängig machen nicht möglich.';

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
  String get moreLastBackupUnavailable => '—';

  @override
  String moreLastBackupValue(String date) {
    return 'am $date';
  }

  @override
  String get moreAutoBackup => 'Android-Auto-Backup';

  @override
  String get moreAutoBackupDetail => 'Deaktiviert';

  @override
  String get moreAutoBackupExplanation =>
      'Weder Cloud-Backup noch Geräteübertragung sichern deine Daten. Backups entstehen nur über „Backup erstellen“.';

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
  String moreVersionBuildValue(String version, int build) {
    return '$version · Build $build';
  }

  @override
  String get moreLicense => 'Lizenz';

  @override
  String get moreLicenseValue => 'GPL-3.0';

  @override
  String get moreOpenSource => 'Open Source';

  @override
  String get morePrivacy => 'Datenschutz';

  @override
  String get moreDiagnostics => 'Diagnose';

  @override
  String get openSourceLoading => 'Lizenzen werden geladen…';

  @override
  String get openSourceLoadError => 'Lizenzen konnten nicht geladen werden.';

  @override
  String get openSourceEmptyTitle => 'Keine Lizenzeinträge';

  @override
  String get openSourceEmptyDescription =>
      'Es sind keine gebündelten Lizenzeinträge vorhanden.';

  @override
  String get openSourceColumnPackage => 'Paket';

  @override
  String get openSourceColumnLicense => 'Lizenz';

  @override
  String openSourceRowSemantics(String package, String license) {
    return 'Paket: $package, Lizenz: $license';
  }

  @override
  String get privacyIntro =>
      'Saldovo ist eine vollständig lokale Finanz-App. Alle Daten bleiben auf diesem Gerät.';

  @override
  String get privacyLocalTitle => 'Alle Daten bleiben lokal';

  @override
  String get privacyLocalBody =>
      'Konten, Kategorien, Buchungen, Budgets und Einstellungen werden ausschließlich auf diesem Gerät gespeichert. Es gibt kein Konto, kein Login und keine Synchronisierung.';

  @override
  String get privacyTelemetryTitle => 'Keine Telemetrie';

  @override
  String get privacyTelemetryBody =>
      'Saldovo sendet keine Telemetrie, keine Absturzberichte und keine Nutzungsdaten. Diagnose-Logs bleiben lokal und werden nur über das System-Teilen geteilt, wenn du sie ausdrücklich exportierst.';

  @override
  String get privacyFlagSecureTitle => 'Screenshots blockiert (FLAG_SECURE)';

  @override
  String get privacyFlagSecureBody =>
      'Die App setzt systemweit FLAG_SECURE. Dadurch sind Screenshots und die Vorschau in den letzten Apps blockiert.';

  @override
  String get privacyBackupTitle => 'Backup-Verschlüsselung';

  @override
  String get privacyBackupBody =>
      'Backups werden lokal mit deiner Passphrase verschlüsselt (Argon2id und AES-256-GCM). Die Passphrase wird nicht gespeichert; ohne sie ist keine Wiederherstellung möglich.';

  @override
  String get privacyCloudTitle => 'Keine Cloud';

  @override
  String get privacyCloudBody =>
      'Es gibt keinen Cloud-Speicher, keinen Sync und keine Serververbindung. Android-Auto-Backup und Geräteübertragung sind deaktiviert; Backups entstehen nur ausdrücklich über „Backup erstellen“.';

  @override
  String get privacyOfflineNote =>
      'Alle Inhalte sind in der App gebündelt und offline verfügbar. Es werden keine Browser- oder Netzwerkdienste aufgerufen.';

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
  String get appLockNotEncryptionNote =>
      'Die App-Sperre schützt den Zugriff auf die App, verschlüsselt aber nicht die gespeicherten Daten.';

  @override
  String get appLockEnableDetail =>
      'Beim Öffnen der App und nach der gewählten Zeit im Hintergrund wird deine Gerätesperre abgefragt.';

  @override
  String get appLockCheckingAvailability => 'Gerätesperre wird geprüft…';

  @override
  String get appLockAuthenticating => 'Authentifizierung läuft…';

  @override
  String get appLockSaving => 'Wird gespeichert…';

  @override
  String get appLockAvailabilityError =>
      'Gerätesperre konnte nicht geprüft werden.';

  @override
  String get appLockNoDeviceLockTitle => 'Keine Gerätesperre eingerichtet';

  @override
  String get appLockNoDeviceLockDescription =>
      'Richte in den Android-Sicherheitseinstellungen (Einstellungen → Sicherheit → Bildschirmsperre) eine PIN, ein Muster, ein Passwort oder Biometrie ein. Danach kannst du die App-Sperre aktivieren.';

  @override
  String get appLockOpenSecuritySettings =>
      'Android-Sicherheitseinstellungen öffnen';

  @override
  String get appLockOpenSecuritySettingsError =>
      'Android-Sicherheitseinstellungen konnten nicht geöffnet werden.';

  @override
  String get appLockTimeoutTitle => 'Sperren nach';

  @override
  String get appLockTimeoutDetail =>
      'Nach dieser Zeit im Hintergrund wird die App beim Zurückkehren gesperrt.';

  @override
  String get appLockTimeoutImmediate => 'Sofort';

  @override
  String get appLockTimeout30Seconds => '30 s';

  @override
  String get appLockTimeout1Minute => '1 min';

  @override
  String get appLockTimeout5Minutes => '5 min';

  @override
  String get appLockAuthReasonUnlock => 'Saldovo entsperren';

  @override
  String get appLockAuthReasonEnable => 'App-Sperre aktivieren';

  @override
  String get appLockAuthReasonDisable => 'App-Sperre deaktivieren';

  @override
  String get appLockLockedTitle => 'App gesperrt';

  @override
  String get appLockLockedDescription =>
      'Die App ist gesperrt. Entsperre sie mit Biometrie oder deiner Gerätesperre.';

  @override
  String get appLockUnlock => 'Entsperren';

  @override
  String get appLockUnlockDeviceCredential => 'Mit Geräte-PIN entsperren';

  @override
  String get appLockRetryDeviceCredential => 'Mit Geräte-PIN versuchen';

  @override
  String get appLockUnlocking => 'Wird entsperrt…';

  @override
  String get appLockLockoutMessage =>
      'Zu viele Fehlversuche. Nutze deine Geräte-PIN, dein Muster oder dein Passwort.';

  @override
  String get appLockNoBiometricHardwareMessage =>
      'Biometrie ist auf diesem Gerät nicht verfügbar. Nutze deine Geräte-PIN, dein Muster oder dein Passwort.';

  @override
  String get appLockNoDeviceCredentialMessage =>
      'Auf diesem Gerät ist keine Bildschirmsperre eingerichtet. Richte sie in den Android-Sicherheitseinstellungen ein und versuche es erneut.';

  @override
  String get appLockAuthFailedMessage =>
      'Entsperren war nicht möglich. Bitte versuche es erneut.';

  @override
  String get appLockSettingsAuthFailedMessage =>
      'Authentifizierung war nicht möglich. Bitte versuche es erneut.';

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
  String get diagnosticsInfoHeading => 'System';

  @override
  String get diagnosticsBuildLabel => 'Build';

  @override
  String get diagnosticsSchemaVersionLabel => 'Schema-Version';

  @override
  String get diagnosticsLastErrorLabel => 'Letzter Fehler';

  @override
  String get diagnosticsUnavailable => '—';

  @override
  String get diagnosticsCountsHeading => 'Bestände';

  @override
  String get diagnosticsCountAccounts => 'Konten';

  @override
  String get diagnosticsCountCategories => 'Kategorien';

  @override
  String get diagnosticsCountTransactions => 'Buchungen';

  @override
  String get diagnosticsCountBudgets => 'Budgets';

  @override
  String get diagnosticsCountRecurringRules => 'Wiederkehrende Buchungen';

  @override
  String get diagnosticsCountImportBatches => 'Importe';

  @override
  String get diagnosticsLogsHeading => 'Logs';

  @override
  String get diagnosticsLogsLoading => 'Logs werden geladen…';

  @override
  String diagnosticsLogEntryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Logeinträge',
      one: '1 Logeintrag',
    );
    return '$_temp0';
  }

  @override
  String get diagnosticsNoLogs => 'Keine Logeinträge';

  @override
  String get diagnosticsNoLogsDescription =>
      'Sobald Warnungen oder Fehler protokolliert werden, erscheinen sie hier.';

  @override
  String get diagnosticsExportLogs => 'Logs exportieren/teilen';

  @override
  String get diagnosticsDeleteLogs => 'Logs löschen';

  @override
  String get diagnosticsExporting => 'Wird exportiert…';

  @override
  String get diagnosticsDeleting => 'Logs werden gelöscht…';

  @override
  String get diagnosticsExported => 'Diagnose wurde exportiert.';

  @override
  String get diagnosticsLogsDeleted => 'Logs gelöscht.';

  @override
  String get diagnosticsLoadError => 'Diagnose konnte nicht geladen werden.';

  @override
  String get diagnosticsDeleteDialogTitle => 'Logs löschen?';

  @override
  String get diagnosticsDeleteDialogBody =>
      'Alle lokalen Logeinträge werden dauerhaft gelöscht. Das lässt sich nicht rückgängig machen.';

  @override
  String get diagnosticsLoggingNote =>
      'Logs bleiben lokal. Es gibt keine Telemetrie und kein Remote-Logging.';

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
  String get importTitle => 'CSV-Import';

  @override
  String get importHistoryTitle => 'Importverlauf';

  @override
  String get importSelectFile => 'CSV-Datei auswählen';

  @override
  String get importChangeFile => 'Andere Datei wählen';

  @override
  String get importHistoryLoadError =>
      'Importverlauf konnte nicht geladen werden.';

  @override
  String get importHistoryEmptyTitle => 'Noch keine Importe';

  @override
  String get importHistoryEmptyDescription =>
      'Importierte CSV-Dateien und ihre Ergebnisse erscheinen hier.';

  @override
  String get importFilePickError => 'Datei konnte nicht ausgewählt werden.';

  @override
  String get importStatusCommitted => 'Abgeschlossen';

  @override
  String get importStatusUndone => 'Rückgängig gemacht';

  @override
  String get importStatusFailed => 'Fehlgeschlagen';

  @override
  String importHistoryCounters(int imported, int duplicates, int errors) {
    return '$imported importiert · $duplicates Duplikate · $errors Fehler';
  }

  @override
  String get importDetailTitle => 'Importdetails';

  @override
  String get importDetailLoadError =>
      'Importdetails konnten nicht geladen werden.';

  @override
  String get importBatchNotFoundTitle => 'Import nicht gefunden';

  @override
  String get importBatchNotFoundDescription =>
      'Dieser Import ist nicht mehr vorhanden.';

  @override
  String get importSectionSummary => 'Übersicht';

  @override
  String get importSectionMapping => 'Zuordnung';

  @override
  String get importSectionProblems => 'Probleme';

  @override
  String get importNoProblems => 'Keine Probleme';

  @override
  String get importNoProblemsDescription =>
      'Fehler, Warnungen und übersprungene Zeilen erscheinen hier.';

  @override
  String get importFileLabel => 'Datei';

  @override
  String get importImportedAtLabel => 'Zeitpunkt';

  @override
  String get importAccountLabel => 'Konto';

  @override
  String get importStatusLabel => 'Status';

  @override
  String get importCountsLabel => 'Zeilen';

  @override
  String get importDateRangeLabel => 'Datumsbereich';

  @override
  String get importSumsLabel => 'Summen';

  @override
  String importSumsValue(String expenses, String income) {
    return 'Ausgaben $expenses · Einnahmen $income';
  }

  @override
  String get importCounterImported => 'Importiert';

  @override
  String get importCounterDuplicate => 'Duplikate';

  @override
  String get importCounterWarning => 'Warnungen';

  @override
  String get importCounterError => 'Fehler';

  @override
  String get importCounterSkipped => 'Übersprungen';

  @override
  String get importCounterTotal => 'Gesamt';

  @override
  String get importEncodingLabel => 'Encoding';

  @override
  String get importDelimiterLabel => 'Trennzeichen';

  @override
  String get importHeaderRowLabel => 'Kopfzeile';

  @override
  String get importHeaderlessValue => 'Keine Kopfzeile';

  @override
  String importHeaderRowValue(int row) {
    return 'Zeile $row';
  }

  @override
  String get importDateFormatLabel => 'Datumsformat';

  @override
  String get importNumberFormatLabel => 'Zahlenformat';

  @override
  String get importInvertSignLabel => 'Vorzeichen umkehren';

  @override
  String get importBooleanOn => 'An';

  @override
  String get importBooleanOff => 'Aus';

  @override
  String get importFallbackCategoryLabel => 'Fallback-Kategorie';

  @override
  String get importMappingDate => 'Datum';

  @override
  String get importMappingValueDate => 'Wertstellung';

  @override
  String get importMappingAmount => 'Betrag';

  @override
  String get importMappingDebit => 'Soll';

  @override
  String get importMappingCredit => 'Haben';

  @override
  String get importMappingAdditionalAmount => 'Zusatzbetrag';

  @override
  String get importMappingTitle => 'Bezeichnung';

  @override
  String get importMappingPayee => 'Empfänger';

  @override
  String get importMappingNote => 'Notiz';

  @override
  String get importMappingCategory => 'Kategorie';

  @override
  String get importMappingCurrency => 'Währung';

  @override
  String get importMappingStatus => 'Status';

  @override
  String get importMappingDirection => 'Richtung';

  @override
  String get importMappingDirectional => 'je Richtung';

  @override
  String get importMappingFallback => 'Fallback';

  @override
  String get importMappingRaw => 'Zuordnung';

  @override
  String get importUndo => 'Rückgängig';

  @override
  String get importUndoAction => 'Import rückgängig machen';

  @override
  String get importUndoDialogTitle => 'Import rückgängig machen?';

  @override
  String importUndoDialogBody(int count) {
    return 'Alle noch aktiven Buchungen dieses Imports ($count) werden gelöscht. Kontostände, Budgets und Auswertungen werden neu berechnet. Das lässt sich nicht wiederherstellen.';
  }

  @override
  String get importUndoConfirm => 'Rückgängig machen';

  @override
  String get importUndoSuccess => 'Import rückgängig gemacht';

  @override
  String get importUndoError =>
      'Import konnte nicht rückgängig gemacht werden.';

  @override
  String importStepTitle(int step, String title) {
    return 'Schritt $step von 5: $title';
  }

  @override
  String get importStepFile => 'Datei & Erkennung';

  @override
  String get importStepAccount => 'Konto';

  @override
  String get importStepMapping => 'Zuordnung';

  @override
  String get importStepReview => 'Prüfen';

  @override
  String get importStepResult => 'Import & Ergebnis';

  @override
  String get importNext => 'Weiter';

  @override
  String get importAbort => 'Import abbrechen';

  @override
  String get importAbortDialogTitle => 'Import abbrechen?';

  @override
  String get importAbortDialogBody =>
      'Der Entwurf wird verworfen. Es werden keine Buchungen gespeichert.';

  @override
  String get importAbortConfirm => 'Verwerfen';

  @override
  String get importLoadingFile => 'Datei wird gelesen…';

  @override
  String get importLoadingReference => 'Daten werden geladen…';

  @override
  String get importLoadReferenceError => 'Daten konnten nicht geladen werden.';

  @override
  String get importFileNotSelectedTitle => 'Keine Datei ausgewählt';

  @override
  String get importFileNotSelectedDescription =>
      'Wähle eine CSV-Datei aus, um sie zu importieren.';

  @override
  String importFileMeta(
    int columns,
    int rows,
    String encoding,
    String delimiter,
    String header,
  ) {
    return '$columns Spalten · $rows Zeilen · $encoding · $delimiter · $header';
  }

  @override
  String importFileHeaderDetected(int row) {
    return 'Header Zeile $row';
  }

  @override
  String get importFileHeaderSuggested =>
      'Kopfzeile vorgeschlagen – bitte prüfen.';

  @override
  String importFileDuplicateWarning(String date) {
    return 'Diese Datei wurde am $date bereits importiert.';
  }

  @override
  String get importFileTooLarge =>
      'Die Datei ist größer als 20 MB und kann nicht importiert werden.';

  @override
  String get importTooManyRows =>
      'Die Datei enthält mehr als 50.000 Datenzeilen und wird nicht importiert.';

  @override
  String get importAdvanced => 'Erweitert';

  @override
  String get importAdvancedHide => 'Weniger';

  @override
  String get importHeaderDropdownLabel => 'Kopfzeile';

  @override
  String get importNoHeaderOption => 'Keine Kopfzeile';

  @override
  String get importDateFormatAuto => 'Automatisch';

  @override
  String get importFormatDetectedAuto => 'automatisch';

  @override
  String get importFormatDetectedAmbiguous => 'mehrdeutig';

  @override
  String get importRawPreviewTitle => 'Rohvorschau';

  @override
  String importColumnLabel(int index) {
    return 'Spalte $index';
  }

  @override
  String get importLineLabel => 'Zeile';

  @override
  String get importPreviewTitle => 'Vorschau der ersten 10 Zeilen';

  @override
  String get importPreviewDate => 'Datum';

  @override
  String get importPreviewAmount => 'Betrag';

  @override
  String get importPreviewType => 'Typ';

  @override
  String get importPreviewTitleColumn => 'Bezeichnung';

  @override
  String get importPreviewPayee => 'Empfänger';

  @override
  String get importPreviewCategory => 'Kategorie';

  @override
  String get importPreviewError => 'Nicht interpretierbar';

  @override
  String get importAccountSelectTitle => 'Zielkonto wählen';

  @override
  String get importAccountRequired => 'Bitte wähle ein Konto.';

  @override
  String get importNoActiveAccountsTitle => 'Keine aktiven Konten';

  @override
  String get importNoActiveAccountsDescription =>
      'Lege ein Konto an oder stelle ein archiviertes Konto wieder her.';

  @override
  String get importCreateAccount => 'Konto anlegen';

  @override
  String get importDetectedIbanLabel => 'Erkannte eigene IBAN';

  @override
  String get importNoDetectedIban => 'Keine eigene IBAN in der Datei erkannt.';

  @override
  String get importSaveAccountIban => 'IBAN am Konto speichern';

  @override
  String importTemplateApplied(int count) {
    return 'Zuordnung angewendet ($count Spalten). Alle Felder bleiben änderbar.';
  }

  @override
  String importTemplatePrefixApplied(int count) {
    return 'Präfix-Zuordnung angewendet ($count Spalten). Angehängte Spalten bleiben ungemappt.';
  }

  @override
  String importTemplateWillUpdate(int count) {
    return 'Zuordnung wird beim Import aktualisiert ($count Spalten).';
  }

  @override
  String importTemplateWillCreate(int count) {
    return 'Neue Zuordnung wird beim Import für $count Spalten gespeichert; die kürzere Zuordnung bleibt erhalten.';
  }

  @override
  String get importMappingDateLabel => 'Datum (Buchungstag)';

  @override
  String get importMappingValueDateLabel => 'Wertstellung (Fallback)';

  @override
  String get importMappingAmountLabel => 'Betrag';

  @override
  String get importMappingDebitLabel => 'Soll (Ausgabe)';

  @override
  String get importMappingCreditLabel => 'Haben (Einnahme)';

  @override
  String get importMappingAdditionalAmountLabel => 'Zusatzbetrag';

  @override
  String get importMappingTitleColumnLabel => 'Bezeichnung';

  @override
  String get importMappingPayeeColumnLabel => 'Empfänger';

  @override
  String get importMappingNoteLabel => 'Notiz';

  @override
  String get importMappingCategoryLabel => 'Kategorie';

  @override
  String get importMappingCurrencyLabel => 'Währung';

  @override
  String get importMappingStatusLabel => 'Status';

  @override
  String get importMappingDirectionLabel => 'Richtung';

  @override
  String get importMappingOwnIbanLabel => 'Eigene IBAN';

  @override
  String get importMappingCounterIbanLabel => 'Gegen-IBAN';

  @override
  String get importMappingNone => 'Nicht zugeordnet';

  @override
  String get importMappingTitleDirectional => 'Bezeichnung je Richtung';

  @override
  String get importMappingPayeeDirectional => 'Empfänger je Richtung';

  @override
  String get importMappingIncomeLabel => 'Eingang';

  @override
  String get importMappingExpenseLabel => 'Ausgang';

  @override
  String get importMappingFallbackLabel => 'Fallback';

  @override
  String get importMappingFallbackCategory => 'Fallback-Kategorie';

  @override
  String get importMappingInvertSign => 'Vorzeichen umkehren';

  @override
  String get importMappingOptions => 'Optionen';

  @override
  String get importMappingPreviewLoadError =>
      'Vorschau konnte nicht erstellt werden.';

  @override
  String get importMappingBlocked => 'Zuordnung unvollständig';

  @override
  String get importMappingRequiredHint =>
      'Ordne mindestens Datum, Betrag und eine Bezeichnungsquelle zu.';

  @override
  String get importMappingHashWarning =>
      'Geänderte Zuordnung: Der Text-Hash ändert sich, frühere Importe werden dadurch möglicherweise nicht mehr als Duplikate erkannt.';

  @override
  String get importStoragePreflightError =>
      'Speicher voll – nicht genug Platz für den Import. Gib Gerätespeicher frei und versuche es erneut.';

  @override
  String get importReviewLoading => 'Zeilen werden geprüft…';

  @override
  String importReviewProgress(int processed, int total) {
    return '$processed von $total';
  }

  @override
  String get importReviewLoadError => 'Prüfung fehlgeschlagen.';

  @override
  String get importReviewRetry => 'Erneut prüfen';

  @override
  String get importReviewSummaryTitle => 'Zusammenfassung';

  @override
  String get importFilterAll => 'Alle';

  @override
  String get importFilterValid => 'Gültig';

  @override
  String get importFilterDuplicate => 'Duplikate';

  @override
  String get importFilterWarning => 'Warnungen';

  @override
  String get importFilterError => 'Fehler';

  @override
  String get importFilterSkipped => 'Übersprungen';

  @override
  String get importNoRowsForFilter => 'Keine Zeilen in dieser Ansicht.';

  @override
  String get importBackToMapping => 'Zurück zur Zuordnung';

  @override
  String importImportButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Buchungen importieren',
      one: '1 Buchung importieren',
      zero: 'Keine Buchungen importieren',
    );
    return '$_temp0';
  }

  @override
  String get importNoImportableRows => 'Keine importierbaren Zeilen';

  @override
  String get importCommitPhase => 'Buchungen werden importiert…';

  @override
  String importCommitProgress(int processed, int total) {
    return '$processed von $total Zeilen importiert';
  }

  @override
  String get importCommitFailedTitle =>
      'Import fehlgeschlagen – keine Buchungen gespeichert';

  @override
  String get importToHistory => 'Zum Importverlauf';

  @override
  String get importResultTitle => 'Import abgeschlossen';

  @override
  String get importResultSummaryTitle => 'Ergebnis';

  @override
  String get importResultDuplicates => 'Duplikate übersprungen';

  @override
  String get importResultSkippedDetail =>
      'Übersprungen (vorgemerkt/Nicht-EUR/Umbuchung/0 €)';

  @override
  String get importOpenDetails => 'Importdetails';

  @override
  String get importFinish => 'Fertig';

  @override
  String get importUndoneResult => 'Import rückgängig gemacht';

  @override
  String get importCategoryEdit => 'Kategorie ändern';

  @override
  String get importCategorySheetTitle => 'Kategorie korrigieren';

  @override
  String get importApplyCategoryToAll =>
      'Für alle Zeilen mit diesem Empfänger übernehmen';

  @override
  String importRowLine(int number) {
    return 'Zeile $number';
  }

  @override
  String importFileHasHeader(int row) {
    return 'Header Zeile $row';
  }

  @override
  String get backupCreateTitle => 'Backup erstellen';

  @override
  String get backupPassphraseLabel => 'Passphrase';

  @override
  String get backupPassphraseConfirmLabel => 'Passphrase bestätigen';

  @override
  String get backupShowPassphrase => 'Passphrase anzeigen';

  @override
  String get backupHidePassphrase => 'Passphrase ausblenden';

  @override
  String get backupShowConfirmation => 'Bestätigung anzeigen';

  @override
  String get backupHideConfirmation => 'Bestätigung ausblenden';

  @override
  String get backupPassphraseHint =>
      'Mindestens 12 Zeichen. Leerzeichen am Anfang und Ende zählen mit.';

  @override
  String get backupPassphraseRequired => 'Bitte gib eine Passphrase ein.';

  @override
  String get backupPassphraseTooShort =>
      'Die Passphrase muss mindestens 12 Zeichen lang sein.';

  @override
  String get backupPassphraseTooLong =>
      'Die Passphrase darf höchstens 1024 UTF-8-Bytes lang sein.';

  @override
  String get backupPassphraseCommon =>
      'Diese Passphrase ist zu häufig und nicht sicher genug.';

  @override
  String get backupPassphraseWeak =>
      'Diese Passphrase ist zu schwach. Verwende mehr Wörter oder Zeichen.';

  @override
  String get backupPassphraseMismatch =>
      'Die Passphrasen stimmen nicht überein.';

  @override
  String get backupPassphraseStrengthLabel => 'Passphrase-Stärke';

  @override
  String get backupPassphraseStrengthChecking => 'Stärke wird geprüft…';

  @override
  String get backupPassphraseStrengthFair =>
      'Mittlere Stärke – besser eine längere oder zufälligere Passphrase verwenden.';

  @override
  String get backupPassphraseStrengthStrong => 'Starke Passphrase';

  @override
  String get backupPassphraseRecoveryHint =>
      'Die Passphrase wird nicht gespeichert und kann nicht wiederhergestellt werden. Ohne sie ist keine Wiederherstellung möglich.';

  @override
  String get backupPassphrasePinHint => 'Verwende nicht deine Geräte-PIN.';

  @override
  String get backupIncludeDeletedHint =>
      'Das Backup enthält auch gelöschte Einträge und ist verschlüsselt.';

  @override
  String get backupGeneratePassphrase => 'Passphrase generieren';

  @override
  String get backupGeneratedPassphraseTitle => 'Generierte Passphrase';

  @override
  String get backupGeneratedPassphraseHint =>
      'Wird nur jetzt angezeigt. Sichere sie, bevor du fortfährst.';

  @override
  String get backupConfirmSaved =>
      'Ich habe die Passphrase gesichert – ohne sie ist keine Wiederherstellung möglich';

  @override
  String get backupShare => 'Teilen';

  @override
  String get backupSaveToFile => 'In Datei speichern';

  @override
  String get backupShareTitle => 'Saldovo Backup';

  @override
  String get backupPhaseEncrypting => 'Verschlüsseln…';

  @override
  String get backupPhasePreparingFile => 'Datei vorbereiten…';

  @override
  String get backupExportProgressLabel => 'Backup wird erstellt';

  @override
  String get backupCancelExport => 'Abbrechen';

  @override
  String get backupSuccessTitle => 'Backup erstellt';

  @override
  String backupSuccessLastBackup(String date) {
    return 'Zuletzt gesichert am $date';
  }

  @override
  String backupSuccessFileName(String fileName) {
    return 'Datei: $fileName';
  }

  @override
  String get backupDone => 'Fertig';

  @override
  String get onboardingRestoreBackup => 'Aus Backup wiederherstellen';

  @override
  String get restoreTitle => 'Backup wiederherstellen';

  @override
  String get restoreIntroDescription =>
      'Wähle eine verschlüsselte .saldovo-Backup-Datei von diesem Gerät oder einem anderen Gerät aus.';

  @override
  String get restoreChooseFile => 'Backup-Datei auswählen';

  @override
  String get restoreChooseOtherFile => 'Andere Datei wählen';

  @override
  String get restorePreviewHeading => 'Dateiinformationen';

  @override
  String get restoreBackupDateLabel => 'Backup-Datum';

  @override
  String get restoreAppVersionLabel => 'App-Version';

  @override
  String get restoreBuildLabel => 'Build';

  @override
  String get restoreSchemaVersionLabel => 'Schema-Version';

  @override
  String get restoreFormatVersionLabel => 'Formatversion';

  @override
  String get restoreKdfProfileLabel => 'KDF-Profil';

  @override
  String restoreKdfProfileValue(
    String label,
    int memoryKiB,
    int iterations,
    int parallelism,
  ) {
    return 'Argon2id · $label · $memoryKiB KiB · $iterations Durchläufe · Parallelität $parallelism';
  }

  @override
  String get restoreContinue => 'Weiter';

  @override
  String get restorePassphraseHeading => 'Passphrase eingeben';

  @override
  String get restorePassphraseHint =>
      'Die Passphrase wird nur zur Entschlüsselung verwendet und nicht gespeichert.';

  @override
  String get restoreVerifyAction => 'Backup prüfen';

  @override
  String get restorePhaseDecrypting => 'Backup wird geprüft…';

  @override
  String get restorePhaseStaging => 'Wiederherstellung wird vorbereitet…';

  @override
  String get restorePhaseSwapping => 'Daten werden ersetzt…';

  @override
  String get restorePhaseVerifying => 'Wiederherstellung wird überprüft…';

  @override
  String get restorePhaseFinishing => 'Wiederherstellung wird abgeschlossen…';

  @override
  String get restoreCancel => 'Abbrechen';

  @override
  String restoreBackoff(int seconds) {
    return 'Bitte warte $seconds s vor dem nächsten Versuch.';
  }

  @override
  String get restoreConfirmTitle => 'Alle Daten ersetzen?';

  @override
  String get restoreConfirmDescription =>
      'Die Inhalte dieses Backups ersetzen alle lokalen Saldovo-Daten. Das lässt sich nicht rückgängig machen.';

  @override
  String get restoreConfirmWarning =>
      'Enthält alle Saldovo-Daten aus diesem Backup';

  @override
  String get restoreConfirmDeletedHint =>
      'Auch gelöschte Einträge aus dem Backup werden wiederhergestellt.';

  @override
  String get restoreConfirmCountsHeading => 'Enthaltene Daten';

  @override
  String get restoreCountAccounts => 'Konten';

  @override
  String get restoreCountCategories => 'Kategorien';

  @override
  String get restoreCountTransactions => 'Buchungen';

  @override
  String get restoreCountBudgets => 'Budgets';

  @override
  String get restoreCountRecurringRules => 'Regeln';

  @override
  String get restoreCountImportBatches => 'Importe';

  @override
  String get restoreReplaceAll => 'Alle Daten ersetzen';

  @override
  String get restoreCreateBackupFirst => 'Vorher Backup erstellen';

  @override
  String get restoreSuccessTitle => 'Wiederherstellung abgeschlossen';

  @override
  String get restoreSuccessDescription =>
      'Die Daten aus dem Backup wurden wiederhergestellt.';

  @override
  String get restoreStorageFull =>
      'Nicht genügend Speicherplatz für die Wiederherstellung. Gib Gerätespeicher frei und versuche es erneut.';

  @override
  String get restoreFileReadError =>
      'Die Backup-Datei konnte nicht gelesen werden.';

  @override
  String get restoreEmergencyTitle =>
      'Wiederherstellung konnte nicht zurückgerollt werden';

  @override
  String get restoreEmergencyDescription =>
      'Die vorherigen Daten konnten nicht automatisch wiederhergestellt werden. Versuche die Wiederholung oder starte die App neu.';

  @override
  String get restoreRestartApp => 'App neu starten';

  @override
  String get restoreSwapBlocking =>
      'Der Austausch läuft und kann nicht abgebrochen werden.';

  @override
  String get dataResetTitle => 'Alle Daten löschen';

  @override
  String get dataResetAuthRequired =>
      'Zum Fortfahren ist deine Geräte-Authentifizierung erforderlich.';

  @override
  String get dataResetAuthenticate => 'Authentifizieren';

  @override
  String get dataResetAuthReason => 'Alle Daten löschen bestätigen';

  @override
  String get dataResetWarningTitle => 'Alle Daten löschen?';

  @override
  String get dataResetWarningIntro =>
      'Diese Aktion löscht alle lokalen Saldovo-Daten dauerhaft und setzt die App auf den ersten Start zurück.';

  @override
  String get dataResetConsequenceData =>
      'Alle Konten, Kategorien, Buchungen (auch gelöschte), Budgets, wiederkehrenden Buchungen sowie Import-Verlauf und Zuordnungen werden gelöscht.';

  @override
  String get dataResetConsequenceSettings =>
      'Alle Einstellungen, die App-Sperre, der letzte Backup-Zeitpunkt, Diagnose-Logs und Cache-Backups werden gelöscht.';

  @override
  String get dataResetConsequenceRestart =>
      'Danach startet das Onboarding erneut. Ohne vorher gesichertes Backup lassen sich die Daten nicht wiederherstellen.';

  @override
  String get dataResetCreateBackupFirst => 'Vorher Backup erstellen';

  @override
  String get dataResetConfirmCheckbox =>
      'Ich verstehe, dass alle lokalen Daten unwiderruflich gelöscht werden.';

  @override
  String get dataResetConfirmAction => 'Alle Daten löschen';

  @override
  String get dataResetProgressPhase => 'Daten werden gelöscht…';

  @override
  String get dataResetFailureTitle =>
      'Löschen konnte nicht abgeschlossen werden';

  @override
  String get dataResetFailureDescription =>
      'Der Vorgang wurde unterbrochen. Die App bleibt gesperrt, bis alle Daten gelöscht und neu vorbereitet sind. Versuche es erneut; der Vorgang ist wiederholbar.';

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
  String get errorCryptoUnsupported =>
      'Dieses Backup-Format wird nicht unterstützt.';

  @override
  String get errorCryptoInvalidParameters => 'Die Backup-Datei ist ungültig.';

  @override
  String get errorCryptoFileTooLarge => 'Die Backup-Datei ist zu groß.';

  @override
  String get errorCryptoCorrupt => 'Die Backup-Datei ist beschädigt.';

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
  String get errorStorageRead =>
      'Die Daten konnten nicht gelesen werden. Bitte versuche es erneut.';

  @override
  String get errorStorageFull =>
      'Speicher voll – nichts wurde gespeichert. Gib Gerätespeicher frei und versuche es erneut.';

  @override
  String get errorUnexpected =>
      'Etwas ist schiefgelaufen. Bitte versuche es erneut.';
}

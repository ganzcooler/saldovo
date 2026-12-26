import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('de')];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'Saldovo'**
  String get appTitle;

  /// No description provided for @actionBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get actionBack;

  /// No description provided for @actionClose.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get actionClose;

  /// No description provided for @actionCancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get actionCancel;

  /// No description provided for @actionEdit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get actionEdit;

  /// No description provided for @actionDelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get actionDelete;

  /// No description provided for @actionArchive.
  ///
  /// In de, this message translates to:
  /// **'Archivieren'**
  String get actionArchive;

  /// No description provided for @actionRestore.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellen'**
  String get actionRestore;

  /// No description provided for @actionMoreActions.
  ///
  /// In de, this message translates to:
  /// **'Weitere Aktionen'**
  String get actionMoreActions;

  /// No description provided for @actionRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get actionRetry;

  /// No description provided for @actionSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get actionSave;

  /// No description provided for @actionToHome.
  ///
  /// In de, this message translates to:
  /// **'Zur Startseite'**
  String get actionToHome;

  /// No description provided for @navLabel.
  ///
  /// In de, this message translates to:
  /// **'Hauptnavigation'**
  String get navLabel;

  /// No description provided for @tabStart.
  ///
  /// In de, this message translates to:
  /// **'Start'**
  String get tabStart;

  /// No description provided for @tabTransactions.
  ///
  /// In de, this message translates to:
  /// **'Buchungen'**
  String get tabTransactions;

  /// No description provided for @tabCapture.
  ///
  /// In de, this message translates to:
  /// **'Erfassen'**
  String get tabCapture;

  /// No description provided for @tabReports.
  ///
  /// In de, this message translates to:
  /// **'Auswertungen'**
  String get tabReports;

  /// No description provided for @tabMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get tabMore;

  /// No description provided for @captureSemanticsLabel.
  ///
  /// In de, this message translates to:
  /// **'Buchung erfassen'**
  String get captureSemanticsLabel;

  /// No description provided for @onboardingLocality.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten bleiben auf diesem Gerät. Keine Cloud, kein Konto, kein Login.'**
  String get onboardingLocality;

  /// No description provided for @onboardingTermsHeading.
  ///
  /// In de, this message translates to:
  /// **'Die wichtigsten Begriffe'**
  String get onboardingTermsHeading;

  /// No description provided for @onboardingTermAsset.
  ///
  /// In de, this message translates to:
  /// **'Vermögenskonto'**
  String get onboardingTermAsset;

  /// No description provided for @onboardingTermAssetDescription.
  ///
  /// In de, this message translates to:
  /// **'Normalerweise positiv – auch ein Dispo ist möglich.'**
  String get onboardingTermAssetDescription;

  /// No description provided for @onboardingTermLiability.
  ///
  /// In de, this message translates to:
  /// **'Verbindlichkeit'**
  String get onboardingTermLiability;

  /// No description provided for @onboardingTermLiabilityDescription.
  ///
  /// In de, this message translates to:
  /// **'Normalerweise negativ – ein Guthaben ist möglich.'**
  String get onboardingTermLiabilityDescription;

  /// No description provided for @onboardingTermTransfer.
  ///
  /// In de, this message translates to:
  /// **'Umbuchung'**
  String get onboardingTermTransfer;

  /// No description provided for @onboardingTermTransferDescription.
  ///
  /// In de, this message translates to:
  /// **'Bewegt Geld zwischen eigenen Konten und ist neutral.'**
  String get onboardingTermTransferDescription;

  /// No description provided for @onboardingTermCategories.
  ///
  /// In de, this message translates to:
  /// **'Kategorien'**
  String get onboardingTermCategories;

  /// No description provided for @onboardingTermCategoriesDescription.
  ///
  /// In de, this message translates to:
  /// **'Ausgaben und Einnahmen nutzen dieselben Kategorien.'**
  String get onboardingTermCategoriesDescription;

  /// No description provided for @onboardingCreateAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto anlegen'**
  String get onboardingCreateAccount;

  /// No description provided for @onboardingSkip.
  ///
  /// In de, this message translates to:
  /// **'Überspringen'**
  String get onboardingSkip;

  /// No description provided for @accountFormTitle.
  ///
  /// In de, this message translates to:
  /// **'Konto anlegen'**
  String get accountFormTitle;

  /// No description provided for @accountNameLabel.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get accountNameLabel;

  /// No description provided for @accountNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen Namen ein.'**
  String get accountNameRequired;

  /// No description provided for @accountNameDuplicate.
  ///
  /// In de, this message translates to:
  /// **'Ein Konto mit diesem Namen existiert bereits.'**
  String get accountNameDuplicate;

  /// No description provided for @accountTypeLabel.
  ///
  /// In de, this message translates to:
  /// **'Typ'**
  String get accountTypeLabel;

  /// No description provided for @accountTypeAsset.
  ///
  /// In de, this message translates to:
  /// **'Vermögenskonto'**
  String get accountTypeAsset;

  /// No description provided for @accountTypeLiability.
  ///
  /// In de, this message translates to:
  /// **'Verbindlichkeit'**
  String get accountTypeLiability;

  /// No description provided for @accountIconLabel.
  ///
  /// In de, this message translates to:
  /// **'Icon'**
  String get accountIconLabel;

  /// No description provided for @accountIconBank.
  ///
  /// In de, this message translates to:
  /// **'Bank'**
  String get accountIconBank;

  /// No description provided for @accountIconSavings.
  ///
  /// In de, this message translates to:
  /// **'Sparkonto'**
  String get accountIconSavings;

  /// No description provided for @accountIconCash.
  ///
  /// In de, this message translates to:
  /// **'Bargeld'**
  String get accountIconCash;

  /// No description provided for @accountIconCard.
  ///
  /// In de, this message translates to:
  /// **'Karte'**
  String get accountIconCard;

  /// No description provided for @accountIconLoan.
  ///
  /// In de, this message translates to:
  /// **'Kredit'**
  String get accountIconLoan;

  /// No description provided for @accountIconWallet.
  ///
  /// In de, this message translates to:
  /// **'Geldbeutel'**
  String get accountIconWallet;

  /// No description provided for @accountIconPiggy.
  ///
  /// In de, this message translates to:
  /// **'Sparschwein'**
  String get accountIconPiggy;

  /// No description provided for @accountIconSafe.
  ///
  /// In de, this message translates to:
  /// **'Tresor'**
  String get accountIconSafe;

  /// No description provided for @accountIconHome.
  ///
  /// In de, this message translates to:
  /// **'Zuhause'**
  String get accountIconHome;

  /// No description provided for @accountIconOther.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get accountIconOther;

  /// No description provided for @accountBalanceLabel.
  ///
  /// In de, this message translates to:
  /// **'Kontostand (optional)'**
  String get accountBalanceLabel;

  /// No description provided for @accountBalanceHint.
  ///
  /// In de, this message translates to:
  /// **'Leer oder 0 = kein Anfangsbestand.'**
  String get accountBalanceHint;

  /// No description provided for @accountBalanceInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen gültigen Betrag ein.'**
  String get accountBalanceInvalid;

  /// No description provided for @accountSignPositive.
  ///
  /// In de, this message translates to:
  /// **'Positiv'**
  String get accountSignPositive;

  /// No description provided for @accountSignNegative.
  ///
  /// In de, this message translates to:
  /// **'Negativ'**
  String get accountSignNegative;

  /// No description provided for @accountOpeningDateLabel.
  ///
  /// In de, this message translates to:
  /// **'Gültig ab'**
  String get accountOpeningDateLabel;

  /// No description provided for @accountOpeningDateInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte wähle ein Datum bis heute.'**
  String get accountOpeningDateInvalid;

  /// No description provided for @accountIbanLabel.
  ///
  /// In de, this message translates to:
  /// **'IBAN (optional)'**
  String get accountIbanLabel;

  /// No description provided for @accountIbanDisplayLabel.
  ///
  /// In de, this message translates to:
  /// **'IBAN'**
  String get accountIbanDisplayLabel;

  /// No description provided for @accountIbanInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib eine gültige IBAN ein.'**
  String get accountIbanInvalid;

  /// No description provided for @accountIbanDuplicate.
  ///
  /// In de, this message translates to:
  /// **'Diese IBAN wird bereits verwendet.'**
  String get accountIbanDuplicate;

  /// No description provided for @accountEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Konto bearbeiten'**
  String get accountEditTitle;

  /// No description provided for @accountsTitle.
  ///
  /// In de, this message translates to:
  /// **'Konten'**
  String get accountsTitle;

  /// No description provided for @accountsCreate.
  ///
  /// In de, this message translates to:
  /// **'Konto anlegen'**
  String get accountsCreate;

  /// No description provided for @accountsSectionAssets.
  ///
  /// In de, this message translates to:
  /// **'Vermögen'**
  String get accountsSectionAssets;

  /// No description provided for @accountsSectionLiabilities.
  ///
  /// In de, this message translates to:
  /// **'Verbindlichkeiten'**
  String get accountsSectionLiabilities;

  /// No description provided for @accountsSectionArchived.
  ///
  /// In de, this message translates to:
  /// **'Archiviert'**
  String get accountsSectionArchived;

  /// No description provided for @accountsEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Konten'**
  String get accountsEmptyTitle;

  /// No description provided for @accountsEmptyDescription.
  ///
  /// In de, this message translates to:
  /// **'Lege dein erstes Konto an, um Buchungen zu erfassen.'**
  String get accountsEmptyDescription;

  /// No description provided for @accountsOnlyArchivedTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine aktiven Konten'**
  String get accountsOnlyArchivedTitle;

  /// No description provided for @accountsOnlyArchivedDescription.
  ///
  /// In de, this message translates to:
  /// **'Archivierte Konten zählen weiter zum Nettovermögen.'**
  String get accountsOnlyArchivedDescription;

  /// No description provided for @accountsLoadError.
  ///
  /// In de, this message translates to:
  /// **'Konten konnten nicht geladen werden.'**
  String get accountsLoadError;

  /// No description provided for @accountsArchivedBadge.
  ///
  /// In de, this message translates to:
  /// **'Archiviert'**
  String get accountsArchivedBadge;

  /// No description provided for @accountsMoveUp.
  ///
  /// In de, this message translates to:
  /// **'Nach oben verschieben'**
  String get accountsMoveUp;

  /// No description provided for @accountsMoveDown.
  ///
  /// In de, this message translates to:
  /// **'Nach unten verschieben'**
  String get accountsMoveDown;

  /// No description provided for @accountsMovedAnnouncement.
  ///
  /// In de, this message translates to:
  /// **'Verschoben auf Position {position} von {total}.'**
  String accountsMovedAnnouncement(int position, int total);

  /// No description provided for @accountsArchiveDialogTitle.
  ///
  /// In de, this message translates to:
  /// **'Konto archivieren?'**
  String get accountsArchiveDialogTitle;

  /// No description provided for @accountsArchiveDialogWarning.
  ///
  /// In de, this message translates to:
  /// **'Das Konto hat einen Kontostand ungleich 0. Es bleibt im Nettovermögen und in der Historie, verschwindet aber aus der aktiven Verwaltung und allen Auswahlen.'**
  String get accountsArchiveDialogWarning;

  /// No description provided for @accountsDragHandle.
  ///
  /// In de, this message translates to:
  /// **'Sortieren'**
  String get accountsDragHandle;

  /// No description provided for @categoriesTitle.
  ///
  /// In de, this message translates to:
  /// **'Kategorien'**
  String get categoriesTitle;

  /// No description provided for @categoriesCreate.
  ///
  /// In de, this message translates to:
  /// **'Kategorie anlegen'**
  String get categoriesCreate;

  /// No description provided for @categoriesSectionActive.
  ///
  /// In de, this message translates to:
  /// **'Aktiv'**
  String get categoriesSectionActive;

  /// No description provided for @categoriesSectionArchived.
  ///
  /// In de, this message translates to:
  /// **'Archiviert'**
  String get categoriesSectionArchived;

  /// No description provided for @categoriesEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Kategorien'**
  String get categoriesEmptyTitle;

  /// No description provided for @categoriesEmptyDescription.
  ///
  /// In de, this message translates to:
  /// **'Kategorien ordnen Ausgaben und Einnahmen.'**
  String get categoriesEmptyDescription;

  /// No description provided for @categoriesOnlyArchivedTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine aktiven Kategorien'**
  String get categoriesOnlyArchivedTitle;

  /// No description provided for @categoriesOnlyArchivedDescription.
  ///
  /// In de, this message translates to:
  /// **'Archivierte Kategorien bleiben in Buchungen und Berichten sichtbar.'**
  String get categoriesOnlyArchivedDescription;

  /// No description provided for @categoriesLoadError.
  ///
  /// In de, this message translates to:
  /// **'Kategorien konnten nicht geladen werden.'**
  String get categoriesLoadError;

  /// No description provided for @categoriesArchivedBadge.
  ///
  /// In de, this message translates to:
  /// **'Archiviert'**
  String get categoriesArchivedBadge;

  /// No description provided for @categoriesArchiveDialogTitle.
  ///
  /// In de, this message translates to:
  /// **'Kategorie archivieren?'**
  String get categoriesArchiveDialogTitle;

  /// No description provided for @categoriesArchiveDialogBody.
  ///
  /// In de, this message translates to:
  /// **'Die Kategorie bleibt in Buchungen und Berichten sichtbar, verschwindet aber aus allen Auswahlen und neuen Budgets.'**
  String get categoriesArchiveDialogBody;

  /// No description provided for @budgetsTitle.
  ///
  /// In de, this message translates to:
  /// **'Budgets'**
  String get budgetsTitle;

  /// No description provided for @budgetsAdd.
  ///
  /// In de, this message translates to:
  /// **'Budget hinzufügen'**
  String get budgetsAdd;

  /// No description provided for @budgetsEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Budgets'**
  String get budgetsEmptyTitle;

  /// No description provided for @budgetsEmptyDescription.
  ///
  /// In de, this message translates to:
  /// **'Lege einen Betrag pro Kategorie fest – der Verbrauch wird monatlich neu berechnet.'**
  String get budgetsEmptyDescription;

  /// No description provided for @budgetsLoadError.
  ///
  /// In de, this message translates to:
  /// **'Budgets konnten nicht geladen werden.'**
  String get budgetsLoadError;

  /// No description provided for @budgetsAddSheetTitle.
  ///
  /// In de, this message translates to:
  /// **'Budget hinzufügen'**
  String get budgetsAddSheetTitle;

  /// No description provided for @budgetsEditSheetTitle.
  ///
  /// In de, this message translates to:
  /// **'Budget bearbeiten'**
  String get budgetsEditSheetTitle;

  /// No description provided for @budgetsCategoryLabel.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get budgetsCategoryLabel;

  /// No description provided for @budgetsAmountLabel.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get budgetsAmountLabel;

  /// No description provided for @budgetsAmountInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen Betrag größer als 0 ein.'**
  String get budgetsAmountInvalid;

  /// No description provided for @budgetsCategoryRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte wähle eine Kategorie.'**
  String get budgetsCategoryRequired;

  /// No description provided for @budgetsBudgetLabel.
  ///
  /// In de, this message translates to:
  /// **'Budget'**
  String get budgetsBudgetLabel;

  /// No description provided for @budgetsActualLabel.
  ///
  /// In de, this message translates to:
  /// **'Ist'**
  String get budgetsActualLabel;

  /// No description provided for @budgetsRemainingLabel.
  ///
  /// In de, this message translates to:
  /// **'Verbleibend'**
  String get budgetsRemainingLabel;

  /// No description provided for @budgetsPercentLabel.
  ///
  /// In de, this message translates to:
  /// **'Prozent'**
  String get budgetsPercentLabel;

  /// No description provided for @budgetsDeletedMessage.
  ///
  /// In de, this message translates to:
  /// **'Budget gelöscht'**
  String get budgetsDeletedMessage;

  /// No description provided for @budgetsDeleteError.
  ///
  /// In de, this message translates to:
  /// **'Budget konnte nicht gelöscht werden'**
  String get budgetsDeleteError;

  /// No description provided for @budgetsProgressLabel.
  ///
  /// In de, this message translates to:
  /// **'Budgetverbrauch'**
  String get budgetsProgressLabel;

  /// No description provided for @budgetsNoFreeCategories.
  ///
  /// In de, this message translates to:
  /// **'Alle aktiven Kategorien haben bereits ein Budget'**
  String get budgetsNoFreeCategories;

  /// No description provided for @budgetsNoActiveCategories.
  ///
  /// In de, this message translates to:
  /// **'Keine aktiven Kategorien'**
  String get budgetsNoActiveCategories;

  /// No description provided for @budgetsManageCategories.
  ///
  /// In de, this message translates to:
  /// **'Kategorien verwalten'**
  String get budgetsManageCategories;

  /// No description provided for @categoryFormTitle.
  ///
  /// In de, this message translates to:
  /// **'Kategorie anlegen'**
  String get categoryFormTitle;

  /// No description provided for @categoryEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Kategorie bearbeiten'**
  String get categoryEditTitle;

  /// No description provided for @categoryNotFoundDescription.
  ///
  /// In de, this message translates to:
  /// **'Die Kategorie wurde nicht gefunden.'**
  String get categoryNotFoundDescription;

  /// No description provided for @categoryNameLabel.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get categoryNameLabel;

  /// No description provided for @categoryNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen Namen ein.'**
  String get categoryNameRequired;

  /// No description provided for @categoryNameDuplicate.
  ///
  /// In de, this message translates to:
  /// **'Eine Kategorie mit diesem Namen existiert bereits.'**
  String get categoryNameDuplicate;

  /// No description provided for @categoryIconLabel.
  ///
  /// In de, this message translates to:
  /// **'Icon'**
  String get categoryIconLabel;

  /// No description provided for @categoryColorLabel.
  ///
  /// In de, this message translates to:
  /// **'Farbe'**
  String get categoryColorLabel;

  /// No description provided for @categoryColorGreen.
  ///
  /// In de, this message translates to:
  /// **'Grün'**
  String get categoryColorGreen;

  /// No description provided for @categoryColorOrange.
  ///
  /// In de, this message translates to:
  /// **'Orange'**
  String get categoryColorOrange;

  /// No description provided for @categoryColorBlue.
  ///
  /// In de, this message translates to:
  /// **'Blau'**
  String get categoryColorBlue;

  /// No description provided for @categoryColorPurple.
  ///
  /// In de, this message translates to:
  /// **'Violett'**
  String get categoryColorPurple;

  /// No description provided for @categoryColorRed.
  ///
  /// In de, this message translates to:
  /// **'Rot'**
  String get categoryColorRed;

  /// No description provided for @categoryColorSage.
  ///
  /// In de, this message translates to:
  /// **'Salbeigrün'**
  String get categoryColorSage;

  /// No description provided for @categoryColorOchre.
  ///
  /// In de, this message translates to:
  /// **'Ocker'**
  String get categoryColorOchre;

  /// No description provided for @categoryColorGray.
  ///
  /// In de, this message translates to:
  /// **'Grau'**
  String get categoryColorGray;

  /// No description provided for @categoryIconShoppingCart.
  ///
  /// In de, this message translates to:
  /// **'Lebensmittel'**
  String get categoryIconShoppingCart;

  /// No description provided for @categoryIconHome.
  ///
  /// In de, this message translates to:
  /// **'Wohnen'**
  String get categoryIconHome;

  /// No description provided for @categoryIconDirectionsCar.
  ///
  /// In de, this message translates to:
  /// **'Mobilität'**
  String get categoryIconDirectionsCar;

  /// No description provided for @categoryIconCleaningServices.
  ///
  /// In de, this message translates to:
  /// **'Haushalt'**
  String get categoryIconCleaningServices;

  /// No description provided for @categoryIconMedicalServices.
  ///
  /// In de, this message translates to:
  /// **'Gesundheit'**
  String get categoryIconMedicalServices;

  /// No description provided for @categoryIconCheckroom.
  ///
  /// In de, this message translates to:
  /// **'Kleidung'**
  String get categoryIconCheckroom;

  /// No description provided for @categoryIconSportsEsports.
  ///
  /// In de, this message translates to:
  /// **'Freizeit & Hobby'**
  String get categoryIconSportsEsports;

  /// No description provided for @categoryIconRestaurant.
  ///
  /// In de, this message translates to:
  /// **'Restaurants & Cafés'**
  String get categoryIconRestaurant;

  /// No description provided for @categoryIconFlight.
  ///
  /// In de, this message translates to:
  /// **'Reisen'**
  String get categoryIconFlight;

  /// No description provided for @categoryIconSchool.
  ///
  /// In de, this message translates to:
  /// **'Bildung'**
  String get categoryIconSchool;

  /// No description provided for @categoryIconShield.
  ///
  /// In de, this message translates to:
  /// **'Versicherungen'**
  String get categoryIconShield;

  /// No description provided for @categoryIconSubscriptions.
  ///
  /// In de, this message translates to:
  /// **'Abos & Verträge'**
  String get categoryIconSubscriptions;

  /// No description provided for @categoryIconCardGiftcard.
  ///
  /// In de, this message translates to:
  /// **'Geschenke'**
  String get categoryIconCardGiftcard;

  /// No description provided for @categoryIconPayments.
  ///
  /// In de, this message translates to:
  /// **'Gehalt'**
  String get categoryIconPayments;

  /// No description provided for @categoryIconCurrencyExchange.
  ///
  /// In de, this message translates to:
  /// **'Erstattungen'**
  String get categoryIconCurrencyExchange;

  /// No description provided for @categoryIconCategory.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get categoryIconCategory;

  /// No description provided for @accountDetailTitle.
  ///
  /// In de, this message translates to:
  /// **'Kontodetail'**
  String get accountDetailTitle;

  /// No description provided for @accountDetailNotFoundDescription.
  ///
  /// In de, this message translates to:
  /// **'Das Konto wurde nicht gefunden.'**
  String get accountDetailNotFoundDescription;

  /// No description provided for @accountDetailLoadError.
  ///
  /// In de, this message translates to:
  /// **'Kontodaten konnten nicht geladen werden.'**
  String get accountDetailLoadError;

  /// No description provided for @accountDetailReconcile.
  ///
  /// In de, this message translates to:
  /// **'Saldo abgleichen'**
  String get accountDetailReconcile;

  /// No description provided for @accountDetailTransactions.
  ///
  /// In de, this message translates to:
  /// **'Buchungen'**
  String get accountDetailTransactions;

  /// No description provided for @accountDetailNoBookingsTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Buchungen'**
  String get accountDetailNoBookingsTitle;

  /// No description provided for @accountDetailNoBookingsDescription.
  ///
  /// In de, this message translates to:
  /// **'Buchungen auf diesem Konto erscheinen hier.'**
  String get accountDetailNoBookingsDescription;

  /// No description provided for @accountDetailArchivedNoBookingsDescription.
  ///
  /// In de, this message translates to:
  /// **'Auf archivierten Konten können keine neuen Buchungen erfasst werden.'**
  String get accountDetailArchivedNoBookingsDescription;

  /// No description provided for @accountDetailCreateBooking.
  ///
  /// In de, this message translates to:
  /// **'Buchung erfassen'**
  String get accountDetailCreateBooking;

  /// No description provided for @accountDetailTransactionsLoadError.
  ///
  /// In de, this message translates to:
  /// **'Buchungen konnten nicht geladen werden.'**
  String get accountDetailTransactionsLoadError;

  /// No description provided for @accountDetailLoadMore.
  ///
  /// In de, this message translates to:
  /// **'Weitere 50 laden'**
  String get accountDetailLoadMore;

  /// No description provided for @accountDetailLoadMoreError.
  ///
  /// In de, this message translates to:
  /// **'Weitere Buchungen konnten nicht geladen werden.'**
  String get accountDetailLoadMoreError;

  /// No description provided for @accountDetailAllLoaded.
  ///
  /// In de, this message translates to:
  /// **'Alle {count} Buchungen geladen'**
  String accountDetailAllLoaded(int count);

  /// No description provided for @adjustmentBadge.
  ///
  /// In de, this message translates to:
  /// **'Saldenkorrektur'**
  String get adjustmentBadge;

  /// No description provided for @transactionTypeExpense.
  ///
  /// In de, this message translates to:
  /// **'Ausgabe'**
  String get transactionTypeExpense;

  /// No description provided for @transactionTypeIncome.
  ///
  /// In de, this message translates to:
  /// **'Einnahme'**
  String get transactionTypeIncome;

  /// No description provided for @transactionTypeTransfer.
  ///
  /// In de, this message translates to:
  /// **'Umbuchung'**
  String get transactionTypeTransfer;

  /// No description provided for @reconcileTitle.
  ///
  /// In de, this message translates to:
  /// **'Saldo abgleichen'**
  String get reconcileTitle;

  /// No description provided for @reconcileCalculatedLabel.
  ///
  /// In de, this message translates to:
  /// **'Berechneter Kontostand'**
  String get reconcileCalculatedLabel;

  /// No description provided for @reconcileActualLabel.
  ///
  /// In de, this message translates to:
  /// **'Tatsächlicher Kontostand'**
  String get reconcileActualLabel;

  /// No description provided for @reconcileDateLabel.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get reconcileDateLabel;

  /// No description provided for @reconcileDifferenceLabel.
  ///
  /// In de, this message translates to:
  /// **'Differenz'**
  String get reconcileDifferenceLabel;

  /// No description provided for @reconcileSubmit.
  ///
  /// In de, this message translates to:
  /// **'Saldenkorrektur buchen'**
  String get reconcileSubmit;

  /// No description provided for @reconcileNoDifference.
  ///
  /// In de, this message translates to:
  /// **'Keine Differenz'**
  String get reconcileNoDifference;

  /// No description provided for @reconcileSuccess.
  ///
  /// In de, this message translates to:
  /// **'Saldenkorrektur gebucht'**
  String get reconcileSuccess;

  /// No description provided for @reconcileActualInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen gültigen Betrag ein.'**
  String get reconcileActualInvalid;

  /// No description provided for @reconcileCalculatedLoadError.
  ///
  /// In de, this message translates to:
  /// **'Kontostand konnte nicht berechnet werden.'**
  String get reconcileCalculatedLoadError;

  /// No description provided for @adjustmentEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Saldenkorrektur bearbeiten'**
  String get adjustmentEditTitle;

  /// No description provided for @adjustmentTitleLabel.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung'**
  String get adjustmentTitleLabel;

  /// No description provided for @adjustmentTypeLabel.
  ///
  /// In de, this message translates to:
  /// **'Typ'**
  String get adjustmentTypeLabel;

  /// No description provided for @adjustmentTypeValue.
  ///
  /// In de, this message translates to:
  /// **'Saldenkorrektur'**
  String get adjustmentTypeValue;

  /// No description provided for @adjustmentAccountLabel.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get adjustmentAccountLabel;

  /// No description provided for @adjustmentAmountLabel.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get adjustmentAmountLabel;

  /// No description provided for @adjustmentAmountInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen gültigen Betrag ein.'**
  String get adjustmentAmountInvalid;

  /// No description provided for @adjustmentAmountNonZero.
  ///
  /// In de, this message translates to:
  /// **'Der Betrag darf nicht 0 sein.'**
  String get adjustmentAmountNonZero;

  /// No description provided for @adjustmentDateLabel.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get adjustmentDateLabel;

  /// No description provided for @adjustmentDateInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte wähle ein Datum bis heute.'**
  String get adjustmentDateInvalid;

  /// No description provided for @adjustmentNoteLabel.
  ///
  /// In de, this message translates to:
  /// **'Notiz (optional)'**
  String get adjustmentNoteLabel;

  /// No description provided for @startRunningMonth.
  ///
  /// In de, this message translates to:
  /// **'Laufender Monat'**
  String get startRunningMonth;

  /// No description provided for @startLocalBadge.
  ///
  /// In de, this message translates to:
  /// **'Lokal'**
  String get startLocalBadge;

  /// No description provided for @startNoAccountsTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Konten'**
  String get startNoAccountsTitle;

  /// No description provided for @startNoAccountsDescription.
  ///
  /// In de, this message translates to:
  /// **'Lege dein erstes Konto an, um Buchungen zu erfassen.'**
  String get startNoAccountsDescription;

  /// No description provided for @startAccountsSection.
  ///
  /// In de, this message translates to:
  /// **'Konten'**
  String get startAccountsSection;

  /// No description provided for @startNetWorthTitle.
  ///
  /// In de, this message translates to:
  /// **'Nettovermögen'**
  String get startNetWorthTitle;

  /// No description provided for @startNetWorthDelta.
  ///
  /// In de, this message translates to:
  /// **'{amount} im {month}'**
  String startNetWorthDelta(String amount, String month);

  /// No description provided for @startHeroMonth.
  ///
  /// In de, this message translates to:
  /// **'Im {month} bisher'**
  String startHeroMonth(String month);

  /// No description provided for @startBadgeExpenses.
  ///
  /// In de, this message translates to:
  /// **'Ausgaben'**
  String get startBadgeExpenses;

  /// No description provided for @startBadgeCashflow.
  ///
  /// In de, this message translates to:
  /// **'Cashflow'**
  String get startBadgeCashflow;

  /// No description provided for @startIncomeNotYetRecordedStand.
  ///
  /// In de, this message translates to:
  /// **'Einnahmen noch nicht erfasst · Stand {date}'**
  String startIncomeNotYetRecordedStand(String date);

  /// No description provided for @startNoBookingsInMonth.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Buchungen im {month}'**
  String startNoBookingsInMonth(String month);

  /// No description provided for @startNoIncomeYet.
  ///
  /// In de, this message translates to:
  /// **'noch keine Einnahmen'**
  String get startNoIncomeYet;

  /// No description provided for @startIncomeLabel.
  ///
  /// In de, this message translates to:
  /// **'Einnahmen'**
  String get startIncomeLabel;

  /// No description provided for @startExpensesLabel.
  ///
  /// In de, this message translates to:
  /// **'Ausgaben'**
  String get startExpensesLabel;

  /// No description provided for @startComparisonNew.
  ///
  /// In de, this message translates to:
  /// **'neu'**
  String get startComparisonNew;

  /// No description provided for @startComparisonZero.
  ///
  /// In de, this message translates to:
  /// **'0 %'**
  String get startComparisonZero;

  /// No description provided for @startSavingsRateUnavailable.
  ///
  /// In de, this message translates to:
  /// **'—'**
  String get startSavingsRateUnavailable;

  /// No description provided for @startHeroCashflowMeta.
  ///
  /// In de, this message translates to:
  /// **'{comparison} vs. {period} · {savings}'**
  String startHeroCashflowMeta(
    String comparison,
    String period,
    String savings,
  );

  /// No description provided for @startSavingsRate.
  ///
  /// In de, this message translates to:
  /// **'{value} Sparquote'**
  String startSavingsRate(String value);

  /// No description provided for @startCategoriesSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Ausgaben pro Kategorie · Vergleich: {period}'**
  String startCategoriesSubtitle(String period);

  /// No description provided for @startAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get startAll;

  /// No description provided for @startCategoriesEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Ausgaben'**
  String get startCategoriesEmptyTitle;

  /// No description provided for @startCategoriesEmptyDescription.
  ///
  /// In de, this message translates to:
  /// **'Sobald du eine Ausgabe erfasst, siehst du hier die Top-Kategorien.'**
  String get startCategoriesEmptyDescription;

  /// No description provided for @startCategoriesEmptyAction.
  ///
  /// In de, this message translates to:
  /// **'Erste Ausgabe erfassen'**
  String get startCategoriesEmptyAction;

  /// No description provided for @startBudgetRemaining.
  ///
  /// In de, this message translates to:
  /// **'{amount} übrig'**
  String startBudgetRemaining(String amount);

  /// No description provided for @startBudgetOver.
  ///
  /// In de, this message translates to:
  /// **'{amount} über'**
  String startBudgetOver(String amount);

  /// No description provided for @startRecentTitle.
  ///
  /// In de, this message translates to:
  /// **'Letzte Buchungen'**
  String get startRecentTitle;

  /// No description provided for @startRecentEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Buchungen'**
  String get startRecentEmptyTitle;

  /// No description provided for @startRecentEmptyDescription.
  ///
  /// In de, this message translates to:
  /// **'Deine letzte Buchung erscheint hier, sobald du sie erfasst.'**
  String get startRecentEmptyDescription;

  /// No description provided for @startActiveAccountsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine aktiven Konten'**
  String get startActiveAccountsEmpty;

  /// No description provided for @startActiveAccountsEmptyDescription.
  ///
  /// In de, this message translates to:
  /// **'Archivierte Konten zählen weiter zum Nettovermögen.'**
  String get startActiveAccountsEmptyDescription;

  /// No description provided for @startLoadError.
  ///
  /// In de, this message translates to:
  /// **'Daten konnten nicht geladen werden.'**
  String get startLoadError;

  /// No description provided for @transactionsEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Buchungen'**
  String get transactionsEmptyTitle;

  /// No description provided for @transactionsEmptyDescription.
  ///
  /// In de, this message translates to:
  /// **'Sobald du eine Buchung erfasst, erscheint sie hier.'**
  String get transactionsEmptyDescription;

  /// No description provided for @transactionsNoResultsTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Treffer'**
  String get transactionsNoResultsTitle;

  /// No description provided for @transactionsNoResultsDescription.
  ///
  /// In de, this message translates to:
  /// **'Keine Buchungen passen zu den aktiven Filtern.'**
  String get transactionsNoResultsDescription;

  /// No description provided for @transactionsNoResultsForQuery.
  ///
  /// In de, this message translates to:
  /// **'Keine Buchungen für „{query}“.'**
  String transactionsNoResultsForQuery(String query);

  /// No description provided for @transactionsNoResultsForQueryAndFilters.
  ///
  /// In de, this message translates to:
  /// **'Keine Buchungen für „{query}“ mit den aktiven Filtern.'**
  String transactionsNoResultsForQueryAndFilters(String query);

  /// No description provided for @transactionsNoResultsReset.
  ///
  /// In de, this message translates to:
  /// **'Suche & Filter zurücksetzen'**
  String get transactionsNoResultsReset;

  /// No description provided for @transactionsNoResultsAdjust.
  ///
  /// In de, this message translates to:
  /// **'Filter anpassen'**
  String get transactionsNoResultsAdjust;

  /// No description provided for @transactionsSearchHint.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung, Notiz, Kategorie, Konto'**
  String get transactionsSearchHint;

  /// No description provided for @transactionsSearchLabel.
  ///
  /// In de, this message translates to:
  /// **'Buchungen durchsuchen'**
  String get transactionsSearchLabel;

  /// No description provided for @transactionsSearchClear.
  ///
  /// In de, this message translates to:
  /// **'Suche leeren'**
  String get transactionsSearchClear;

  /// No description provided for @transactionsSearchTooShort.
  ///
  /// In de, this message translates to:
  /// **'Mindestens 2 Zeichen für die Suche.'**
  String get transactionsSearchTooShort;

  /// No description provided for @transactionsSearchIgnored.
  ///
  /// In de, this message translates to:
  /// **'Sonderzeichen werden für die Suche ignoriert.'**
  String get transactionsSearchIgnored;

  /// No description provided for @transactionsSearchLoading.
  ///
  /// In de, this message translates to:
  /// **'Suche läuft'**
  String get transactionsSearchLoading;

  /// No description provided for @transactionsFilterTitle.
  ///
  /// In de, this message translates to:
  /// **'Buchungen filtern'**
  String get transactionsFilterTitle;

  /// No description provided for @transactionsFilterButton.
  ///
  /// In de, this message translates to:
  /// **'Filter'**
  String get transactionsFilterButton;

  /// No description provided for @transactionsFilterButtonActive.
  ///
  /// In de, this message translates to:
  /// **'Filter ({count} aktiv)'**
  String transactionsFilterButtonActive(int count);

  /// No description provided for @transactionsFilterPeriod.
  ///
  /// In de, this message translates to:
  /// **'Zeitraum'**
  String get transactionsFilterPeriod;

  /// No description provided for @transactionsFilterPeriodAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Monate'**
  String get transactionsFilterPeriodAll;

  /// No description provided for @transactionsFilterPeriodThisMonth.
  ///
  /// In de, this message translates to:
  /// **'Dieser Monat'**
  String get transactionsFilterPeriodThisMonth;

  /// No description provided for @transactionsFilterPeriodLastMonth.
  ///
  /// In de, this message translates to:
  /// **'Letzter Monat'**
  String get transactionsFilterPeriodLastMonth;

  /// No description provided for @transactionsFilterPeriodCustom.
  ///
  /// In de, this message translates to:
  /// **'Zeitraum wählen'**
  String get transactionsFilterPeriodCustom;

  /// No description provided for @transactionsFilterFrom.
  ///
  /// In de, this message translates to:
  /// **'Von'**
  String get transactionsFilterFrom;

  /// No description provided for @transactionsFilterTo.
  ///
  /// In de, this message translates to:
  /// **'Bis'**
  String get transactionsFilterTo;

  /// No description provided for @transactionsFilterFromAfterTo.
  ///
  /// In de, this message translates to:
  /// **'Das Von-Datum muss vor dem Bis-Datum liegen.'**
  String get transactionsFilterFromAfterTo;

  /// No description provided for @transactionsFilterFutureDate.
  ///
  /// In de, this message translates to:
  /// **'Das Datum darf nicht in der Zukunft liegen.'**
  String get transactionsFilterFutureDate;

  /// No description provided for @transactionsFilterAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get transactionsFilterAccount;

  /// No description provided for @transactionsFilterAccountAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Konten'**
  String get transactionsFilterAccountAll;

  /// No description provided for @transactionsFilterCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get transactionsFilterCategory;

  /// No description provided for @transactionsFilterCategoryAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Kategorien'**
  String get transactionsFilterCategoryAll;

  /// No description provided for @transactionsFilterType.
  ///
  /// In de, this message translates to:
  /// **'Typ'**
  String get transactionsFilterType;

  /// No description provided for @transactionsFilterTypeAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Typen'**
  String get transactionsFilterTypeAll;

  /// No description provided for @transactionsFilterTypeExpense.
  ///
  /// In de, this message translates to:
  /// **'Ausgaben'**
  String get transactionsFilterTypeExpense;

  /// No description provided for @transactionsFilterTypeIncome.
  ///
  /// In de, this message translates to:
  /// **'Einnahmen'**
  String get transactionsFilterTypeIncome;

  /// No description provided for @transactionsFilterTypeTransfer.
  ///
  /// In de, this message translates to:
  /// **'Umbuchungen'**
  String get transactionsFilterTypeTransfer;

  /// No description provided for @transactionsFilterTypeAdjustment.
  ///
  /// In de, this message translates to:
  /// **'Saldenkorrekturen'**
  String get transactionsFilterTypeAdjustment;

  /// No description provided for @transactionsFilterDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get transactionsFilterDone;

  /// No description provided for @transactionsFilterClearAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Filter löschen'**
  String get transactionsFilterClearAll;

  /// No description provided for @transactionsClearFilters.
  ///
  /// In de, this message translates to:
  /// **'Alle löschen'**
  String get transactionsClearFilters;

  /// No description provided for @transactionsRemoveFilter.
  ///
  /// In de, this message translates to:
  /// **'Filter {label} entfernen'**
  String transactionsRemoveFilter(String label);

  /// No description provided for @transactionsCreateFirst.
  ///
  /// In de, this message translates to:
  /// **'Erste Buchung erfassen'**
  String get transactionsCreateFirst;

  /// No description provided for @transactionsLoadError.
  ///
  /// In de, this message translates to:
  /// **'Buchungen konnten nicht geladen werden.'**
  String get transactionsLoadError;

  /// No description provided for @transactionsLoadMore.
  ///
  /// In de, this message translates to:
  /// **'Weitere 50 laden'**
  String get transactionsLoadMore;

  /// No description provided for @transactionsLoadMoreError.
  ///
  /// In de, this message translates to:
  /// **'Weitere Buchungen konnten nicht geladen werden.'**
  String get transactionsLoadMoreError;

  /// No description provided for @transactionsLoadedMoreAvailable.
  ///
  /// In de, this message translates to:
  /// **'{count} geladen · Seite {page} · noch mehr verfügbar'**
  String transactionsLoadedMoreAvailable(int count, int page);

  /// No description provided for @transactionsAllLoaded.
  ///
  /// In de, this message translates to:
  /// **'Alle {count} Buchungen geladen'**
  String transactionsAllLoaded(int count);

  /// No description provided for @transactionsRunningMonthBadge.
  ///
  /// In de, this message translates to:
  /// **'laufend'**
  String get transactionsRunningMonthBadge;

  /// No description provided for @transactionsBalance.
  ///
  /// In de, this message translates to:
  /// **'Kontostand'**
  String get transactionsBalance;

  /// No description provided for @transactionsBalanceSource.
  ///
  /// In de, this message translates to:
  /// **'Quelle'**
  String get transactionsBalanceSource;

  /// No description provided for @transactionsBalanceTarget.
  ///
  /// In de, this message translates to:
  /// **'Ziel'**
  String get transactionsBalanceTarget;

  /// No description provided for @transactionsSavedMessage.
  ///
  /// In de, this message translates to:
  /// **'Buchung gespeichert'**
  String get transactionsSavedMessage;

  /// No description provided for @transactionsDeletedMessage.
  ///
  /// In de, this message translates to:
  /// **'Buchung gelöscht'**
  String get transactionsDeletedMessage;

  /// No description provided for @transactionsRestoredMessage.
  ///
  /// In de, this message translates to:
  /// **'Buchung wiederhergestellt'**
  String get transactionsRestoredMessage;

  /// No description provided for @transactionsBalanceLoadError.
  ///
  /// In de, this message translates to:
  /// **'Kontostand konnte nicht geladen werden.'**
  String get transactionsBalanceLoadError;

  /// No description provided for @transactionsDetailTitle.
  ///
  /// In de, this message translates to:
  /// **'Buchungsdetail'**
  String get transactionsDetailTitle;

  /// No description provided for @transactionsDetailLoadError.
  ///
  /// In de, this message translates to:
  /// **'Buchung konnte nicht geladen werden.'**
  String get transactionsDetailLoadError;

  /// No description provided for @transactionsDetailSourceAccount.
  ///
  /// In de, this message translates to:
  /// **'Quellkonto'**
  String get transactionsDetailSourceAccount;

  /// No description provided for @transactionsDetailTargetAccount.
  ///
  /// In de, this message translates to:
  /// **'Zielkonto'**
  String get transactionsDetailTargetAccount;

  /// No description provided for @transactionsDetailPayee.
  ///
  /// In de, this message translates to:
  /// **'Empfänger'**
  String get transactionsDetailPayee;

  /// No description provided for @transactionsBalanceAfter.
  ///
  /// In de, this message translates to:
  /// **'Kontostand danach'**
  String get transactionsBalanceAfter;

  /// No description provided for @transactionsBalanceSourceAfter.
  ///
  /// In de, this message translates to:
  /// **'Kontostand Quellkonto'**
  String get transactionsBalanceSourceAfter;

  /// No description provided for @transactionsBalanceTargetAfter.
  ///
  /// In de, this message translates to:
  /// **'Kontostand Zielkonto'**
  String get transactionsBalanceTargetAfter;

  /// No description provided for @transactionsAdjustmentNote.
  ///
  /// In de, this message translates to:
  /// **'Saldenkorrektur: zählt nicht zu Cashflow, Ausgaben, Budgets oder Prognose. Betrag, Datum und Notiz sind editierbar; Löschen ist nicht möglich.'**
  String get transactionsAdjustmentNote;

  /// No description provided for @transactionsAdjustmentLockedNote.
  ///
  /// In de, this message translates to:
  /// **'Konto ist archiviert – Saldenkorrekturen sind erst nach Wiederherstellen wieder editierbar.'**
  String get transactionsAdjustmentLockedNote;

  /// No description provided for @transactionsArchivedNote.
  ///
  /// In de, this message translates to:
  /// **'Archiviert: Die Buchung bleibt in der Historie sichtbar und kann normal bearbeitet oder gelöscht werden.'**
  String get transactionsArchivedNote;

  /// No description provided for @reportsMonthlyReportAction.
  ///
  /// In de, this message translates to:
  /// **'Monatsbericht'**
  String get reportsMonthlyReportAction;

  /// No description provided for @reportsEntryDescription.
  ///
  /// In de, this message translates to:
  /// **'Ruhiger Rückblick auf abgeschlossene Kalendermonate: Cashflow, Kategorien, Budgets, Vermögen mit Prognose und größte Einzelausgaben.'**
  String get reportsEntryDescription;

  /// No description provided for @reportLoadError.
  ///
  /// In de, this message translates to:
  /// **'Monatsbericht konnte nicht geladen werden.'**
  String get reportLoadError;

  /// No description provided for @reportHeaderEyebrow.
  ///
  /// In de, this message translates to:
  /// **'Monatsbericht · abgeschlossen'**
  String get reportHeaderEyebrow;

  /// No description provided for @reportLocalBadge.
  ///
  /// In de, this message translates to:
  /// **'lokal'**
  String get reportLocalBadge;

  /// No description provided for @reportPreviousMonth.
  ///
  /// In de, this message translates to:
  /// **'Vorheriger Monat'**
  String get reportPreviousMonth;

  /// No description provided for @reportNextMonth.
  ///
  /// In de, this message translates to:
  /// **'Nächster Monat'**
  String get reportNextMonth;

  /// No description provided for @reportPickMonth.
  ///
  /// In de, this message translates to:
  /// **'Monat wählen'**
  String get reportPickMonth;

  /// No description provided for @reportPickMonthIntro.
  ///
  /// In de, this message translates to:
  /// **'Nur abgeschlossene Kalendermonate. Der laufende Monat bleibt auf der Startseite.'**
  String get reportPickMonthIntro;

  /// No description provided for @reportMonthRunning.
  ///
  /// In de, this message translates to:
  /// **'{month} · laufend'**
  String reportMonthRunning(String month);

  /// No description provided for @reportCashflowLabel.
  ///
  /// In de, this message translates to:
  /// **'Cashflow · {month}'**
  String reportCashflowLabel(String month);

  /// No description provided for @reportIncome.
  ///
  /// In de, this message translates to:
  /// **'Einnahmen'**
  String get reportIncome;

  /// No description provided for @reportExpenses.
  ///
  /// In de, this message translates to:
  /// **'Ausgaben'**
  String get reportExpenses;

  /// No description provided for @reportCashflow.
  ///
  /// In de, this message translates to:
  /// **'Cashflow'**
  String get reportCashflow;

  /// No description provided for @reportSavingsRateDefined.
  ///
  /// In de, this message translates to:
  /// **'{value} Sparquote'**
  String reportSavingsRateDefined(String value);

  /// No description provided for @reportSavingsRateUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Sparquote —'**
  String get reportSavingsRateUnavailable;

  /// No description provided for @reportPercentagePoints.
  ///
  /// In de, this message translates to:
  /// **'{value} Pp.'**
  String reportPercentagePoints(String value);

  /// No description provided for @reportNoPreviousMonth.
  ///
  /// In de, this message translates to:
  /// **'Kein Vormonat'**
  String get reportNoPreviousMonth;

  /// No description provided for @reportHeroCompare.
  ///
  /// In de, this message translates to:
  /// **'{comparison} vs. {month}'**
  String reportHeroCompare(String comparison, String month);

  /// No description provided for @reportHeroNoBookings.
  ///
  /// In de, this message translates to:
  /// **'Keine Buchungen im Monat'**
  String get reportHeroNoBookings;

  /// No description provided for @reportComparisonZero.
  ///
  /// In de, this message translates to:
  /// **'0 %'**
  String get reportComparisonZero;

  /// No description provided for @reportComparisonNew.
  ///
  /// In de, this message translates to:
  /// **'neu'**
  String get reportComparisonNew;

  /// No description provided for @reportUnavailableValue.
  ///
  /// In de, this message translates to:
  /// **'—'**
  String get reportUnavailableValue;

  /// No description provided for @reportCategorySectionSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Netto · Ausgaben − Einnahmen · Vergleich: {month}'**
  String reportCategorySectionSubtitle(String month);

  /// No description provided for @reportCategorySectionSubtitleNoPrevious.
  ///
  /// In de, this message translates to:
  /// **'Netto · Ausgaben − Einnahmen · kein Vormonat'**
  String get reportCategorySectionSubtitleNoPrevious;

  /// No description provided for @reportCategoriesEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Kategorien mit Aktivität'**
  String get reportCategoriesEmptyTitle;

  /// No description provided for @reportCategoriesEmptyDescription.
  ///
  /// In de, this message translates to:
  /// **'Im gewählten Monat gibt es keine Ausgaben oder Einnahmen.'**
  String get reportCategoriesEmptyDescription;

  /// No description provided for @reportIncomeBlock.
  ///
  /// In de, this message translates to:
  /// **'Einnahmen'**
  String get reportIncomeBlock;

  /// No description provided for @reportCategoryPreviousMissing.
  ///
  /// In de, this message translates to:
  /// **'{month} —'**
  String reportCategoryPreviousMissing(String month);

  /// No description provided for @reportCategoryPrevious.
  ///
  /// In de, this message translates to:
  /// **'{month} {amount}'**
  String reportCategoryPrevious(String month, String amount);

  /// No description provided for @reportCategoryPreviousWithChange.
  ///
  /// In de, this message translates to:
  /// **'{previous} · {change}'**
  String reportCategoryPreviousWithChange(String previous, String change);

  /// No description provided for @reportCategorySplit.
  ///
  /// In de, this message translates to:
  /// **'{expenses} Ausgaben · {income} Einnahmen'**
  String reportCategorySplit(String expenses, String income);

  /// No description provided for @reportCategoryIncomeOnly.
  ///
  /// In de, this message translates to:
  /// **'{income} Einnahmen'**
  String reportCategoryIncomeOnly(String income);

  /// No description provided for @reportBudgetsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Gültig im {month} · Vergleich: Ist im Vormonat'**
  String reportBudgetsSubtitle(String month);

  /// No description provided for @reportBudgetNewBadge.
  ///
  /// In de, this message translates to:
  /// **'neu'**
  String get reportBudgetNewBadge;

  /// No description provided for @reportBudgetRemaining.
  ///
  /// In de, this message translates to:
  /// **'{amount} übrig'**
  String reportBudgetRemaining(String amount);

  /// No description provided for @reportBudgetOver.
  ///
  /// In de, this message translates to:
  /// **'{amount} über'**
  String reportBudgetOver(String amount);

  /// No description provided for @reportBudgetPreviousLabel.
  ///
  /// In de, this message translates to:
  /// **'Vormonat'**
  String get reportBudgetPreviousLabel;

  /// No description provided for @reportWealthTitle.
  ///
  /// In de, this message translates to:
  /// **'Vermögen'**
  String get reportWealthTitle;

  /// No description provided for @reportWealthSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Nettovermögen · Ende {month}'**
  String reportWealthSubtitle(String month);

  /// No description provided for @reportWealthDeltaInMonth.
  ///
  /// In de, this message translates to:
  /// **'{amount} im Monat'**
  String reportWealthDeltaInMonth(String amount);

  /// No description provided for @reportWealthStart.
  ///
  /// In de, this message translates to:
  /// **'Anfang'**
  String get reportWealthStart;

  /// No description provided for @reportWealthEnd.
  ///
  /// In de, this message translates to:
  /// **'Ende'**
  String get reportWealthEnd;

  /// No description provided for @reportWealthCashflowLabel.
  ///
  /// In de, this message translates to:
  /// **'Cashflow'**
  String get reportWealthCashflowLabel;

  /// No description provided for @reportWealthAdjustmentsLabel.
  ///
  /// In de, this message translates to:
  /// **'Saldenkorrekturen'**
  String get reportWealthAdjustmentsLabel;

  /// No description provided for @reportWealthDeltaLabel.
  ///
  /// In de, this message translates to:
  /// **'Vermögensdelta'**
  String get reportWealthDeltaLabel;

  /// No description provided for @reportWealthEquationSemantics.
  ///
  /// In de, this message translates to:
  /// **'Cashflow {cashflow} + Saldenkorrekturen {adjustments} = Vermögensdelta {delta}'**
  String reportWealthEquationSemantics(
    String cashflow,
    String adjustments,
    String delta,
  );

  /// No description provided for @reportForecastTitle.
  ///
  /// In de, this message translates to:
  /// **'Prognose'**
  String get reportForecastTitle;

  /// No description provided for @reportForecastProvisional.
  ///
  /// In de, this message translates to:
  /// **'vorläufig'**
  String get reportForecastProvisional;

  /// No description provided for @reportForecastMethodLabel.
  ///
  /// In de, this message translates to:
  /// **'Prognose-Methode'**
  String get reportForecastMethodLabel;

  /// No description provided for @reportForecastNoteAvailable.
  ///
  /// In de, this message translates to:
  /// **'Median der letzten {count} Monate: {median}/Monat · 12 Monate fortgeschrieben'**
  String reportForecastNoteAvailable(int count, String median);

  /// No description provided for @reportForecastNoteProvisional.
  ///
  /// In de, this message translates to:
  /// **'Vorläufig · {median}/Monat aus {count} Monaten · 12 Monate fortgeschrieben'**
  String reportForecastNoteProvisional(int count, String median);

  /// No description provided for @reportForecastNoteUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Prognose · {count} von mindestens 3 abgeschlossenen Monaten'**
  String reportForecastNoteUnavailable(int count);

  /// No description provided for @reportChartHistoryLegend.
  ///
  /// In de, this message translates to:
  /// **'Verlauf'**
  String get reportChartHistoryLegend;

  /// No description provided for @reportChartForecastLegend.
  ///
  /// In de, this message translates to:
  /// **'Prognose'**
  String get reportChartForecastLegend;

  /// No description provided for @reportChartSinglePoint.
  ///
  /// In de, this message translates to:
  /// **'Erster Monat · noch kein Verlauf'**
  String get reportChartSinglePoint;

  /// No description provided for @reportChartSinglePointForecastHint.
  ///
  /// In de, this message translates to:
  /// **'Die Prognose startet ab 3 abgeschlossenen Monaten.'**
  String get reportChartSinglePointForecastHint;

  /// No description provided for @reportChartForecastEnd.
  ///
  /// In de, this message translates to:
  /// **'{month}: {amount}'**
  String reportChartForecastEnd(String month, String amount);

  /// No description provided for @reportChartSemantics.
  ///
  /// In de, this message translates to:
  /// **'Nettovermögen: Anfang {start}, Ende {end}, Veränderung {delta}, Prognose {forecast}'**
  String reportChartSemantics(
    String start,
    String end,
    String delta,
    String forecast,
  );

  /// No description provided for @reportLargestTitle.
  ///
  /// In de, this message translates to:
  /// **'Größte Einzelausgaben'**
  String get reportLargestTitle;

  /// No description provided for @reportLargestSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Einzelbuchungen · {month}'**
  String reportLargestSubtitle(String month);

  /// No description provided for @reportLargestEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Einzelbuchungen'**
  String get reportLargestEmptyTitle;

  /// No description provided for @reportLargestEmptyDescription.
  ///
  /// In de, this message translates to:
  /// **'Der Monat enthält keine Ausgaben.'**
  String get reportLargestEmptyDescription;

  /// No description provided for @reportForecastSheetTitle.
  ///
  /// In de, this message translates to:
  /// **'Prognose-Methode'**
  String get reportForecastSheetTitle;

  /// No description provided for @reportForecastSheetIntro.
  ///
  /// In de, this message translates to:
  /// **'Median des monatlichen Cashflows der letzten bis zu 6 abgeschlossenen Monate bis einschließlich {month}. Der Anker ist das Nettovermögen am Monatsende; fortgeschrieben werden 12 Monate.'**
  String reportForecastSheetIntro(String month);

  /// No description provided for @reportForecastStatusAvailable.
  ///
  /// In de, this message translates to:
  /// **'Verfügbar · {count} Monate'**
  String reportForecastStatusAvailable(int count);

  /// No description provided for @reportForecastStatusProvisional.
  ///
  /// In de, this message translates to:
  /// **'Vorläufig · {count} von 6 Monaten'**
  String reportForecastStatusProvisional(int count);

  /// No description provided for @reportForecastStatusUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Keine Prognose · {count} von mindestens 3 Monaten'**
  String reportForecastStatusUnavailable(int count);

  /// No description provided for @reportForecastUsedMonths.
  ///
  /// In de, this message translates to:
  /// **'Verwendete Monate'**
  String get reportForecastUsedMonths;

  /// No description provided for @reportForecastNoMonths.
  ///
  /// In de, this message translates to:
  /// **'Noch keine abgeschlossenen Monate mit Buchungen.'**
  String get reportForecastNoMonths;

  /// No description provided for @reportForecastMedian.
  ///
  /// In de, this message translates to:
  /// **'Median: {median} pro Monat.'**
  String reportForecastMedian(String median);

  /// No description provided for @reportForecastAnchor.
  ///
  /// In de, this message translates to:
  /// **'Anker: {anchor} · {month}: {amount}.'**
  String reportForecastAnchor(String anchor, String month, String amount);

  /// No description provided for @reportForecastNoForecastTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Prognose.'**
  String get reportForecastNoForecastTitle;

  /// No description provided for @reportForecastNoForecastDescription.
  ///
  /// In de, this message translates to:
  /// **'Es braucht mindestens 3 abgeschlossene Monate mit Cashflow; aktuell sind es {count}.'**
  String reportForecastNoForecastDescription(int count);

  /// No description provided for @reportForecastExcludedTitle.
  ///
  /// In de, this message translates to:
  /// **'Ausgeschlossen'**
  String get reportForecastExcludedTitle;

  /// No description provided for @reportForecastExcludedText.
  ///
  /// In de, this message translates to:
  /// **'Umbuchungen und Saldenkorrekturen zählen nicht in den Cashflow. Erstattungen zählen als Einnahmen. Es gibt keinen manuellen Input, keine Schätzung und keine Garantie.'**
  String get reportForecastExcludedText;

  /// No description provided for @reportsEntryCardSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Abgeschlossene Monate im Rückblick'**
  String get reportsEntryCardSubtitle;

  /// No description provided for @reportForecastAnchorOnly.
  ///
  /// In de, this message translates to:
  /// **'Anker: {anchor}.'**
  String reportForecastAnchorOnly(String anchor);

  /// No description provided for @recurringTitle.
  ///
  /// In de, this message translates to:
  /// **'Wiederkehrende Buchungen'**
  String get recurringTitle;

  /// No description provided for @recurringCreate.
  ///
  /// In de, this message translates to:
  /// **'Regel anlegen'**
  String get recurringCreate;

  /// No description provided for @recurringCreateTitle.
  ///
  /// In de, this message translates to:
  /// **'Regel anlegen'**
  String get recurringCreateTitle;

  /// No description provided for @recurringEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Regel bearbeiten'**
  String get recurringEditTitle;

  /// No description provided for @recurringEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine wiederkehrenden Buchungen'**
  String get recurringEmptyTitle;

  /// No description provided for @recurringEmptyDescription.
  ///
  /// In de, this message translates to:
  /// **'Lege eine Regel an, um wiederkehrende Ausgaben, Einnahmen oder Umbuchungen automatisch zu erfassen.'**
  String get recurringEmptyDescription;

  /// No description provided for @recurringLoadError.
  ///
  /// In de, this message translates to:
  /// **'Wiederkehrende Buchungen konnten nicht geladen werden.'**
  String get recurringLoadError;

  /// No description provided for @recurringFormLoadError.
  ///
  /// In de, this message translates to:
  /// **'Regel konnte nicht geladen werden.'**
  String get recurringFormLoadError;

  /// No description provided for @recurringNotFoundDescription.
  ///
  /// In de, this message translates to:
  /// **'Die wiederkehrende Buchung wurde nicht gefunden.'**
  String get recurringNotFoundDescription;

  /// No description provided for @recurringSectionActive.
  ///
  /// In de, this message translates to:
  /// **'Aktiv'**
  String get recurringSectionActive;

  /// No description provided for @recurringSectionPaused.
  ///
  /// In de, this message translates to:
  /// **'Pausiert'**
  String get recurringSectionPaused;

  /// No description provided for @recurringSectionEnded.
  ///
  /// In de, this message translates to:
  /// **'Beendet'**
  String get recurringSectionEnded;

  /// No description provided for @recurringBadgeActive.
  ///
  /// In de, this message translates to:
  /// **'Aktiv'**
  String get recurringBadgeActive;

  /// No description provided for @recurringBadgePaused.
  ///
  /// In de, this message translates to:
  /// **'Pausiert'**
  String get recurringBadgePaused;

  /// No description provided for @recurringBadgeEnded.
  ///
  /// In de, this message translates to:
  /// **'Beendet'**
  String get recurringBadgeEnded;

  /// No description provided for @recurringPauseReasonAccount.
  ///
  /// In de, this message translates to:
  /// **'Pausiert – Konto archiviert'**
  String get recurringPauseReasonAccount;

  /// No description provided for @recurringPauseReasonCategory.
  ///
  /// In de, this message translates to:
  /// **'Pausiert – Kategorie archiviert'**
  String get recurringPauseReasonCategory;

  /// No description provided for @recurringNextDue.
  ///
  /// In de, this message translates to:
  /// **'Nächste: {date}'**
  String recurringNextDue(String date);

  /// No description provided for @recurringPlanMonthly.
  ///
  /// In de, this message translates to:
  /// **'Monatlich · Tag {day}'**
  String recurringPlanMonthly(int day);

  /// No description provided for @recurringPlanYearly.
  ///
  /// In de, this message translates to:
  /// **'Jährlich · {month} · Tag {day}'**
  String recurringPlanYearly(String month, int day);

  /// No description provided for @recurringPlanEveryMonths.
  ///
  /// In de, this message translates to:
  /// **'Alle {count} Monate · {month} · Tag {day}'**
  String recurringPlanEveryMonths(int count, String month, int day);

  /// No description provided for @recurringPlanUntil.
  ///
  /// In de, this message translates to:
  /// **'{plan} · bis {date}'**
  String recurringPlanUntil(String plan, String date);

  /// No description provided for @recurringActionPause.
  ///
  /// In de, this message translates to:
  /// **'Pausieren'**
  String get recurringActionPause;

  /// No description provided for @recurringActionResume.
  ///
  /// In de, this message translates to:
  /// **'Fortsetzen'**
  String get recurringActionResume;

  /// No description provided for @recurringActionSkip.
  ///
  /// In de, this message translates to:
  /// **'Nächstes Vorkommen überspringen'**
  String get recurringActionSkip;

  /// No description provided for @recurringSkipDialogTitle.
  ///
  /// In de, this message translates to:
  /// **'Nächstes Vorkommen überspringen?'**
  String get recurringSkipDialogTitle;

  /// No description provided for @recurringSkipDialogBody.
  ///
  /// In de, this message translates to:
  /// **'Der Termin am {date} wird übersprungen und nicht als Buchung erzeugt. Das lässt sich nicht rückgängig machen.'**
  String recurringSkipDialogBody(String date);

  /// No description provided for @recurringSkipConfirm.
  ///
  /// In de, this message translates to:
  /// **'Überspringen'**
  String get recurringSkipConfirm;

  /// No description provided for @recurringDeleteDialogTitle.
  ///
  /// In de, this message translates to:
  /// **'Regel löschen?'**
  String get recurringDeleteDialogTitle;

  /// No description provided for @recurringDeleteDialogBody.
  ///
  /// In de, this message translates to:
  /// **'Bereits erstellte Buchungen bleiben erhalten. Künftige Vorkommen werden nicht mehr erzeugt.'**
  String get recurringDeleteDialogBody;

  /// No description provided for @recurringSavedMessage.
  ///
  /// In de, this message translates to:
  /// **'Wiederkehrende Buchung gespeichert'**
  String get recurringSavedMessage;

  /// No description provided for @recurringSavedWithOccurrences.
  ///
  /// In de, this message translates to:
  /// **'Wiederkehrende Buchung gespeichert · {count, plural, =1{1 Buchung erstellt} other{{count} Buchungen erstellt}}'**
  String recurringSavedWithOccurrences(int count);

  /// No description provided for @recurringScheduleHeading.
  ///
  /// In de, this message translates to:
  /// **'Zeitplan'**
  String get recurringScheduleHeading;

  /// No description provided for @recurringTypeLabel.
  ///
  /// In de, this message translates to:
  /// **'Buchungstyp'**
  String get recurringTypeLabel;

  /// No description provided for @recurringIntervalLabel.
  ///
  /// In de, this message translates to:
  /// **'Turnus'**
  String get recurringIntervalLabel;

  /// No description provided for @recurringIntervalMonthly.
  ///
  /// In de, this message translates to:
  /// **'Monatlich'**
  String get recurringIntervalMonthly;

  /// No description provided for @recurringIntervalYearly.
  ///
  /// In de, this message translates to:
  /// **'Jährlich'**
  String get recurringIntervalYearly;

  /// No description provided for @recurringIntervalCustomOption.
  ///
  /// In de, this message translates to:
  /// **'Alle N Monate'**
  String get recurringIntervalCustomOption;

  /// No description provided for @recurringCustomIntervalLabel.
  ///
  /// In de, this message translates to:
  /// **'Anzahl Monate'**
  String get recurringCustomIntervalLabel;

  /// No description provided for @recurringIntervalInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Turnus von 1 bis 12 Monaten wählen.'**
  String get recurringIntervalInvalid;

  /// No description provided for @recurringDueDayLabel.
  ///
  /// In de, this message translates to:
  /// **'Fälligkeitstag'**
  String get recurringDueDayLabel;

  /// No description provided for @recurringDueDayHint.
  ///
  /// In de, this message translates to:
  /// **'31 = Monatsletzter'**
  String get recurringDueDayHint;

  /// No description provided for @recurringDueDayInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Fälligkeitstag von 1 bis 31 eingeben.'**
  String get recurringDueDayInvalid;

  /// No description provided for @recurringAnchorMonthLabel.
  ///
  /// In de, this message translates to:
  /// **'Ankermonat'**
  String get recurringAnchorMonthLabel;

  /// No description provided for @recurringAnchorMonthInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Ankermonat von 1 bis 12 wählen.'**
  String get recurringAnchorMonthInvalid;

  /// No description provided for @recurringStartDateLabel.
  ///
  /// In de, this message translates to:
  /// **'Startdatum'**
  String get recurringStartDateLabel;

  /// No description provided for @recurringStartDateFixedHint.
  ///
  /// In de, this message translates to:
  /// **'Startdatum bleibt nach dem Anlegen unveränderlich.'**
  String get recurringStartDateFixedHint;

  /// No description provided for @recurringStartDateInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte wähle ein Startdatum ab heute.'**
  String get recurringStartDateInvalid;

  /// No description provided for @recurringEndDateLabel.
  ///
  /// In de, this message translates to:
  /// **'Enddatum (optional)'**
  String get recurringEndDateLabel;

  /// No description provided for @recurringNoEndDate.
  ///
  /// In de, this message translates to:
  /// **'Kein Enddatum'**
  String get recurringNoEndDate;

  /// No description provided for @recurringClearEndDate.
  ///
  /// In de, this message translates to:
  /// **'Enddatum entfernen'**
  String get recurringClearEndDate;

  /// No description provided for @recurringEndDateInvalid.
  ///
  /// In de, this message translates to:
  /// **'Das Enddatum muss am oder nach dem Startdatum liegen.'**
  String get recurringEndDateInvalid;

  /// No description provided for @recurringCategoryInvalid.
  ///
  /// In de, this message translates to:
  /// **'Die Kategorie ist nicht verfügbar. Bitte wähle eine aktive Kategorie.'**
  String get recurringCategoryInvalid;

  /// No description provided for @recurringResumeArchivedError.
  ///
  /// In de, this message translates to:
  /// **'Bitte bearbeite die Regel und wähle aktive Konten und Kategorien, bevor du sie fortsetzt.'**
  String get recurringResumeArchivedError;

  /// No description provided for @recurringNoActiveAccountsTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine aktiven Konten'**
  String get recurringNoActiveAccountsTitle;

  /// No description provided for @recurringNoActiveAccountsDescription.
  ///
  /// In de, this message translates to:
  /// **'Lege ein Konto an oder stelle ein archiviertes Konto wieder her.'**
  String get recurringNoActiveAccountsDescription;

  /// No description provided for @recurringTransactionBadge.
  ///
  /// In de, this message translates to:
  /// **'Wiederkehrend'**
  String get recurringTransactionBadge;

  /// No description provided for @recurringCatchUpError.
  ///
  /// In de, this message translates to:
  /// **'Vorkommen konnten nicht erstellt werden'**
  String get recurringCatchUpError;

  /// No description provided for @recurringArchivePauseCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine wiederkehrenden Regeln werden pausiert.} =1{1 wiederkehrende Regel wird automatisch pausiert.} other{{count} wiederkehrende Regeln werden automatisch pausiert.}}'**
  String recurringArchivePauseCount(int count);

  /// No description provided for @captureTitle.
  ///
  /// In de, this message translates to:
  /// **'Erfassen'**
  String get captureTitle;

  /// No description provided for @capturePlaceholderTitle.
  ///
  /// In de, this message translates to:
  /// **'Erfassung'**
  String get capturePlaceholderTitle;

  /// No description provided for @capturePlaceholderDescription.
  ///
  /// In de, this message translates to:
  /// **'Der Betrag-first-Erfassungsflow wird in einem späteren Schritt ergänzt.'**
  String get capturePlaceholderDescription;

  /// No description provided for @captureNeedsAccountTitle.
  ///
  /// In de, this message translates to:
  /// **'Lege zuerst ein Konto an'**
  String get captureNeedsAccountTitle;

  /// No description provided for @captureNeedsAccountDescription.
  ///
  /// In de, this message translates to:
  /// **'Buchungen brauchen ein Konto. Lege zuerst ein Konto an, um zu erfassen.'**
  String get captureNeedsAccountDescription;

  /// No description provided for @captureCreateAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto anlegen'**
  String get captureCreateAccount;

  /// No description provided for @captureSelectedAccount.
  ///
  /// In de, this message translates to:
  /// **'Vorausgewähltes Konto: {name}'**
  String captureSelectedAccount(Object name);

  /// No description provided for @captureAccountsLoadError.
  ///
  /// In de, this message translates to:
  /// **'Konten konnten nicht geladen werden.'**
  String get captureAccountsLoadError;

  /// No description provided for @captureLoadError.
  ///
  /// In de, this message translates to:
  /// **'Erfassung konnte nicht geladen werden.'**
  String get captureLoadError;

  /// No description provided for @captureTypeLabel.
  ///
  /// In de, this message translates to:
  /// **'Buchungstyp'**
  String get captureTypeLabel;

  /// No description provided for @captureAmountLabel.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get captureAmountLabel;

  /// No description provided for @captureAmountHint.
  ///
  /// In de, this message translates to:
  /// **'System-Numpad · Komma oder Punkt'**
  String get captureAmountHint;

  /// No description provided for @captureAmountRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Betrag größer als 0 eingeben.'**
  String get captureAmountRequired;

  /// No description provided for @captureNext.
  ///
  /// In de, this message translates to:
  /// **'Weiter →'**
  String get captureNext;

  /// No description provided for @captureTitleLabel.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung'**
  String get captureTitleLabel;

  /// No description provided for @captureTitleHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Rewe, Miete, Gehalt'**
  String get captureTitleHint;

  /// No description provided for @captureTitleRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Bezeichnung eingeben.'**
  String get captureTitleRequired;

  /// No description provided for @captureSuggestionsHeading.
  ///
  /// In de, this message translates to:
  /// **'Häufig & zuletzt'**
  String get captureSuggestionsHeading;

  /// No description provided for @captureSuggestionsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Neue Bezeichnung. Kategorie und Konto kommen aus deinen letzten Buchungen und bleiben änderbar.'**
  String get captureSuggestionsEmpty;

  /// No description provided for @captureSuggestionCount.
  ///
  /// In de, this message translates to:
  /// **'{count}×'**
  String captureSuggestionCount(int count);

  /// No description provided for @captureSuggestionSwitch.
  ///
  /// In de, this message translates to:
  /// **'wechselt zu {type}'**
  String captureSuggestionSwitch(String type);

  /// No description provided for @captureCategoryLabel.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get captureCategoryLabel;

  /// No description provided for @captureAccountLabel.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get captureAccountLabel;

  /// No description provided for @captureSourceLabel.
  ///
  /// In de, this message translates to:
  /// **'Von'**
  String get captureSourceLabel;

  /// No description provided for @captureTargetLabel.
  ///
  /// In de, this message translates to:
  /// **'Nach'**
  String get captureTargetLabel;

  /// No description provided for @captureDateLabel.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get captureDateLabel;

  /// No description provided for @captureMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get captureMore;

  /// No description provided for @captureLess.
  ///
  /// In de, this message translates to:
  /// **'Weniger'**
  String get captureLess;

  /// No description provided for @captureMoreSummary.
  ///
  /// In de, this message translates to:
  /// **'Empfänger, Notiz'**
  String get captureMoreSummary;

  /// No description provided for @captureMoreHideSummary.
  ///
  /// In de, this message translates to:
  /// **'Empfänger & Notiz ausblenden'**
  String get captureMoreHideSummary;

  /// No description provided for @captureWithoutCategory.
  ///
  /// In de, this message translates to:
  /// **'Ohne Kategorie'**
  String get captureWithoutCategory;

  /// No description provided for @captureWithoutCategorySubtitle.
  ///
  /// In de, this message translates to:
  /// **'Buchung erscheint als „Ohne Kategorie“ in Reports'**
  String get captureWithoutCategorySubtitle;

  /// No description provided for @captureCategorySubtitle.
  ///
  /// In de, this message translates to:
  /// **'für Ausgaben und Einnahmen'**
  String get captureCategorySubtitle;

  /// No description provided for @capturePayeeLabel.
  ///
  /// In de, this message translates to:
  /// **'Empfänger / Zahlungspartner'**
  String get capturePayeeLabel;

  /// No description provided for @captureNoteLabel.
  ///
  /// In de, this message translates to:
  /// **'Notiz'**
  String get captureNoteLabel;

  /// No description provided for @captureTargetPlaceholder.
  ///
  /// In de, this message translates to:
  /// **'Zielkonto wählen'**
  String get captureTargetPlaceholder;

  /// No description provided for @captureAccountRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte ein Konto wählen.'**
  String get captureAccountRequired;

  /// No description provided for @captureAccountArchived.
  ///
  /// In de, this message translates to:
  /// **'Das Konto ist archiviert. Bitte wähle ein aktives Konto.'**
  String get captureAccountArchived;

  /// No description provided for @captureCategoryArchived.
  ///
  /// In de, this message translates to:
  /// **'Die Kategorie ist archiviert. Bitte wähle eine aktive Kategorie.'**
  String get captureCategoryArchived;

  /// No description provided for @captureTargetRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte ein Zielkonto wählen.'**
  String get captureTargetRequired;

  /// No description provided for @captureTargetArchived.
  ///
  /// In de, this message translates to:
  /// **'Das Zielkonto ist archiviert. Bitte wähle ein aktives Konto.'**
  String get captureTargetArchived;

  /// No description provided for @captureTargetSameAsSource.
  ///
  /// In de, this message translates to:
  /// **'Zielkonto muss sich vom Quellkonto unterscheiden.'**
  String get captureTargetSameAsSource;

  /// No description provided for @captureDateFuture.
  ///
  /// In de, this message translates to:
  /// **'Das Datum darf nicht in der Zukunft liegen.'**
  String get captureDateFuture;

  /// No description provided for @captureCategorySheetTitle.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get captureCategorySheetTitle;

  /// No description provided for @captureAccountSheetTitle.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get captureAccountSheetTitle;

  /// No description provided for @captureSourceSheetTitle.
  ///
  /// In de, this message translates to:
  /// **'Quellkonto'**
  String get captureSourceSheetTitle;

  /// No description provided for @captureTargetSheetTitle.
  ///
  /// In de, this message translates to:
  /// **'Zielkonto'**
  String get captureTargetSheetTitle;

  /// No description provided for @captureCreateAnotherAccount.
  ///
  /// In de, this message translates to:
  /// **'Weiteres Konto anlegen'**
  String get captureCreateAnotherAccount;

  /// No description provided for @captureOnlyOneAccountHint.
  ///
  /// In de, this message translates to:
  /// **'Für eine Umbuchung brauchst du ein zweites aktives Konto.'**
  String get captureOnlyOneAccountHint;

  /// No description provided for @captureDateSheetTitle.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get captureDateSheetTitle;

  /// No description provided for @captureDateToday.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get captureDateToday;

  /// No description provided for @captureDateYesterday.
  ///
  /// In de, this message translates to:
  /// **'Gestern'**
  String get captureDateYesterday;

  /// No description provided for @capturePreviousMonth.
  ///
  /// In de, this message translates to:
  /// **'Vorheriger Monat'**
  String get capturePreviousMonth;

  /// No description provided for @captureNextMonth.
  ///
  /// In de, this message translates to:
  /// **'Nächster Monat'**
  String get captureNextMonth;

  /// No description provided for @weekdayMondayShort.
  ///
  /// In de, this message translates to:
  /// **'Mo'**
  String get weekdayMondayShort;

  /// No description provided for @weekdayTuesdayShort.
  ///
  /// In de, this message translates to:
  /// **'Di'**
  String get weekdayTuesdayShort;

  /// No description provided for @weekdayWednesdayShort.
  ///
  /// In de, this message translates to:
  /// **'Mi'**
  String get weekdayWednesdayShort;

  /// No description provided for @weekdayThursdayShort.
  ///
  /// In de, this message translates to:
  /// **'Do'**
  String get weekdayThursdayShort;

  /// No description provided for @weekdayFridayShort.
  ///
  /// In de, this message translates to:
  /// **'Fr'**
  String get weekdayFridayShort;

  /// No description provided for @weekdaySaturdayShort.
  ///
  /// In de, this message translates to:
  /// **'Sa'**
  String get weekdaySaturdayShort;

  /// No description provided for @weekdaySundayShort.
  ///
  /// In de, this message translates to:
  /// **'So'**
  String get weekdaySundayShort;

  /// No description provided for @captureDuplicateTitle.
  ///
  /// In de, this message translates to:
  /// **'Mögliche Doppelbuchung'**
  String get captureDuplicateTitle;

  /// No description provided for @captureDuplicateDescription.
  ///
  /// In de, this message translates to:
  /// **'Es gibt bereits eine Buchung mit gleicher Bezeichnung, Betrag und Datum. Trotzdem speichern?'**
  String get captureDuplicateDescription;

  /// No description provided for @captureSaveAndNew.
  ///
  /// In de, this message translates to:
  /// **'Speichern & Neu'**
  String get captureSaveAndNew;

  /// No description provided for @captureSaveAnyway.
  ///
  /// In de, this message translates to:
  /// **'Trotzdem speichern'**
  String get captureSaveAnyway;

  /// No description provided for @captureBackToBooking.
  ///
  /// In de, this message translates to:
  /// **'Zurück zur Buchung'**
  String get captureBackToBooking;

  /// No description provided for @captureSavedMessage.
  ///
  /// In de, this message translates to:
  /// **'{type} gespeichert · {amount}'**
  String captureSavedMessage(String type, String amount);

  /// No description provided for @captureSecondsRemaining.
  ///
  /// In de, this message translates to:
  /// **'{seconds} s'**
  String captureSecondsRemaining(int seconds);

  /// No description provided for @actionUndo.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get actionUndo;

  /// No description provided for @captureDiscardedMessage.
  ///
  /// In de, this message translates to:
  /// **'Eingabe verworfen.'**
  String get captureDiscardedMessage;

  /// No description provided for @captureUndoFailed.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig machen nicht möglich.'**
  String get captureUndoFailed;

  /// No description provided for @moreTitle.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get moreTitle;

  /// No description provided for @moreGroupManage.
  ///
  /// In de, this message translates to:
  /// **'Verwalten'**
  String get moreGroupManage;

  /// No description provided for @moreGroupSecurity.
  ///
  /// In de, this message translates to:
  /// **'Sicherheit'**
  String get moreGroupSecurity;

  /// No description provided for @moreGroupData.
  ///
  /// In de, this message translates to:
  /// **'Daten'**
  String get moreGroupData;

  /// No description provided for @moreGroupAppearance.
  ///
  /// In de, this message translates to:
  /// **'Darstellung'**
  String get moreGroupAppearance;

  /// No description provided for @moreGroupAbout.
  ///
  /// In de, this message translates to:
  /// **'Über'**
  String get moreGroupAbout;

  /// No description provided for @moreAccounts.
  ///
  /// In de, this message translates to:
  /// **'Konten'**
  String get moreAccounts;

  /// No description provided for @moreCategories.
  ///
  /// In de, this message translates to:
  /// **'Kategorien'**
  String get moreCategories;

  /// No description provided for @moreBudgets.
  ///
  /// In de, this message translates to:
  /// **'Budgets'**
  String get moreBudgets;

  /// No description provided for @moreRecurring.
  ///
  /// In de, this message translates to:
  /// **'Wiederkehrende Buchungen'**
  String get moreRecurring;

  /// No description provided for @moreAppLock.
  ///
  /// In de, this message translates to:
  /// **'App-Sperre'**
  String get moreAppLock;

  /// No description provided for @moreAppLockDetail.
  ///
  /// In de, this message translates to:
  /// **'PIN oder Biometrie'**
  String get moreAppLockDetail;

  /// No description provided for @moreCreateBackup.
  ///
  /// In de, this message translates to:
  /// **'Backup erstellen'**
  String get moreCreateBackup;

  /// No description provided for @moreRestoreBackup.
  ///
  /// In de, this message translates to:
  /// **'Backup wiederherstellen'**
  String get moreRestoreBackup;

  /// No description provided for @moreLastBackup.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt gesichert'**
  String get moreLastBackup;

  /// No description provided for @moreLastBackupNone.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Backup'**
  String get moreLastBackupNone;

  /// No description provided for @moreLastBackupUnavailable.
  ///
  /// In de, this message translates to:
  /// **'—'**
  String get moreLastBackupUnavailable;

  /// No description provided for @moreLastBackupValue.
  ///
  /// In de, this message translates to:
  /// **'am {date}'**
  String moreLastBackupValue(String date);

  /// No description provided for @moreAutoBackup.
  ///
  /// In de, this message translates to:
  /// **'Android-Auto-Backup'**
  String get moreAutoBackup;

  /// No description provided for @moreAutoBackupDetail.
  ///
  /// In de, this message translates to:
  /// **'Deaktiviert'**
  String get moreAutoBackupDetail;

  /// No description provided for @moreAutoBackupExplanation.
  ///
  /// In de, this message translates to:
  /// **'Weder Cloud-Backup noch Geräteübertragung sichern deine Daten. Backups entstehen nur über „Backup erstellen“.'**
  String get moreAutoBackupExplanation;

  /// No description provided for @moreCsvImport.
  ///
  /// In de, this message translates to:
  /// **'CSV-Import'**
  String get moreCsvImport;

  /// No description provided for @moreDeleteAllData.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten löschen'**
  String get moreDeleteAllData;

  /// No description provided for @moreAppearance.
  ///
  /// In de, this message translates to:
  /// **'Design & Textgröße'**
  String get moreAppearance;

  /// No description provided for @moreAppearanceDetail.
  ///
  /// In de, this message translates to:
  /// **'Design, Textgröße und Farbschema'**
  String get moreAppearanceDetail;

  /// No description provided for @moreColorScheme.
  ///
  /// In de, this message translates to:
  /// **'Farbschema'**
  String get moreColorScheme;

  /// No description provided for @moreColorSchemeValue.
  ///
  /// In de, this message translates to:
  /// **'Saldovo Grün · fest'**
  String get moreColorSchemeValue;

  /// No description provided for @moreVersion.
  ///
  /// In de, this message translates to:
  /// **'Version'**
  String get moreVersion;

  /// No description provided for @moreVersionValue.
  ///
  /// In de, this message translates to:
  /// **'—'**
  String get moreVersionValue;

  /// No description provided for @moreVersionBuildValue.
  ///
  /// In de, this message translates to:
  /// **'{version} · Build {build}'**
  String moreVersionBuildValue(String version, int build);

  /// No description provided for @moreLicense.
  ///
  /// In de, this message translates to:
  /// **'Lizenz'**
  String get moreLicense;

  /// No description provided for @moreLicenseValue.
  ///
  /// In de, this message translates to:
  /// **'GPL-3.0'**
  String get moreLicenseValue;

  /// No description provided for @moreOpenSource.
  ///
  /// In de, this message translates to:
  /// **'Open Source'**
  String get moreOpenSource;

  /// No description provided for @morePrivacy.
  ///
  /// In de, this message translates to:
  /// **'Datenschutz'**
  String get morePrivacy;

  /// No description provided for @moreDiagnostics.
  ///
  /// In de, this message translates to:
  /// **'Diagnose'**
  String get moreDiagnostics;

  /// No description provided for @openSourceLoading.
  ///
  /// In de, this message translates to:
  /// **'Lizenzen werden geladen…'**
  String get openSourceLoading;

  /// No description provided for @openSourceLoadError.
  ///
  /// In de, this message translates to:
  /// **'Lizenzen konnten nicht geladen werden.'**
  String get openSourceLoadError;

  /// No description provided for @openSourceEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Lizenzeinträge'**
  String get openSourceEmptyTitle;

  /// No description provided for @openSourceEmptyDescription.
  ///
  /// In de, this message translates to:
  /// **'Es sind keine gebündelten Lizenzeinträge vorhanden.'**
  String get openSourceEmptyDescription;

  /// No description provided for @openSourceColumnPackage.
  ///
  /// In de, this message translates to:
  /// **'Paket'**
  String get openSourceColumnPackage;

  /// No description provided for @openSourceColumnLicense.
  ///
  /// In de, this message translates to:
  /// **'Lizenz'**
  String get openSourceColumnLicense;

  /// No description provided for @openSourceRowSemantics.
  ///
  /// In de, this message translates to:
  /// **'Paket: {package}, Lizenz: {license}'**
  String openSourceRowSemantics(String package, String license);

  /// No description provided for @privacyIntro.
  ///
  /// In de, this message translates to:
  /// **'Saldovo ist eine vollständig lokale Finanz-App. Alle Daten bleiben auf diesem Gerät.'**
  String get privacyIntro;

  /// No description provided for @privacyLocalTitle.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten bleiben lokal'**
  String get privacyLocalTitle;

  /// No description provided for @privacyLocalBody.
  ///
  /// In de, this message translates to:
  /// **'Konten, Kategorien, Buchungen, Budgets und Einstellungen werden ausschließlich auf diesem Gerät gespeichert. Es gibt kein Konto, kein Login und keine Synchronisierung.'**
  String get privacyLocalBody;

  /// No description provided for @privacyTelemetryTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Telemetrie'**
  String get privacyTelemetryTitle;

  /// No description provided for @privacyTelemetryBody.
  ///
  /// In de, this message translates to:
  /// **'Saldovo sendet keine Telemetrie, keine Absturzberichte und keine Nutzungsdaten. Diagnose-Logs bleiben lokal und werden nur über das System-Teilen geteilt, wenn du sie ausdrücklich exportierst.'**
  String get privacyTelemetryBody;

  /// No description provided for @privacyFlagSecureTitle.
  ///
  /// In de, this message translates to:
  /// **'Screenshots blockiert (FLAG_SECURE)'**
  String get privacyFlagSecureTitle;

  /// No description provided for @privacyFlagSecureBody.
  ///
  /// In de, this message translates to:
  /// **'Die App setzt systemweit FLAG_SECURE. Dadurch sind Screenshots und die Vorschau in den letzten Apps blockiert.'**
  String get privacyFlagSecureBody;

  /// No description provided for @privacyBackupTitle.
  ///
  /// In de, this message translates to:
  /// **'Backup-Verschlüsselung'**
  String get privacyBackupTitle;

  /// No description provided for @privacyBackupBody.
  ///
  /// In de, this message translates to:
  /// **'Backups werden lokal mit deiner Passphrase verschlüsselt (Argon2id und AES-256-GCM). Die Passphrase wird nicht gespeichert; ohne sie ist keine Wiederherstellung möglich.'**
  String get privacyBackupBody;

  /// No description provided for @privacyCloudTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Cloud'**
  String get privacyCloudTitle;

  /// No description provided for @privacyCloudBody.
  ///
  /// In de, this message translates to:
  /// **'Es gibt keinen Cloud-Speicher, keinen Sync und keine Serververbindung. Android-Auto-Backup und Geräteübertragung sind deaktiviert; Backups entstehen nur ausdrücklich über „Backup erstellen“.'**
  String get privacyCloudBody;

  /// No description provided for @privacyOfflineNote.
  ///
  /// In de, this message translates to:
  /// **'Alle Inhalte sind in der App gebündelt und offline verfügbar. Es werden keine Browser- oder Netzwerkdienste aufgerufen.'**
  String get privacyOfflineNote;

  /// No description provided for @placeholderTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht verfügbar'**
  String get placeholderTitle;

  /// No description provided for @placeholderDescription.
  ///
  /// In de, this message translates to:
  /// **'Dieser Bereich wird in einem späteren Schritt ergänzt.'**
  String get placeholderDescription;

  /// No description provided for @notFoundTitle.
  ///
  /// In de, this message translates to:
  /// **'Nicht gefunden'**
  String get notFoundTitle;

  /// No description provided for @notFoundDescription.
  ///
  /// In de, this message translates to:
  /// **'Die aufgerufene Seite wurde nicht gefunden.'**
  String get notFoundDescription;

  /// No description provided for @bootstrapOpeningPhase.
  ///
  /// In de, this message translates to:
  /// **'Daten werden geöffnet…'**
  String get bootstrapOpeningPhase;

  /// No description provided for @bootstrapPreparingPhase.
  ///
  /// In de, this message translates to:
  /// **'Daten werden vorbereitet…'**
  String get bootstrapPreparingPhase;

  /// No description provided for @bootstrapFailureTitle.
  ///
  /// In de, this message translates to:
  /// **'Daten konnten nicht geöffnet werden'**
  String get bootstrapFailureTitle;

  /// No description provided for @bootstrapFailureDescription.
  ///
  /// In de, this message translates to:
  /// **'Saldovo konnte die lokalen Daten nicht öffnen. Es wurden keine Daten geändert. Bitte versuche es erneut.'**
  String get bootstrapFailureDescription;

  /// No description provided for @bootstrapExportDiagnostics.
  ///
  /// In de, this message translates to:
  /// **'Diagnose/Logs exportieren'**
  String get bootstrapExportDiagnostics;

  /// No description provided for @bootstrapDiagnosticsExported.
  ///
  /// In de, this message translates to:
  /// **'Diagnose wurde exportiert.'**
  String get bootstrapDiagnosticsExported;

  /// No description provided for @appLockNotEncryptionNote.
  ///
  /// In de, this message translates to:
  /// **'Die App-Sperre schützt den Zugriff auf die App, verschlüsselt aber nicht die gespeicherten Daten.'**
  String get appLockNotEncryptionNote;

  /// No description provided for @appLockEnableDetail.
  ///
  /// In de, this message translates to:
  /// **'Beim Öffnen der App und nach der gewählten Zeit im Hintergrund wird deine Gerätesperre abgefragt.'**
  String get appLockEnableDetail;

  /// No description provided for @appLockCheckingAvailability.
  ///
  /// In de, this message translates to:
  /// **'Gerätesperre wird geprüft…'**
  String get appLockCheckingAvailability;

  /// No description provided for @appLockAuthenticating.
  ///
  /// In de, this message translates to:
  /// **'Authentifizierung läuft…'**
  String get appLockAuthenticating;

  /// No description provided for @appLockSaving.
  ///
  /// In de, this message translates to:
  /// **'Wird gespeichert…'**
  String get appLockSaving;

  /// No description provided for @appLockAvailabilityError.
  ///
  /// In de, this message translates to:
  /// **'Gerätesperre konnte nicht geprüft werden.'**
  String get appLockAvailabilityError;

  /// No description provided for @appLockNoDeviceLockTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Gerätesperre eingerichtet'**
  String get appLockNoDeviceLockTitle;

  /// No description provided for @appLockNoDeviceLockDescription.
  ///
  /// In de, this message translates to:
  /// **'Richte in den Android-Sicherheitseinstellungen (Einstellungen → Sicherheit → Bildschirmsperre) eine PIN, ein Muster, ein Passwort oder Biometrie ein. Danach kannst du die App-Sperre aktivieren.'**
  String get appLockNoDeviceLockDescription;

  /// No description provided for @appLockOpenSecuritySettings.
  ///
  /// In de, this message translates to:
  /// **'Android-Sicherheitseinstellungen öffnen'**
  String get appLockOpenSecuritySettings;

  /// No description provided for @appLockOpenSecuritySettingsError.
  ///
  /// In de, this message translates to:
  /// **'Android-Sicherheitseinstellungen konnten nicht geöffnet werden.'**
  String get appLockOpenSecuritySettingsError;

  /// No description provided for @appLockTimeoutTitle.
  ///
  /// In de, this message translates to:
  /// **'Sperren nach'**
  String get appLockTimeoutTitle;

  /// No description provided for @appLockTimeoutDetail.
  ///
  /// In de, this message translates to:
  /// **'Nach dieser Zeit im Hintergrund wird die App beim Zurückkehren gesperrt.'**
  String get appLockTimeoutDetail;

  /// No description provided for @appLockTimeoutImmediate.
  ///
  /// In de, this message translates to:
  /// **'Sofort'**
  String get appLockTimeoutImmediate;

  /// No description provided for @appLockTimeout30Seconds.
  ///
  /// In de, this message translates to:
  /// **'30 s'**
  String get appLockTimeout30Seconds;

  /// No description provided for @appLockTimeout1Minute.
  ///
  /// In de, this message translates to:
  /// **'1 min'**
  String get appLockTimeout1Minute;

  /// No description provided for @appLockTimeout5Minutes.
  ///
  /// In de, this message translates to:
  /// **'5 min'**
  String get appLockTimeout5Minutes;

  /// No description provided for @appLockAuthReasonUnlock.
  ///
  /// In de, this message translates to:
  /// **'Saldovo entsperren'**
  String get appLockAuthReasonUnlock;

  /// No description provided for @appLockAuthReasonEnable.
  ///
  /// In de, this message translates to:
  /// **'App-Sperre aktivieren'**
  String get appLockAuthReasonEnable;

  /// No description provided for @appLockAuthReasonDisable.
  ///
  /// In de, this message translates to:
  /// **'App-Sperre deaktivieren'**
  String get appLockAuthReasonDisable;

  /// No description provided for @appLockLockedTitle.
  ///
  /// In de, this message translates to:
  /// **'App gesperrt'**
  String get appLockLockedTitle;

  /// No description provided for @appLockLockedDescription.
  ///
  /// In de, this message translates to:
  /// **'Die App ist gesperrt. Entsperre sie mit Biometrie oder deiner Gerätesperre.'**
  String get appLockLockedDescription;

  /// No description provided for @appLockUnlock.
  ///
  /// In de, this message translates to:
  /// **'Entsperren'**
  String get appLockUnlock;

  /// No description provided for @appLockUnlockDeviceCredential.
  ///
  /// In de, this message translates to:
  /// **'Mit Geräte-PIN entsperren'**
  String get appLockUnlockDeviceCredential;

  /// No description provided for @appLockRetryDeviceCredential.
  ///
  /// In de, this message translates to:
  /// **'Mit Geräte-PIN versuchen'**
  String get appLockRetryDeviceCredential;

  /// No description provided for @appLockUnlocking.
  ///
  /// In de, this message translates to:
  /// **'Wird entsperrt…'**
  String get appLockUnlocking;

  /// No description provided for @appLockLockoutMessage.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Fehlversuche. Nutze deine Geräte-PIN, dein Muster oder dein Passwort.'**
  String get appLockLockoutMessage;

  /// No description provided for @appLockNoBiometricHardwareMessage.
  ///
  /// In de, this message translates to:
  /// **'Biometrie ist auf diesem Gerät nicht verfügbar. Nutze deine Geräte-PIN, dein Muster oder dein Passwort.'**
  String get appLockNoBiometricHardwareMessage;

  /// No description provided for @appLockNoDeviceCredentialMessage.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät ist keine Bildschirmsperre eingerichtet. Richte sie in den Android-Sicherheitseinstellungen ein und versuche es erneut.'**
  String get appLockNoDeviceCredentialMessage;

  /// No description provided for @appLockAuthFailedMessage.
  ///
  /// In de, this message translates to:
  /// **'Entsperren war nicht möglich. Bitte versuche es erneut.'**
  String get appLockAuthFailedMessage;

  /// No description provided for @appLockSettingsAuthFailedMessage.
  ///
  /// In de, this message translates to:
  /// **'Authentifizierung war nicht möglich. Bitte versuche es erneut.'**
  String get appLockSettingsAuthFailedMessage;

  /// No description provided for @diagnosticsExportTitle.
  ///
  /// In de, this message translates to:
  /// **'Saldovo Diagnose'**
  String get diagnosticsExportTitle;

  /// No description provided for @diagnosticsExportTime.
  ///
  /// In de, this message translates to:
  /// **'Zeit'**
  String get diagnosticsExportTime;

  /// No description provided for @diagnosticsExportSchema.
  ///
  /// In de, this message translates to:
  /// **'Schema'**
  String get diagnosticsExportSchema;

  /// No description provided for @diagnosticsExportErrorType.
  ///
  /// In de, this message translates to:
  /// **'Fehlertyp'**
  String get diagnosticsExportErrorType;

  /// No description provided for @diagnosticsExportNoLogs.
  ///
  /// In de, this message translates to:
  /// **'Keine Logdateien vorhanden.'**
  String get diagnosticsExportNoLogs;

  /// No description provided for @diagnosticsInfoHeading.
  ///
  /// In de, this message translates to:
  /// **'System'**
  String get diagnosticsInfoHeading;

  /// No description provided for @diagnosticsBuildLabel.
  ///
  /// In de, this message translates to:
  /// **'Build'**
  String get diagnosticsBuildLabel;

  /// No description provided for @diagnosticsSchemaVersionLabel.
  ///
  /// In de, this message translates to:
  /// **'Schema-Version'**
  String get diagnosticsSchemaVersionLabel;

  /// No description provided for @diagnosticsLastErrorLabel.
  ///
  /// In de, this message translates to:
  /// **'Letzter Fehler'**
  String get diagnosticsLastErrorLabel;

  /// No description provided for @diagnosticsUnavailable.
  ///
  /// In de, this message translates to:
  /// **'—'**
  String get diagnosticsUnavailable;

  /// No description provided for @diagnosticsCountsHeading.
  ///
  /// In de, this message translates to:
  /// **'Bestände'**
  String get diagnosticsCountsHeading;

  /// No description provided for @diagnosticsCountAccounts.
  ///
  /// In de, this message translates to:
  /// **'Konten'**
  String get diagnosticsCountAccounts;

  /// No description provided for @diagnosticsCountCategories.
  ///
  /// In de, this message translates to:
  /// **'Kategorien'**
  String get diagnosticsCountCategories;

  /// No description provided for @diagnosticsCountTransactions.
  ///
  /// In de, this message translates to:
  /// **'Buchungen'**
  String get diagnosticsCountTransactions;

  /// No description provided for @diagnosticsCountBudgets.
  ///
  /// In de, this message translates to:
  /// **'Budgets'**
  String get diagnosticsCountBudgets;

  /// No description provided for @diagnosticsCountRecurringRules.
  ///
  /// In de, this message translates to:
  /// **'Wiederkehrende Buchungen'**
  String get diagnosticsCountRecurringRules;

  /// No description provided for @diagnosticsCountImportBatches.
  ///
  /// In de, this message translates to:
  /// **'Importe'**
  String get diagnosticsCountImportBatches;

  /// No description provided for @diagnosticsLogsHeading.
  ///
  /// In de, this message translates to:
  /// **'Logs'**
  String get diagnosticsLogsHeading;

  /// No description provided for @diagnosticsLogsLoading.
  ///
  /// In de, this message translates to:
  /// **'Logs werden geladen…'**
  String get diagnosticsLogsLoading;

  /// No description provided for @diagnosticsLogEntryCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Logeintrag} other{{count} Logeinträge}}'**
  String diagnosticsLogEntryCount(int count);

  /// No description provided for @diagnosticsNoLogs.
  ///
  /// In de, this message translates to:
  /// **'Keine Logeinträge'**
  String get diagnosticsNoLogs;

  /// No description provided for @diagnosticsNoLogsDescription.
  ///
  /// In de, this message translates to:
  /// **'Sobald Warnungen oder Fehler protokolliert werden, erscheinen sie hier.'**
  String get diagnosticsNoLogsDescription;

  /// No description provided for @diagnosticsExportLogs.
  ///
  /// In de, this message translates to:
  /// **'Logs exportieren/teilen'**
  String get diagnosticsExportLogs;

  /// No description provided for @diagnosticsDeleteLogs.
  ///
  /// In de, this message translates to:
  /// **'Logs löschen'**
  String get diagnosticsDeleteLogs;

  /// No description provided for @diagnosticsExporting.
  ///
  /// In de, this message translates to:
  /// **'Wird exportiert…'**
  String get diagnosticsExporting;

  /// No description provided for @diagnosticsDeleting.
  ///
  /// In de, this message translates to:
  /// **'Logs werden gelöscht…'**
  String get diagnosticsDeleting;

  /// No description provided for @diagnosticsExported.
  ///
  /// In de, this message translates to:
  /// **'Diagnose wurde exportiert.'**
  String get diagnosticsExported;

  /// No description provided for @diagnosticsLogsDeleted.
  ///
  /// In de, this message translates to:
  /// **'Logs gelöscht.'**
  String get diagnosticsLogsDeleted;

  /// No description provided for @diagnosticsLoadError.
  ///
  /// In de, this message translates to:
  /// **'Diagnose konnte nicht geladen werden.'**
  String get diagnosticsLoadError;

  /// No description provided for @diagnosticsDeleteDialogTitle.
  ///
  /// In de, this message translates to:
  /// **'Logs löschen?'**
  String get diagnosticsDeleteDialogTitle;

  /// No description provided for @diagnosticsDeleteDialogBody.
  ///
  /// In de, this message translates to:
  /// **'Alle lokalen Logeinträge werden dauerhaft gelöscht. Das lässt sich nicht rückgängig machen.'**
  String get diagnosticsDeleteDialogBody;

  /// No description provided for @diagnosticsLoggingNote.
  ///
  /// In de, this message translates to:
  /// **'Logs bleiben lokal. Es gibt keine Telemetrie und kein Remote-Logging.'**
  String get diagnosticsLoggingNote;

  /// No description provided for @appearanceTitle.
  ///
  /// In de, this message translates to:
  /// **'Darstellung'**
  String get appearanceTitle;

  /// No description provided for @appearanceThemeSection.
  ///
  /// In de, this message translates to:
  /// **'Design'**
  String get appearanceThemeSection;

  /// No description provided for @appearanceThemeSystem.
  ///
  /// In de, this message translates to:
  /// **'System'**
  String get appearanceThemeSystem;

  /// No description provided for @appearanceThemeLight.
  ///
  /// In de, this message translates to:
  /// **'Hell'**
  String get appearanceThemeLight;

  /// No description provided for @appearanceThemeDark.
  ///
  /// In de, this message translates to:
  /// **'Dunkel'**
  String get appearanceThemeDark;

  /// No description provided for @appearanceTextSizeSection.
  ///
  /// In de, this message translates to:
  /// **'Textgröße'**
  String get appearanceTextSizeSection;

  /// No description provided for @appearanceTextSizeStandard.
  ///
  /// In de, this message translates to:
  /// **'Standard'**
  String get appearanceTextSizeStandard;

  /// No description provided for @appearanceTextSizeLarge.
  ///
  /// In de, this message translates to:
  /// **'Groß'**
  String get appearanceTextSizeLarge;

  /// No description provided for @appearanceTextSizeXLarge.
  ///
  /// In de, this message translates to:
  /// **'Sehr groß'**
  String get appearanceTextSizeXLarge;

  /// No description provided for @appearanceColorSchemeLine.
  ///
  /// In de, this message translates to:
  /// **'Farbschema Saldovo Grün · fest'**
  String get appearanceColorSchemeLine;

  /// No description provided for @importTitle.
  ///
  /// In de, this message translates to:
  /// **'CSV-Import'**
  String get importTitle;

  /// No description provided for @importHistoryTitle.
  ///
  /// In de, this message translates to:
  /// **'Importverlauf'**
  String get importHistoryTitle;

  /// No description provided for @importSelectFile.
  ///
  /// In de, this message translates to:
  /// **'CSV-Datei auswählen'**
  String get importSelectFile;

  /// No description provided for @importChangeFile.
  ///
  /// In de, this message translates to:
  /// **'Andere Datei wählen'**
  String get importChangeFile;

  /// No description provided for @importHistoryLoadError.
  ///
  /// In de, this message translates to:
  /// **'Importverlauf konnte nicht geladen werden.'**
  String get importHistoryLoadError;

  /// No description provided for @importHistoryEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Importe'**
  String get importHistoryEmptyTitle;

  /// No description provided for @importHistoryEmptyDescription.
  ///
  /// In de, this message translates to:
  /// **'Importierte CSV-Dateien und ihre Ergebnisse erscheinen hier.'**
  String get importHistoryEmptyDescription;

  /// No description provided for @importFilePickError.
  ///
  /// In de, this message translates to:
  /// **'Datei konnte nicht ausgewählt werden.'**
  String get importFilePickError;

  /// No description provided for @importStatusCommitted.
  ///
  /// In de, this message translates to:
  /// **'Abgeschlossen'**
  String get importStatusCommitted;

  /// No description provided for @importStatusUndone.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig gemacht'**
  String get importStatusUndone;

  /// No description provided for @importStatusFailed.
  ///
  /// In de, this message translates to:
  /// **'Fehlgeschlagen'**
  String get importStatusFailed;

  /// No description provided for @importHistoryCounters.
  ///
  /// In de, this message translates to:
  /// **'{imported} importiert · {duplicates} Duplikate · {errors} Fehler'**
  String importHistoryCounters(int imported, int duplicates, int errors);

  /// No description provided for @importDetailTitle.
  ///
  /// In de, this message translates to:
  /// **'Importdetails'**
  String get importDetailTitle;

  /// No description provided for @importDetailLoadError.
  ///
  /// In de, this message translates to:
  /// **'Importdetails konnten nicht geladen werden.'**
  String get importDetailLoadError;

  /// No description provided for @importBatchNotFoundTitle.
  ///
  /// In de, this message translates to:
  /// **'Import nicht gefunden'**
  String get importBatchNotFoundTitle;

  /// No description provided for @importBatchNotFoundDescription.
  ///
  /// In de, this message translates to:
  /// **'Dieser Import ist nicht mehr vorhanden.'**
  String get importBatchNotFoundDescription;

  /// No description provided for @importSectionSummary.
  ///
  /// In de, this message translates to:
  /// **'Übersicht'**
  String get importSectionSummary;

  /// No description provided for @importSectionMapping.
  ///
  /// In de, this message translates to:
  /// **'Zuordnung'**
  String get importSectionMapping;

  /// No description provided for @importSectionProblems.
  ///
  /// In de, this message translates to:
  /// **'Probleme'**
  String get importSectionProblems;

  /// No description provided for @importNoProblems.
  ///
  /// In de, this message translates to:
  /// **'Keine Probleme'**
  String get importNoProblems;

  /// No description provided for @importNoProblemsDescription.
  ///
  /// In de, this message translates to:
  /// **'Fehler, Warnungen und übersprungene Zeilen erscheinen hier.'**
  String get importNoProblemsDescription;

  /// No description provided for @importFileLabel.
  ///
  /// In de, this message translates to:
  /// **'Datei'**
  String get importFileLabel;

  /// No description provided for @importImportedAtLabel.
  ///
  /// In de, this message translates to:
  /// **'Zeitpunkt'**
  String get importImportedAtLabel;

  /// No description provided for @importAccountLabel.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get importAccountLabel;

  /// No description provided for @importStatusLabel.
  ///
  /// In de, this message translates to:
  /// **'Status'**
  String get importStatusLabel;

  /// No description provided for @importCountsLabel.
  ///
  /// In de, this message translates to:
  /// **'Zeilen'**
  String get importCountsLabel;

  /// No description provided for @importDateRangeLabel.
  ///
  /// In de, this message translates to:
  /// **'Datumsbereich'**
  String get importDateRangeLabel;

  /// No description provided for @importSumsLabel.
  ///
  /// In de, this message translates to:
  /// **'Summen'**
  String get importSumsLabel;

  /// No description provided for @importSumsValue.
  ///
  /// In de, this message translates to:
  /// **'Ausgaben {expenses} · Einnahmen {income}'**
  String importSumsValue(String expenses, String income);

  /// No description provided for @importCounterImported.
  ///
  /// In de, this message translates to:
  /// **'Importiert'**
  String get importCounterImported;

  /// No description provided for @importCounterDuplicate.
  ///
  /// In de, this message translates to:
  /// **'Duplikate'**
  String get importCounterDuplicate;

  /// No description provided for @importCounterWarning.
  ///
  /// In de, this message translates to:
  /// **'Warnungen'**
  String get importCounterWarning;

  /// No description provided for @importCounterError.
  ///
  /// In de, this message translates to:
  /// **'Fehler'**
  String get importCounterError;

  /// No description provided for @importCounterSkipped.
  ///
  /// In de, this message translates to:
  /// **'Übersprungen'**
  String get importCounterSkipped;

  /// No description provided for @importCounterTotal.
  ///
  /// In de, this message translates to:
  /// **'Gesamt'**
  String get importCounterTotal;

  /// No description provided for @importEncodingLabel.
  ///
  /// In de, this message translates to:
  /// **'Encoding'**
  String get importEncodingLabel;

  /// No description provided for @importDelimiterLabel.
  ///
  /// In de, this message translates to:
  /// **'Trennzeichen'**
  String get importDelimiterLabel;

  /// No description provided for @importHeaderRowLabel.
  ///
  /// In de, this message translates to:
  /// **'Kopfzeile'**
  String get importHeaderRowLabel;

  /// No description provided for @importHeaderlessValue.
  ///
  /// In de, this message translates to:
  /// **'Keine Kopfzeile'**
  String get importHeaderlessValue;

  /// No description provided for @importHeaderRowValue.
  ///
  /// In de, this message translates to:
  /// **'Zeile {row}'**
  String importHeaderRowValue(int row);

  /// No description provided for @importDateFormatLabel.
  ///
  /// In de, this message translates to:
  /// **'Datumsformat'**
  String get importDateFormatLabel;

  /// No description provided for @importNumberFormatLabel.
  ///
  /// In de, this message translates to:
  /// **'Zahlenformat'**
  String get importNumberFormatLabel;

  /// No description provided for @importInvertSignLabel.
  ///
  /// In de, this message translates to:
  /// **'Vorzeichen umkehren'**
  String get importInvertSignLabel;

  /// No description provided for @importBooleanOn.
  ///
  /// In de, this message translates to:
  /// **'An'**
  String get importBooleanOn;

  /// No description provided for @importBooleanOff.
  ///
  /// In de, this message translates to:
  /// **'Aus'**
  String get importBooleanOff;

  /// No description provided for @importFallbackCategoryLabel.
  ///
  /// In de, this message translates to:
  /// **'Fallback-Kategorie'**
  String get importFallbackCategoryLabel;

  /// No description provided for @importMappingDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get importMappingDate;

  /// No description provided for @importMappingValueDate.
  ///
  /// In de, this message translates to:
  /// **'Wertstellung'**
  String get importMappingValueDate;

  /// No description provided for @importMappingAmount.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get importMappingAmount;

  /// No description provided for @importMappingDebit.
  ///
  /// In de, this message translates to:
  /// **'Soll'**
  String get importMappingDebit;

  /// No description provided for @importMappingCredit.
  ///
  /// In de, this message translates to:
  /// **'Haben'**
  String get importMappingCredit;

  /// No description provided for @importMappingAdditionalAmount.
  ///
  /// In de, this message translates to:
  /// **'Zusatzbetrag'**
  String get importMappingAdditionalAmount;

  /// No description provided for @importMappingTitle.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung'**
  String get importMappingTitle;

  /// No description provided for @importMappingPayee.
  ///
  /// In de, this message translates to:
  /// **'Empfänger'**
  String get importMappingPayee;

  /// No description provided for @importMappingNote.
  ///
  /// In de, this message translates to:
  /// **'Notiz'**
  String get importMappingNote;

  /// No description provided for @importMappingCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get importMappingCategory;

  /// No description provided for @importMappingCurrency.
  ///
  /// In de, this message translates to:
  /// **'Währung'**
  String get importMappingCurrency;

  /// No description provided for @importMappingStatus.
  ///
  /// In de, this message translates to:
  /// **'Status'**
  String get importMappingStatus;

  /// No description provided for @importMappingDirection.
  ///
  /// In de, this message translates to:
  /// **'Richtung'**
  String get importMappingDirection;

  /// No description provided for @importMappingDirectional.
  ///
  /// In de, this message translates to:
  /// **'je Richtung'**
  String get importMappingDirectional;

  /// No description provided for @importMappingFallback.
  ///
  /// In de, this message translates to:
  /// **'Fallback'**
  String get importMappingFallback;

  /// No description provided for @importMappingRaw.
  ///
  /// In de, this message translates to:
  /// **'Zuordnung'**
  String get importMappingRaw;

  /// No description provided for @importUndo.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get importUndo;

  /// No description provided for @importUndoAction.
  ///
  /// In de, this message translates to:
  /// **'Import rückgängig machen'**
  String get importUndoAction;

  /// No description provided for @importUndoDialogTitle.
  ///
  /// In de, this message translates to:
  /// **'Import rückgängig machen?'**
  String get importUndoDialogTitle;

  /// No description provided for @importUndoDialogBody.
  ///
  /// In de, this message translates to:
  /// **'Alle noch aktiven Buchungen dieses Imports ({count}) werden gelöscht. Kontostände, Budgets und Auswertungen werden neu berechnet. Das lässt sich nicht wiederherstellen.'**
  String importUndoDialogBody(int count);

  /// No description provided for @importUndoConfirm.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig machen'**
  String get importUndoConfirm;

  /// No description provided for @importUndoSuccess.
  ///
  /// In de, this message translates to:
  /// **'Import rückgängig gemacht'**
  String get importUndoSuccess;

  /// No description provided for @importUndoError.
  ///
  /// In de, this message translates to:
  /// **'Import konnte nicht rückgängig gemacht werden.'**
  String get importUndoError;

  /// No description provided for @importStepTitle.
  ///
  /// In de, this message translates to:
  /// **'Schritt {step} von 5: {title}'**
  String importStepTitle(int step, String title);

  /// No description provided for @importStepFile.
  ///
  /// In de, this message translates to:
  /// **'Datei & Erkennung'**
  String get importStepFile;

  /// No description provided for @importStepAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get importStepAccount;

  /// No description provided for @importStepMapping.
  ///
  /// In de, this message translates to:
  /// **'Zuordnung'**
  String get importStepMapping;

  /// No description provided for @importStepReview.
  ///
  /// In de, this message translates to:
  /// **'Prüfen'**
  String get importStepReview;

  /// No description provided for @importStepResult.
  ///
  /// In de, this message translates to:
  /// **'Import & Ergebnis'**
  String get importStepResult;

  /// No description provided for @importNext.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get importNext;

  /// No description provided for @importAbort.
  ///
  /// In de, this message translates to:
  /// **'Import abbrechen'**
  String get importAbort;

  /// No description provided for @importAbortDialogTitle.
  ///
  /// In de, this message translates to:
  /// **'Import abbrechen?'**
  String get importAbortDialogTitle;

  /// No description provided for @importAbortDialogBody.
  ///
  /// In de, this message translates to:
  /// **'Der Entwurf wird verworfen. Es werden keine Buchungen gespeichert.'**
  String get importAbortDialogBody;

  /// No description provided for @importAbortConfirm.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get importAbortConfirm;

  /// No description provided for @importLoadingFile.
  ///
  /// In de, this message translates to:
  /// **'Datei wird gelesen…'**
  String get importLoadingFile;

  /// No description provided for @importLoadingReference.
  ///
  /// In de, this message translates to:
  /// **'Daten werden geladen…'**
  String get importLoadingReference;

  /// No description provided for @importLoadReferenceError.
  ///
  /// In de, this message translates to:
  /// **'Daten konnten nicht geladen werden.'**
  String get importLoadReferenceError;

  /// No description provided for @importFileNotSelectedTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Datei ausgewählt'**
  String get importFileNotSelectedTitle;

  /// No description provided for @importFileNotSelectedDescription.
  ///
  /// In de, this message translates to:
  /// **'Wähle eine CSV-Datei aus, um sie zu importieren.'**
  String get importFileNotSelectedDescription;

  /// No description provided for @importFileMeta.
  ///
  /// In de, this message translates to:
  /// **'{columns} Spalten · {rows} Zeilen · {encoding} · {delimiter} · {header}'**
  String importFileMeta(
    int columns,
    int rows,
    String encoding,
    String delimiter,
    String header,
  );

  /// No description provided for @importFileHeaderDetected.
  ///
  /// In de, this message translates to:
  /// **'Header Zeile {row}'**
  String importFileHeaderDetected(int row);

  /// No description provided for @importFileHeaderSuggested.
  ///
  /// In de, this message translates to:
  /// **'Kopfzeile vorgeschlagen – bitte prüfen.'**
  String get importFileHeaderSuggested;

  /// No description provided for @importFileDuplicateWarning.
  ///
  /// In de, this message translates to:
  /// **'Diese Datei wurde am {date} bereits importiert.'**
  String importFileDuplicateWarning(String date);

  /// No description provided for @importFileTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist größer als 20 MB und kann nicht importiert werden.'**
  String get importFileTooLarge;

  /// No description provided for @importTooManyRows.
  ///
  /// In de, this message translates to:
  /// **'Die Datei enthält mehr als 50.000 Datenzeilen und wird nicht importiert.'**
  String get importTooManyRows;

  /// No description provided for @importAdvanced.
  ///
  /// In de, this message translates to:
  /// **'Erweitert'**
  String get importAdvanced;

  /// No description provided for @importAdvancedHide.
  ///
  /// In de, this message translates to:
  /// **'Weniger'**
  String get importAdvancedHide;

  /// No description provided for @importHeaderDropdownLabel.
  ///
  /// In de, this message translates to:
  /// **'Kopfzeile'**
  String get importHeaderDropdownLabel;

  /// No description provided for @importNoHeaderOption.
  ///
  /// In de, this message translates to:
  /// **'Keine Kopfzeile'**
  String get importNoHeaderOption;

  /// No description provided for @importDateFormatAuto.
  ///
  /// In de, this message translates to:
  /// **'Automatisch'**
  String get importDateFormatAuto;

  /// No description provided for @importFormatDetectedAuto.
  ///
  /// In de, this message translates to:
  /// **'automatisch'**
  String get importFormatDetectedAuto;

  /// No description provided for @importFormatDetectedAmbiguous.
  ///
  /// In de, this message translates to:
  /// **'mehrdeutig'**
  String get importFormatDetectedAmbiguous;

  /// No description provided for @importRawPreviewTitle.
  ///
  /// In de, this message translates to:
  /// **'Rohvorschau'**
  String get importRawPreviewTitle;

  /// No description provided for @importColumnLabel.
  ///
  /// In de, this message translates to:
  /// **'Spalte {index}'**
  String importColumnLabel(int index);

  /// No description provided for @importLineLabel.
  ///
  /// In de, this message translates to:
  /// **'Zeile'**
  String get importLineLabel;

  /// No description provided for @importPreviewTitle.
  ///
  /// In de, this message translates to:
  /// **'Vorschau der ersten 10 Zeilen'**
  String get importPreviewTitle;

  /// No description provided for @importPreviewDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get importPreviewDate;

  /// No description provided for @importPreviewAmount.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get importPreviewAmount;

  /// No description provided for @importPreviewType.
  ///
  /// In de, this message translates to:
  /// **'Typ'**
  String get importPreviewType;

  /// No description provided for @importPreviewTitleColumn.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung'**
  String get importPreviewTitleColumn;

  /// No description provided for @importPreviewPayee.
  ///
  /// In de, this message translates to:
  /// **'Empfänger'**
  String get importPreviewPayee;

  /// No description provided for @importPreviewCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get importPreviewCategory;

  /// No description provided for @importPreviewError.
  ///
  /// In de, this message translates to:
  /// **'Nicht interpretierbar'**
  String get importPreviewError;

  /// No description provided for @importAccountSelectTitle.
  ///
  /// In de, this message translates to:
  /// **'Zielkonto wählen'**
  String get importAccountSelectTitle;

  /// No description provided for @importAccountRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte wähle ein Konto.'**
  String get importAccountRequired;

  /// No description provided for @importNoActiveAccountsTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine aktiven Konten'**
  String get importNoActiveAccountsTitle;

  /// No description provided for @importNoActiveAccountsDescription.
  ///
  /// In de, this message translates to:
  /// **'Lege ein Konto an oder stelle ein archiviertes Konto wieder her.'**
  String get importNoActiveAccountsDescription;

  /// No description provided for @importCreateAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto anlegen'**
  String get importCreateAccount;

  /// No description provided for @importDetectedIbanLabel.
  ///
  /// In de, this message translates to:
  /// **'Erkannte eigene IBAN'**
  String get importDetectedIbanLabel;

  /// No description provided for @importNoDetectedIban.
  ///
  /// In de, this message translates to:
  /// **'Keine eigene IBAN in der Datei erkannt.'**
  String get importNoDetectedIban;

  /// No description provided for @importSaveAccountIban.
  ///
  /// In de, this message translates to:
  /// **'IBAN am Konto speichern'**
  String get importSaveAccountIban;

  /// No description provided for @importTemplateApplied.
  ///
  /// In de, this message translates to:
  /// **'Zuordnung angewendet ({count} Spalten). Alle Felder bleiben änderbar.'**
  String importTemplateApplied(int count);

  /// No description provided for @importTemplatePrefixApplied.
  ///
  /// In de, this message translates to:
  /// **'Präfix-Zuordnung angewendet ({count} Spalten). Angehängte Spalten bleiben ungemappt.'**
  String importTemplatePrefixApplied(int count);

  /// No description provided for @importTemplateWillUpdate.
  ///
  /// In de, this message translates to:
  /// **'Zuordnung wird beim Import aktualisiert ({count} Spalten).'**
  String importTemplateWillUpdate(int count);

  /// No description provided for @importTemplateWillCreate.
  ///
  /// In de, this message translates to:
  /// **'Neue Zuordnung wird beim Import für {count} Spalten gespeichert; die kürzere Zuordnung bleibt erhalten.'**
  String importTemplateWillCreate(int count);

  /// No description provided for @importMappingDateLabel.
  ///
  /// In de, this message translates to:
  /// **'Datum (Buchungstag)'**
  String get importMappingDateLabel;

  /// No description provided for @importMappingValueDateLabel.
  ///
  /// In de, this message translates to:
  /// **'Wertstellung (Fallback)'**
  String get importMappingValueDateLabel;

  /// No description provided for @importMappingAmountLabel.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get importMappingAmountLabel;

  /// No description provided for @importMappingDebitLabel.
  ///
  /// In de, this message translates to:
  /// **'Soll (Ausgabe)'**
  String get importMappingDebitLabel;

  /// No description provided for @importMappingCreditLabel.
  ///
  /// In de, this message translates to:
  /// **'Haben (Einnahme)'**
  String get importMappingCreditLabel;

  /// No description provided for @importMappingAdditionalAmountLabel.
  ///
  /// In de, this message translates to:
  /// **'Zusatzbetrag'**
  String get importMappingAdditionalAmountLabel;

  /// No description provided for @importMappingTitleColumnLabel.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung'**
  String get importMappingTitleColumnLabel;

  /// No description provided for @importMappingPayeeColumnLabel.
  ///
  /// In de, this message translates to:
  /// **'Empfänger'**
  String get importMappingPayeeColumnLabel;

  /// No description provided for @importMappingNoteLabel.
  ///
  /// In de, this message translates to:
  /// **'Notiz'**
  String get importMappingNoteLabel;

  /// No description provided for @importMappingCategoryLabel.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get importMappingCategoryLabel;

  /// No description provided for @importMappingCurrencyLabel.
  ///
  /// In de, this message translates to:
  /// **'Währung'**
  String get importMappingCurrencyLabel;

  /// No description provided for @importMappingStatusLabel.
  ///
  /// In de, this message translates to:
  /// **'Status'**
  String get importMappingStatusLabel;

  /// No description provided for @importMappingDirectionLabel.
  ///
  /// In de, this message translates to:
  /// **'Richtung'**
  String get importMappingDirectionLabel;

  /// No description provided for @importMappingOwnIbanLabel.
  ///
  /// In de, this message translates to:
  /// **'Eigene IBAN'**
  String get importMappingOwnIbanLabel;

  /// No description provided for @importMappingCounterIbanLabel.
  ///
  /// In de, this message translates to:
  /// **'Gegen-IBAN'**
  String get importMappingCounterIbanLabel;

  /// No description provided for @importMappingNone.
  ///
  /// In de, this message translates to:
  /// **'Nicht zugeordnet'**
  String get importMappingNone;

  /// No description provided for @importMappingTitleDirectional.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung je Richtung'**
  String get importMappingTitleDirectional;

  /// No description provided for @importMappingPayeeDirectional.
  ///
  /// In de, this message translates to:
  /// **'Empfänger je Richtung'**
  String get importMappingPayeeDirectional;

  /// No description provided for @importMappingIncomeLabel.
  ///
  /// In de, this message translates to:
  /// **'Eingang'**
  String get importMappingIncomeLabel;

  /// No description provided for @importMappingExpenseLabel.
  ///
  /// In de, this message translates to:
  /// **'Ausgang'**
  String get importMappingExpenseLabel;

  /// No description provided for @importMappingFallbackLabel.
  ///
  /// In de, this message translates to:
  /// **'Fallback'**
  String get importMappingFallbackLabel;

  /// No description provided for @importMappingFallbackCategory.
  ///
  /// In de, this message translates to:
  /// **'Fallback-Kategorie'**
  String get importMappingFallbackCategory;

  /// No description provided for @importMappingInvertSign.
  ///
  /// In de, this message translates to:
  /// **'Vorzeichen umkehren'**
  String get importMappingInvertSign;

  /// No description provided for @importMappingOptions.
  ///
  /// In de, this message translates to:
  /// **'Optionen'**
  String get importMappingOptions;

  /// No description provided for @importMappingPreviewLoadError.
  ///
  /// In de, this message translates to:
  /// **'Vorschau konnte nicht erstellt werden.'**
  String get importMappingPreviewLoadError;

  /// No description provided for @importMappingBlocked.
  ///
  /// In de, this message translates to:
  /// **'Zuordnung unvollständig'**
  String get importMappingBlocked;

  /// No description provided for @importMappingRequiredHint.
  ///
  /// In de, this message translates to:
  /// **'Ordne mindestens Datum, Betrag und eine Bezeichnungsquelle zu.'**
  String get importMappingRequiredHint;

  /// No description provided for @importMappingHashWarning.
  ///
  /// In de, this message translates to:
  /// **'Geänderte Zuordnung: Der Text-Hash ändert sich, frühere Importe werden dadurch möglicherweise nicht mehr als Duplikate erkannt.'**
  String get importMappingHashWarning;

  /// No description provided for @importStoragePreflightError.
  ///
  /// In de, this message translates to:
  /// **'Speicher voll – nicht genug Platz für den Import. Gib Gerätespeicher frei und versuche es erneut.'**
  String get importStoragePreflightError;

  /// No description provided for @importReviewLoading.
  ///
  /// In de, this message translates to:
  /// **'Zeilen werden geprüft…'**
  String get importReviewLoading;

  /// No description provided for @importReviewProgress.
  ///
  /// In de, this message translates to:
  /// **'{processed} von {total}'**
  String importReviewProgress(int processed, int total);

  /// No description provided for @importReviewLoadError.
  ///
  /// In de, this message translates to:
  /// **'Prüfung fehlgeschlagen.'**
  String get importReviewLoadError;

  /// No description provided for @importReviewRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut prüfen'**
  String get importReviewRetry;

  /// No description provided for @importReviewSummaryTitle.
  ///
  /// In de, this message translates to:
  /// **'Zusammenfassung'**
  String get importReviewSummaryTitle;

  /// No description provided for @importFilterAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get importFilterAll;

  /// No description provided for @importFilterValid.
  ///
  /// In de, this message translates to:
  /// **'Gültig'**
  String get importFilterValid;

  /// No description provided for @importFilterDuplicate.
  ///
  /// In de, this message translates to:
  /// **'Duplikate'**
  String get importFilterDuplicate;

  /// No description provided for @importFilterWarning.
  ///
  /// In de, this message translates to:
  /// **'Warnungen'**
  String get importFilterWarning;

  /// No description provided for @importFilterError.
  ///
  /// In de, this message translates to:
  /// **'Fehler'**
  String get importFilterError;

  /// No description provided for @importFilterSkipped.
  ///
  /// In de, this message translates to:
  /// **'Übersprungen'**
  String get importFilterSkipped;

  /// No description provided for @importNoRowsForFilter.
  ///
  /// In de, this message translates to:
  /// **'Keine Zeilen in dieser Ansicht.'**
  String get importNoRowsForFilter;

  /// No description provided for @importBackToMapping.
  ///
  /// In de, this message translates to:
  /// **'Zurück zur Zuordnung'**
  String get importBackToMapping;

  /// No description provided for @importImportButton.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Buchungen importieren} =1{1 Buchung importieren} other{{count} Buchungen importieren}}'**
  String importImportButton(int count);

  /// No description provided for @importNoImportableRows.
  ///
  /// In de, this message translates to:
  /// **'Keine importierbaren Zeilen'**
  String get importNoImportableRows;

  /// No description provided for @importCommitPhase.
  ///
  /// In de, this message translates to:
  /// **'Buchungen werden importiert…'**
  String get importCommitPhase;

  /// No description provided for @importCommitProgress.
  ///
  /// In de, this message translates to:
  /// **'{processed} von {total} Zeilen importiert'**
  String importCommitProgress(int processed, int total);

  /// No description provided for @importCommitFailedTitle.
  ///
  /// In de, this message translates to:
  /// **'Import fehlgeschlagen – keine Buchungen gespeichert'**
  String get importCommitFailedTitle;

  /// No description provided for @importToHistory.
  ///
  /// In de, this message translates to:
  /// **'Zum Importverlauf'**
  String get importToHistory;

  /// No description provided for @importResultTitle.
  ///
  /// In de, this message translates to:
  /// **'Import abgeschlossen'**
  String get importResultTitle;

  /// No description provided for @importResultSummaryTitle.
  ///
  /// In de, this message translates to:
  /// **'Ergebnis'**
  String get importResultSummaryTitle;

  /// No description provided for @importResultDuplicates.
  ///
  /// In de, this message translates to:
  /// **'Duplikate übersprungen'**
  String get importResultDuplicates;

  /// No description provided for @importResultSkippedDetail.
  ///
  /// In de, this message translates to:
  /// **'Übersprungen (vorgemerkt/Nicht-EUR/Umbuchung/0 €)'**
  String get importResultSkippedDetail;

  /// No description provided for @importOpenDetails.
  ///
  /// In de, this message translates to:
  /// **'Importdetails'**
  String get importOpenDetails;

  /// No description provided for @importFinish.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get importFinish;

  /// No description provided for @importUndoneResult.
  ///
  /// In de, this message translates to:
  /// **'Import rückgängig gemacht'**
  String get importUndoneResult;

  /// No description provided for @importCategoryEdit.
  ///
  /// In de, this message translates to:
  /// **'Kategorie ändern'**
  String get importCategoryEdit;

  /// No description provided for @importCategorySheetTitle.
  ///
  /// In de, this message translates to:
  /// **'Kategorie korrigieren'**
  String get importCategorySheetTitle;

  /// No description provided for @importApplyCategoryToAll.
  ///
  /// In de, this message translates to:
  /// **'Für alle Zeilen mit diesem Empfänger übernehmen'**
  String get importApplyCategoryToAll;

  /// No description provided for @importRowLine.
  ///
  /// In de, this message translates to:
  /// **'Zeile {number}'**
  String importRowLine(int number);

  /// No description provided for @importFileHasHeader.
  ///
  /// In de, this message translates to:
  /// **'Header Zeile {row}'**
  String importFileHasHeader(int row);

  /// No description provided for @backupCreateTitle.
  ///
  /// In de, this message translates to:
  /// **'Backup erstellen'**
  String get backupCreateTitle;

  /// No description provided for @backupPassphraseLabel.
  ///
  /// In de, this message translates to:
  /// **'Passphrase'**
  String get backupPassphraseLabel;

  /// No description provided for @backupPassphraseConfirmLabel.
  ///
  /// In de, this message translates to:
  /// **'Passphrase bestätigen'**
  String get backupPassphraseConfirmLabel;

  /// No description provided for @backupShowPassphrase.
  ///
  /// In de, this message translates to:
  /// **'Passphrase anzeigen'**
  String get backupShowPassphrase;

  /// No description provided for @backupHidePassphrase.
  ///
  /// In de, this message translates to:
  /// **'Passphrase ausblenden'**
  String get backupHidePassphrase;

  /// No description provided for @backupShowConfirmation.
  ///
  /// In de, this message translates to:
  /// **'Bestätigung anzeigen'**
  String get backupShowConfirmation;

  /// No description provided for @backupHideConfirmation.
  ///
  /// In de, this message translates to:
  /// **'Bestätigung ausblenden'**
  String get backupHideConfirmation;

  /// No description provided for @backupPassphraseHint.
  ///
  /// In de, this message translates to:
  /// **'Mindestens 12 Zeichen. Leerzeichen am Anfang und Ende zählen mit.'**
  String get backupPassphraseHint;

  /// No description provided for @backupPassphraseRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib eine Passphrase ein.'**
  String get backupPassphraseRequired;

  /// No description provided for @backupPassphraseTooShort.
  ///
  /// In de, this message translates to:
  /// **'Die Passphrase muss mindestens 12 Zeichen lang sein.'**
  String get backupPassphraseTooShort;

  /// No description provided for @backupPassphraseTooLong.
  ///
  /// In de, this message translates to:
  /// **'Die Passphrase darf höchstens 1024 UTF-8-Bytes lang sein.'**
  String get backupPassphraseTooLong;

  /// No description provided for @backupPassphraseCommon.
  ///
  /// In de, this message translates to:
  /// **'Diese Passphrase ist zu häufig und nicht sicher genug.'**
  String get backupPassphraseCommon;

  /// No description provided for @backupPassphraseWeak.
  ///
  /// In de, this message translates to:
  /// **'Diese Passphrase ist zu schwach. Verwende mehr Wörter oder Zeichen.'**
  String get backupPassphraseWeak;

  /// No description provided for @backupPassphraseMismatch.
  ///
  /// In de, this message translates to:
  /// **'Die Passphrasen stimmen nicht überein.'**
  String get backupPassphraseMismatch;

  /// No description provided for @backupPassphraseStrengthLabel.
  ///
  /// In de, this message translates to:
  /// **'Passphrase-Stärke'**
  String get backupPassphraseStrengthLabel;

  /// No description provided for @backupPassphraseStrengthChecking.
  ///
  /// In de, this message translates to:
  /// **'Stärke wird geprüft…'**
  String get backupPassphraseStrengthChecking;

  /// No description provided for @backupPassphraseStrengthFair.
  ///
  /// In de, this message translates to:
  /// **'Mittlere Stärke – besser eine längere oder zufälligere Passphrase verwenden.'**
  String get backupPassphraseStrengthFair;

  /// No description provided for @backupPassphraseStrengthStrong.
  ///
  /// In de, this message translates to:
  /// **'Starke Passphrase'**
  String get backupPassphraseStrengthStrong;

  /// No description provided for @backupPassphraseRecoveryHint.
  ///
  /// In de, this message translates to:
  /// **'Die Passphrase wird nicht gespeichert und kann nicht wiederhergestellt werden. Ohne sie ist keine Wiederherstellung möglich.'**
  String get backupPassphraseRecoveryHint;

  /// No description provided for @backupPassphrasePinHint.
  ///
  /// In de, this message translates to:
  /// **'Verwende nicht deine Geräte-PIN.'**
  String get backupPassphrasePinHint;

  /// No description provided for @backupIncludeDeletedHint.
  ///
  /// In de, this message translates to:
  /// **'Das Backup enthält auch gelöschte Einträge und ist verschlüsselt.'**
  String get backupIncludeDeletedHint;

  /// No description provided for @backupGeneratePassphrase.
  ///
  /// In de, this message translates to:
  /// **'Passphrase generieren'**
  String get backupGeneratePassphrase;

  /// No description provided for @backupGeneratedPassphraseTitle.
  ///
  /// In de, this message translates to:
  /// **'Generierte Passphrase'**
  String get backupGeneratedPassphraseTitle;

  /// No description provided for @backupGeneratedPassphraseHint.
  ///
  /// In de, this message translates to:
  /// **'Wird nur jetzt angezeigt. Sichere sie, bevor du fortfährst.'**
  String get backupGeneratedPassphraseHint;

  /// No description provided for @backupConfirmSaved.
  ///
  /// In de, this message translates to:
  /// **'Ich habe die Passphrase gesichert – ohne sie ist keine Wiederherstellung möglich'**
  String get backupConfirmSaved;

  /// No description provided for @backupShare.
  ///
  /// In de, this message translates to:
  /// **'Teilen'**
  String get backupShare;

  /// No description provided for @backupSaveToFile.
  ///
  /// In de, this message translates to:
  /// **'In Datei speichern'**
  String get backupSaveToFile;

  /// No description provided for @backupShareTitle.
  ///
  /// In de, this message translates to:
  /// **'Saldovo Backup'**
  String get backupShareTitle;

  /// No description provided for @backupPhaseEncrypting.
  ///
  /// In de, this message translates to:
  /// **'Verschlüsseln…'**
  String get backupPhaseEncrypting;

  /// No description provided for @backupPhasePreparingFile.
  ///
  /// In de, this message translates to:
  /// **'Datei vorbereiten…'**
  String get backupPhasePreparingFile;

  /// No description provided for @backupExportProgressLabel.
  ///
  /// In de, this message translates to:
  /// **'Backup wird erstellt'**
  String get backupExportProgressLabel;

  /// No description provided for @backupCancelExport.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get backupCancelExport;

  /// No description provided for @backupSuccessTitle.
  ///
  /// In de, this message translates to:
  /// **'Backup erstellt'**
  String get backupSuccessTitle;

  /// No description provided for @backupSuccessLastBackup.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt gesichert am {date}'**
  String backupSuccessLastBackup(String date);

  /// No description provided for @backupSuccessFileName.
  ///
  /// In de, this message translates to:
  /// **'Datei: {fileName}'**
  String backupSuccessFileName(String fileName);

  /// No description provided for @backupDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get backupDone;

  /// No description provided for @onboardingRestoreBackup.
  ///
  /// In de, this message translates to:
  /// **'Aus Backup wiederherstellen'**
  String get onboardingRestoreBackup;

  /// No description provided for @restoreTitle.
  ///
  /// In de, this message translates to:
  /// **'Backup wiederherstellen'**
  String get restoreTitle;

  /// No description provided for @restoreIntroDescription.
  ///
  /// In de, this message translates to:
  /// **'Wähle eine verschlüsselte .saldovo-Backup-Datei von diesem Gerät oder einem anderen Gerät aus.'**
  String get restoreIntroDescription;

  /// No description provided for @restoreChooseFile.
  ///
  /// In de, this message translates to:
  /// **'Backup-Datei auswählen'**
  String get restoreChooseFile;

  /// No description provided for @restoreChooseOtherFile.
  ///
  /// In de, this message translates to:
  /// **'Andere Datei wählen'**
  String get restoreChooseOtherFile;

  /// No description provided for @restorePreviewHeading.
  ///
  /// In de, this message translates to:
  /// **'Dateiinformationen'**
  String get restorePreviewHeading;

  /// No description provided for @restoreBackupDateLabel.
  ///
  /// In de, this message translates to:
  /// **'Backup-Datum'**
  String get restoreBackupDateLabel;

  /// No description provided for @restoreAppVersionLabel.
  ///
  /// In de, this message translates to:
  /// **'App-Version'**
  String get restoreAppVersionLabel;

  /// No description provided for @restoreBuildLabel.
  ///
  /// In de, this message translates to:
  /// **'Build'**
  String get restoreBuildLabel;

  /// No description provided for @restoreSchemaVersionLabel.
  ///
  /// In de, this message translates to:
  /// **'Schema-Version'**
  String get restoreSchemaVersionLabel;

  /// No description provided for @restoreFormatVersionLabel.
  ///
  /// In de, this message translates to:
  /// **'Formatversion'**
  String get restoreFormatVersionLabel;

  /// No description provided for @restoreKdfProfileLabel.
  ///
  /// In de, this message translates to:
  /// **'KDF-Profil'**
  String get restoreKdfProfileLabel;

  /// No description provided for @restoreKdfProfileValue.
  ///
  /// In de, this message translates to:
  /// **'Argon2id · {label} · {memoryKiB} KiB · {iterations} Durchläufe · Parallelität {parallelism}'**
  String restoreKdfProfileValue(
    String label,
    int memoryKiB,
    int iterations,
    int parallelism,
  );

  /// No description provided for @restoreContinue.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get restoreContinue;

  /// No description provided for @restorePassphraseHeading.
  ///
  /// In de, this message translates to:
  /// **'Passphrase eingeben'**
  String get restorePassphraseHeading;

  /// No description provided for @restorePassphraseHint.
  ///
  /// In de, this message translates to:
  /// **'Die Passphrase wird nur zur Entschlüsselung verwendet und nicht gespeichert.'**
  String get restorePassphraseHint;

  /// No description provided for @restoreVerifyAction.
  ///
  /// In de, this message translates to:
  /// **'Backup prüfen'**
  String get restoreVerifyAction;

  /// No description provided for @restorePhaseDecrypting.
  ///
  /// In de, this message translates to:
  /// **'Backup wird geprüft…'**
  String get restorePhaseDecrypting;

  /// No description provided for @restorePhaseStaging.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellung wird vorbereitet…'**
  String get restorePhaseStaging;

  /// No description provided for @restorePhaseSwapping.
  ///
  /// In de, this message translates to:
  /// **'Daten werden ersetzt…'**
  String get restorePhaseSwapping;

  /// No description provided for @restorePhaseVerifying.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellung wird überprüft…'**
  String get restorePhaseVerifying;

  /// No description provided for @restorePhaseFinishing.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellung wird abgeschlossen…'**
  String get restorePhaseFinishing;

  /// No description provided for @restoreCancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get restoreCancel;

  /// No description provided for @restoreBackoff.
  ///
  /// In de, this message translates to:
  /// **'Bitte warte {seconds} s vor dem nächsten Versuch.'**
  String restoreBackoff(int seconds);

  /// No description provided for @restoreConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten ersetzen?'**
  String get restoreConfirmTitle;

  /// No description provided for @restoreConfirmDescription.
  ///
  /// In de, this message translates to:
  /// **'Die Inhalte dieses Backups ersetzen alle lokalen Saldovo-Daten. Das lässt sich nicht rückgängig machen.'**
  String get restoreConfirmDescription;

  /// No description provided for @restoreConfirmWarning.
  ///
  /// In de, this message translates to:
  /// **'Enthält alle Saldovo-Daten aus diesem Backup'**
  String get restoreConfirmWarning;

  /// No description provided for @restoreConfirmDeletedHint.
  ///
  /// In de, this message translates to:
  /// **'Auch gelöschte Einträge aus dem Backup werden wiederhergestellt.'**
  String get restoreConfirmDeletedHint;

  /// No description provided for @restoreConfirmCountsHeading.
  ///
  /// In de, this message translates to:
  /// **'Enthaltene Daten'**
  String get restoreConfirmCountsHeading;

  /// No description provided for @restoreCountAccounts.
  ///
  /// In de, this message translates to:
  /// **'Konten'**
  String get restoreCountAccounts;

  /// No description provided for @restoreCountCategories.
  ///
  /// In de, this message translates to:
  /// **'Kategorien'**
  String get restoreCountCategories;

  /// No description provided for @restoreCountTransactions.
  ///
  /// In de, this message translates to:
  /// **'Buchungen'**
  String get restoreCountTransactions;

  /// No description provided for @restoreCountBudgets.
  ///
  /// In de, this message translates to:
  /// **'Budgets'**
  String get restoreCountBudgets;

  /// No description provided for @restoreCountRecurringRules.
  ///
  /// In de, this message translates to:
  /// **'Regeln'**
  String get restoreCountRecurringRules;

  /// No description provided for @restoreCountImportBatches.
  ///
  /// In de, this message translates to:
  /// **'Importe'**
  String get restoreCountImportBatches;

  /// No description provided for @restoreReplaceAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten ersetzen'**
  String get restoreReplaceAll;

  /// No description provided for @restoreCreateBackupFirst.
  ///
  /// In de, this message translates to:
  /// **'Vorher Backup erstellen'**
  String get restoreCreateBackupFirst;

  /// No description provided for @restoreSuccessTitle.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellung abgeschlossen'**
  String get restoreSuccessTitle;

  /// No description provided for @restoreSuccessDescription.
  ///
  /// In de, this message translates to:
  /// **'Die Daten aus dem Backup wurden wiederhergestellt.'**
  String get restoreSuccessDescription;

  /// No description provided for @restoreStorageFull.
  ///
  /// In de, this message translates to:
  /// **'Nicht genügend Speicherplatz für die Wiederherstellung. Gib Gerätespeicher frei und versuche es erneut.'**
  String get restoreStorageFull;

  /// No description provided for @restoreFileReadError.
  ///
  /// In de, this message translates to:
  /// **'Die Backup-Datei konnte nicht gelesen werden.'**
  String get restoreFileReadError;

  /// No description provided for @restoreEmergencyTitle.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellung konnte nicht zurückgerollt werden'**
  String get restoreEmergencyTitle;

  /// No description provided for @restoreEmergencyDescription.
  ///
  /// In de, this message translates to:
  /// **'Die vorherigen Daten konnten nicht automatisch wiederhergestellt werden. Versuche die Wiederholung oder starte die App neu.'**
  String get restoreEmergencyDescription;

  /// No description provided for @restoreRestartApp.
  ///
  /// In de, this message translates to:
  /// **'App neu starten'**
  String get restoreRestartApp;

  /// No description provided for @restoreSwapBlocking.
  ///
  /// In de, this message translates to:
  /// **'Der Austausch läuft und kann nicht abgebrochen werden.'**
  String get restoreSwapBlocking;

  /// No description provided for @dataResetTitle.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten löschen'**
  String get dataResetTitle;

  /// No description provided for @dataResetAuthRequired.
  ///
  /// In de, this message translates to:
  /// **'Zum Fortfahren ist deine Geräte-Authentifizierung erforderlich.'**
  String get dataResetAuthRequired;

  /// No description provided for @dataResetAuthenticate.
  ///
  /// In de, this message translates to:
  /// **'Authentifizieren'**
  String get dataResetAuthenticate;

  /// No description provided for @dataResetAuthReason.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten löschen bestätigen'**
  String get dataResetAuthReason;

  /// No description provided for @dataResetWarningTitle.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten löschen?'**
  String get dataResetWarningTitle;

  /// No description provided for @dataResetWarningIntro.
  ///
  /// In de, this message translates to:
  /// **'Diese Aktion löscht alle lokalen Saldovo-Daten dauerhaft und setzt die App auf den ersten Start zurück.'**
  String get dataResetWarningIntro;

  /// No description provided for @dataResetConsequenceData.
  ///
  /// In de, this message translates to:
  /// **'Alle Konten, Kategorien, Buchungen (auch gelöschte), Budgets, wiederkehrenden Buchungen sowie Import-Verlauf und Zuordnungen werden gelöscht.'**
  String get dataResetConsequenceData;

  /// No description provided for @dataResetConsequenceSettings.
  ///
  /// In de, this message translates to:
  /// **'Alle Einstellungen, die App-Sperre, der letzte Backup-Zeitpunkt, Diagnose-Logs und Cache-Backups werden gelöscht.'**
  String get dataResetConsequenceSettings;

  /// No description provided for @dataResetConsequenceRestart.
  ///
  /// In de, this message translates to:
  /// **'Danach startet das Onboarding erneut. Ohne vorher gesichertes Backup lassen sich die Daten nicht wiederherstellen.'**
  String get dataResetConsequenceRestart;

  /// No description provided for @dataResetCreateBackupFirst.
  ///
  /// In de, this message translates to:
  /// **'Vorher Backup erstellen'**
  String get dataResetCreateBackupFirst;

  /// No description provided for @dataResetConfirmCheckbox.
  ///
  /// In de, this message translates to:
  /// **'Ich verstehe, dass alle lokalen Daten unwiderruflich gelöscht werden.'**
  String get dataResetConfirmCheckbox;

  /// No description provided for @dataResetConfirmAction.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten löschen'**
  String get dataResetConfirmAction;

  /// No description provided for @dataResetProgressPhase.
  ///
  /// In de, this message translates to:
  /// **'Daten werden gelöscht…'**
  String get dataResetProgressPhase;

  /// No description provided for @dataResetFailureTitle.
  ///
  /// In de, this message translates to:
  /// **'Löschen konnte nicht abgeschlossen werden'**
  String get dataResetFailureTitle;

  /// No description provided for @dataResetFailureDescription.
  ///
  /// In de, this message translates to:
  /// **'Der Vorgang wurde unterbrochen. Die App bleibt gesperrt, bis alle Daten gelöscht und neu vorbereitet sind. Versuche es erneut; der Vorgang ist wiederholbar.'**
  String get dataResetFailureDescription;

  /// No description provided for @errorValidation.
  ///
  /// In de, this message translates to:
  /// **'Die Eingabe ist ungültig. Bitte prüfe deine Angaben.'**
  String get errorValidation;

  /// No description provided for @errorNotFound.
  ///
  /// In de, this message translates to:
  /// **'Der Eintrag wurde nicht gefunden. Bitte kehre zurück und versuche es erneut.'**
  String get errorNotFound;

  /// No description provided for @errorCrypto.
  ///
  /// In de, this message translates to:
  /// **'Die Daten konnten nicht entschlüsselt werden. Prüfe die Passphrase und versuche es erneut.'**
  String get errorCrypto;

  /// No description provided for @errorCryptoWrongPassphrase.
  ///
  /// In de, this message translates to:
  /// **'Passphrase falsch oder Datei beschädigt.'**
  String get errorCryptoWrongPassphrase;

  /// No description provided for @errorCryptoUnsupportedVersion.
  ///
  /// In de, this message translates to:
  /// **'Bitte aktualisiere Saldovo, um diese Daten zu öffnen.'**
  String get errorCryptoUnsupportedVersion;

  /// No description provided for @errorCryptoUnsupported.
  ///
  /// In de, this message translates to:
  /// **'Dieses Backup-Format wird nicht unterstützt.'**
  String get errorCryptoUnsupported;

  /// No description provided for @errorCryptoInvalidParameters.
  ///
  /// In de, this message translates to:
  /// **'Die Backup-Datei ist ungültig.'**
  String get errorCryptoInvalidParameters;

  /// No description provided for @errorCryptoFileTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Backup-Datei ist zu groß.'**
  String get errorCryptoFileTooLarge;

  /// No description provided for @errorCryptoCorrupt.
  ///
  /// In de, this message translates to:
  /// **'Die Backup-Datei ist beschädigt.'**
  String get errorCryptoCorrupt;

  /// No description provided for @errorImport.
  ///
  /// In de, this message translates to:
  /// **'Der Import konnte nicht abgeschlossen werden. Es wurden keine Buchungen gespeichert. Bitte versuche es erneut.'**
  String get errorImport;

  /// No description provided for @errorStorage.
  ///
  /// In de, this message translates to:
  /// **'Die Daten konnten nicht gespeichert werden. Es wurden keine Änderungen übernommen. Bitte versuche es erneut.'**
  String get errorStorage;

  /// No description provided for @errorStorageCorrupt.
  ///
  /// In de, this message translates to:
  /// **'Die gespeicherten Daten konnten nicht gelesen werden. Bitte versuche es erneut.'**
  String get errorStorageCorrupt;

  /// No description provided for @errorStorageRead.
  ///
  /// In de, this message translates to:
  /// **'Die Daten konnten nicht gelesen werden. Bitte versuche es erneut.'**
  String get errorStorageRead;

  /// No description provided for @errorStorageFull.
  ///
  /// In de, this message translates to:
  /// **'Speicher voll – nichts wurde gespeichert. Gib Gerätespeicher frei und versuche es erneut.'**
  String get errorStorageFull;

  /// No description provided for @errorUnexpected.
  ///
  /// In de, this message translates to:
  /// **'Etwas ist schiefgelaufen. Bitte versuche es erneut.'**
  String get errorUnexpected;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

import '../../../core/l10n/l10n.dart';

/// Destinations reachable from the More hub.
///
/// Each entry belongs to a later feature ticket; until that ticket lands it
/// routes to a safe placeholder screen (never a dead end).
enum MoreEntry {
  accounts,
  categories,
  budgets,
  recurring,
  appLock,
  createBackup,
  restoreBackup,
  csvImport,
  deleteAllData,
  appearance,
  openSource,
  privacy,
  diagnostics,
}

extension MoreEntryLabels on MoreEntry {
  String title(AppLocalizations l10n) {
    return switch (this) {
      MoreEntry.accounts => l10n.moreAccounts,
      MoreEntry.categories => l10n.moreCategories,
      MoreEntry.budgets => l10n.moreBudgets,
      MoreEntry.recurring => l10n.moreRecurring,
      MoreEntry.appLock => l10n.moreAppLock,
      MoreEntry.createBackup => l10n.moreCreateBackup,
      MoreEntry.restoreBackup => l10n.moreRestoreBackup,
      MoreEntry.csvImport => l10n.moreCsvImport,
      MoreEntry.deleteAllData => l10n.moreDeleteAllData,
      MoreEntry.appearance => l10n.moreAppearance,
      MoreEntry.openSource => l10n.moreOpenSource,
      MoreEntry.privacy => l10n.morePrivacy,
      MoreEntry.diagnostics => l10n.moreDiagnostics,
    };
  }
}

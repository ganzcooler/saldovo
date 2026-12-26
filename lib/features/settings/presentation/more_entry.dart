import 'package:material_ui/material_ui.dart';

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

extension MoreEntryPresentation on MoreEntry {
  IconData get icon {
    return switch (this) {
      MoreEntry.accounts => Icons.account_balance_outlined,
      MoreEntry.categories => Icons.sell_outlined,
      MoreEntry.budgets => Icons.savings_outlined,
      MoreEntry.recurring => Icons.repeat,
      MoreEntry.appLock => Icons.lock_outline,
      MoreEntry.createBackup => Icons.download_outlined,
      MoreEntry.restoreBackup => Icons.upload_outlined,
      MoreEntry.csvImport => Icons.list_alt_outlined,
      MoreEntry.deleteAllData => Icons.delete_outline,
      MoreEntry.appearance => Icons.palette_outlined,
      MoreEntry.openSource => Icons.article_outlined,
      MoreEntry.privacy => Icons.privacy_tip_outlined,
      MoreEntry.diagnostics => Icons.bug_report_outlined,
    };
  }

  bool get danger => this == MoreEntry.deleteAllData;

  String? detail(AppLocalizations l10n) {
    return switch (this) {
      MoreEntry.appLock => l10n.moreAppLockDetail,
      MoreEntry.appearance => l10n.moreAppearanceDetail,
      _ => null,
    };
  }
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

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/undo_countdown.dart';
import '../data/transaction_repository_provider.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import 'ledger_refresh.dart';
import 'transaction_detail_sheet.dart';

void showTransactionSavedSnackbar(BuildContext context) {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(context.l10n.transactionsSavedMessage),
        duration: const Duration(seconds: 2),
      ),
    );
}

/// Shows the 5-second undo snackbar for a soft-deleted booking.
///
/// A second delete replaces this snackbar and therefore the last undo chance.
void showTransactionDeletedSnackbar({
  required BuildContext context,
  required TransactionRepository repository,
  required String transactionId,
}) {
  final AppLocalizations l10n = context.l10n;
  final bool accessible = MediaQuery.of(context).accessibleNavigation;
  final ProviderContainer container = ProviderScope.containerOf(
    context,
    listen: false,
  );
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger.removeCurrentSnackBar();
  messenger.showSnackBar(
    _buildDeletedSnackBar(
      accessible: accessible,
      messenger: messenger,
      container: container,
      repository: repository,
      transactionId: transactionId,
      l10n: l10n,
    ),
  );
}

SnackBar _buildDeletedSnackBar({
  required bool accessible,
  required ScaffoldMessengerState messenger,
  required ProviderContainer container,
  required TransactionRepository repository,
  required String transactionId,
  required AppLocalizations l10n,
}) {
  return SnackBar(
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l10n.transactionsDeletedMessage),
        if (!accessible) ...<Widget>[
          const SizedBox(height: SaldovoSpacing.xxs),
          const UndoCountdown(
            key: ValueKey<String>('transactions-delete-countdown'),
          ),
        ],
      ],
    ),
    duration: const Duration(seconds: 5),
    persist: accessible,
    action: SnackBarAction(
      key: const ValueKey<String>('transactions-delete-undo'),
      label: l10n.actionUndo,
      onPressed: () {
        unawaited(
          _undoDelete(
            container: container,
            repository: repository,
            transactionId: transactionId,
            messenger: messenger,
            l10n: l10n,
          ),
        );
      },
    ),
  );
}

Future<void> _undoDelete({
  required ProviderContainer container,
  required TransactionRepository repository,
  required String transactionId,
  required ScaffoldMessengerState messenger,
  required AppLocalizations l10n,
}) async {
  try {
    await repository.restore(transactionId);
    refreshLedgerAfterMutation(container);
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.transactionsRestoredMessage),
        duration: const Duration(seconds: 2),
      ),
    );
  } on Exception catch (error) {
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(appErrorMessage(error, l10n)),
        duration: const Duration(seconds: 5),
        persist: true,
        action: SnackBarAction(
          label: l10n.actionRetry,
          onPressed: () {
            unawaited(
              _undoDelete(
                container: container,
                repository: repository,
                transactionId: transactionId,
                messenger: messenger,
                l10n: l10n,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Loads a booking by id and opens the shared detail/edit sheet directly.
///
/// Used by drill-down targets such as the report's largest expenses.
Future<void> openTransactionDetailById({
  required BuildContext context,
  required WidgetRef ref,
  required String transactionId,
  required DateTime Function() clock,
}) async {
  final TransactionRepository repository = ref.read(
    transactionRepositoryProvider,
  );
  while (true) {
    final Transaction? transaction;
    try {
      transaction = await repository.getById(transactionId);
    } on Exception catch (error) {
      if (!context.mounted) {
        return;
      }
      final AppLocalizations l10n = context.l10n;
      final bool? retry = await showAppDialog<bool>(
        context: context,
        title: l10n.transactionsDetailLoadError,
        content: Text(appErrorMessage(error, l10n)),
        actions: <Widget>[
          Builder(
            builder: (BuildContext dialogContext) => TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.actionCancel),
            ),
          ),
          Builder(
            builder: (BuildContext dialogContext) => FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.actionRetry),
            ),
          ),
        ],
      );
      if (!context.mounted || retry != true) {
        return;
      }
      continue;
    }
    if (!context.mounted) {
      return;
    }
    if (transaction == null) {
      final AppLocalizations l10n = context.l10n;
      await showAppDialog<void>(
        context: context,
        title: l10n.notFoundTitle,
        content: Text(l10n.errorNotFound),
        actions: <Widget>[
          Builder(
            builder: (BuildContext dialogContext) => FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.actionClose),
            ),
          ),
        ],
      );
      return;
    }
    await openTransactionDetailFlow(
      context: context,
      ref: ref,
      transaction: transaction,
      clock: clock,
    );
    return;
  }
}

/// Opens the shared detail/edit sheet and applies its outcome.
Future<void> openTransactionDetailFlow({
  required BuildContext context,
  required WidgetRef ref,
  required Transaction transaction,
  required DateTime Function() clock,
  void Function(String id)? onDeleted,
}) async {
  final TransactionRepository repository = ref.read(
    transactionRepositoryProvider,
  );
  final TransactionDetailOutcome? outcome = await showTransactionDetailSheet(
    context: context,
    transaction: transaction,
    repository: repository,
    clock: clock,
  );
  if (!context.mounted || outcome == null) {
    return;
  }
  final ProviderContainer container = ProviderScope.containerOf(
    context,
    listen: false,
  );
  switch (outcome) {
    case TransactionDetailEdited():
      refreshLedgerAfterMutation(container);
      showTransactionSavedSnackbar(context);
    case TransactionDetailDeleted(:final String id):
      onDeleted?.call(id);
      refreshLedgerAfterMutation(container);
      showTransactionDeletedSnackbar(
        context: context,
        repository: repository,
        transactionId: id,
      );
  }
}

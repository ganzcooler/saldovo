import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../data/transaction_repository_provider.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import 'capture_queries.dart';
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
void showTransactionDeletedSnackBar({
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
          const _DeleteUndoCountdown(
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
  } on Object {
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.captureUndoFailed),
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

class _DeleteUndoCountdown extends StatefulWidget {
  const _DeleteUndoCountdown({super.key});

  @override
  State<_DeleteUndoCountdown> createState() => _DeleteUndoCountdownState();
}

class _DeleteUndoCountdownState extends State<_DeleteUndoCountdown> {
  int _remaining = 5;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remaining <= 1) {
        timer.cancel();
        setState(() => _remaining = 0);
        return;
      }
      setState(() => _remaining -= 1);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle base = DefaultTextStyle.of(context).style;
    return ExcludeSemantics(
      child: Text(
        context.l10n.captureSecondsRemaining(_remaining),
        style: base.copyWith(fontSize: 11),
      ),
    );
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
      showTransactionDeletedSnackBar(
        context: context,
        repository: repository,
        transactionId: id,
      );
  }
}

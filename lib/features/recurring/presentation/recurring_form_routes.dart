import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/wall_clock.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../../transactions/presentation/ledger_refresh.dart';
import '../data/recurring_repository_provider.dart';
import '../domain/recurring_repository.dart';
import '../domain/recurring_rule.dart';
import 'recurring_form_screen.dart';
import 'recurring_queries.dart';

DateTime _systemNow() => DateTime.now();

final AppLogger _logger = AppLogger('recurring');

Future<int> _catchUpAfterSave(
  RecurringRepository repository,
  DateTime now,
) async {
  try {
    return await repository.catchUpDue(today: WallClock.formatDate(now));
  } on Object catch (error, stackTrace) {
    _logger.warning(
      'recurring.catchup_after_save_failed',
      error: error,
      stackTrace: stackTrace,
    );
    return 0;
  }
}

void _showSavedAndClose(
  BuildContext context,
  ProviderContainer container,
  int created,
) {
  container.invalidate(recurringListDataProvider);
  if (created > 0) {
    refreshLedgerAfterMutation(container);
  }
  if (!context.mounted) {
    return;
  }
  final AppLocalizations l10n = context.l10n;
  final String message = created > 0
      ? l10n.recurringSavedWithOccurrences(created)
      : l10n.recurringSavedMessage;
  ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Semantics(
          container: true,
          liveRegion: true,
          label: message,
          excludeSemantics: true,
          child: Text(message),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  Navigator.of(context).maybePop();
}

/// Route wrapper that loads accounts/categories and creates a recurring rule.
class RecurringCreateScreen extends ConsumerWidget {
  const RecurringCreateScreen({super.key, this.clock = _systemNow});

  final DateTime Function() clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(recurringCreateDataProvider)
        .when(
          loading: () => const _RecurringFormSkeleton(),
          error: (Object error, StackTrace stackTrace) => AppScreenScaffold(
            title: context.l10n.recurringCreateTitle,
            showBackButton: true,
            child: ScreenErrorState(
              title: context.l10n.recurringFormLoadError,
              description: context.l10n.errorUnexpected,
              onRetry: () => ref.invalidate(recurringCreateDataProvider),
            ),
          ),
          data: (RecurringFormData data) => RecurringFormScreen(
            accounts: data.accounts,
            categories: data.categories,
            clock: clock,
            onSubmit: (RecurringRule rule) async {
              final ProviderContainer container = ProviderScope.containerOf(
                context,
                listen: false,
              );
              final repository = ref.read(recurringRepositoryProvider);
              await repository.insert(rule, now: clock());
              final int created = await _catchUpAfterSave(repository, clock());
              if (!context.mounted) {
                return;
              }
              _showSavedAndClose(context, container, created);
            },
          ),
        );
  }
}

class _RecurringFormSkeleton extends StatelessWidget {
  const _RecurringFormSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppScreenScaffold(
      title: context.l10n.recurringCreateTitle,
      showBackButton: true,
      child: const DelayedSkeleton(
        child: Padding(
          padding: EdgeInsets.only(top: SaldovoSpacing.md),
          child: Column(children: <Widget>[SkeletonRow(), SkeletonRow()]),
        ),
      ),
    );
  }
}

/// Route wrapper that loads and edits an existing recurring rule.
class RecurringEditScreen extends ConsumerWidget {
  const RecurringEditScreen({
    super.key,
    required this.ruleId,
    this.clock = _systemNow,
  });

  final String ruleId;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(recurringEditDataProvider(ruleId))
        .when(
          loading: () => AppScreenScaffold(
            title: context.l10n.recurringEditTitle,
            showBackButton: true,
            child: const DelayedSkeleton(
              child: Padding(
                padding: EdgeInsets.only(top: SaldovoSpacing.md),
                child: Column(children: <Widget>[SkeletonRow(), SkeletonRow()]),
              ),
            ),
          ),
          error: (Object error, StackTrace stackTrace) => AppScreenScaffold(
            title: context.l10n.recurringEditTitle,
            showBackButton: true,
            child: ScreenErrorState(
              title: context.l10n.recurringFormLoadError,
              description: context.l10n.errorUnexpected,
              onRetry: () => ref.invalidate(recurringEditDataProvider(ruleId)),
            ),
          ),
          data: (RecurringFormData data) {
            final RecurringRule? rule = data.rule;
            if (rule == null) {
              return AppScreenScaffold(
                title: context.l10n.recurringEditTitle,
                showBackButton: true,
                child: EmptyState.full(
                  icon: Icons.search_off,
                  title: context.l10n.notFoundTitle,
                  description: context.l10n.recurringNotFoundDescription,
                ),
              );
            }
            return RecurringFormScreen(
              key: ValueKey<String>('recurring-edit-${rule.id}'),
              initialRule: rule,
              accounts: data.accounts,
              categories: data.categories,
              clock: clock,
              onSubmit: (RecurringRule updated) async {
                final ProviderContainer container = ProviderScope.containerOf(
                  context,
                  listen: false,
                );
                final repository = ref.read(recurringRepositoryProvider);
                await repository.update(updated, now: clock());
                final int created = await _catchUpAfterSave(
                  repository,
                  clock(),
                );
                if (!context.mounted) {
                  return;
                }
                _showSavedAndClose(context, container, created);
              },
            );
          },
        );
  }
}

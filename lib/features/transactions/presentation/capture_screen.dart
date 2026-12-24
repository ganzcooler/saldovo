import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_queries.dart';
import 'capture_selection.dart';

/// Full-screen capture modal frame. Ticket 03 blocks capture until an account
/// exists and preselects a newly created account on return.
class CaptureScreen extends ConsumerWidget {
  const CaptureScreen({super.key, this.initialAccountId});

  final String? initialAccountId;

  Future<void> _createAccount(BuildContext context, WidgetRef ref) async {
    final Account? created = await const AccountCreateRoute().push<Account>(
      context,
    );
    if (created == null) {
      return;
    }
    ref.read(captureSelectionProvider.notifier).select(created.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<List<Account>> accounts = ref.watch(
      activeAccountsProvider,
    );
    return AppScreenScaffold(
      title: l10n.captureTitle,
      showBackButton: true,
      backLabel: l10n.actionClose,
      backIcon: Icons.close,
      child: accounts.when(
        loading: () => const DelayedSkeleton(
          child: Column(
            children: <Widget>[
              SizedBox(height: SaldovoSpacing.md),
              SkeletonRow(showTrailing: false),
            ],
          ),
        ),
        error: (Object error, StackTrace stackTrace) => ScreenErrorState(
          title: l10n.captureAccountsLoadError,
          description: l10n.errorUnexpected,
          onRetry: () => ref.invalidate(allAccountsProvider),
        ),
        data: (List<Account> accounts) {
          if (accounts.isEmpty) {
            return EmptyState.full(
              icon: Icons.account_balance_outlined,
              title: l10n.captureNeedsAccountTitle,
              description: l10n.captureNeedsAccountDescription,
              primaryActionLabel: l10n.captureCreateAccount,
              onPrimaryAction: () => unawaited(_createAccount(context, ref)),
            );
          }
          final String? selectedId =
              ref.watch(captureSelectionProvider) ?? initialAccountId;
          final Account selected = accounts.firstWhere(
            (Account account) => account.id == selectedId,
            orElse: () => accounts.first,
          );
          return Column(
            children: <Widget>[
              Expanded(
                child: EmptyState.full(
                  icon: Icons.edit_outlined,
                  title: l10n.capturePlaceholderTitle,
                  description: l10n.capturePlaceholderDescription,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: context.saldovoColors.surface,
                  borderRadius: BorderRadius.circular(SaldovoRadii.card),
                  border: Border.all(color: context.saldovoColors.line),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SaldovoSpacing.md,
                    vertical: SaldovoSpacing.sm,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.captureSelectedAccount(selected.name),
                          style: SaldovoTypography.rowTitle.copyWith(
                            color: context.saldovoColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: SaldovoSpacing.md),
            ],
          );
        },
      ),
    );
  }
}

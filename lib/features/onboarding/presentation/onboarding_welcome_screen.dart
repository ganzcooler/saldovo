import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/bootstrap/bootstrap_controller.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_focus_title.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/section_heading.dart';
import '../../accounts/presentation/account_form_screen.dart';
import '../../backup/presentation/backup_restore_screen.dart';
import '../data/onboarding_repository_provider.dart';

/// Welcome screen shown while `onboarding_completed = 0`.
class OnboardingWelcomeScreen extends ConsumerStatefulWidget {
  const OnboardingWelcomeScreen({super.key});

  @override
  ConsumerState<OnboardingWelcomeScreen> createState() =>
      _OnboardingWelcomeScreenState();
}

class _OnboardingWelcomeScreenState
    extends ConsumerState<OnboardingWelcomeScreen> {
  bool _skipping = false;
  Object? _error;

  Future<void> _openRestore() {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext routeContext) =>
            const BackupRestoreScreen(fromOnboarding: true),
      ),
    );
  }

  Future<void> _openAccountForm() {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext routeContext) {
          return AccountFormScreen(
            onSubmit: (opening) async {
              await ref
                  .read(onboardingRepositoryProvider)
                  .completeWithAccount(opening);
              if (!mounted) {
                return;
              }
              ref
                  .read(bootstrapControllerProvider.notifier)
                  .markOnboardingCompleted();
            },
          );
        },
      ),
    );
  }

  Future<void> _skip() async {
    if (_skipping) {
      return;
    }
    setState(() {
      _skipping = true;
      _error = null;
    });
    try {
      await ref.read(onboardingRepositoryProvider).completeWithoutAccount();
      if (!mounted) {
        return;
      }
      ref.read(bootstrapControllerProvider.notifier).markOnboardingCompleted();
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _skipping = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SaldovoSizes.contentMaxWidth,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(SaldovoSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (_error != null) ...<Widget>[
                    ErrorBanner(
                      message: appErrorMessage(_error!, l10n),
                      onRetry: () => unawaited(_skip()),
                    ),
                    const SizedBox(height: SaldovoSpacing.md),
                  ],
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Image.asset(
                      'assets/branding/saldovo_app_icon.png',
                      width: 48,
                      height: 48,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(height: SaldovoSpacing.xs),
                  AppFocusTitle(
                    text: l10n.appTitle,
                    style: SaldovoTypography.screenTitle.copyWith(
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: SaldovoSpacing.xxs),
                  Text(
                    l10n.onboardingLocality,
                    style: SaldovoTypography.body.copyWith(color: colors.muted),
                  ),
                  const SizedBox(height: SaldovoSpacing.md),
                  SectionHeading(l10n.onboardingTermsHeading),
                  const SizedBox(height: SaldovoSpacing.xxs),
                  _TermsCard(
                    terms: <({String title, String description})>[
                      (
                        title: l10n.onboardingTermAsset,
                        description: l10n.onboardingTermAssetDescription,
                      ),
                      (
                        title: l10n.onboardingTermLiability,
                        description: l10n.onboardingTermLiabilityDescription,
                      ),
                      (
                        title: l10n.onboardingTermTransfer,
                        description: l10n.onboardingTermTransferDescription,
                      ),
                      (
                        title: l10n.onboardingTermCategories,
                        description: l10n.onboardingTermCategoriesDescription,
                      ),
                    ],
                  ),
                  const SizedBox(height: SaldovoSpacing.md),
                  FilledButton(
                    onPressed: _skipping
                        ? null
                        : () => unawaited(_openAccountForm()),
                    child: Text(l10n.onboardingCreateAccount),
                  ),
                  const SizedBox(height: SaldovoSpacing.xs),
                  OutlinedButton(
                    key: const ValueKey<String>('onboarding-restore-button'),
                    onPressed: _skipping
                        ? null
                        : () => unawaited(_openRestore()),
                    child: Text(l10n.onboardingRestoreBackup),
                  ),
                  const SizedBox(height: SaldovoSpacing.xs),
                  TextButton(
                    onPressed: _skipping ? null : () => unawaited(_skip()),
                    child: _skipping
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: SaldovoSpacing.xs),
                              Text(l10n.onboardingSkip),
                            ],
                          )
                        : Text(l10n.onboardingSkip),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TermsCard extends StatelessWidget {
  const _TermsCard({required this.terms});

  final List<({String title, String description})> terms;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        border: Border.all(color: colors.line),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        child: Column(
          children: <Widget>[
            for (int i = 0; i < terms.length; i++) ...<Widget>[
              if (i > 0) Divider(height: 1, thickness: 1, color: colors.line),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SaldovoSpacing.sm,
                  vertical: SaldovoSpacing.xs,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      terms[i].title,
                      style: SaldovoTypography.rowTitle.copyWith(
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: SaldovoSpacing.xxs),
                    Text(
                      terms[i].description,
                      style: SaldovoTypography.rowDetail.copyWith(
                        color: colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

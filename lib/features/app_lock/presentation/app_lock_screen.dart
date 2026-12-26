import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_focus_title.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_inline_error.dart';
import 'app_lock_controller.dart';
import 'app_lock_messages.dart';
import 'app_lock_security_settings_link.dart';

/// Neutral full-screen lock gate shown before the shell and after timeout.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final AppLockState state = ref.read(appLockControllerProvider);
      if (state.locked && !state.authenticating) {
        unawaited(_unlock());
      }
    });
  }

  Future<void> _unlock() async {
    final AppLocalizations l10n = context.l10n;
    await ref
        .read(appLockControllerProvider.notifier)
        .unlock(reason: l10n.appLockAuthReasonUnlock);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final AppLockState state = ref.watch(appLockControllerProvider);
    final AppLockIssue? issue = state.lockIssue;
    final bool deviceFallback =
        issue != null && appLockIssueNeedsDeviceFallback(issue);
    final String buttonLabel = deviceFallback
        ? l10n.appLockUnlockDeviceCredential
        : l10n.appLockUnlock;
    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SaldovoSizes.contentMaxWidth,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(SaldovoSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: colors.surface2,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: AppIcon(
                        Icons.lock_outline,
                        size: SaldovoSizes.iconLarge,
                        color: colors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: SaldovoSpacing.lg),
                  AppFocusTitle(
                    text: l10n.appLockLockedTitle,
                    style: SaldovoTypography.screenTitle.copyWith(
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: SaldovoSpacing.xs),
                  Text(
                    l10n.appLockLockedDescription,
                    style: SaldovoTypography.body.copyWith(color: colors.muted),
                  ),
                  if (issue != null) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.md),
                    AppInlineError(
                      key: const ValueKey<String>('app-lock-issue'),
                      message: appLockIssueMessage(issue, l10n),
                    ),
                  ],
                  if (state.authenticating) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.md),
                    Semantics(
                      container: true,
                      liveRegion: true,
                      label: l10n.appLockUnlocking,
                      child: ExcludeSemantics(
                        child: Row(
                          children: <Widget>[
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: SaldovoSpacing.xs),
                            Expanded(
                              child: Text(
                                l10n.appLockUnlocking,
                                style: SaldovoTypography.rowDetail.copyWith(
                                  color: colors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: SaldovoSpacing.xl),
                  FilledButton(
                    key: const ValueKey<String>('app-lock-unlock-button'),
                    onPressed: state.authenticating
                        ? null
                        : () => unawaited(_unlock()),
                    child: Text(buttonLabel),
                  ),
                  if (issue == AppLockIssue.noDeviceCredential) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.xs),
                    const AppLockSecuritySettingsLink(
                      alignment: Alignment.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

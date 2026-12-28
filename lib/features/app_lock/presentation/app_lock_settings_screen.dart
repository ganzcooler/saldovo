import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_inline_error.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/error_banner.dart';
import '../domain/app_lock_settings.dart';
import 'app_lock_controller.dart';
import 'app_lock_messages.dart';
import 'app_lock_security_settings_link.dart';

/// Mehr → Sicherheit → App-Sperre.
class AppLockSettingsScreen extends ConsumerStatefulWidget {
  const AppLockSettingsScreen({super.key});

  @override
  ConsumerState<AppLockSettingsScreen> createState() =>
      _AppLockSettingsScreenState();
}

class _AppLockSettingsScreenState extends ConsumerState<AppLockSettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final AppLockController controller = ref.read(
        appLockControllerProvider.notifier,
      );
      unawaited(controller.ensureInitialized());
      unawaited(controller.checkAvailability());
    });
  }

  Future<void> _toggle(bool enabled) async {
    final AppLocalizations l10n = context.l10n;
    await ref
        .read(appLockControllerProvider.notifier)
        .setEnabled(
          enabled,
          reason: enabled
              ? l10n.appLockAuthReasonEnable
              : l10n.appLockAuthReasonDisable,
        );
  }

  Future<void> _selectTimeout(AppLockTimeout timeout) async {
    await ref.read(appLockControllerProvider.notifier).setTimeout(timeout);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    final AppLockState state = ref.watch(appLockControllerProvider);
    final AppLockController controller = ref.read(
      appLockControllerProvider.notifier,
    );
    final bool checking =
        state.availability == AppLockAvailability.unknown ||
        state.availability == AppLockAvailability.checking;
    final bool canToggle =
        state.initialized &&
        state.settingsLoadError == null &&
        state.availability == AppLockAvailability.available &&
        !state.settingsBusy &&
        !state.timeoutSaving;
    return AppScreenScaffold(
      title: l10n.moreAppLock,
      showBackButton: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          SaldovoSpacing.md,
          SaldovoSpacing.xs,
          SaldovoSpacing.md,
          SaldovoSpacing.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (state.settingsLoadError != null) ...<Widget>[
              ErrorBanner(
                key: const ValueKey<String>('app-lock-load-error'),
                message: appErrorMessage(state.settingsLoadError!, l10n),
                onRetry: () => unawaited(controller.refreshSettings()),
              ),
              const SizedBox(height: SaldovoSpacing.md),
            ],
            _NoteCard(
              icon: Icons.info_outline,
              text: l10n.appLockNotEncryptionNote,
            ),
            const SizedBox(height: SaldovoSpacing.md),
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  MergeSemantics(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: AppIcon(
                            Icons.lock_outline,
                            size: SaldovoSizes.iconSmall,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: SaldovoSpacing.xs),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                l10n.moreAppLock,
                                style: SaldovoTypography.rowTitle.copyWith(
                                  color: colors.ink,
                                ),
                              ),
                              const SizedBox(height: SaldovoSpacing.xxs),
                              Text(
                                l10n.appLockEnableDetail,
                                style: SaldovoTypography.rowDetail.copyWith(
                                  color: colors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: SaldovoSpacing.xs),
                        Switch(
                          key: const ValueKey<String>('app-lock-switch'),
                          value: state.settings.enabled,
                          onChanged: canToggle
                              ? (bool value) => unawaited(_toggle(value))
                              : null,
                        ),
                      ],
                    ),
                  ),
                  if (state.settingsBusy) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.xs),
                    _InlineProgress(
                      key: const ValueKey<String>('app-lock-auth-progress'),
                      label: l10n.appLockAuthenticating,
                    ),
                  ],
                  if (checking) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.xs),
                    _InlineProgress(
                      key: const ValueKey<String>(
                        'app-lock-availability-progress',
                      ),
                      label: l10n.appLockCheckingAvailability,
                    ),
                  ] else if (state.availability ==
                      AppLockAvailability.unavailable) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.xs),
                    Text(
                      l10n.appLockNoDeviceLockTitle,
                      key: const ValueKey<String>('app-lock-unavailable'),
                      style: SaldovoTypography.rowTitle.copyWith(
                        color: colors.ink,
                      ),
                    ),
                    const SizedBox(height: SaldovoSpacing.xxs),
                    Text(
                      l10n.appLockNoDeviceLockDescription,
                      style: SaldovoTypography.rowDetail.copyWith(
                        color: colors.muted,
                      ),
                    ),
                    const AppLockSecuritySettingsLink(),
                  ] else if (state.availability ==
                      AppLockAvailability.error) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.xs),
                    AppInlineError(message: l10n.appLockAvailabilityError),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () =>
                            unawaited(controller.checkAvailability()),
                        child: Text(l10n.actionRetry),
                      ),
                    ),
                  ],
                  if (state.settingsIssue != null) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.xs),
                    AppInlineError(
                      key: const ValueKey<String>('app-lock-issue'),
                      message: appLockSettingsIssueMessage(
                        state.settingsIssue!,
                        l10n,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        key: const ValueKey<String>('app-lock-issue-action'),
                        onPressed:
                            state.settingsIssue ==
                                AppLockIssue.noDeviceCredential
                            ? () => unawaited(controller.checkAvailability())
                            : () => unawaited(controller.retrySettingsAction()),
                        child: Text(
                          appLockIssueNeedsDeviceFallback(state.settingsIssue!)
                              ? l10n.appLockRetryDeviceCredential
                              : l10n.actionRetry,
                        ),
                      ),
                    ),
                  ],
                  if (state.settingsError != null) ...<Widget>[
                    const SizedBox(height: SaldovoSpacing.xs),
                    ErrorBanner(
                      key: const ValueKey<String>('app-lock-settings-error'),
                      message: appErrorMessage(state.settingsError!, l10n),
                      onRetry: () =>
                          unawaited(controller.retrySettingsAction()),
                    ),
                  ],
                ],
              ),
            ),
            if (state.settings.enabled) ...<Widget>[
              const SizedBox(height: SaldovoSpacing.lg),
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            l10n.appLockTimeoutTitle,
                            style: SaldovoTypography.rowTitle.copyWith(
                              color: colors.ink,
                            ),
                          ),
                        ),
                        if (state.timeoutSaving)
                          Semantics(
                            label: l10n.appLockSaving,
                            liveRegion: true,
                            child: const ExcludeSemantics(
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: SaldovoSpacing.xxs),
                    Text(
                      l10n.appLockTimeoutDetail,
                      style: SaldovoTypography.rowDetail.copyWith(
                        color: colors.muted,
                      ),
                    ),
                    const SizedBox(height: SaldovoSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SegmentedButton<AppLockTimeout>(
                        key: const ValueKey<String>('app-lock-timeout'),
                        segments: <ButtonSegment<AppLockTimeout>>[
                          ButtonSegment<AppLockTimeout>(
                            value: AppLockTimeout.immediate,
                            label: Text(l10n.appLockTimeoutImmediate),
                          ),
                          ButtonSegment<AppLockTimeout>(
                            value: AppLockTimeout.thirtySeconds,
                            label: Text(l10n.appLockTimeout30Seconds),
                          ),
                          ButtonSegment<AppLockTimeout>(
                            value: AppLockTimeout.oneMinute,
                            label: Text(l10n.appLockTimeout1Minute),
                          ),
                          ButtonSegment<AppLockTimeout>(
                            value: AppLockTimeout.fiveMinutes,
                            label: Text(l10n.appLockTimeout5Minutes),
                          ),
                        ],
                        selected: <AppLockTimeout>{state.settings.timeout},
                        onSelectionChanged: state.timeoutSaving
                            ? null
                            : (Set<AppLockTimeout> selection) {
                                if (selection.isNotEmpty) {
                                  unawaited(_selectTimeout(selection.first));
                                }
                              },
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

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
        border: Border.all(color: colors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SaldovoSpacing.md),
        child: child,
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface2,
        borderRadius: BorderRadius.circular(SaldovoRadii.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SaldovoSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: AppIcon(
                icon,
                size: SaldovoSizes.iconSmall,
                color: colors.muted,
              ),
            ),
            const SizedBox(width: SaldovoSpacing.xs),
            Expanded(
              child: Text(
                text,
                style: SaldovoTypography.rowDetail.copyWith(
                  color: colors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineProgress extends StatelessWidget {
  const _InlineProgress({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Semantics(
      container: true,
      liveRegion: true,
      label: label,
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
                label,
                style: SaldovoTypography.rowDetail.copyWith(
                  color: colors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

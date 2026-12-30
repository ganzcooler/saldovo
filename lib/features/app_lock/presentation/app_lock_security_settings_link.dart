import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/error_banner.dart';
import '../data/system_settings_launcher_provider.dart';

/// Actionable link to Android security settings when no device lock exists.
class AppLockSecuritySettingsLink extends ConsumerStatefulWidget {
  const AppLockSecuritySettingsLink({
    super.key,
    this.alignment = Alignment.centerLeft,
  });

  final Alignment alignment;

  @override
  ConsumerState<AppLockSecuritySettingsLink> createState() =>
      _AppLockSecuritySettingsLinkState();
}

class _AppLockSecuritySettingsLinkState
    extends ConsumerState<AppLockSecuritySettingsLink> {
  bool _opening = false;
  Object? _error;

  Future<void> _open() async {
    if (_opening) {
      return;
    }
    setState(() {
      _opening = true;
      _error = null;
    });
    Object? error;
    try {
      await ref.read(systemSettingsLauncherProvider).openSecuritySettings();
    } on Exception catch (caught) {
      error = caught;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _opening = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Align(
          alignment: widget.alignment,
          child: TextButton(
            key: const ValueKey<String>('app-lock-open-security-settings'),
            onPressed: _opening ? null : () => unawaited(_open()),
            child: Text(l10n.appLockOpenSecuritySettings),
          ),
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: SaldovoSpacing.xs),
          ErrorBanner(
            key: const ValueKey<String>(
              'app-lock-open-security-settings-error',
            ),
            message: l10n.appLockOpenSecuritySettingsError,
            onRetry: () => unawaited(_open()),
          ),
        ],
      ],
    );
  }
}

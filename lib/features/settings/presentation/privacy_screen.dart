import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_screen_scaffold.dart';

/// Mehr → Über → Datenschutz: static, bundled German privacy summary.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SaldovoColors colors = context.saldovoColors;
    return AppScreenScaffold(
      title: l10n.morePrivacy,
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
            Text(
              l10n.privacyIntro,
              style: SaldovoTypography.body.copyWith(color: colors.ink),
            ),
            const SizedBox(height: SaldovoSpacing.md),
            _PrivacySection(
              title: l10n.privacyLocalTitle,
              body: l10n.privacyLocalBody,
            ),
            _PrivacySection(
              title: l10n.privacyTelemetryTitle,
              body: l10n.privacyTelemetryBody,
            ),
            _PrivacySection(
              title: l10n.privacyFlagSecureTitle,
              body: l10n.privacyFlagSecureBody,
            ),
            _PrivacySection(
              title: l10n.privacyBackupTitle,
              body: l10n.privacyBackupBody,
            ),
            _PrivacySection(
              title: l10n.privacyCloudTitle,
              body: l10n.privacyCloudBody,
            ),
            const SizedBox(height: SaldovoSpacing.xs),
            Text(
              l10n.privacyOfflineNote,
              style: SaldovoTypography.rowDetail.copyWith(color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacySection extends StatelessWidget {
  const _PrivacySection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: SaldovoSpacing.md),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(SaldovoRadii.card),
          border: Border.all(color: colors.line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(SaldovoSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: SaldovoTypography.title.copyWith(color: colors.ink),
                ),
              ),
              const SizedBox(height: SaldovoSpacing.xs),
              Text(
                body,
                style: SaldovoTypography.body.copyWith(color: colors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/theme/app_colors.dart';
import 'package:saldovo/core/theme/app_tokens.dart';
import 'package:saldovo/core/theme/app_typography.dart';
import 'package:saldovo/core/widgets/app_icon.dart';
import 'package:saldovo/core/widgets/app_progress.dart';
import 'package:saldovo/core/widgets/app_tappable.dart';
import 'package:saldovo/core/widgets/delayed_skeleton.dart';
import 'package:saldovo/core/widgets/empty_state.dart';
import 'package:saldovo/core/widgets/error_banner.dart';
import 'package:saldovo/core/widgets/section_heading.dart';

import '../helpers/golden_fonts.dart';

class _DesignSystemGallery extends StatelessWidget {
  const _DesignSystemGallery();

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SaldovoSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SectionHeading('Design-System'),
              const SizedBox(height: SaldovoSpacing.xs),
              Text(
                'Saldovo · Komponenten',
                style: SaldovoTypography.screenTitle.copyWith(
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: SaldovoSpacing.md),
              Wrap(
                spacing: SaldovoSpacing.xs,
                runSpacing: SaldovoSpacing.xs,
                children: <Widget>[
                  FilledButton(
                    onPressed: () {},
                    child: const Text('Speichern'),
                  ),
                  OutlinedButton(
                    onPressed: () {},
                    child: const Text('Abbrechen'),
                  ),
                  TextButton(onPressed: () {}, child: const Text('Mehr')),
                ],
              ),
              const SizedBox(height: SaldovoSpacing.md),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(SaldovoRadii.card),
                  border: Border.all(color: colors.line),
                ),
                child: AppTappable(
                  semanticsLabel: 'Girokonto, 1.234,56 Euro',
                  onTap: () {},
                  child: Padding(
                    padding: const EdgeInsets.all(SaldovoSpacing.sm),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: colors.primarySoft,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: AppIcon(
                            Icons.account_balance_outlined,
                            size: 20,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: SaldovoSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                'Girokonto',
                                style: SaldovoTypography.rowTitle.copyWith(
                                  color: colors.ink,
                                ),
                              ),
                              Text(
                                'Vermögenskonto',
                                style: SaldovoTypography.rowDetail.copyWith(
                                  color: colors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '1.234,56\u00A0€',
                          style: SaldovoTypography.amount.copyWith(
                            color: colors.positive,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: SaldovoSpacing.md),
              const AppProgress(
                phase: 'Zeilen werden geprüft…',
                detail: '12 von 40',
                value: 0.3,
              ),
              const SizedBox(height: SaldovoSpacing.md),
              ErrorBanner(
                message: 'Speichern fehlgeschlagen. Bitte versuche es erneut.',
                onRetry: () {},
              ),
              const SizedBox(height: SaldovoSpacing.md),
              const EmptyState.compact(
                icon: Icons.receipt_long_outlined,
                title: 'Noch keine Buchungen',
                description: 'Buchungen auf diesem Konto erscheinen hier.',
              ),
              const EmptyState.hint(
                icon: Icons.info_outline,
                title: 'Keine Logeinträge',
                description: 'Hier erscheinen technische Meldungen.',
              ),
              const SizedBox(height: SaldovoSpacing.sm),
              const SkeletonRow(),
            ],
          ),
        ),
      ),
    );
  }
}

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('design system components light', (WidgetTester tester) async {
    await pumpGoldenWidget(
      tester,
      const _DesignSystemGallery(),
      size: const Size(420, 960),
    );
    await expectLater(
      find.byType(_DesignSystemGallery),
      matchesGoldenFile('design_system_light.png'),
    );
  });

  testWidgets('design system components dark', (WidgetTester tester) async {
    await pumpGoldenWidget(
      tester,
      const _DesignSystemGallery(),
      brightness: Brightness.dark,
      size: const Size(420, 960),
    );
    await expectLater(
      find.byType(_DesignSystemGallery),
      matchesGoldenFile('design_system_dark.png'),
    );
  });

  testWidgets('full empty state variant', (WidgetTester tester) async {
    await pumpGoldenWidget(
      tester,
      Scaffold(
        body: EmptyState.full(
          icon: Icons.account_balance_outlined,
          title: 'Noch keine Konten',
          description: 'Lege dein erstes Konto an, um Buchungen zu erfassen.',
          primaryActionLabel: 'Konto anlegen',
          onPrimaryAction: () {},
          secondaryActionLabel: 'Aus Backup wiederherstellen',
          onSecondaryAction: () {},
        ),
      ),
      size: const Size(420, 640),
    );
    await expectLater(
      find.byType(EmptyState),
      matchesGoldenFile('empty_state_full.png'),
    );
  });
}

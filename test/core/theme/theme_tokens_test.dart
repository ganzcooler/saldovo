import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/theme/app_colors.dart';
import 'package:saldovo/core/theme/app_text_scaler.dart';
import 'package:saldovo/core/theme/app_theme.dart';
import 'package:saldovo/core/theme/app_tokens.dart';
import 'package:saldovo/core/theme/app_typography.dart';

double _contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double lighter = la > lb ? la : lb;
  final double darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('D colour tokens', () {
    test('light tokens match the fixed D palette', () {
      const SaldovoColors c = SaldovoColors.light;
      expect(c.bg, const Color(0xFFF5F2EB));
      expect(c.surface, const Color(0xFFFFFFFF));
      expect(c.surface2, const Color(0xFFECE7DD));
      expect(c.ink, const Color(0xFF1C231F));
      expect(c.muted, const Color(0xFF5F6862));
      expect(c.faint, const Color(0xFF8B938D));
      expect(c.primary, const Color(0xFF1E5B45));
      expect(c.accent, const Color(0xFFB4763B));
      expect(c.accentText, const Color(0xFF8A5526));
      expect(c.positive, const Color(0xFF1F6B4A));
      expect(c.negative, const Color(0xFFA23C2C));
    });

    test('dark tokens match the fixed D palette', () {
      const SaldovoColors c = SaldovoColors.dark;
      expect(c.bg, const Color(0xFF121614));
      expect(c.surface, const Color(0xFF1B211E));
      expect(c.surface2, const Color(0xFF242B27));
      expect(c.ink, const Color(0xFFF1F4F1));
      expect(c.muted, const Color(0xFFA6AFA9));
      expect(c.faint, const Color(0xFF7F8982));
      expect(c.primary, const Color(0xFF9ED2B7));
      expect(c.accent, const Color(0xFFD7A46E));
      expect(c.accentText, const Color(0xFFD7A46E));
      expect(c.positive, const Color(0xFF8FD2AC));
      expect(c.negative, const Color(0xFFF0A091));
    });

    for (final (String name, SaldovoColors c) in <(String, SaldovoColors)>[
      ('light', SaldovoColors.light),
      ('dark', SaldovoColors.dark),
    ]) {
      test('$name text tokens meet 4.5:1 on all surfaces', () {
        final List<Color> surfaces = <Color>[c.bg, c.surface, c.surface2];
        final Map<String, Color> textTokens = <String, Color>{
          'ink': c.ink,
          'muted': c.muted,
          'primary': c.primary,
          'positive': c.positive,
          'negative': c.negative,
          'accentText': c.accentText,
        };
        for (final MapEntry<String, Color> token in textTokens.entries) {
          for (final Color surface in surfaces) {
            expect(
              _contrast(token.value, surface),
              greaterThanOrEqualTo(4.5),
              reason: '${token.key} on $name surface $surface',
            );
          }
        }
      });

      test('$name large text and graphic tokens meet 3:1', () {
        final List<Color> surfaces = <Color>[c.bg, c.surface, c.surface2];
        final Map<String, Color> graphicTokens = <String, Color>{
          'accent': c.accent,
          'primary': c.primary,
          'focus': c.focus,
          'positive': c.positive,
          'negative': c.negative,
        };
        for (final MapEntry<String, Color> token in graphicTokens.entries) {
          for (final Color surface in surfaces) {
            expect(
              _contrast(token.value, surface),
              greaterThanOrEqualTo(3.0),
              reason: '${token.key} on $name surface $surface',
            );
          }
        }
      });

      test('$name on-primary text meets 4.5:1', () {
        expect(_contrast(c.onPrimary, c.primary), greaterThanOrEqualTo(4.5));
      });

      test('$name faint is not used for text', () {
        final TextTheme textTheme = SaldovoTypography.textTheme(c);
        final List<TextStyle?> styles = <TextStyle?>[
          textTheme.displayLarge,
          textTheme.displayMedium,
          textTheme.displaySmall,
          textTheme.headlineLarge,
          textTheme.headlineMedium,
          textTheme.headlineSmall,
          textTheme.titleLarge,
          textTheme.titleMedium,
          textTheme.titleSmall,
          textTheme.bodyLarge,
          textTheme.bodyMedium,
          textTheme.bodySmall,
          textTheme.labelLarge,
          textTheme.labelMedium,
          textTheme.labelSmall,
        ];
        for (final TextStyle? style in styles) {
          expect(style?.color, isNot(c.faint));
        }
      });
    }
  });

  group('ThemeData', () {
    test('light theme is fixed-seed Material 3 with token colours', () {
      final ThemeData theme = AppTheme.light();
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme.primary, SaldovoColors.light.primary);
      expect(theme.colorScheme.onPrimary, SaldovoColors.light.onPrimary);
      expect(theme.colorScheme.surface, SaldovoColors.light.surface);
      expect(theme.colorScheme.error, SaldovoColors.light.negative);
      expect(theme.scaffoldBackgroundColor, SaldovoColors.light.bg);
      expect(theme.extension<SaldovoColors>(), SaldovoColors.light);
      expect(AppTheme.seedColor, const Color(0xFF1E5B45));
    });

    test('dark theme is fixed-seed Material 3 with token colours', () {
      final ThemeData theme = AppTheme.dark();
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.primary, SaldovoColors.dark.primary);
      expect(theme.colorScheme.onPrimary, SaldovoColors.dark.onPrimary);
      expect(theme.colorScheme.surface, SaldovoColors.dark.surface);
      expect(theme.scaffoldBackgroundColor, SaldovoColors.dark.bg);
      expect(theme.extension<SaldovoColors>(), SaldovoColors.dark);
    });

    test('touch targets and controls are at least 48 dp', () {
      final ThemeData theme = AppTheme.light();
      expect(theme.materialTapTargetSize, MaterialTapTargetSize.padded);
      expect(theme.visualDensity, VisualDensity.standard);
      final Size? buttonMin = theme.filledButtonTheme.style?.minimumSize
          ?.resolve(<WidgetState>{});
      expect(buttonMin!.width, greaterThanOrEqualTo(48));
      expect(buttonMin.height, greaterThanOrEqualTo(48));
      final Size? outlinedMin = theme.outlinedButtonTheme.style?.minimumSize
          ?.resolve(<WidgetState>{});
      expect(outlinedMin!.height, greaterThanOrEqualTo(48));
      expect(SaldovoSizes.minTouchTarget, 48);
      expect(SaldovoSizes.fab, inInclusiveRange(50, 60));
    });

    test('focus side is 2 dp and visible against the button fill', () {
      final ThemeData theme = AppTheme.light();
      final BorderSide? filledSide = theme.filledButtonTheme.style?.side
          ?.resolve(<WidgetState>{WidgetState.focused});
      expect(filledSide?.width, SaldovoSizes.focusRingWidth);
      expect(filledSide?.color, SaldovoColors.light.onPrimary);
      expect(
        _contrast(filledSide!.color, SaldovoColors.light.primary),
        greaterThanOrEqualTo(3.0),
      );
      final BorderSide? outlinedSide = theme.outlinedButtonTheme.style?.side
          ?.resolve(<WidgetState>{WidgetState.focused});
      expect(outlinedSide?.width, SaldovoSizes.focusRingWidth);
      expect(outlinedSide?.color, SaldovoColors.light.focus);
      expect(
        _contrast(outlinedSide!.color, SaldovoColors.light.surface),
        greaterThanOrEqualTo(3.0),
      );
    });

    test('Material colour-scheme text pairs meet 4.5:1 in both themes', () {
      for (final ThemeData theme in <ThemeData>[
        AppTheme.light(),
        AppTheme.dark(),
      ]) {
        final ColorScheme scheme = theme.colorScheme;
        final List<(String, Color, Color)> pairs = <(String, Color, Color)>[
          ('primary/onPrimary', scheme.primary, scheme.onPrimary),
          ('secondary/onSecondary', scheme.secondary, scheme.onSecondary),
          ('error/onError', scheme.error, scheme.onError),
          ('surface/onSurface', scheme.surface, scheme.onSurface),
          (
            'primaryContainer/onPrimaryContainer',
            scheme.primaryContainer,
            scheme.onPrimaryContainer,
          ),
          (
            'secondaryContainer/onSecondaryContainer',
            scheme.secondaryContainer,
            scheme.onSecondaryContainer,
          ),
        ];
        for (final (String label, Color bg, Color fg) in pairs) {
          expect(
            _contrast(fg, bg),
            greaterThanOrEqualTo(4.5),
            reason: '${theme.brightness.name} $label',
          );
        }
      }
    });
  });

  group('Typography and tokens', () {
    test('hero and amount styles use tabular figures', () {
      expect(SaldovoTypography.hero.fontSize, 45);
      expect(SaldovoTypography.hero.fontWeight, FontWeight.w600);
      for (final TextStyle style in <TextStyle>[
        SaldovoTypography.hero,
        SaldovoTypography.amount,
        SaldovoTypography.amountLarge,
        SaldovoTypography.amountSmall,
      ]) {
        expect(
          style.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
      }
    });

    test('spacing and radius scales match the D specification', () {
      expect(
        <double>[
          SaldovoSpacing.xxs,
          SaldovoSpacing.xs,
          SaldovoSpacing.sm,
          SaldovoSpacing.md,
          SaldovoSpacing.lg,
          SaldovoSpacing.xl,
          SaldovoSpacing.xxl,
        ],
        <double>[4, 8, 12, 16, 20, 24, 32],
      );
      expect(SaldovoRadii.card, 16);
      expect(SaldovoRadii.field, 12);
      expect(SaldovoRadii.fieldSmall, 10);
      expect(SaldovoRadii.dock, 22);
      expect(SaldovoRadii.pill, 999);
    });
  });

  group('AppTextScaler', () {
    test('multiplies system scale by preset', () {
      const AppTextScaler scaler = AppTextScaler(
        system: TextScaler.linear(1.25),
        preset: 1.12,
      );
      expect(scaler.scale(20), closeTo(28, 0.001));
    });

    test('caps effective text size at 200 percent', () {
      const AppTextScaler scaler = AppTextScaler(
        system: TextScaler.linear(2.0),
        preset: 1.24,
      );
      expect(scaler.scale(20), 40);
      expect(scaler.scale(45), 90);
    });

    test('equality and hash follow system and preset', () {
      const AppTextScaler a = AppTextScaler(
        system: TextScaler.noScaling,
        preset: 1.0,
      );
      const AppTextScaler b = AppTextScaler(
        system: TextScaler.noScaling,
        preset: 1.0,
      );
      const AppTextScaler c = AppTextScaler(
        system: TextScaler.noScaling,
        preset: 1.12,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });
  });
}

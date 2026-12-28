import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Typography tokens for Saldovo.
///
/// Uses the system sans font; no custom font asset is bundled. Amount styles
/// carry tabular figures so columns of numbers do not shift.
abstract final class SaldovoTypography {
  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  /// Hero amount (e.g. start page net worth): 45 / 600.
  static const TextStyle hero = TextStyle(
    fontSize: 45,
    fontWeight: FontWeight.w600,
    height: 1.05,
    letterSpacing: -2,
    fontFeatures: tabularFigures,
  );

  /// Screen title: 25 / 600.
  static const TextStyle screenTitle = TextStyle(
    fontSize: 25,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: -0.4,
  );

  /// App bar / dialog title: 17 / 650.
  static const TextStyle title = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.1,
  );

  /// Uppercase section heading: 11 / 650.
  static const TextStyle section = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 1.4,
  );

  /// Standard row title: 14 / 600.
  static const TextStyle rowTitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  /// Secondary row detail: 12 / 400.
  static const TextStyle rowDetail = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.35,
  );

  /// Body copy: 14 / 400.
  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  /// Small label: 10 / 600.
  static const TextStyle label = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: 0.2,
  );

  /// Button label: 14 / 650.
  static const TextStyle button = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.25,
  );

  /// Snackbar message: 13 / 500.
  static const TextStyle snackbar = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  /// Tooltip text: 12 / 500.
  static const TextStyle tooltip = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  /// Amount style for list rows and cards, 14 / 600 with tabular figures.
  static const TextStyle amount = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.25,
    fontFeatures: tabularFigures,
  );

  /// Larger balance amount, 17 / 600 with tabular figures.
  static const TextStyle amountLarge = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.2,
    fontFeatures: tabularFigures,
  );

  /// Compact amount, 12 / 600 with tabular figures.
  static const TextStyle amountSmall = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.25,
    fontFeatures: tabularFigures,
  );

  static TextTheme textTheme(SaldovoColors colors) {
    return TextTheme(
      displayLarge: hero.copyWith(color: colors.ink),
      displayMedium: hero.copyWith(fontSize: 36, color: colors.ink),
      displaySmall: screenTitle.copyWith(color: colors.ink),
      headlineLarge: screenTitle.copyWith(color: colors.ink),
      headlineMedium: screenTitle.copyWith(color: colors.ink),
      headlineSmall: title.copyWith(color: colors.ink),
      titleLarge: title.copyWith(color: colors.ink),
      titleMedium: rowTitle.copyWith(color: colors.ink),
      titleSmall: rowTitle.copyWith(fontSize: 13, color: colors.ink),
      bodyLarge: body.copyWith(color: colors.ink),
      bodyMedium: body.copyWith(fontSize: 13, color: colors.ink),
      bodySmall: rowDetail.copyWith(color: colors.muted),
      labelLarge: button.copyWith(color: colors.ink),
      labelMedium: label.copyWith(fontSize: 11, color: colors.ink),
      labelSmall: label.copyWith(color: colors.muted),
    );
  }
}

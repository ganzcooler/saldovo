import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Text-scale layout thresholds shared by reflowing rows.
abstract final class AppTextLayout {
  /// Base body size used to evaluate the row-layout breakpoint.
  static const double baseBodyFontSize = 14;

  /// When scaled body text exceeds this, rows switch to stacked/wrapping
  /// layouts instead of single-line trailing amounts.
  static const double stackedRowThresholdPx = 20;

  /// Inline rows narrower than this also stack their trailing amount below the
  /// text so labels and amounts stay readable on narrow screens.
  static const double minInlineRowWidth = 320;

  static bool usesStackedRows(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(baseBodyFontSize) >
      stackedRowThresholdPx;
}

/// Applies the app text-size preset on top of the system text scaler and caps
/// the effective size at 200 %.
@immutable
class AppTextScaler extends TextScaler {
  const AppTextScaler({required this.system, required this.preset});

  static const double maxCap = 2.0;

  final TextScaler system;
  final double preset;

  @override
  double scale(double fontSize) {
    final double scaled = system.scale(fontSize) * preset;
    return math.min(scaled, fontSize * maxCap);
  }

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor {
    // ignore: deprecated_member_use
    return math.min(system.textScaleFactor * preset, maxCap);
  }

  @override
  bool operator ==(Object other) {
    return other is AppTextScaler &&
        other.system == system &&
        other.preset == preset;
  }

  @override
  int get hashCode => Object.hash(system, preset);
}

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Applies the app text-size preset on top of the system text scaler and caps
/// the effective size at 200 %.
@immutable
class AppTextScaler extends TextScaler {
  const AppTextScaler({
    required this.system,
    required this.preset,
    this.maxScale = maxCap,
  });

  static const double maxCap = 2.0;

  final TextScaler system;
  final double preset;
  final double maxScale;

  @override
  double scale(double fontSize) {
    final double scaled = system.scale(fontSize) * preset;
    return math.min(scaled, fontSize * maxScale);
  }

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor {
    // ignore: deprecated_member_use
    return math.min(system.textScaleFactor * preset, maxScale);
  }

  @override
  bool operator ==(Object other) {
    return other is AppTextScaler &&
        other.system == system &&
        other.preset == preset &&
        other.maxScale == maxScale;
  }

  @override
  int get hashCode => Object.hash(system, preset, maxScale);
}

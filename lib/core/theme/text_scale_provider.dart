import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/settings/presentation/appearance_controller.dart';

part 'text_scale_provider.g.dart';

const double appTextScaleDefault = 1.0;
const double appTextScaleLarge = 1.12;
const double appTextScaleXLarge = 1.24;

const List<double> appTextScalePresets = <double>[
  appTextScaleDefault,
  appTextScaleLarge,
  appTextScaleXLarge,
];

/// App-level text-size preset from Mehr → Darstellung.
///
/// Delegates to the persisted appearance controller; the value applies
/// immediately and is persisted in `user_preferences`.
@riverpod
class AppTextScalePreset extends _$AppTextScalePreset {
  @override
  double build() {
    return ref.watch(appearanceControllerProvider).textScale;
  }

  void select(double value) {
    if (!appTextScalePresets.contains(value)) {
      return;
    }
    unawaited(
      ref.read(appearanceControllerProvider.notifier).setTextScale(value),
    );
  }
}

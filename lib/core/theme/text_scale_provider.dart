import 'package:riverpod_annotation/riverpod_annotation.dart';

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
/// Persistence is added with Ticket 02; the default is 1.0.
@riverpod
class AppTextScalePreset extends _$AppTextScalePreset {
  @override
  double build() => appTextScaleDefault;

  void select(double value) {
    if (!appTextScalePresets.contains(value)) {
      return;
    }
    state = value;
  }
}

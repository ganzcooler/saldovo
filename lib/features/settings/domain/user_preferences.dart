import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_preferences.freezed.dart';

enum AppThemeMode { system, light, dark }

const double minTextScale = 1.0;
const double mediumTextScale = 1.12;
const double largeTextScale = 1.24;

const List<double> allowedTextScales = <double>[
  minTextScale,
  mediumTextScale,
  largeTextScale,
];

@freezed
abstract class UserPreferences with _$UserPreferences {
  const factory UserPreferences({
    @Default(AppThemeMode.system) AppThemeMode themeMode,
    @Default(minTextScale) double textScale,
    @Default(false) bool onboardingCompleted,
  }) = _UserPreferences;
}

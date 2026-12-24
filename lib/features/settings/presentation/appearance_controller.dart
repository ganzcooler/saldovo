import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/user_preferences.dart';
import '../data/user_preferences_repository_provider.dart';

part 'appearance_controller.freezed.dart';
part 'appearance_controller.g.dart';

@freezed
abstract class AppearanceState with _$AppearanceState {
  const factory AppearanceState({
    @Default(AppThemeMode.system) AppThemeMode themeMode,
    @Default(minTextScale) double textScale,
    Object? writeError,
  }) = _AppearanceState;
}

enum _AppearanceField { themeMode, textScale }

@immutable
class _FailedWrite {
  const _FailedWrite({
    required this.field,
    required this.value,
    required this.previous,
  });

  final _AppearanceField field;
  final Object value;
  final AppearanceState previous;
}

@Riverpod(keepAlive: true)
class AppearanceController extends _$AppearanceController {
  int _operation = 0;
  _FailedWrite? _failed;

  @override
  AppearanceState build() => const AppearanceState();

  /// Applies persisted preferences before the shell becomes visible.
  void hydrateFrom(UserPreferences preferences) {
    _operation++;
    _failed = null;
    state = AppearanceState(
      themeMode: preferences.themeMode,
      textScale: preferences.textScale,
    );
  }

  Future<void> setThemeMode(AppThemeMode mode) {
    return _apply(_AppearanceField.themeMode, mode);
  }

  Future<void> setTextScale(double scale) {
    if (!allowedTextScales.contains(scale)) {
      return Future<void>.value();
    }
    return _apply(_AppearanceField.textScale, scale);
  }

  Future<void> retry() {
    final _FailedWrite? failed = _failed;
    if (failed == null) {
      return Future<void>.value();
    }
    return _write(failed, revertedState: state.copyWith(writeError: null));
  }

  Future<void> _apply(_AppearanceField field, Object value) {
    final _FailedWrite failed = _FailedWrite(
      field: field,
      value: value,
      previous: state.copyWith(writeError: null),
    );
    return _write(failed, revertedState: state.copyWith(writeError: null));
  }

  Future<void> _write(
    _FailedWrite failed, {
    required AppearanceState revertedState,
  }) async {
    final int operation = ++_operation;
    _failed = failed;
    state = _withValue(revertedState, failed.field, failed.value);
    try {
      switch (failed.field) {
        case _AppearanceField.themeMode:
          await ref
              .read(userPreferencesRepositoryProvider)
              .setThemeMode(failed.value as AppThemeMode);
        case _AppearanceField.textScale:
          await ref
              .read(userPreferencesRepositoryProvider)
              .setTextScale(failed.value as double);
      }
      if (_operation != operation) {
        return;
      }
      _failed = null;
      state = state.copyWith(writeError: null);
    } on Object catch (error) {
      if (_operation != operation) {
        return;
      }
      _failed = failed;
      state = revertedState.copyWith(writeError: error);
    }
  }

  AppearanceState _withValue(
    AppearanceState base,
    _AppearanceField field,
    Object value,
  ) {
    return switch (field) {
      _AppearanceField.themeMode => base.copyWith(
        themeMode: value as AppThemeMode,
      ),
      _AppearanceField.textScale => base.copyWith(textScale: value as double),
    };
  }
}

import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/user_preferences_repository_provider.dart';
import '../domain/user_preferences.dart';
import '../domain/user_preferences_repository.dart';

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

sealed class _AppearanceWrite {
  const _AppearanceWrite();

  _AppearanceField get field;

  Future<void> persist(UserPreferencesRepository repository);

  AppearanceState applyTo(AppearanceState state);

  AppearanceState revertIn(AppearanceState state, AppearanceState persisted);
}

final class _ThemeWrite extends _AppearanceWrite {
  const _ThemeWrite(this.value);

  final AppThemeMode value;

  @override
  _AppearanceField get field => _AppearanceField.themeMode;

  @override
  Future<void> persist(UserPreferencesRepository repository) {
    return repository.setThemeMode(value);
  }

  @override
  AppearanceState applyTo(AppearanceState state) {
    return state.copyWith(themeMode: value, writeError: null);
  }

  @override
  AppearanceState revertIn(AppearanceState state, AppearanceState persisted) {
    return state.copyWith(themeMode: persisted.themeMode);
  }
}

final class _TextScaleWrite extends _AppearanceWrite {
  const _TextScaleWrite(this.value);

  final double value;

  @override
  _AppearanceField get field => _AppearanceField.textScale;

  @override
  Future<void> persist(UserPreferencesRepository repository) {
    return repository.setTextScale(value);
  }

  @override
  AppearanceState applyTo(AppearanceState state) {
    return state.copyWith(textScale: value, writeError: null);
  }

  @override
  AppearanceState revertIn(AppearanceState state, AppearanceState persisted) {
    return state.copyWith(textScale: persisted.textScale);
  }
}

@Riverpod(keepAlive: true)
class AppearanceController extends _$AppearanceController {
  int _themeOperation = 0;
  int _textScaleOperation = 0;
  Future<void> _queue = Future<void>.value();
  AppearanceState _persisted = const AppearanceState();
  _AppearanceWrite? _failed;

  @override
  AppearanceState build() => const AppearanceState();

  /// Applies persisted preferences before the shell becomes visible.
  void hydrateFrom(UserPreferences preferences) {
    _themeOperation++;
    _textScaleOperation++;
    _failed = null;
    _persisted = AppearanceState(
      themeMode: preferences.themeMode,
      textScale: preferences.textScale,
    );
    state = _persisted;
  }

  Future<void> setThemeMode(AppThemeMode mode) {
    return _dispatch(_ThemeWrite(mode));
  }

  Future<void> setTextScale(double scale) {
    if (!allowedTextScales.contains(scale)) {
      return Future<void>.value();
    }
    return _dispatch(_TextScaleWrite(scale));
  }

  Future<void> retry() {
    final _AppearanceWrite? failed = _failed;
    if (failed == null) {
      return Future<void>.value();
    }
    return _dispatch(failed);
  }

  Future<void> _dispatch(_AppearanceWrite write) {
    _failed = write;
    state = write.applyTo(state);
    final int operation = _nextOperation(write.field);
    final Completer<void> done = Completer<void>();
    _queue = _queue.then((_) async {
      if (!_isLatest(write.field, operation)) {
        done.complete();
        return;
      }
      try {
        await write.persist(ref.read(userPreferencesRepositoryProvider));
        _persisted = write.applyTo(_persisted);
        if (_isLatest(write.field, operation)) {
          if (identical(_failed, write) || _failed == null) {
            _failed = null;
            state = state.copyWith(writeError: null);
          }
        }
      } on Exception catch (error) {
        if (_isLatest(write.field, operation)) {
          _failed = write;
          state = write.revertIn(state, _persisted).copyWith(writeError: error);
        }
      } finally {
        if (!done.isCompleted) {
          done.complete();
        }
      }
    });
    return done.future;
  }

  int _nextOperation(_AppearanceField field) {
    return switch (field) {
      _AppearanceField.themeMode => ++_themeOperation,
      _AppearanceField.textScale => ++_textScaleOperation,
    };
  }

  bool _isLatest(_AppearanceField field, int operation) {
    return switch (field) {
      _AppearanceField.themeMode => operation == _themeOperation,
      _AppearanceField.textScale => operation == _textScaleOperation,
    };
  }
}

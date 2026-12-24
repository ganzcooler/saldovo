import 'package:flutter/foundation.dart';

enum BootstrapStage { starting, locked, ready, failure }

/// State machine for app startup: `starting → locked → ready | failure`.
@immutable
class BootstrapState {
  const BootstrapState.starting()
    : stage = BootstrapStage.starting,
      error = null,
      onboardingCompleted = false;

  const BootstrapState.locked()
    : stage = BootstrapStage.locked,
      error = null,
      onboardingCompleted = false;

  const BootstrapState.ready({this.onboardingCompleted = false})
    : stage = BootstrapStage.ready,
      error = null;

  const BootstrapState.failure(this.error)
    : stage = BootstrapStage.failure,
      onboardingCompleted = false;

  final BootstrapStage stage;

  /// Technical error for logging/diagnostics; never shown raw in the UI.
  final Object? error;

  /// Persisted preference read when bootstrap reaches [BootstrapStage.ready].
  final bool onboardingCompleted;

  bool get isReady => stage == BootstrapStage.ready;

  @override
  bool operator ==(Object other) {
    return other is BootstrapState &&
        other.stage == stage &&
        other.error == error &&
        other.onboardingCompleted == onboardingCompleted;
  }

  @override
  int get hashCode => Object.hash(stage, error, onboardingCompleted);
}

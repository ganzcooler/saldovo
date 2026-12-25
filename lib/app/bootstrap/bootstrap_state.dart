import 'package:flutter/foundation.dart';

enum BootstrapStage {
  starting,
  locked,
  resetting,
  resetFailure,
  ready,
  failure,
  emergency,
}

/// State machine for app startup: `starting → locked → ready | failure`.
@immutable
class BootstrapState {
  const BootstrapState.starting()
    : stage = BootstrapStage.starting,
      error = null,
      onboardingCompleted = false,
      awaitingUnlock = false;

  const BootstrapState.locked({this.awaitingUnlock = false})
    : stage = BootstrapStage.locked,
      error = null,
      onboardingCompleted = false;

  const BootstrapState.resetting()
    : stage = BootstrapStage.resetting,
      error = null,
      onboardingCompleted = false,
      awaitingUnlock = false;

  const BootstrapState.resetFailure(this.error)
    : stage = BootstrapStage.resetFailure,
      onboardingCompleted = false,
      awaitingUnlock = false;

  const BootstrapState.ready({this.onboardingCompleted = false})
    : stage = BootstrapStage.ready,
      error = null,
      awaitingUnlock = false;

  const BootstrapState.failure(this.error)
    : stage = BootstrapStage.failure,
      onboardingCompleted = false,
      awaitingUnlock = false;

  const BootstrapState.emergency(this.error)
    : stage = BootstrapStage.emergency,
      onboardingCompleted = false,
      awaitingUnlock = false;

  final BootstrapStage stage;

  /// Technical error for logging/diagnostics; never shown raw in the UI.
  final Object? error;

  /// Persisted preference read when bootstrap reaches [BootstrapStage.ready].
  final bool onboardingCompleted;

  /// Whether [BootstrapStage.locked] is waiting for the App Lock gate rather
  /// than preparing data during startup.
  final bool awaitingUnlock;

  bool get isReady => stage == BootstrapStage.ready;

  @override
  bool operator ==(Object other) {
    return other is BootstrapState &&
        other.stage == stage &&
        other.error == error &&
        other.onboardingCompleted == onboardingCompleted &&
        other.awaitingUnlock == awaitingUnlock;
  }

  @override
  int get hashCode =>
      Object.hash(stage, error, onboardingCompleted, awaitingUnlock);
}

import 'package:flutter/foundation.dart';

enum BootstrapStage { starting, locked, ready, failure }

/// State machine for app startup: `starting → locked → ready | failure`.
@immutable
class BootstrapState {
  const BootstrapState.starting()
    : stage = BootstrapStage.starting,
      error = null;

  const BootstrapState.locked() : stage = BootstrapStage.locked, error = null;

  const BootstrapState.ready() : stage = BootstrapStage.ready, error = null;

  const BootstrapState.failure(this.error) : stage = BootstrapStage.failure;

  final BootstrapStage stage;

  /// Technical error for logging/diagnostics; never shown raw in the UI.
  final Object? error;

  bool get isReady => stage == BootstrapStage.ready;

  @override
  bool operator ==(Object other) {
    return other is BootstrapState &&
        other.stage == stage &&
        other.error == error;
  }

  @override
  int get hashCode => Object.hash(stage, error);
}

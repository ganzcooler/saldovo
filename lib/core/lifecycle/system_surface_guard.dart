import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'system_surface_guard.g.dart';

/// Tracks active system surfaces (biometric dialog, file picker, share sheet)
/// that temporarily pause the Flutter activity but must not trigger App Lock.
class SystemSurfaceGuard {
  int _depth = 0;

  bool get isActive => _depth > 0;

  Future<T> run<T>(Future<T> Function() action) async {
    _depth++;
    try {
      return await action();
    } finally {
      _depth--;
    }
  }
}

@Riverpod(keepAlive: true)
SystemSurfaceGuard systemSurfaceGuard(Ref ref) => SystemSurfaceGuard();

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../logging/app_logger.dart';
import '../router/router.dart';
import '../widgets/app_unexpected_error_view.dart';

/// Installs global error handlers that log technical details without financial
/// data and show a generic German fallback instead of Flutter's red screen.
void installGlobalErrorHandlers({AppLogger? logger}) {
  final AppLogger log = logger ?? AppLogger('ui');

  FlutterError.onError = (FlutterErrorDetails details) {
    log.error(
      'ui.uncaught_error',
      error: details.exception,
      stackTrace: details.stack,
    );
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    log.error('async.uncaught_error', error: error, stackTrace: stack);
    return true;
  };

  ErrorWidget.builder = (FlutterErrorDetails details) {
    log.error(
      'ui.build_error',
      error: details.exception,
      stackTrace: details.stack,
    );
    return Builder(
      builder: (BuildContext context) {
        final GoRouter? router = GoRouter.maybeOf(context);
        return AppUnexpectedErrorView(
          message: AppUnexpectedErrorView.fallbackMessage,
          onRetry: router?.refresh,
          onGoHome: router == null
              ? null
              : () => const StartRoute().go(context),
        );
      },
    );
  };
}

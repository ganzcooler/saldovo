import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_info/app_info.dart';
import '../../../core/app_info/app_info_providers.dart';
import '../../../core/logging/app_logger.dart';

part 'app_info_provider.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

/// Reads the installed app version/build for the More hub and diagnostics.
///
/// Expected unavailable-platform failures degrade to a null value so the UI
/// can show the em dash without blocking navigation. Unexpected failures are
/// logged by technical error type only and also degrade to the em dash.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<AppInfo?> appInfo(Ref ref) async {
  try {
    return await ref.watch(appInfoReaderProvider).read();
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  } on Exception catch (error, stackTrace) {
    AppLogger('app_info')
        .error('app_info.load_failed', error: error, stackTrace: stackTrace);
    return null;
  }
}

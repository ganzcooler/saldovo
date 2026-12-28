import 'dart:io';

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:path_provider/path_provider.dart';

/// Platform directory kinds resolved by [resolveDeviceDirectory].
enum DeviceDirectoryKind { applicationSupport, temporary }

/// Resolves a platform directory for on-device storage.
///
/// Widget tests run without the path_provider platform channel, so the
/// fallback uses a fresh temporary directory instead of crashing.
Future<Directory> resolveDeviceDirectory({
  required DeviceDirectoryKind kind,
  required String fallbackPrefix,
}) async {
  Future<Directory> platform() {
    return switch (kind) {
      DeviceDirectoryKind.applicationSupport =>
        getApplicationSupportDirectory(),
      DeviceDirectoryKind.temporary => getTemporaryDirectory(),
    };
  }

  if (Platform.environment['FLUTTER_TEST'] == 'true') {
    return Directory.systemTemp.createTempSync(fallbackPrefix);
  }
  try {
    return await platform();
  } on MissingPluginException {
    return Directory.systemTemp.createTempSync(fallbackPrefix);
  }
}

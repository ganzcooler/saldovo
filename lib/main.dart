import 'package:cryptography_flutter/cryptography_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/errors/global_error_handlers.dart';
import 'core/logging/app_logger.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Kept explicit per the backup design; the plugin auto-enables in newer
  // versions but calling this is harmless and documents the dependency.
  // ignore: deprecated_member_use
  FlutterCryptography.enable();
  await AppLogging.configureForApp();
  installGlobalErrorHandlers();
  runApp(const ProviderScope(child: SaldovoApp()));
}

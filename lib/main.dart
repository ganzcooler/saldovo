import 'package:cryptography_flutter/cryptography_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/errors/global_error_handlers.dart';
import 'core/logging/app_logger.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The backup format contract requires enabling the pinned plugin family
  // explicitly; newer Flutter versions also auto-register it.
  // ignore: deprecated_member_use
  FlutterCryptography.enable();
  await AppLogging.configureForApp();
  installGlobalErrorHandlers();
  runApp(const ProviderScope(child: SaldovoApp()));
}

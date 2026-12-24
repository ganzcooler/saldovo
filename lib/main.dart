import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/errors/global_error_handlers.dart';
import 'core/l10n/app_formats.dart';
import 'core/logging/app_logger.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppLogging.configureForApp();
  installGlobalErrorHandlers();
  await AppFormats.initialize();
  runApp(const ProviderScope(child: SaldovoApp()));
}

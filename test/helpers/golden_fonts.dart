import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'pump_app.dart';

bool _loaded = false;

/// Loads the bundled test fonts (Roboto + Material Icons) into the test
/// engine so goldens never depend on host system fonts.
Future<void> loadGoldenFonts() async {
  if (_loaded) {
    return;
  }
  await _loadFamily('Roboto', const <String>[
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]);
  await _loadFamily('MaterialIcons', const <String>[
    'MaterialIcons-Regular.otf',
  ]);
  _loaded = true;
}

Future<void> _loadFamily(String family, List<String> files) async {
  final FontLoader loader = FontLoader(family);
  for (final String name in files) {
    final Uint8List bytes = await File('test/fixtures/fonts/$name')
        .readAsBytes();
    loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// Pumps a widget in the real Saldovo light/dark theme with bundled fonts,
/// German localizations, fixed 100 % text scale and reduced motion.
Future<void> pumpGoldenWidget(
  WidgetTester tester,
  Widget home, {
  Brightness brightness = Brightness.light,
  Size size = const Size(412, 915),
  List<Override> overrides = const <Override>[],
}) async {
  await loadGoldenFonts();
  await pumpTestApp(
    tester,
    home,
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    textScaler: TextScaler.noScaling,
    disableAnimations: true,
    surfaceSize: size,
    fontFamily: 'Roboto',
    overrides: overrides,
  );
  await tester.pumpAndSettle();
}

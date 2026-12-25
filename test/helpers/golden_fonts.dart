import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/theme/app_theme.dart';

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
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final bool dark = brightness == Brightness.dark;
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightWithFontFamily('Roboto'),
        darkTheme: AppTheme.darkWithFontFamily('Roboto'),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: const Locale('de', 'DE'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (BuildContext context, Widget? child) {
          final MediaQueryData data = MediaQuery.of(context);
          return MediaQuery(
            data: data.copyWith(
              textScaler: TextScaler.noScaling,
              disableAnimations: true,
            ),
            child: DefaultTextStyle(
              style: DefaultTextStyle.of(context).style
                  .copyWith(fontFamily: 'Roboto'),
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

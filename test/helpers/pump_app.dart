import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/theme/app_theme.dart';

/// Wraps a widget in the Saldovo MaterialApp with German localizations.
Future<void> pumpTestApp(
  WidgetTester tester,
  Widget home, {
  ThemeData? theme,
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1,
  TextScaler? textScaler,
  bool disableAnimations = false,
  Size? surfaceSize,
  String? fontFamily,
  List<Override> overrides = const <Override>[],
}) async {
  if (surfaceSize != null) {
    await tester.binding.setSurfaceSize(surfaceSize);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }
  ThemeData withFont(ThemeData base) {
    if (fontFamily == null) {
      return base;
    }
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: fontFamily),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: fontFamily),
    );
  }

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: withFont(theme ?? AppTheme.light()),
        darkTheme: withFont(AppTheme.dark()),
        themeMode: themeMode,
        locale: const Locale('de', 'DE'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (BuildContext context, Widget? child) {
          final MediaQueryData data = MediaQuery.of(context);
          final Widget content = child ?? const SizedBox.shrink();
          return MediaQuery(
            data: data.copyWith(
              textScaler: textScaler ?? TextScaler.linear(textScale),
              disableAnimations: disableAnimations,
            ),
            child: fontFamily == null
                ? content
                : DefaultTextStyle(
                    style: DefaultTextStyle.of(context).style
                        .copyWith(fontFamily: fontFamily),
                    child: content,
                  ),
          );
        },
        home: home,
      ),
    ),
  );
  await tester.pump();
}

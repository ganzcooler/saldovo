import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n/l10n.dart';
import '../core/theme/app_text_scaler.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/text_scale_provider.dart';
import '../core/router/router.dart';

/// Root widget: fixed Saldovo themes, German locale, router and text scaling.
class SaldovoApp extends ConsumerStatefulWidget {
  const SaldovoApp({super.key, this.router});

  /// Optional router override for tests.
  final GoRouter? router;

  @override
  ConsumerState<SaldovoApp> createState() => _SaldovoAppState();
}

class _SaldovoAppState extends ConsumerState<SaldovoApp> {
  late final GoRouter _router;
  late final bool _ownsRouter;

  @override
  void initState() {
    super.initState();
    _ownsRouter = widget.router == null;
    _router = widget.router ?? createAppRouter();
  }

  @override
  void dispose() {
    if (_ownsRouter) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double textScalePreset = ref.watch(appTextScalePresetProvider);
    return MaterialApp.router(
      onGenerateTitle: (BuildContext context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      themeAnimationDuration: Duration.zero,
      locale: const Locale('de', 'DE'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: _router,
      builder: (BuildContext context, Widget? child) {
        final MediaQueryData mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: AppTextScaler(
              system: mediaQuery.textScaler,
              preset: textScalePreset,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}

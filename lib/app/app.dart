import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'bootstrap/bootstrap_controller.dart';
import 'bootstrap/bootstrap_screen.dart';
import 'bootstrap/bootstrap_state.dart';
import '../core/diagnostics/diagnostics_last_error.dart';
import '../core/l10n/l10n.dart';
import '../core/router/router.dart';
import '../core/theme/app_text_scaler.dart';
import '../core/theme/app_theme.dart';
import '../features/app_lock/presentation/app_lock_controller.dart';
import '../features/onboarding/presentation/onboarding_welcome_screen.dart';
import '../features/recurring/presentation/recurring_catchup_controller.dart';
import '../features/settings/domain/user_preferences.dart';
import '../features/settings/presentation/appearance_controller.dart';

/// Root widget: fixed Saldovo themes, German locale, router, appearance and
/// bootstrap state machine.
class SaldovoApp extends ConsumerStatefulWidget {
  const SaldovoApp({super.key, this.router});

  /// Optional router override for tests.
  final GoRouter? router;

  @override
  ConsumerState<SaldovoApp> createState() => _SaldovoAppState();
}

class _SaldovoAppState extends ConsumerState<SaldovoApp>
    with WidgetsBindingObserver {
  late final GoRouter _router;
  late final bool _ownsRouter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsRouter = widget.router == null;
    _router = widget.router ?? createAppRouter();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsRouter) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) {
      return;
    }
    final AppLockController appLock = ref.read(
      appLockControllerProvider.notifier,
    );
    if (state == AppLifecycleState.paused) {
      appLock.onPaused();
      return;
    }
    if (state != AppLifecycleState.resumed) {
      return;
    }
    final bool lockedNow = appLock.onResumed();
    if (lockedNow) {
      return;
    }
    final BootstrapState bootstrap = ref.read(bootstrapControllerProvider);
    if (!bootstrap.isReady) {
      return;
    }
    unawaited(ref.read(recurringCatchUpControllerProvider.notifier).catchUp());
  }

  Widget _withTextScaler(
    BuildContext context,
    Widget? child,
    double textScalePreset,
  ) {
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
  }

  ThemeMode _flutterThemeMode(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.system => ThemeMode.system,
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark => ThemeMode.dark,
    };
  }

  Widget _scaledBuilder(
    BuildContext context,
    Widget? child,
    AppearanceState appearance,
  ) {
    return _withTextScaler(context, child, appearance.textScale);
  }

  Widget _plainApp(AppearanceState appearance, Widget home) {
    return MaterialApp(
      onGenerateTitle: (BuildContext context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _flutterThemeMode(appearance.themeMode),
      themeAnimationDuration: Duration.zero,
      locale: const Locale('de', 'DE'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (BuildContext context, Widget? child) =>
          _scaledBuilder(context, child, appearance),
      home: home,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keep the reactive last-error capture active from app start so errors
    // logged before Diagnostics opens are still available there and for export.
    ref.listen<String?>(diagnosticsLastErrorProvider, (_, _) {});
    ref.listen<BootstrapState>(bootstrapControllerProvider, (
      BootstrapState? previous,
      BootstrapState next,
    ) {
      if (next.stage == BootstrapStage.resetting &&
          previous?.stage != BootstrapStage.resetting) {
        _router.go('/start');
      }
    });
    final AppearanceState appearance = ref.watch(appearanceControllerProvider);
    final BootstrapState bootstrap = ref.watch(bootstrapControllerProvider);

    if (!bootstrap.isReady) {
      return _plainApp(appearance, BootstrapGate(state: bootstrap));
    }

    if (!bootstrap.onboardingCompleted) {
      return _plainApp(appearance, const OnboardingWelcomeScreen());
    }

    return MaterialApp.router(
      onGenerateTitle: (BuildContext context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _flutterThemeMode(appearance.themeMode),
      themeAnimationDuration: Duration.zero,
      locale: const Locale('de', 'DE'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: _router,
      builder: (BuildContext context, Widget? child) =>
          _scaledBuilder(context, child, appearance),
    );
  }
}

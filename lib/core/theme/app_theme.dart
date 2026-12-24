import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_motion.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

/// Fixed Saldovo Material 3 themes (no dynamic colour).
abstract final class AppTheme {
  /// Fixed seed for the colour scheme. Never replaced by Android dynamic colour.
  static const Color seedColor = Color(0xFF1E5B45);

  static ThemeData light() => _build(SaldovoColors.light, Brightness.light);

  static ThemeData dark() => _build(SaldovoColors.dark, Brightness.dark);

  static ThemeData _build(SaldovoColors colors, Brightness brightness) {
    final ColorScheme scheme =
        ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: brightness,
        ).copyWith(
          primary: colors.primary,
          onPrimary: colors.onPrimary,
          primaryContainer: colors.primarySoft,
          onPrimaryContainer: colors.ink,
          secondary: colors.accent,
          onSecondary: brightness == Brightness.light ? colors.ink : colors.bg,
          secondaryContainer: colors.accentSoft,
          onSecondaryContainer: colors.accentText,
          error: colors.negative,
          onError: brightness == Brightness.light ? colors.surface : colors.bg,
          surface: colors.surface,
          onSurface: colors.ink,
          surfaceDim: colors.bg,
          surfaceBright: colors.surface,
          surfaceContainerLowest: colors.surface,
          surfaceContainerLow: colors.surface,
          surfaceContainer: colors.surface,
          surfaceContainerHigh: colors.surface2,
          surfaceContainerHighest: colors.surface2,
          surfaceTint: Colors.transparent,
          outline: colors.muted,
          outlineVariant: colors.line,
        );

    final WidgetStateProperty<BorderSide?> focusSide =
        WidgetStateProperty.resolveWith<BorderSide?>((states) {
          if (states.contains(WidgetState.focused)) {
            return BorderSide(
              color: colors.focus,
              width: SaldovoSizes.focusRingWidth,
            );
          }
          return null;
        });

    final ButtonStyle filledButton = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll<Size>(
        Size(SaldovoSizes.minTouchTarget, SaldovoSizes.minTouchTarget),
      ),
      padding: const WidgetStatePropertyAll<EdgeInsets>(
        EdgeInsets.symmetric(horizontal: SaldovoSpacing.lg),
      ),
      shape: const WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(SaldovoRadii.pill)),
        ),
      ),
      textStyle: const WidgetStatePropertyAll<TextStyle>(
        SaldovoTypography.button,
      ),
      backgroundColor: WidgetStatePropertyAll<Color>(colors.primary),
      foregroundColor: WidgetStatePropertyAll<Color>(colors.onPrimary),
      overlayColor: WidgetStatePropertyAll<Color>(
        colors.onPrimary.withValues(alpha: 0.12),
      ),
      side: focusSide,
    );

    final ButtonStyle outlinedButton = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll<Size>(
        Size(SaldovoSizes.minTouchTarget, SaldovoSizes.minTouchTarget),
      ),
      padding: const WidgetStatePropertyAll<EdgeInsets>(
        EdgeInsets.symmetric(horizontal: SaldovoSpacing.lg),
      ),
      shape: const WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(SaldovoRadii.pill)),
        ),
      ),
      textStyle: const WidgetStatePropertyAll<TextStyle>(
        SaldovoTypography.button,
      ),
      foregroundColor: WidgetStatePropertyAll<Color>(colors.primary),
      side: WidgetStateProperty.resolveWith<BorderSide?>((states) {
        if (states.contains(WidgetState.focused)) {
          return BorderSide(
            color: colors.focus,
            width: SaldovoSizes.focusRingWidth,
          );
        }
        return BorderSide(color: colors.primary);
      }),
    );

    final ButtonStyle textButton = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll<Size>(
        Size(SaldovoSizes.minTouchTarget, SaldovoSizes.minTouchTarget),
      ),
      padding: const WidgetStatePropertyAll<EdgeInsets>(
        EdgeInsets.symmetric(horizontal: SaldovoSpacing.sm),
      ),
      shape: const WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(SaldovoRadii.pill)),
        ),
      ),
      textStyle: const WidgetStatePropertyAll<TextStyle>(
        SaldovoTypography.button,
      ),
      foregroundColor: WidgetStatePropertyAll<Color>(colors.primary),
      side: focusSide,
    );

    final ButtonStyle iconButton = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll<Size>(
        Size(SaldovoSizes.minTouchTarget, SaldovoSizes.minTouchTarget),
      ),
      shape: const WidgetStatePropertyAll<OutlinedBorder>(CircleBorder()),
      foregroundColor: WidgetStatePropertyAll<Color>(colors.ink),
      side: focusSide,
    );

    final InputBorder inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(SaldovoRadii.field),
      borderSide: BorderSide(color: colors.muted),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.bg,
      canvasColor: colors.bg,
      fontFamily: null,
      textTheme: SaldovoTypography.textTheme(colors),
      primaryTextTheme: SaldovoTypography.textTheme(colors),
      extensions: <ThemeExtension<dynamic>>[colors],
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      focusColor: colors.focus,
      dividerColor: colors.line,
      disabledColor: colors.muted.withValues(alpha: 0.5),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: AppPageTransitionsBuilder(),
          TargetPlatform.iOS: AppPageTransitionsBuilder(),
          TargetPlatform.linux: AppPageTransitionsBuilder(),
          TargetPlatform.macOS: AppPageTransitionsBuilder(),
          TargetPlatform.windows: AppPageTransitionsBuilder(),
          TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
        },
      ),
      iconTheme: IconThemeData(color: colors.ink, size: SaldovoSizes.icon),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.bg,
        foregroundColor: colors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: SaldovoTypography.title.copyWith(color: colors.ink),
      ),
      filledButtonTheme: FilledButtonThemeData(style: filledButton),
      outlinedButtonTheme: OutlinedButtonThemeData(style: outlinedButton),
      textButtonTheme: TextButtonThemeData(style: textButton),
      iconButtonTheme: IconButtonThemeData(style: iconButton),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: SaldovoSpacing.md,
          vertical: SaldovoSpacing.sm,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SaldovoRadii.field),
          borderSide: BorderSide(
            color: colors.focus,
            width: SaldovoSizes.focusRingWidth,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SaldovoRadii.field),
          borderSide: const BorderSide(width: SaldovoSizes.focusRingWidth),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SaldovoRadii.field),
          borderSide: BorderSide(
            color: colors.focus,
            width: SaldovoSizes.focusRingWidth,
          ),
        ),
        labelStyle: TextStyle(color: colors.muted),
        floatingLabelStyle: TextStyle(color: colors.primary),
        hintStyle: TextStyle(color: colors.muted),
        errorStyle: TextStyle(color: colors.negative),
        errorMaxLines: 4,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.snackBg,
        contentTextStyle: TextStyle(
          color: colors.snackInk,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: colors.snackAction,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SaldovoRadii.card),
        ),
        titleTextStyle: SaldovoTypography.title.copyWith(color: colors.ink),
        contentTextStyle: SaldovoTypography.body.copyWith(color: colors.ink),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: colors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(SaldovoRadii.card),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SaldovoRadii.card),
          side: BorderSide(color: colors.line),
        ),
      ),
      dividerTheme: DividerThemeData(color: colors.line, thickness: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.surface2,
        circularTrackColor: colors.surface2,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.primary,
        selectionColor: colors.primary.withValues(alpha: 0.25),
        selectionHandleColor: colors.primary,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colors.snackBg,
          borderRadius: BorderRadius.circular(SaldovoRadii.fieldSmall),
        ),
        textStyle: TextStyle(color: colors.snackInk, fontSize: 12),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SaldovoRadii.field),
        ),
        textStyle: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
      ),
    );
  }
}

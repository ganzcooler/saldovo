import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_motion.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

/// Fixed Saldovo Material 3 themes (no dynamic colour).
abstract final class AppTheme {
  /// Fixed seed for the colour scheme. Never replaced by Android dynamic colour.
  static const Color seedColor = Color(0xFF1E5B45);

  static final ThemeData lightTheme = _build(
    SaldovoColors.light,
    Brightness.light,
  );

  static final ThemeData darkTheme = _build(
    SaldovoColors.dark,
    Brightness.dark,
  );

  static ThemeData light() => lightTheme;

  static ThemeData dark() => darkTheme;

  /// Golden-test theme with the bundled Roboto font loaded under `Roboto`.
  /// Production keeps the system sans font (no app font asset, spec §5.2).
  static ThemeData lightWithFontFamily(String fontFamily) =>
      _build(SaldovoColors.light, Brightness.light, fontFamily: fontFamily);

  static ThemeData darkWithFontFamily(String fontFamily) =>
      _build(SaldovoColors.dark, Brightness.dark, fontFamily: fontFamily);

  static ThemeData _build(
    SaldovoColors colors,
    Brightness brightness, {
    String? fontFamily,
  }) {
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
          onSecondary: colors.onAccent,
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

    WidgetStateProperty<BorderSide?> focusSide(
      BorderSide? idle, {
      Color? focusedColor,
    }) {
      return WidgetStateProperty.resolveWith<BorderSide?>((states) {
        if (states.contains(WidgetState.focused)) {
          return BorderSide(
            color: focusedColor ?? colors.focus,
            width: SaldovoSizes.focusRingWidth,
          );
        }
        return idle;
      });
    }

    ButtonStyle buttonBase({
      required Color foreground,
      Color? background,
      WidgetStateProperty<BorderSide?>? side,
      EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
        horizontal: SaldovoSpacing.lg,
      ),
    }) {
      return ButtonStyle(
        minimumSize: const WidgetStatePropertyAll<Size>(
          Size(SaldovoSizes.minTouchTarget, SaldovoSizes.minTouchTarget),
        ),
        padding: WidgetStatePropertyAll<EdgeInsetsGeometry>(padding),
        shape: const WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(SaldovoRadii.pill)),
          ),
        ),
        textStyle: const WidgetStatePropertyAll<TextStyle>(
          SaldovoTypography.button,
        ),
        backgroundColor: background == null
            ? null
            : WidgetStatePropertyAll<Color>(background),
        foregroundColor: WidgetStatePropertyAll<Color>(foreground),
        side: side ?? focusSide(null),
      );
    }

    final ButtonStyle filledButton = buttonBase(
      foreground: colors.onPrimary,
      background: colors.primary,
      side: focusSide(null, focusedColor: colors.onPrimary),
    );

    final ButtonStyle outlinedButton = buttonBase(
      foreground: colors.primary,
      side: focusSide(BorderSide(color: colors.primary)),
    );

    final ButtonStyle textButton = buttonBase(
      foreground: colors.primary,
      padding: const EdgeInsets.symmetric(horizontal: SaldovoSpacing.sm),
    );

    final ButtonStyle iconButton = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll<Size>(
        Size(SaldovoSizes.minTouchTarget, SaldovoSizes.minTouchTarget),
      ),
      shape: const WidgetStatePropertyAll<OutlinedBorder>(CircleBorder()),
      foregroundColor: WidgetStatePropertyAll<Color>(colors.ink),
      side: focusSide(null),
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
      fontFamily: fontFamily,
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
        contentTextStyle: SaldovoTypography.snackbar.copyWith(
          color: colors.snackInk,
        ),
        actionTextColor: colors.snackAction,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SaldovoRadii.field),
        ),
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
        textStyle: SaldovoTypography.tooltip.copyWith(color: colors.snackInk),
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

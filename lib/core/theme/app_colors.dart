import 'package:material_ui/material_ui.dart';

/// The fixed Saldovo colour tokens for the D design direction.
///
/// Light and dark values are deliberately fixed; no dynamic colour is used.
@immutable
class SaldovoColors extends ThemeExtension<SaldovoColors> {
  const SaldovoColors({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.line,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.accent,
    required this.onAccent,
    required this.accentText,
    required this.accentSoft,
    required this.positive,
    required this.negative,
    required this.negativeSoft,
    required this.iconBg,
    required this.nav,
    required this.snackBg,
    required this.snackInk,
    required this.snackAction,
    required this.focus,
    required this.shadow,
  });

  /// Warm page background.
  final Color bg;

  /// Card and sheet surface.
  final Color surface;

  /// Secondary surface for chips, tracks and pressed states.
  final Color surface2;

  /// Primary text colour.
  final Color ink;

  /// Secondary text colour. Meets AA on bg/surface/surface2.
  final Color muted;

  /// Purely decorative (icons, dividers). Never used for text.
  final Color faint;

  /// Decorative hairline separators.
  final Color line;

  /// Fixed brand primary (Saldovo green).
  final Color primary;

  /// Text/icon colour on [primary].
  final Color onPrimary;

  /// Soft primary container.
  final Color primarySoft;

  /// Warm accent for bars, areas and graphics only.
  final Color accent;

  /// Text/icon colour on [accent]; meets AA on the accent fill.
  final Color onAccent;

  /// Accent variant for small text; meets AA on all surfaces.
  final Color accentText;

  /// Soft accent container.
  final Color accentSoft;

  /// Positive money amounts and status.
  final Color positive;

  /// Negative money amounts and destructive actions.
  final Color negative;

  /// Soft negative container.
  final Color negativeSoft;

  /// Neutral icon background.
  final Color iconBg;

  /// Navigation dock background.
  final Color nav;

  /// Snackbar background.
  final Color snackBg;

  /// Snackbar foreground.
  final Color snackInk;

  /// Snackbar action label.
  final Color snackAction;

  /// Focus ring colour; meets 3:1 against all surfaces.
  final Color focus;

  /// Fixed decorative shadow colour.
  final Color shadow;

  static const SaldovoColors light = SaldovoColors(
    bg: Color(0xFFF5F2EB),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFECE7DD),
    ink: Color(0xFF1C231F),
    muted: Color(0xFF5F6862),
    faint: Color(0xFF8B938D),
    line: Color(0xFFE3DCCF),
    primary: Color(0xFF1E5B45),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFDDEAE2),
    accent: Color(0xFFB4763B),
    onAccent: Color(0xFF121614),
    accentText: Color(0xFF8A5526),
    accentSoft: Color(0xFFF1E4D3),
    positive: Color(0xFF1F6B4A),
    negative: Color(0xFFA23C2C),
    negativeSoft: Color(0xFFF4DDD7),
    iconBg: Color(0xFFEFEAE0),
    nav: Color(0xFFFFFCF7),
    snackBg: Color(0xFF1C231F),
    snackInk: Color(0xFFF5F2EB),
    snackAction: Color(0xFFB9E0CB),
    focus: Color(0xFF1E5B45),
    shadow: Color(0x141C231F),
  );

  static const SaldovoColors dark = SaldovoColors(
    bg: Color(0xFF121614),
    surface: Color(0xFF1B211E),
    surface2: Color(0xFF242B27),
    ink: Color(0xFFF1F4F1),
    muted: Color(0xFFA6AFA9),
    faint: Color(0xFF7F8982),
    line: Color(0xFF2D3530),
    primary: Color(0xFF9ED2B7),
    onPrimary: Color(0xFF102E22),
    primarySoft: Color(0xFF233A2E),
    accent: Color(0xFFD7A46E),
    onAccent: Color(0xFF121614),
    accentText: Color(0xFFD7A46E),
    accentSoft: Color(0xFF3A2D20),
    positive: Color(0xFF8FD2AC),
    negative: Color(0xFFF0A091),
    negativeSoft: Color(0xFF3B2723),
    iconBg: Color(0xFF252D28),
    nav: Color(0xFF171D1A),
    snackBg: Color(0xFFE8EEE9),
    snackInk: Color(0xFF131816),
    snackAction: Color(0xFF1E5B45),
    focus: Color(0xFF9ED2B7),
    shadow: Color(0x33101614),
  );

  @override
  SaldovoColors copyWith({
    Color? bg,
    Color? surface,
    Color? surface2,
    Color? ink,
    Color? muted,
    Color? faint,
    Color? line,
    Color? primary,
    Color? onPrimary,
    Color? primarySoft,
    Color? accent,
    Color? onAccent,
    Color? accentText,
    Color? accentSoft,
    Color? positive,
    Color? negative,
    Color? negativeSoft,
    Color? iconBg,
    Color? nav,
    Color? snackBg,
    Color? snackInk,
    Color? snackAction,
    Color? focus,
    Color? shadow,
  }) {
    return SaldovoColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surface2: surface2 ?? this.surface2,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      faint: faint ?? this.faint,
      line: line ?? this.line,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primarySoft: primarySoft ?? this.primarySoft,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentText: accentText ?? this.accentText,
      accentSoft: accentSoft ?? this.accentSoft,
      positive: positive ?? this.positive,
      negative: negative ?? this.negative,
      negativeSoft: negativeSoft ?? this.negativeSoft,
      iconBg: iconBg ?? this.iconBg,
      nav: nav ?? this.nav,
      snackBg: snackBg ?? this.snackBg,
      snackInk: snackInk ?? this.snackInk,
      snackAction: snackAction ?? this.snackAction,
      focus: focus ?? this.focus,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  SaldovoColors lerp(ThemeExtension<SaldovoColors>? other, double t) {
    if (other is! SaldovoColors) {
      return this;
    }
    return SaldovoColors(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surface2: Color.lerp(surface2, other.surface2, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      faint: Color.lerp(faint, other.faint, t)!,
      line: Color.lerp(line, other.line, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      positive: Color.lerp(positive, other.positive, t)!,
      negative: Color.lerp(negative, other.negative, t)!,
      negativeSoft: Color.lerp(negativeSoft, other.negativeSoft, t)!,
      iconBg: Color.lerp(iconBg, other.iconBg, t)!,
      nav: Color.lerp(nav, other.nav, t)!,
      snackBg: Color.lerp(snackBg, other.snackBg, t)!,
      snackInk: Color.lerp(snackInk, other.snackInk, t)!,
      snackAction: Color.lerp(snackAction, other.snackAction, t)!,
      focus: Color.lerp(focus, other.focus, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension SaldovoColorsContext on BuildContext {
  /// The active Saldovo colour tokens.
  SaldovoColors get saldovoColors {
    final ThemeData theme = Theme.of(this);
    return theme.extension<SaldovoColors>() ??
        (theme.brightness == Brightness.dark
            ? SaldovoColors.dark
            : SaldovoColors.light);
  }
}

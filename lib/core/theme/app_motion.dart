import 'package:material_ui/material_ui.dart';

/// Motion helpers that respect the system reduced-motion setting.
abstract final class AppMotion {
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Collapses non-essential animations to zero when reduced motion is active.
  static Duration duration(BuildContext context, Duration normal) =>
      reduced(context) ? Duration.zero : normal;
}

/// Page transition that becomes instant when reduced motion is enabled.
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.reduced(context)) {
      return child;
    }
    return const FadeForwardsPageTransitionsBuilder().buildTransitions<T>(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

/// Animation duration constants shared by app components.
abstract final class AppDurations {
  static const Duration short = Duration(milliseconds: 160);
  static const Duration medium = Duration(milliseconds: 220);
  static const Duration skeletonDelay = Duration(milliseconds: 150);
}

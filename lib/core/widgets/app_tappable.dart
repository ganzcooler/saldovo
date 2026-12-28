import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Pressable surface with a 48 dp touch target and a visible focus ring.
///
/// Uses [InkWell] for keyboard activation and gestures; draws a 2 dp focus
/// outline in the token focus colour when focused.
class AppTappable extends StatefulWidget {
  const AppTappable({
    super.key,
    required this.child,
    this.onTap,
    this.semanticsLabel,
    this.selected,
    this.excludeSemantics = false,
    this.borderRadius,
    this.focusNode,
    this.autofocus = false,
    this.header = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticsLabel;
  final bool? selected;
  final bool excludeSemantics;
  final BorderRadius? borderRadius;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Whether this tappable is also a header (e.g. an interactive screen title).
  final bool header;

  @override
  State<AppTappable> createState() => _AppTappableState();
}

class _AppTappableState extends State<AppTappable> {
  FocusNode? _internalFocusNode;
  bool _hasFocus = false;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant AppTappable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      final FocusNode previous = oldWidget.focusNode ?? _internalFocusNode!;
      previous.removeListener(_handleFocusChange);
      _focusNode.addListener(_handleFocusChange);
      _hasFocus = _focusNode.hasFocus;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) {
      return;
    }
    setState(() {
      _hasFocus = _focusNode.hasFocus;
    });
  }

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    final BorderRadius radius =
        widget.borderRadius ?? BorderRadius.circular(SaldovoRadii.field);
    final Widget content = ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: SaldovoSizes.minTouchTarget,
        minHeight: SaldovoSizes.minTouchTarget,
      ),
      child: InkWell(
        focusNode: _focusNode,
        autofocus: widget.autofocus,
        onTap: widget.onTap,
        onFocusChange: (bool focused) {
          if (mounted) {
            setState(() => _hasFocus = focused);
          }
        },
        borderRadius: radius,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: _hasFocus
              ? BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: colors.focus,
                    width: SaldovoSizes.focusRingWidth,
                  ),
                )
              : const BoxDecoration(),
          child: widget.child,
        ),
      ),
    );

    return Semantics(
      button: widget.onTap != null,
      enabled: widget.onTap != null,
      header: widget.header,
      selected: widget.selected,
      focusable: widget.onTap != null,
      focused: _hasFocus,
      label: widget.semanticsLabel,
      onTap: widget.onTap,
      excludeSemantics: widget.excludeSemantics,
      child: Material(type: MaterialType.transparency, child: content),
    );
  }
}

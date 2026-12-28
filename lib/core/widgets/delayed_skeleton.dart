import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_tokens.dart';

/// Shows its structural skeleton child only after [delay] (~150 ms).
///
/// Fast local queries finish before the delay and never flash a skeleton.
/// Skeletons are static (no shimmer), so reduced motion needs no special path.
class DelayedSkeleton extends StatefulWidget {
  const DelayedSkeleton({
    super.key,
    required this.child,
    this.delay = AppDurations.skeletonDelay,
  });

  final Widget child;
  final Duration delay;

  @override
  State<DelayedSkeleton> createState() => _DelayedSkeletonState();
}

class _DelayedSkeletonState extends State<DelayedSkeleton> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant DelayedSkeleton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.delay != widget.delay) {
      _timer?.cancel();
      _visible = false;
      _startTimer();
    }
  }

  void _startTimer() {
    _timer = Timer(widget.delay, () {
      if (mounted) {
        setState(() => _visible = true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) {
      return const SizedBox.shrink();
    }
    return ExcludeSemantics(child: widget.child);
  }
}

/// Static skeleton block with token surface colour.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = SaldovoSizes.skeletonLineHeight,
    this.borderRadius,
  });

  final double? width;
  final double height;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.surface2,
        borderRadius:
            borderRadius ?? BorderRadius.circular(SaldovoSizes.skeletonRadius),
      ),
    );
  }
}

/// A structural skeleton row: leading block, two text lines, trailing block.
class SkeletonRow extends StatelessWidget {
  const SkeletonRow({
    super.key,
    this.showLeading = true,
    this.showTrailing = true,
  });

  final bool showLeading;
  final bool showTrailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SaldovoSpacing.md,
        vertical: SaldovoSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          if (showLeading) ...<Widget>[
            const SkeletonBox(
              width: SaldovoSizes.skeletonAvatar,
              height: SaldovoSizes.skeletonAvatar,
              borderRadius: BorderRadius.all(
                Radius.circular(SaldovoSizes.skeletonAvatar / 2),
              ),
            ),
            const SizedBox(width: SaldovoSpacing.sm),
          ],
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SkeletonBox(width: SaldovoSizes.skeletonLineWidth),
                SizedBox(height: SaldovoSpacing.xs),
                SkeletonBox(
                  width: SaldovoSizes.skeletonLineWidthShort,
                  height: SaldovoSizes.skeletonLineHeightSmall,
                ),
              ],
            ),
          ),
          if (showTrailing) ...<Widget>[
            const SizedBox(width: SaldovoSpacing.sm),
            const SkeletonBox(width: SaldovoSizes.skeletonTrailingWidth),
          ],
        ],
      ),
    );
  }
}

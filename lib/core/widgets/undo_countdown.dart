import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

/// Small accessible-hidden countdown shown under undo snackbar messages.
class UndoCountdown extends StatefulWidget {
  const UndoCountdown({super.key});

  @override
  State<UndoCountdown> createState() => _UndoCountdownState();
}

class _UndoCountdownState extends State<UndoCountdown> {
  int _remaining = 5;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remaining <= 1) {
        timer.cancel();
        setState(() => _remaining = 0);
        return;
      }
      setState(() => _remaining -= 1);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle base = DefaultTextStyle.of(context).style;
    return ExcludeSemantics(
      child: Text(
        context.l10n.captureSecondsRemaining(_remaining),
        style: base.copyWith(fontSize: 11),
      ),
    );
  }
}

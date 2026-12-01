import 'package:flutter/material.dart';

enum MomentumButtonStyle { primary, secondary }

/// Primary / secondary button with enabled, disabled (null onPressed) and busy states.
class MomentumButton extends StatelessWidget {
  const MomentumButton({
    super.key,
    required this.label,
    this.onPressed,
    this.style = MomentumButtonStyle.primary,
    this.busy = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final MomentumButtonStyle style;
  final bool busy;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? action = busy ? null : onPressed;
    final Widget child = busy
        ? Semantics(
            label: '$label, working',
            child: const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        : Text(label, textAlign: TextAlign.center);
    final Widget button = style == MomentumButtonStyle.primary
        ? FilledButton(onPressed: action, child: child)
        : OutlinedButton(onPressed: action, child: child);
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

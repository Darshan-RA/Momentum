import 'dart:math' as math;
import 'package:flutter/material.dart';

class FocusAtmosphere extends StatelessWidget {
  const FocusAtmosphere({super.key, required this.child, this.aurora = false});
  final Widget child;
  final bool aurora;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              colors.primary.withValues(alpha: dark ? .14 : .08),
              colors.surface,
            ),
            colors.surface,
            if (dark) const Color(0xff060812) else colors.surface,
          ],
          stops: const [0, .64, 1],
        ),
      ),
      child: Stack(
        children: [
          if (colors.surface != Colors.black)
            Positioned.fill(
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: -1, end: 1),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, drift, _) => CustomPaint(
                    painter: _Sky(colors.secondary, aurora, dark, drift),
                  ),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class _Sky extends CustomPainter {
  const _Sky(this.color, this.aurora, this.dark, this.drift);
  final Color color;
  final bool aurora;
  final bool dark;
  final double drift;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (!dark) {
      final blobs = <(Offset, double, Color)>[
        (
          Offset(size.width * .88 + drift * 5, 72),
          112,
          const Color(0x357C5CFF),
        ),
        (
          Offset(-20 + drift * 4, size.height * .38),
          92,
          const Color(0x292E9BFF),
        ),
        (
          Offset(size.width * .82 - drift * 3, size.height * .67),
          84,
          const Color(0x2BFFC93C),
        ),
        (
          Offset(size.width * .18, size.height * .86 + drift * 4),
          76,
          const Color(0x20FF5FA2),
        ),
      ];
      for (final blob in blobs) {
        canvas.drawCircle(
          blob.$1,
          blob.$2,
          Paint()
            ..color = blob.$3
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 34),
        );
      }
    }
    final random = math.Random(83);
    for (var i = 0; i < (dark ? 36 : 14); i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        .35 + random.nextDouble() * .9,
        Paint()
          ..color = color.withValues(
            alpha: (dark ? .12 : .08) + random.nextDouble() * .10,
          ),
      );
    }
    if (aurora) {
      final rect = Rect.fromCenter(
        center: Offset(size.width * .72, size.height * .27),
        width: size.width * 1.3,
        height: size.width * 1.3,
      );
      canvas.drawOval(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [color.withValues(alpha: .18), Colors.transparent],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(_Sky oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.aurora != aurora ||
      oldDelegate.dark != dark ||
      oldDelegate.drift != drift;
}

class MomentumRing extends StatelessWidget {
  const MomentumRing({
    super.key,
    required this.progress,
    required this.child,
    this.size = 200,
    this.label = 'Focus progress',
  });
  final double progress;
  final Widget child;
  final double size;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: label,
      value: '${(progress.clamp(0.0, 1.0) * 100).round()}%',
      child: SizedBox.square(
        dimension: size,
        child: TweenAnimationBuilder<double>(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 450),
          tween: Tween(end: progress.clamp(0.0, 1.0)),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Center(child: child),
          ),
          builder: (_, amount, child) => CustomPaint(
            painter: _Ring(
              amount,
              colors.primary,
              colors.secondary,
              colors.outlineVariant,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  const _Ring(this.progress, this.primary, this.accent, this.track);
  final double progress;
  final Color primary;
  final Color accent;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 10;
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, paint..color = track);
    final arc = math.pi * 2 * progress;
    if (arc == 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      arc,
      false,
      paint
        ..color = primary.withValues(alpha: .45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      arc,
      false,
      paint
        ..maskFilter = null
        ..shader = SweepGradient(
          transform: const GradientRotation(-math.pi / 2),
          colors: [primary, accent, primary],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Ring oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.primary != primary ||
      oldDelegate.accent != accent ||
      oldDelegate.track != track;
}

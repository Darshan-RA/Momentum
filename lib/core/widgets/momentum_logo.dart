import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

class MomentumLogo extends StatelessWidget {
  const MomentumLogo({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Momentum logo',
      image: true,
      child: Image.asset(
        'assets/brand/logo.png',
        width: size,
        height: size,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stack) =>
            Icon(Icons.trending_up, size: size, color: DesignTokens.growth),
      ),
    );
  }
}

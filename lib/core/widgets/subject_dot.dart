import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

class SubjectDot extends StatelessWidget {
  const SubjectDot({super.key, required this.colorKey, this.size = 10});

  final String colorKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: SubjectColors.of(colorKey),
        shape: BoxShape.circle,
      ),
    );
  }
}

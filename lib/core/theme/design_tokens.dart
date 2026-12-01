import 'package:flutter/material.dart';

class DesignTokens {
  DesignTokens._();

  // Momentum 3.0 — Energy Playground.
  static const Color canvas = Color(0xFFFFF8F0);
  static const Color secondaryCanvas = Color(0xFFF3F0FF);
  static const Color card = Color(0xFFFFFFFF);
  static const Color primary = Color(0xFF7C5CFF);
  static const Color focus = Color(0xFF2E9BFF);
  static const Color success = Color(0xFF22C55E);
  static const Color motivation = Color(0xFFFF6B6B);
  static const Color reward = Color(0xFFFFC93C);
  static const Color dopamine = Color(0xFFFF5FA2);
  static const Color ink = Color(0xFF1B1B2F);
  static const Color secondaryInk = Color(0xFF5B6172);
  static const Color warning = Color(0xFFFFB74D);
  static const Color outline = Color(0xFFEDEAF7);

  // Legacy aliases retained for components that are not colour-specific.
  static const Color forest = primary;
  static const Color growth = success;

  static const Color darkCanvas = Color(0xFF101816);
  static const Color darkSurface = Color(0xFF1B2825);
  static const Color darkInk = Color(0xFFE8EEEB);
  static const Color darkOnPrimary = Color(0xFF0B1B17);
}

class Spacing {
  Spacing._();

  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double screen = 20;
}

class Radii {
  Radii._();

  static const double card = 22;
  static const double button = 18;
}

/// Subject colour keys are stored in the database; colours live here.
class SubjectColors {
  SubjectColors._();

  static const Map<String, Color> palette = {
    'forest': DesignTokens.success,
    'sky': DesignTokens.focus,
    'amber': DesignTokens.reward,
    'rose': DesignTokens.dopamine,
    'violet': DesignTokens.primary,
    'teal': Color(0xFF20C4D9),
  };

  static Color of(String key) => palette[key] ?? palette['forest']!;
}

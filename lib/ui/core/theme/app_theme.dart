import 'package:ai_usage_bar/ui/core/theme/usage_colors.dart';
import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const _seedColor = Colors.indigo;

  static final ThemeData light = _build(Brightness.light, UsageColors.light);
  static final ThemeData dark = _build(Brightness.dark, UsageColors.dark);

  static ThemeData _build(Brightness brightness, UsageColors usageColors) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: brightness,
      ),
      splashFactory: NoSplash.splashFactory,
      extensions: [usageColors],
    );
  }
}

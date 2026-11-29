import 'package:ai_usage_bar/ui/core/theme/app_radius.dart';
import 'package:ai_usage_bar/ui/core/theme/usage_colors.dart';
import 'package:flutter/material.dart';

class UsageBar extends StatelessWidget {
  const UsageBar({super.key, required this.fraction, required this.color});

  static const height = 6.0;

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: SizedBox(
        height: height,
        child: ColoredBox(
          color: UsageColors.of(context).track,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: fraction.clamp(0, 1).toDouble(),
              heightFactor: 1,
              child: ColoredBox(color: color),
            ),
          ),
        ),
      ),
    );
  }
}

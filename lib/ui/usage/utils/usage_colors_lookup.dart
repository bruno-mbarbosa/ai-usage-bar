import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/core/theme/usage_colors.dart';
import 'package:ai_usage_bar/ui/usage/utils/usage_window_display.dart';
import 'package:flutter/painting.dart';

extension UsageColorsLookup on UsageColors {
  Color accentFor(UsageProvider provider) => switch (provider) {
    UsageProvider.claude => claudeAccent,
    UsageProvider.chatGpt => chatGptAccent,
  };

  Color levelColor(UsageLevel level) => switch (level) {
    UsageLevel.normal => normal,
    UsageLevel.warning => warning,
    UsageLevel.critical => critical,
  };
}

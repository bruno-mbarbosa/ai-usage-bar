import 'package:ai_usage_bar/data/repositories/usage/dtos/chatgpt_usage_window.dart';
import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';

class ChatGptRateLimit {
  const ChatGptRateLimit({
    this.allowed,
    this.limitReached,
    this.primaryWindow,
    this.secondaryWindow,
  });

  factory ChatGptRateLimit.fromJson(Map<String, Object?> json) {
    final primary = json['primary_window'].asJsonMap;
    final secondary = json['secondary_window'].asJsonMap;
    return ChatGptRateLimit(
      allowed: json['allowed'].asJsonBool,
      limitReached: json['limit_reached'].asJsonBool,
      primaryWindow: primary == null
          ? null
          : ChatGptUsageWindow.fromJson(primary),
      secondaryWindow: secondary == null
          ? null
          : ChatGptUsageWindow.fromJson(secondary),
    );
  }

  static const _primaryFallbackDuration = Duration(hours: 5);
  static const _secondaryFallbackDuration = Duration(days: 7);

  final bool? allowed;
  final bool? limitReached;
  final ChatGptUsageWindow? primaryWindow;
  final ChatGptUsageWindow? secondaryWindow;

  bool get isLimitReached => limitReached == true || allowed == false;

  List<UsageWindow> toUsageWindows({required DateTime now, String? name}) {
    return [
      ?primaryWindow?.toUsageWindow(
        fallbackDuration: _primaryFallbackDuration,
        now: now,
        name: name,
      ),
      ?secondaryWindow?.toUsageWindow(
        fallbackDuration: _secondaryFallbackDuration,
        now: now,
        name: name,
      ),
    ];
  }
}

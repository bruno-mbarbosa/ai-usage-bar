import 'package:ai_usage_bar/data/repositories/usage/dtos/chatgpt_additional_rate_limit.dart';
import 'package:ai_usage_bar/data/repositories/usage/dtos/chatgpt_rate_limit.dart';
import 'package:ai_usage_bar/data/repositories/usage/usage_window_labels.dart';
import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';

class ChatGptUsageResponse {
  const ChatGptUsageResponse({
    required this.additionalRateLimits,
    this.email,
    this.planType,
    this.rateLimit,
  });

  factory ChatGptUsageResponse.fromJson(Map<String, Object?> json) {
    if (!json.containsKey(_rateLimitKey) &&
        !json.containsKey(_additionalRateLimitsKey)) {
      throw const FormatException('Unrecognized ChatGPT usage response');
    }

    final rateLimit = json[_rateLimitKey].asJsonMap;
    final additional = json[_additionalRateLimitsKey].asJsonList;
    return ChatGptUsageResponse(
      email: json['email'].asJsonString,
      planType: json['plan_type'].asJsonString,
      rateLimit: rateLimit == null
          ? null
          : ChatGptRateLimit.fromJson(rateLimit),
      additionalRateLimits: [
        for (final entry in additional ?? const <Object?>[])
          ?ChatGptAdditionalRateLimit.tryFromJson(entry.asJsonMap),
      ],
    );
  }

  static const _rateLimitKey = 'rate_limit';
  static const _additionalRateLimitsKey = 'additional_rate_limits';

  final List<ChatGptAdditionalRateLimit> additionalRateLimits;
  final String? email;
  final String? planType;
  final ChatGptRateLimit? rateLimit;

  bool get isLimitReached => rateLimit?.isLimitReached ?? false;

  List<UsageWindow> toWindows({required DateTime now}) {
    return withUniqueIds([
      ...?rateLimit?.toUsageWindows(now: now),
      for (final limit in additionalRateLimits)
        ...limit.toUsageWindows(now: now),
    ]);
  }
}

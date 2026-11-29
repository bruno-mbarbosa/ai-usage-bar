import 'package:ai_usage_bar/data/repositories/usage/dtos/chatgpt_rate_limit.dart';
import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';

class ChatGptAdditionalRateLimit {
  const ChatGptAdditionalRateLimit({
    required this.name,
    required this.rateLimit,
  });

  static ChatGptAdditionalRateLimit? tryFromJson(Map<String, Object?>? json) {
    if (json == null) return null;
    final name =
        json['limit_name'].asJsonString ??
        json['title'].asJsonString ??
        json['metered_feature'].asJsonString ??
        json['id'].asJsonString;
    if (name == null) return null;

    return ChatGptAdditionalRateLimit(
      name: name,
      rateLimit: ChatGptRateLimit.fromJson(
        json['rate_limit'].asJsonMap ?? json,
      ),
    );
  }

  final String name;
  final ChatGptRateLimit rateLimit;

  List<UsageWindow> toUsageWindows({required DateTime now}) {
    return rateLimit.toUsageWindows(now: now, name: name);
  }
}

import 'package:ai_usage_bar/data/repositories/usage/plan_names.dart';
import 'package:ai_usage_bar/data/services/json/json_value.dart';

class ClaudeProfileResponse {
  const ClaudeProfileResponse({this.email, this.planName});

  factory ClaudeProfileResponse.fromJson(Map<String, Object?> json) {
    final account = json['account'].asJsonMap;
    final organization = json['organization'].asJsonMap;
    return ClaudeProfileResponse(
      email:
          account?['email'].asJsonString ??
          account?['email_address'].asJsonString,
      planName:
          organization?['plan_display_name'].asJsonString ??
          claudePlanName(
            subscriptionType: organization?['organization_type'].asJsonString,
            rateLimitTier: organization?['rate_limit_tier'].asJsonString,
          ),
    );
  }

  final String? email;
  final String? planName;
}

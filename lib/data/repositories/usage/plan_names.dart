import 'package:ai_usage_bar/data/repositories/usage/usage_window_labels.dart';

const _claudePrefix = 'claude_';

const _claudePlanNames = {
  'pro': 'Pro',
  'max': 'Max',
  'team': 'Team',
  'enterprise': 'Enterprise',
  'free': 'Free',
};

const _chatGptPlanNames = {
  'free': 'Free',
  'plus': 'Plus',
  'pro': 'Pro',
  'team': 'Team',
  'business': 'Business',
  'enterprise': 'Enterprise',
  'edu': 'Edu',
};

final _multiplierPattern = RegExp(r'\d+x');

String? claudePlanName({String? subscriptionType, String? rateLimitTier}) {
  final type = subscriptionType?.trim().toLowerCase();
  if (type == null || type.isEmpty) return null;

  final baseType = type.startsWith(_claudePrefix)
      ? type.substring(_claudePrefix.length)
      : type;
  final name = _claudePlanNames[baseType] ?? humanizeIdentifier(baseType);
  final multiplier = _multiplierPattern
      .firstMatch(rateLimitTier?.toLowerCase() ?? '')
      ?.group(0);
  if (multiplier == null) return name;
  return '$name$labelSeparator$multiplier';
}

String? chatGptPlanName(String? planType) {
  final type = planType?.trim().toLowerCase();
  if (type == null || type.isEmpty) return null;
  return _chatGptPlanNames[type] ?? humanizeIdentifier(type);
}

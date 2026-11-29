import 'package:equatable/equatable.dart';

class ClaudeCredentials extends Equatable {
  const ClaudeCredentials({
    required this.accessToken,
    this.expiresAt,
    this.subscriptionType,
    this.rateLimitTier,
  });

  final String accessToken;

  final DateTime? expiresAt;

  final String? subscriptionType;

  final String? rateLimitTier;

  bool isExpiredAt(DateTime now) {
    final expiry = expiresAt;
    return expiry != null && !expiry.isAfter(now);
  }

  @override
  List<Object?> get props => [
    accessToken,
    expiresAt,
    subscriptionType,
    rateLimitTier,
  ];

  @override
  String toString() =>
      'ClaudeCredentials(accessToken: <redacted>, expiresAt: $expiresAt, '
      'subscriptionType: $subscriptionType, rateLimitTier: $rateLimitTier)';
}

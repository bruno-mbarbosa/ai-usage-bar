import 'package:equatable/equatable.dart';

class CodexAuth extends Equatable {
  const CodexAuth({
    required this.accessToken,
    this.accountId,
    this.email,
    this.planType,
    this.accessTokenExpiresAt,
  });

  final String accessToken;

  final String? accountId;

  final String? email;

  final String? planType;

  final DateTime? accessTokenExpiresAt;

  bool isExpiredAt(DateTime now) {
    final expiry = accessTokenExpiresAt;
    return expiry != null && !expiry.isAfter(now);
  }

  @override
  List<Object?> get props => [
    accessToken,
    accountId,
    email,
    planType,
    accessTokenExpiresAt,
  ];

  @override
  String toString() =>
      'CodexAuth(accessToken: <redacted>, accountId: $accountId, '
      'email: $email, planType: $planType, '
      'accessTokenExpiresAt: $accessTokenExpiresAt)';
}

import 'package:equatable/equatable.dart';

sealed class UsageFailure extends Equatable implements Exception {
  const UsageFailure();
}

final class NotLoggedInFailure extends UsageFailure {
  const NotLoggedInFailure({required this.hint});

  final String hint;

  @override
  List<Object?> get props => [hint];
}

final class LoginExpiredFailure extends UsageFailure {
  const LoginExpiredFailure();

  @override
  List<Object?> get props => [];
}

final class RateLimitedFailure extends UsageFailure {
  const RateLimitedFailure({this.retryAfter});

  final Duration? retryAfter;

  @override
  List<Object?> get props => [retryAfter];
}

final class NetworkFailure extends UsageFailure {
  const NetworkFailure();

  @override
  List<Object?> get props => [];
}

final class UnexpectedResponseFailure extends UsageFailure {
  const UnexpectedResponseFailure({required this.message, this.statusCode});

  final String message;

  final int? statusCode;

  @override
  List<Object?> get props => [message, statusCode];
}

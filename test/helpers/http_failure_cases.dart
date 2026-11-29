import 'dart:io';

import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:http/http.dart' as http;

typedef HttpResponder = Future<http.Response> Function();

typedef HttpFailureCase = ({
  String description,
  HttpResponder respond,
  UsageFailure expected,
});

final List<HttpFailureCase> httpFailureCases = [
  (
    description: 'LoginExpiredFailure on 401',
    respond: () async => http.Response('{"error": "fake"}', 401),
    expected: const LoginExpiredFailure(),
  ),
  (
    description: 'LoginExpiredFailure on 403',
    respond: () async => http.Response('', 403),
    expected: const LoginExpiredFailure(),
  ),
  (
    description: 'RateLimitedFailure with Retry-After on 429',
    respond: () async =>
        http.Response('', 429, headers: {'retry-after': '1800'}),
    expected: const RateLimitedFailure(retryAfter: Duration(minutes: 30)),
  ),
  (
    description: 'RateLimitedFailure without Retry-After on 429',
    respond: () async => http.Response('', 429),
    expected: const RateLimitedFailure(),
  ),
  (
    description: 'UnexpectedResponseFailure on 500',
    respond: () async => http.Response('fake server error body', 500),
    expected: const UnexpectedResponseFailure(
      statusCode: 500,
      message: 'Unexpected HTTP status 500',
    ),
  ),
  (
    description: 'UnexpectedResponseFailure on 204',
    respond: () async => http.Response('', 204),
    expected: const UnexpectedResponseFailure(
      statusCode: 204,
      message: 'Unexpected HTTP status 204',
    ),
  ),
  (
    description: 'UnexpectedResponseFailure on an empty 200 body',
    respond: () async => http.Response('', 200),
    expected: const UnexpectedResponseFailure(
      statusCode: 200,
      message: 'Response body is not valid JSON',
    ),
  ),
  (
    description: 'UnexpectedResponseFailure on an invalid JSON 200 body',
    respond: () async => http.Response('<html>fake</html>', 200),
    expected: const UnexpectedResponseFailure(
      statusCode: 200,
      message: 'Response body is not valid JSON',
    ),
  ),
  (
    description: 'NetworkFailure on a client exception',
    respond: () async => throw http.ClientException('Connection refused'),
    expected: const NetworkFailure(),
  ),
  (
    description: 'NetworkFailure on a socket exception',
    respond: () async => throw const SocketException('Network is unreachable'),
    expected: const NetworkFailure(),
  ),
];

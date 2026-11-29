import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:http/http.dart' as http;

class HttpJsonClient {
  HttpJsonClient({
    required http.Client client,
    Duration timeout = defaultTimeout,
  }) : _client = client,
       _timeout = timeout;

  static const defaultTimeout = Duration(seconds: 10);
  static const userAgent = 'ai-usage-bar/1.0.0';
  static const _acceptHeader = 'Accept';
  static const _userAgentHeader = 'User-Agent';
  static const _jsonMediaType = 'application/json';
  static const _retryAfterHeader = 'retry-after';

  final http.Client _client;
  final Duration _timeout;

  Future<Object?> getJson(
    Uri uri, {
    Map<String, String> headers = const {},
  }) async {
    final response = await _get(uri, headers);
    return _decodeResponse(response);
  }

  Future<http.Response> _get(Uri uri, Map<String, String> headers) async {
    try {
      return await _client
          .get(
            uri,
            headers: {
              _acceptHeader: _jsonMediaType,
              _userAgentHeader: userAgent,
              ...headers,
            },
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const NetworkFailure();
    } on http.ClientException {
      throw const NetworkFailure();
    } on IOException {
      throw const NetworkFailure();
    }
  }

  Object? _decodeResponse(http.Response response) {
    final statusCode = response.statusCode;
    if (statusCode == HttpStatus.ok) return _decodeBody(response.bodyBytes);

    if (statusCode == HttpStatus.unauthorized ||
        statusCode == HttpStatus.forbidden) {
      throw const LoginExpiredFailure();
    }

    if (statusCode == HttpStatus.tooManyRequests) {
      throw RateLimitedFailure(retryAfter: _retryAfter(response.headers));
    }

    throw UnexpectedResponseFailure(
      statusCode: statusCode,
      message: 'Unexpected HTTP status $statusCode',
    );
  }

  Object? _decodeBody(List<int> bodyBytes) {
    try {
      return jsonDecode(utf8.decode(bodyBytes));
    } on FormatException {
      throw const UnexpectedResponseFailure(
        statusCode: HttpStatus.ok,
        message: 'Response body is not valid JSON',
      );
    }
  }

  Duration? _retryAfter(Map<String, String> headers) {
    for (final MapEntry(:key, :value) in headers.entries) {
      if (key.toLowerCase() != _retryAfterHeader) continue;
      final seconds = int.tryParse(value.trim());
      if (seconds == null || seconds < 0) return null;
      return Duration(seconds: seconds);
    }
    return null;
  }
}

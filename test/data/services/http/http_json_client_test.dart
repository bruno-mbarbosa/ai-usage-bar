import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ai_usage_bar/data/services/http/http_json_client.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final uri = Uri.https('example.com', '/usage');

  group('HttpJsonClient.getJson', () {
    test('should send default and custom headers as a GET request', () async {
      // Arrange
      final requests = <http.Request>[];
      final client = HttpJsonClient(
        client: MockClient((request) async {
          requests.add(request);
          return http.Response('{}', 200);
        }),
      );

      // Act
      await client.getJson(uri, headers: {'Authorization': 'Bearer fake'});

      // Assert
      final request = requests.single;
      expect(request.method, 'GET');
      expect(request.url, uri);
      expect(request.headers, {
        'Accept': 'application/json',
        'User-Agent': 'ai-usage-bar/1.0.0',
        'Authorization': 'Bearer fake',
      });
    });

    test('should decode a UTF-8 body without a content type', () async {
      // Arrange
      final client = HttpJsonClient(
        client: MockClient(
          (request) async =>
              http.Response.bytes(utf8.encode('{"name": "Café"}'), 200),
        ),
      );

      // Act
      final result = await client.getJson(uri);

      // Assert
      expect(result, {'name': 'Café'});
    });

    final retryAfterCases =
        <
          ({
            String description,
            Map<String, String> headers,
            Duration? expected,
          })
        >[
          (
            description: 'seconds from a lowercase header',
            headers: {'retry-after': '120'},
            expected: const Duration(seconds: 120),
          ),
          (
            description: 'seconds from a capitalised header',
            headers: {'Retry-After': ' 30 '},
            expected: const Duration(seconds: 30),
          ),
          (
            description: 'null for an HTTP date',
            headers: {'retry-after': 'Wed, 21 Oct 2026 07:28:00 GMT'},
            expected: null,
          ),
          (
            description: 'null for a negative value',
            headers: {'retry-after': '-5'},
            expected: null,
          ),
          (description: 'null without the header', headers: {}, expected: null),
        ];

    for (final testCase in retryAfterCases) {
      test(
        'should throw RateLimitedFailure with ${testCase.description}',
        () async {
          // Arrange
          final client = HttpJsonClient(
            client: MockClient(
              (request) async =>
                  http.Response('', 429, headers: testCase.headers),
            ),
          );

          // Act
          final result = client.getJson(uri);

          // Assert
          await expectLater(
            result,
            throwsA(RateLimitedFailure(retryAfter: testCase.expected)),
          );
        },
      );
    }

    final errorCases = <({String description, Object error})>[
      (
        description: 'a client exception',
        error: http.ClientException('Connection refused', uri),
      ),
      (
        description: 'a socket exception',
        error: const SocketException('Network is unreachable'),
      ),
      (description: 'a TLS exception', error: const TlsException('bad cert')),
    ];

    for (final testCase in errorCases) {
      test('should throw NetworkFailure on ${testCase.description}', () async {
        // Arrange
        final client = HttpJsonClient(
          client: MockClient((request) async => throw testCase.error),
        );

        // Act
        final result = client.getJson(uri);

        // Assert
        await expectLater(result, throwsA(const NetworkFailure()));
      });
    }

    test('should throw NetworkFailure after 10 seconds without a response', () {
      fakeAsync((async) {
        // Arrange
        final pending = Completer<http.Response>();
        final client = HttpJsonClient(
          client: MockClient((request) => pending.future),
        );
        Object? error;

        // Act
        client.getJson(uri).catchError((Object caught) {
          error = caught;
          return null;
        });
        async.elapse(const Duration(milliseconds: 9999));
        final errorBeforeTimeout = error;
        async.elapse(const Duration(milliseconds: 1));

        // Assert
        expect(errorBeforeTimeout, isNull);
        expect(error, const NetworkFailure());
      });
    });
  });
}

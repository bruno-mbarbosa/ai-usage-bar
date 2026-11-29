import 'dart:async';

import 'package:ai_usage_bar/data/repositories/usage/chatgpt_usage_repository.dart';
import 'package:ai_usage_bar/data/services/chatgpt/chatgpt_api_client.dart';
import 'package:ai_usage_bar/data/services/chatgpt/codex_auth.dart';
import 'package:ai_usage_bar/data/services/chatgpt/codex_auth_reader.dart';
import 'package:ai_usage_bar/data/services/http/http_json_client.dart';
import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/http_failure_cases.dart';

class MockCodexAuthReader extends Mock implements CodexAuthReader {}

const _accessToken = 'fake-chatgpt-access-token';
const _baseHeaders = {
  'Accept': 'application/json',
  'User-Agent': 'ai-usage-bar/1.0.0',
  'Authorization': 'Bearer $_accessToken',
};

final _usageUri = Uri.parse('https://chatgpt.com/backend-api/wham/usage');
final _now = DateTime.utc(2026, 7, 20, 6);

final _auth = CodexAuth(
  accessToken: _accessToken,
  accountId: 'account-fake',
  email: 'jwt-user@example.com',
  planType: 'pro',
  accessTokenExpiresAt: _now.add(const Duration(days: 1)),
);

void main() {
  late MockCodexAuthReader authReader;
  late List<http.Request> requests;
  late HttpResponder usageResponder;

  ChatGptUsageRepository buildRepository() {
    final client = MockClient((request) {
      requests.add(request);
      return usageResponder();
    });
    return ChatGptUsageRepository(
      authReader: authReader,
      apiClient: ChatGptApiClient(httpClient: HttpJsonClient(client: client)),
      now: () => _now,
    );
  }

  setUp(() {
    authReader = MockCodexAuthReader();
    requests = [];
    usageResponder = () async =>
        http.Response(readFixture('chatgpt/usage_plus.json'), 200);
    when(() => authReader.read()).thenAnswer((_) async => _auth);
  });

  group('ChatGptUsageRepository.fetchUsage success', () {
    test('should map the usage response into a ProviderUsage', () async {
      // Arrange
      final repository = buildRepository();

      // Act
      final result = await repository.fetchUsage();

      // Assert
      expect(
        result,
        ProviderUsage(
          provider: UsageProvider.chatGpt,
          planName: 'Plus',
          accountEmail: 'chatgpt-user@example.com',
          windows: [
            UsageWindow(
              id: '5_hour',
              label: '5-hour',
              kind: UsageWindowKind.session,
              usedPercent: 9,
              resetsAt: DateTime.utc(2026, 7, 20, 6, 49, 9),
              duration: const Duration(hours: 5),
            ),
            UsageWindow(
              id: 'weekly',
              label: 'Weekly',
              kind: UsageWindowKind.weekly,
              usedPercent: 24.5,
              resetsAt: DateTime.utc(2026, 7, 24, 13, 33, 20),
              duration: const Duration(days: 7),
            ),
          ],
          fetchedAt: _now,
        ),
      );
      expect(repository.provider, UsageProvider.chatGpt);
    });

    final headerCases =
        <
          ({String description, String? accountId, Map<String, String> headers})
        >[
          (
            description: 'with ChatGPT-Account-Id when the account id is known',
            accountId: 'account-fake',
            headers: {..._baseHeaders, 'ChatGPT-Account-Id': 'account-fake'},
          ),
          (
            description:
                'without ChatGPT-Account-Id when the account id is unknown',
            accountId: null,
            headers: _baseHeaders,
          ),
        ];

    for (final testCase in headerCases) {
      test('should send a GET request ${testCase.description}', () async {
        // Arrange
        when(() => authReader.read()).thenAnswer(
          (_) async => CodexAuth(
            accessToken: _accessToken,
            accountId: testCase.accountId,
          ),
        );
        final repository = buildRepository();

        // Act
        await repository.fetchUsage();

        // Assert
        final request = requests.single;
        expect(request.method, 'GET');
        expect(request.url, _usageUri);
        expect(request.headers, testCase.headers);
      });
    }

    test('should fall back to the id token plan and email when the response '
        'has none', () async {
      // Arrange
      usageResponder = () async => http.Response(
        '{"rate_limit": {"allowed": false, "primary_window": null}}',
        200,
      );
      final repository = buildRepository();

      // Act
      final result = await repository.fetchUsage();

      // Assert
      expect(
        result,
        ProviderUsage(
          provider: UsageProvider.chatGpt,
          planName: 'Pro',
          accountEmail: 'jwt-user@example.com',
          windows: const [],
          isLimitReached: true,
          fetchedAt: _now,
        ),
      );
    });
  });

  group('ChatGptUsageRepository.fetchUsage failures', () {
    for (final testCase in httpFailureCases) {
      test('should throw ${testCase.description}', () async {
        // Arrange
        usageResponder = testCase.respond;
        final repository = buildRepository();

        // Act
        final result = repository.fetchUsage();

        // Assert
        await expectLater(result, throwsA(testCase.expected));
      });
    }

    final bodyCases = <({String description, String body, String message})>[
      (
        description: 'a JSON string',
        body: '"usage"',
        message: 'ChatGPT usage response is not a JSON object',
      ),
      (
        description: 'an object without rate limit keys',
        body: '{"email": "user@example.com"}',
        message: 'Unrecognized ChatGPT usage response',
      ),
    ];

    for (final testCase in bodyCases) {
      test(
        'should throw UnexpectedResponseFailure for ${testCase.description}',
        () async {
          // Arrange
          usageResponder = () async => http.Response(testCase.body, 200);
          final repository = buildRepository();

          // Act
          final result = repository.fetchUsage();

          // Assert
          await expectLater(
            result,
            throwsA(
              UnexpectedResponseFailure(
                statusCode: 200,
                message: testCase.message,
              ),
            ),
          );
        },
      );
    }

    test('should throw NetworkFailure when usage takes 10 seconds', () {
      fakeAsync((async) {
        // Arrange
        usageResponder = () => Completer<http.Response>().future;
        final repository = buildRepository();
        Object? error;

        // Act
        repository.fetchUsage().catchError((Object caught) {
          error = caught;
          return ProviderUsage(
            provider: UsageProvider.chatGpt,
            windows: const [],
            fetchedAt: _now,
          );
        });
        async.elapse(HttpJsonClient.defaultTimeout);

        // Assert
        expect(error, const NetworkFailure());
      });
    });

    test('should throw LoginExpiredFailure without any request when the access '
        'token expired', () async {
      // Arrange
      when(() => authReader.read()).thenAnswer(
        (_) async => CodexAuth(
          accessToken: _accessToken,
          accessTokenExpiresAt: _now.subtract(const Duration(seconds: 1)),
        ),
      );
      final repository = buildRepository();

      // Act
      final result = repository.fetchUsage();

      // Assert
      await expectLater(result, throwsA(const LoginExpiredFailure()));
      expect(requests, isEmpty);
    });

    test('should rethrow the auth failure without any request', () async {
      // Arrange
      const failure = NotLoggedInFailure(hint: CodexAuthReader.apiKeyOnlyHint);
      when(() => authReader.read()).thenThrow(failure);
      final repository = buildRepository();

      // Act
      final result = repository.fetchUsage();

      // Assert
      await expectLater(result, throwsA(failure));
      expect(requests, isEmpty);
    });
  });
}

import 'dart:async';

import 'package:ai_usage_bar/data/repositories/usage/claude_usage_repository.dart';
import 'package:ai_usage_bar/data/services/claude/claude_api_client.dart';
import 'package:ai_usage_bar/data/services/claude/claude_credentials.dart';
import 'package:ai_usage_bar/data/services/claude/claude_credentials_reader.dart';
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

class MockClaudeCredentialsReader extends Mock
    implements ClaudeCredentialsReader {}

const _accessToken = 'fake-claude-access-token';
const _expectedHeaders = {
  'Accept': 'application/json',
  'User-Agent': 'ai-usage-bar/1.0.0',
  'Authorization': 'Bearer $_accessToken',
  'anthropic-beta': 'oauth-2025-04-20',
};

final _usageUri = Uri.parse('https://api.anthropic.com/api/oauth/usage');
final _profileUri = Uri.parse('https://api.anthropic.com/api/oauth/profile');
final _start = DateTime.utc(2026, 1, 14, 3);

final _credentials = ClaudeCredentials(
  accessToken: _accessToken,
  expiresAt: DateTime.utc(2026, 1, 15),
  subscriptionType: 'max',
  rateLimitTier: 'default_claude_max_20x',
);

final _legacyWindows = [
  UsageWindow(
    id: '5_hour',
    label: '5-hour',
    kind: UsageWindowKind.session,
    usedPercent: 54,
    resetsAt: DateTime.utc(2026, 1, 14, 7, 0, 0, 248, 722),
    duration: const Duration(hours: 5),
  ),
  UsageWindow(
    id: 'weekly',
    label: 'Weekly',
    kind: UsageWindowKind.weekly,
    usedPercent: 31,
    resetsAt: DateTime.utc(2026, 1, 19, 3, 0, 0, 248, 750),
    duration: const Duration(days: 7),
  ),
];

Future<http.Response> _usageFixture() async =>
    http.Response(readFixture('claude/usage_legacy.json'), 200);

Future<http.Response> _profileFixture() async =>
    http.Response(readFixture('claude/profile.json'), 200);

void main() {
  late MockClaudeCredentialsReader credentialsReader;
  late List<http.Request> requests;
  late DateTime now;
  late HttpResponder usageResponder;
  late HttpResponder profileResponder;

  ClaudeUsageRepository buildRepository() {
    final client = MockClient((request) {
      requests.add(request);
      if (request.url == _usageUri) return usageResponder();
      if (request.url == _profileUri) return profileResponder();
      return Future.value(http.Response('', 404));
    });
    return ClaudeUsageRepository(
      credentialsReader: credentialsReader,
      apiClient: ClaudeApiClient(httpClient: HttpJsonClient(client: client)),
      now: () => now,
    );
  }

  List<Uri> requestedUris() => [for (final request in requests) request.url];

  setUp(() {
    credentialsReader = MockClaudeCredentialsReader();
    requests = [];
    now = _start;
    usageResponder = _usageFixture;
    profileResponder = _profileFixture;
    when(() => credentialsReader.read()).thenAnswer((_) async => _credentials);
  });

  group('ClaudeUsageRepository.fetchUsage success', () {
    test('should combine usage and profile into a ProviderUsage', () async {
      // Arrange
      final repository = buildRepository();

      // Act
      final result = await repository.fetchUsage();

      // Assert
      expect(
        result,
        ProviderUsage(
          provider: UsageProvider.claude,
          planName: 'Max (5x)',
          accountEmail: 'claude-user@example.com',
          windows: _legacyWindows,
          fetchedAt: _start,
        ),
      );
      expect(repository.provider, UsageProvider.claude);
    });

    test('should send GET requests with the exact headers', () async {
      // Arrange
      final repository = buildRepository();

      // Act
      await repository.fetchUsage();

      // Assert
      expect(requestedUris(), [_usageUri, _profileUri]);
      for (final request in requests) {
        expect(request.method, 'GET');
        expect(request.headers, _expectedHeaders);
      }
    });

    test('should report a reached limit from the usage response', () async {
      // Arrange
      usageResponder = () async => http.Response(
        '{"five_hour": {"utilization": 100, "resets_at": null}}',
        200,
      );
      final repository = buildRepository();

      // Act
      final result = await repository.fetchUsage();

      // Assert
      expect(result.isLimitReached, isTrue);
    });
  });

  group('ClaudeUsageRepository.fetchUsage failures', () {
    for (final testCase in httpFailureCases) {
      test(
        'should throw ${testCase.description} without fetching the profile',
        () async {
          // Arrange
          usageResponder = testCase.respond;
          final repository = buildRepository();

          // Act
          final result = repository.fetchUsage();

          // Assert
          await expectLater(result, throwsA(testCase.expected));
          expect(requestedUris(), [_usageUri]);
        },
      );
    }

    final bodyCases = <({String description, String body, String message})>[
      (
        description: 'a JSON array',
        body: '[1, 2]',
        message: 'Claude usage response is not a JSON object',
      ),
      (
        description: 'an object without usage keys',
        body: '{"unexpected": true}',
        message: 'Unrecognized Claude usage response',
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
            provider: UsageProvider.claude,
            windows: const [],
            fetchedAt: _start,
          );
        });
        async.elapse(HttpJsonClient.defaultTimeout);

        // Assert
        expect(error, const NetworkFailure());
        expect(requestedUris(), [_usageUri]);
      });
    });

    final expiryCases = <({String description, DateTime expiresAt})>[
      (
        description: 'in the past',
        expiresAt: _start.subtract(const Duration(minutes: 1)),
      ),
      (description: 'exactly now', expiresAt: _start),
    ];

    for (final testCase in expiryCases) {
      test('should throw LoginExpiredFailure without any request when the '
          'login expired ${testCase.description}', () async {
        // Arrange
        when(() => credentialsReader.read()).thenAnswer(
          (_) async => ClaudeCredentials(
            accessToken: _accessToken,
            expiresAt: testCase.expiresAt,
          ),
        );
        final repository = buildRepository();

        // Act
        final result = repository.fetchUsage();

        // Assert
        await expectLater(result, throwsA(const LoginExpiredFailure()));
        expect(requests, isEmpty);
      });
    }

    test(
      'should rethrow the credentials failure without any request',
      () async {
        // Arrange
        const failure = NotLoggedInFailure(
          hint: ClaudeCredentialsReader.notLoggedInHint,
        );
        when(() => credentialsReader.read()).thenThrow(failure);
        final repository = buildRepository();

        // Act
        final result = repository.fetchUsage();

        // Assert
        await expectLater(result, throwsA(failure));
        expect(requests, isEmpty);
      },
    );
  });

  group('ClaudeUsageRepository credentials cache', () {
    const refreshedToken = 'fake-claude-refreshed-token';
    final refreshedCredentials = ClaudeCredentials(
      accessToken: refreshedToken,
      expiresAt: _start.add(const Duration(days: 2)),
    );

    void stubReads(List<Future<ClaudeCredentials> Function()> reads) {
      var index = 0;
      when(() => credentialsReader.read()).thenAnswer((_) {
        final read = reads[index < reads.length ? index : reads.length - 1];
        index++;
        return read();
      });
    }

    String? lastAuthorization() => requests.last.headers['Authorization'];

    Future<void> fetchIgnoringFailure(ClaudeUsageRepository repository) {
      return repository.fetchUsage().then<void>((_) {}, onError: (Object _) {});
    }

    final reuseCases =
        <
          ({
            String description,
            DateTime? expiresAt,
            Duration secondFetchAfter,
            bool rereads,
          })
        >[
          (
            description: 'just under 15 minutes after reading them',
            expiresAt: _credentials.expiresAt,
            secondFetchAfter: const Duration(minutes: 14, seconds: 59),
            rereads: false,
          ),
          (
            description: '15 minutes after reading them',
            expiresAt: _credentials.expiresAt,
            secondFetchAfter: ClaudeUsageRepository.credentialsReuseInterval,
            rereads: true,
          ),
          (
            description: 'just under 15 minutes later when they have no expiry',
            expiresAt: null,
            secondFetchAfter: const Duration(minutes: 14, seconds: 59),
            rereads: false,
          ),
          (
            description: '15 minutes later when they have no expiry',
            expiresAt: null,
            secondFetchAfter: ClaudeUsageRepository.credentialsReuseInterval,
            rereads: true,
          ),
          (
            description: 'just before they expire',
            expiresAt: _start.add(const Duration(minutes: 10)),
            secondFetchAfter: const Duration(minutes: 9, seconds: 59),
            rereads: false,
          ),
          (
            description: 'when they expire',
            expiresAt: _start.add(const Duration(minutes: 10)),
            secondFetchAfter: const Duration(minutes: 10),
            rereads: true,
          ),
          (
            description: 'after they expired',
            expiresAt: _start.add(const Duration(minutes: 10)),
            secondFetchAfter: const Duration(minutes: 12),
            rereads: true,
          ),
          (
            description: 'when the clock moved back before the read',
            expiresAt: _credentials.expiresAt,
            secondFetchAfter: const Duration(minutes: -1),
            rereads: true,
          ),
        ];

    for (final testCase in reuseCases) {
      test('should ${testCase.rereads ? 're-read' : 'reuse'} the credentials '
          '${testCase.description}', () async {
        // Arrange
        stubReads([
          () async => ClaudeCredentials(
            accessToken: _accessToken,
            expiresAt: testCase.expiresAt,
          ),
          () async => refreshedCredentials,
        ]);
        final repository = buildRepository();
        await repository.fetchUsage();
        now = _start.add(testCase.secondFetchAfter);

        // Act
        await repository.fetchUsage();

        // Assert
        verify(() => credentialsReader.read()).called(testCase.rereads ? 2 : 1);
        expect(
          lastAuthorization(),
          'Bearer ${testCase.rereads ? refreshedToken : _accessToken}',
        );
      });
    }

    final expiredReadCases = <({String description, DateTime expiresAt})>[
      (
        description: 'already expired',
        expiresAt: _start.subtract(const Duration(minutes: 1)),
      ),
      (description: 'expiring now', expiresAt: _start),
    ];

    for (final testCase in expiredReadCases) {
      test('should not cache credentials that were ${testCase.description} '
          'when read', () async {
        // Arrange
        stubReads([
          () async => ClaudeCredentials(
            accessToken: _accessToken,
            expiresAt: testCase.expiresAt,
          ),
          () async => refreshedCredentials,
        ]);
        final repository = buildRepository();
        await fetchIgnoringFailure(repository);
        now = _start.add(const Duration(seconds: 30));

        // Act
        await repository.fetchUsage();

        // Assert
        verify(() => credentialsReader.read()).called(2);
        expect(lastAuthorization(), 'Bearer $refreshedToken');
      });
    }

    test('should read the credentials again after a failed read', () async {
      // Arrange
      stubReads([
        () async => throw const NotLoggedInFailure(
          hint: ClaudeCredentialsReader.notLoggedInHint,
        ),
        () async => refreshedCredentials,
      ]);
      final repository = buildRepository();
      await fetchIgnoringFailure(repository);
      now = _start.add(const Duration(minutes: 1));

      // Act
      await repository.fetchUsage();

      // Assert
      verify(() => credentialsReader.read()).called(2);
      expect(lastAuthorization(), 'Bearer $refreshedToken');
    });

    for (final statusCode in [401, 403]) {
      test('should throw LoginExpiredFailure on HTTP $statusCode without '
          'retrying the request', () async {
        // Arrange
        stubReads([() async => _credentials, () async => refreshedCredentials]);
        usageResponder = () async => http.Response('', statusCode);
        final repository = buildRepository();

        // Act
        final result = repository.fetchUsage();

        // Assert
        await expectLater(result, throwsA(const LoginExpiredFailure()));
        expect(requestedUris(), [_usageUri]);
        verify(() => credentialsReader.read()).called(1);
      });
    }

    final invalidatingCases =
        <({String description, void Function(HttpResponder) failWith})>[
          (
            description: 'usage',
            failWith: (respond) => usageResponder = respond,
          ),
          (
            description: 'profile',
            failWith: (respond) => profileResponder = respond,
          ),
        ];

    for (final testCase in invalidatingCases) {
      for (final statusCode in [401, 403]) {
        test('should read the credentials again on the next fetch after the '
            '${testCase.description} request fails with HTTP '
            '$statusCode', () async {
          // Arrange
          stubReads([
            () async => _credentials,
            () async => refreshedCredentials,
          ]);
          testCase.failWith(() async => http.Response('', statusCode));
          final repository = buildRepository();
          await fetchIgnoringFailure(repository);
          usageResponder = _usageFixture;
          profileResponder = _profileFixture;
          now = _start.add(const Duration(minutes: 1));

          // Act
          await repository.fetchUsage();

          // Assert
          verify(() => credentialsReader.read()).called(2);
          expect(lastAuthorization(), 'Bearer $refreshedToken');
        });
      }
    }

    final keepingCases = [
      for (final testCase in httpFailureCases)
        if (testCase.expected is! LoginExpiredFailure) testCase,
    ];

    for (final testCase in keepingCases) {
      test('should keep the cached credentials after '
          '${testCase.description}', () async {
        // Arrange
        stubReads([() async => _credentials, () async => refreshedCredentials]);
        usageResponder = testCase.respond;
        final repository = buildRepository();
        await fetchIgnoringFailure(repository);
        usageResponder = _usageFixture;
        now = _start.add(const Duration(minutes: 1));

        // Act
        await repository.fetchUsage();

        // Assert
        verify(() => credentialsReader.read()).called(1);
        expect(lastAuthorization(), 'Bearer $_accessToken');
      });
    }
  });

  group('ClaudeUsageRepository profile', () {
    final profileFailureCases = <({String description, HttpResponder respond})>[
      for (final testCase in httpFailureCases)
        (description: testCase.description, respond: testCase.respond),
      (
        description: 'a JSON array body',
        respond: () async => http.Response('[]', 200),
      ),
    ];

    for (final testCase in profileFailureCases) {
      test('should return usage with the credentials plan when the profile '
          'fails with ${testCase.description}', () async {
        // Arrange
        profileResponder = testCase.respond;
        final repository = buildRepository();

        // Act
        final result = await repository.fetchUsage();

        // Assert
        expect(
          result,
          ProviderUsage(
            provider: UsageProvider.claude,
            planName: 'Max · 20x',
            windows: _legacyWindows,
            fetchedAt: _start,
          ),
        );
      });
    }

    test('should fetch the profile at most once per hour', () async {
      // Arrange
      final repository = buildRepository();

      // Act
      final first = await repository.fetchUsage();
      now = _start.add(const Duration(minutes: 59));
      final second = await repository.fetchUsage();
      now = _start.add(ClaudeUsageRepository.profileRefreshInterval);
      await repository.fetchUsage();

      // Assert
      expect(requestedUris(), [
        _usageUri,
        _profileUri,
        _usageUri,
        _usageUri,
        _profileUri,
      ]);
      expect(first.accountEmail, 'claude-user@example.com');
      expect(second.accountEmail, 'claude-user@example.com');
      expect(second.planName, 'Max (5x)');
    });

    test('should not retry a failed profile within the hour', () async {
      // Arrange
      profileResponder = () async => http.Response('', 500);
      final repository = buildRepository();

      // Act
      await repository.fetchUsage();
      profileResponder = _profileFixture;
      now = _start.add(const Duration(minutes: 30));
      final result = await repository.fetchUsage();

      // Assert
      expect(requestedUris(), [_usageUri, _profileUri, _usageUri]);
      expect(result.accountEmail, isNull);
      expect(result.planName, 'Max · 20x');
    });

    test('should keep the last profile when a later refresh fails', () async {
      // Arrange
      final repository = buildRepository();

      // Act
      await repository.fetchUsage();
      profileResponder = () async => http.Response('', 500);
      now = _start.add(const Duration(hours: 2));
      final result = await repository.fetchUsage();

      // Assert
      expect(requestedUris(), [_usageUri, _profileUri, _usageUri, _profileUri]);
      expect(result.accountEmail, 'claude-user@example.com');
      expect(result.planName, 'Max (5x)');
    });
  });
}

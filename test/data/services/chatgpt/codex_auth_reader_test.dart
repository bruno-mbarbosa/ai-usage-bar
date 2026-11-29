import 'dart:convert';

import 'package:ai_usage_bar/data/services/chatgpt/codex_auth.dart';
import 'package:ai_usage_bar/data/services/chatgpt/codex_auth_reader.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_jwt.dart';
import '../../../helpers/fake_text_file_reader.dart';

const _home = '/Users/fake';
const _homeAuthPath = '/Users/fake/.codex/auth.json';
const _codexHome = '/custom/codex';
const _codexHomeAuthPath = '/custom/codex/auth.json';
const _notLoggedIn = NotLoggedInFailure(hint: CodexAuthReader.notLoggedInHint);
const _apiKeyOnly = NotLoggedInFailure(hint: CodexAuthReader.apiKeyOnlyHint);

final _idToken = buildFakeJwt({
  'email': 'chatgpt-user@example.com',
  'https://api.openai.com/auth': {
    'chatgpt_plan_type': 'plus',
    'chatgpt_account_id': 'account-from-jwt',
  },
});
final _accessToken = buildFakeJwt({'exp': 1767225600, 'sub': 'fake'});

String _authJson({Object? tokens, Object? apiKey, bool includeTokens = true}) =>
    jsonEncode({
      'OPENAI_API_KEY': apiKey,
      if (includeTokens) 'tokens': tokens,
      'last_refresh': '2026-01-13T10:00:00Z',
    });

Map<String, Object?> _tokens({
  Object? idToken,
  Object? accessToken,
  Object? accountId = 'account-fake',
}) => {
  'id_token': idToken ?? _idToken,
  'access_token': accessToken ?? _accessToken,
  'refresh_token': 'fake-refresh-token',
  'account_id': accountId,
};

void main() {
  late FakeTextFileReader fileReader;

  CodexAuthReader buildReader({
    Map<String, String> environment = const {'HOME': _home},
  }) {
    return CodexAuthReader(fileReader: fileReader, environment: environment);
  }

  setUp(() {
    fileReader = FakeTextFileReader();
  });

  group('CodexAuthReader.read', () {
    test(
      'should read email, plan, expiry and account id from the tokens',
      () async {
        // Arrange
        fileReader = FakeTextFileReader(
          files: {_homeAuthPath: _authJson(tokens: _tokens())},
        );

        // Act
        final result = await buildReader().read();

        // Assert
        expect(
          result,
          CodexAuth(
            accessToken: _accessToken,
            accountId: 'account-fake',
            email: 'chatgpt-user@example.com',
            planType: 'plus',
            accessTokenExpiresAt: DateTime.utc(2026),
          ),
        );
        expect(fileReader.requestedPaths, [_homeAuthPath]);
      },
    );

    test(
      'should read only CODEX_HOME/auth.json when CODEX_HOME is set',
      () async {
        // Arrange
        fileReader = FakeTextFileReader(
          files: {
            _codexHomeAuthPath: _authJson(tokens: _tokens(accountId: 'custom')),
            _homeAuthPath: _authJson(tokens: _tokens(accountId: 'home')),
          },
        );

        // Act
        final result = await buildReader(
          environment: {'HOME': _home, 'CODEX_HOME': _codexHome},
        ).read();

        // Assert
        expect(result.accountId, 'custom');
        expect(fileReader.requestedPaths, [_codexHomeAuthPath]);
      },
    );

    test(
      'should leave claims empty when the tokens are malformed JWTs',
      () async {
        // Arrange
        fileReader = FakeTextFileReader(
          files: {
            _homeAuthPath: _authJson(
              tokens: _tokens(
                idToken: 'not-a-jwt',
                accessToken: 'opaque.%%%.token',
                accountId: null,
              ),
            ),
          },
        );

        // Act
        final result = await buildReader().read();

        // Assert
        expect(result, const CodexAuth(accessToken: 'opaque.%%%.token'));
      },
    );

    final notLoggedInCases =
        <
          ({
            String description,
            Map<String, String> environment,
            Map<String, String> files,
            UsageFailure expected,
          })
        >[
          (
            description: 'the auth file is missing',
            environment: {'HOME': _home},
            files: {},
            expected: _notLoggedIn,
          ),
          (
            description: 'the CODEX_HOME auth file is missing',
            environment: {'HOME': _home, 'CODEX_HOME': _codexHome},
            files: {_homeAuthPath: _authJson(tokens: _tokens())},
            expected: _notLoggedIn,
          ),
          (
            description: 'neither HOME nor CODEX_HOME is set',
            environment: {},
            files: {},
            expected: _notLoggedIn,
          ),
          (
            description: 'there are no tokens',
            environment: {'HOME': _home},
            files: {_homeAuthPath: _authJson(includeTokens: false)},
            expected: _notLoggedIn,
          ),
          (
            description: 'the tokens have no access token',
            environment: {'HOME': _home},
            files: {
              _homeAuthPath: _authJson(tokens: {'id_token': _idToken}),
            },
            expected: _notLoggedIn,
          ),
          (
            description: 'only an API key is configured',
            environment: {'HOME': _home},
            files: {_homeAuthPath: _authJson(apiKey: 'sk-fake')},
            expected: _apiKeyOnly,
          ),
          (
            description: 'only an API key is configured and tokens is empty',
            environment: {'HOME': _home},
            files: {_homeAuthPath: _authJson(apiKey: 'sk-fake', tokens: {})},
            expected: _apiKeyOnly,
          ),
        ];

    for (final testCase in notLoggedInCases) {
      test(
        'should throw NotLoggedInFailure when ${testCase.description}',
        () async {
          // Arrange
          fileReader = FakeTextFileReader(files: testCase.files);

          // Act
          final result = buildReader(environment: testCase.environment).read();

          // Assert
          await expectLater(result, throwsA(testCase.expected));
        },
      );
    }

    final unreadableCases =
        <
          ({
            String description,
            FakeTextFileReader reader,
            UsageFailure expected,
          })
        >[
          (
            description: 'the file is not valid JSON',
            reader: FakeTextFileReader(files: {_homeAuthPath: '{"tokens": '}),
            expected: const UnexpectedResponseFailure(
              message: 'Codex auth.json is not valid JSON',
            ),
          ),
          (
            description: 'the file is a JSON array',
            reader: FakeTextFileReader(files: {_homeAuthPath: '[]'}),
            expected: const UnexpectedResponseFailure(
              message: 'Codex auth.json is not valid JSON',
            ),
          ),
          (
            description: 'the file cannot be read',
            reader: FakeTextFileReader(unreadablePaths: {_homeAuthPath}),
            expected: const UnexpectedResponseFailure(
              message: 'Could not read $_homeAuthPath',
            ),
          ),
        ];

    for (final testCase in unreadableCases) {
      test(
        'should throw UnexpectedResponseFailure when ${testCase.description}',
        () async {
          // Arrange
          fileReader = testCase.reader;

          // Act
          final result = buildReader().read();

          // Assert
          await expectLater(result, throwsA(testCase.expected));
        },
      );
    }
  });

  group('CodexAuth', () {
    final now = DateTime.utc(2026, 1, 14, 3);
    final cases = <({String description, DateTime? expiresAt, bool expected})>[
      (
        description: 'expired when the access token expired',
        expiresAt: now.subtract(const Duration(minutes: 1)),
        expected: true,
      ),
      (
        description: 'valid when the access token expires later',
        expiresAt: now.add(const Duration(minutes: 1)),
        expected: false,
      ),
      (
        description: 'valid when the expiry is unknown',
        expiresAt: null,
        expected: false,
      ),
    ];

    for (final testCase in cases) {
      test('should be ${testCase.description}', () {
        // Arrange
        final auth = CodexAuth(
          accessToken: 'fake-token',
          accessTokenExpiresAt: testCase.expiresAt,
        );

        // Act
        final result = auth.isExpiredAt(now);

        // Assert
        expect(result, testCase.expected);
      });
    }

    test('should redact the access token in toString', () {
      // Arrange
      const auth = CodexAuth(
        accessToken: 'fake-secret-token',
        email: 'user@example.com',
      );

      // Act
      final text = auth.toString();

      // Assert
      expect(text, isNot(contains('fake-secret-token')));
      expect(text, contains('<redacted>'));
    });
  });
}

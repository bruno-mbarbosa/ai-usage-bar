import 'dart:convert';

import 'package:ai_usage_bar/data/services/claude/claude_credentials.dart';
import 'package:ai_usage_bar/data/services/claude/claude_credentials_reader.dart';
import 'package:ai_usage_bar/data/services/keychain/keychain_reader.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_process_runner.dart';
import '../../../helpers/fake_text_file_reader.dart';
import '../../../helpers/fixtures.dart';

const _home = '/Users/fake';
const _homeCredentialsPath = '/Users/fake/.claude/.credentials.json';
const _customConfigDir = '/custom/claude';
const _customCredentialsPath = '/custom/claude/.credentials.json';
const _notLoggedIn = NotLoggedInFailure(
  hint: ClaudeCredentialsReader.notLoggedInHint,
);

final _fixtureCredentials = ClaudeCredentials(
  accessToken: 'fake-claude-access-token',
  expiresAt: DateTime.utc(2026),
  subscriptionType: 'max',
  rateLimitTier: 'default_claude_max_20x',
);

String _credentialsJson({
  String accessToken = 'fake-file-token',
  Object? expiresAt = 1767225600000,
}) => jsonEncode({
  'claudeAiOauth': {'accessToken': accessToken, 'expiresAt': expiresAt},
});

String _hex(String text) => utf8
    .encode(text)
    .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
    .join();

void main() {
  late FakeProcessRunner processRunner;
  late FakeTextFileReader fileReader;

  ClaudeCredentialsReader buildReader({
    Map<String, String> environment = const {'HOME': _home},
  }) {
    return ClaudeCredentialsReader(
      keychainReader: KeychainReader(processRunner: processRunner),
      fileReader: fileReader,
      environment: environment,
    );
  }

  FakeProcessRunner keychainNotFound() =>
      FakeProcessRunner(exitCode: 44, stderr: 'item could not be found');

  setUp(() {
    processRunner = keychainNotFound();
    fileReader = FakeTextFileReader();
  });

  group('ClaudeCredentialsReader keychain', () {
    final cases = <({String description, String stdout})>[
      (
        description: 'JSON output',
        stdout: '${readFixture('claude/credentials.json')}\n',
      ),
      (
        description: 'hex-encoded output',
        stdout: '${_hex(readFixture('claude/credentials.json'))}\n',
      ),
    ];

    for (final testCase in cases) {
      test('should parse credentials from keychain ${testCase.description} '
          'without reading files', () async {
        // Arrange
        processRunner = FakeProcessRunner(stdout: testCase.stdout);

        // Act
        final result = await buildReader().read();

        // Assert
        expect(result, _fixtureCredentials);
        expect(processRunner.calls.single, [
          '/usr/bin/security',
          'find-generic-password',
          '-s',
          'Claude Code-credentials',
          '-w',
        ]);
        expect(fileReader.requestedPaths, isEmpty);
      });
    }

    test('should throw the keychain failure without falling back to files '
        'when security exits with another code', () async {
      // Arrange
      processRunner = FakeProcessRunner(
        exitCode: 51,
        stderr: 'User interaction is not allowed.',
      );
      fileReader = FakeTextFileReader(
        files: {_homeCredentialsPath: _credentialsJson()},
      );

      // Act
      final result = buildReader().read();

      // Assert
      await expectLater(
        result,
        throwsA(
          const UnexpectedResponseFailure(
            message:
                'Keychain read failed (exit 51): '
                'User interaction is not allowed.',
          ),
        ),
      );
      expect(fileReader.requestedPaths, isEmpty);
    });
  });

  group('ClaudeCredentialsReader file fallback', () {
    final cases =
        <
          ({
            String description,
            Map<String, String> environment,
            Map<String, String> files,
            List<String> expectedPaths,
            String expectedToken,
          })
        >[
          (
            description: 'CLAUDE_CONFIG_DIR first when its file exists',
            environment: {'HOME': _home, 'CLAUDE_CONFIG_DIR': _customConfigDir},
            files: {
              _customCredentialsPath: _credentialsJson(accessToken: 'custom'),
              _homeCredentialsPath: _credentialsJson(accessToken: 'home'),
            },
            expectedPaths: [_customCredentialsPath],
            expectedToken: 'custom',
          ),
          (
            description: '~/.claude when the CLAUDE_CONFIG_DIR file is missing',
            environment: {'HOME': _home, 'CLAUDE_CONFIG_DIR': _customConfigDir},
            files: {
              _homeCredentialsPath: _credentialsJson(accessToken: 'home'),
            },
            expectedPaths: [_customCredentialsPath, _homeCredentialsPath],
            expectedToken: 'home',
          ),
          (
            description: '~/.claude when CLAUDE_CONFIG_DIR is not set',
            environment: {'HOME': _home},
            files: {
              _homeCredentialsPath: _credentialsJson(accessToken: 'home'),
            },
            expectedPaths: [_homeCredentialsPath],
            expectedToken: 'home',
          ),
          (
            description: '~/.claude when CLAUDE_CONFIG_DIR is blank',
            environment: {'HOME': _home, 'CLAUDE_CONFIG_DIR': '  '},
            files: {
              _homeCredentialsPath: _credentialsJson(accessToken: 'home'),
            },
            expectedPaths: [_homeCredentialsPath],
            expectedToken: 'home',
          ),
        ];

    for (final testCase in cases) {
      test(
        'should read ${testCase.description} after keychain exit 44',
        () async {
          // Arrange
          fileReader = FakeTextFileReader(files: testCase.files);

          // Act
          final result = await buildReader(
            environment: testCase.environment,
          ).read();

          // Assert
          expect(result.accessToken, testCase.expectedToken);
          expect(fileReader.requestedPaths, testCase.expectedPaths);
        },
      );
    }

    final notLoggedInCases =
        <({String description, Map<String, String> environment})>[
          (
            description: 'no credentials file exists',
            environment: {'HOME': _home, 'CLAUDE_CONFIG_DIR': _customConfigDir},
          ),
          (
            description: 'neither HOME nor CLAUDE_CONFIG_DIR is set',
            environment: {},
          ),
        ];

    for (final testCase in notLoggedInCases) {
      test(
        'should throw NotLoggedInFailure when ${testCase.description}',
        () async {
          // Arrange
          final reader = buildReader(environment: testCase.environment);

          // Act
          final result = reader.read();

          // Assert
          await expectLater(result, throwsA(_notLoggedIn));
        },
      );
    }

    test(
      'should throw UnexpectedResponseFailure when a file cannot be read',
      () async {
        // Arrange
        fileReader = FakeTextFileReader(
          unreadablePaths: {_homeCredentialsPath},
        );

        // Act
        final result = buildReader().read();

        // Assert
        await expectLater(
          result,
          throwsA(
            const UnexpectedResponseFailure(
              message: 'Could not read $_homeCredentialsPath',
            ),
          ),
        );
      },
    );
  });

  group('ClaudeCredentialsReader parsing', () {
    final expiryCases =
        <({String description, Object? expiresAt, DateTime? expected})>[
          (
            description: 'milliseconds',
            expiresAt: 1767225600000,
            expected: DateTime.utc(2026),
          ),
          (
            description: 'seconds',
            expiresAt: 1767225600,
            expected: DateTime.utc(2026),
          ),
          (description: 'missing', expiresAt: null, expected: null),
        ];

    for (final testCase in expiryCases) {
      test('should read expiresAt given in ${testCase.description}', () async {
        // Arrange
        fileReader = FakeTextFileReader(
          files: {
            _homeCredentialsPath: _credentialsJson(
              expiresAt: testCase.expiresAt,
            ),
          },
        );

        // Act
        final result = await buildReader().read();

        // Assert
        expect(result.expiresAt, testCase.expected);
      });
    }

    test(
      'should read fields stored at the root without claudeAiOauth',
      () async {
        // Arrange
        fileReader = FakeTextFileReader(
          files: {
            _homeCredentialsPath: jsonEncode({
              'accessToken': 'root-token',
              'expiresAt': 1767225600000,
              'subscriptionType': 'pro',
              'rateLimitTier': 'default_claude_pro',
            }),
          },
        );

        // Act
        final result = await buildReader().read();

        // Assert
        expect(
          result,
          ClaudeCredentials(
            accessToken: 'root-token',
            expiresAt: DateTime.utc(2026),
            subscriptionType: 'pro',
            rateLimitTier: 'default_claude_pro',
          ),
        );
      },
    );

    final invalidCases =
        <({String description, String content, UsageFailure expected})>[
          (
            description: 'UnexpectedResponseFailure for invalid JSON',
            content: '{"accessToken": "fake-secret-token"',
            expected: const UnexpectedResponseFailure(
              message: 'Claude credentials are not valid JSON',
            ),
          ),
          (
            description: 'UnexpectedResponseFailure for a JSON array',
            content: '["fake-secret-token"]',
            expected: const UnexpectedResponseFailure(
              message: 'Claude credentials are not valid JSON',
            ),
          ),
          (
            description: 'NotLoggedInFailure when there is no access token',
            content: jsonEncode({
              'claudeAiOauth': {'refreshToken': 'fake-refresh'},
            }),
            expected: _notLoggedIn,
          ),
          (
            description: 'NotLoggedInFailure when the access token is blank',
            content: jsonEncode({
              'claudeAiOauth': {'accessToken': ' '},
            }),
            expected: _notLoggedIn,
          ),
        ];

    for (final testCase in invalidCases) {
      test('should throw ${testCase.description}', () async {
        // Arrange
        fileReader = FakeTextFileReader(
          files: {_homeCredentialsPath: testCase.content},
        );

        // Act
        final result = buildReader().read();

        // Assert
        await expectLater(result, throwsA(testCase.expected));
      });
    }
  });

  group('ClaudeCredentials', () {
    final now = DateTime.utc(2026, 1, 14, 3);
    final cases = <({String description, DateTime? expiresAt, bool expected})>[
      (
        description: 'expired when expiresAt is in the past',
        expiresAt: now.subtract(const Duration(seconds: 1)),
        expected: true,
      ),
      (
        description: 'expired when expiresAt is now',
        expiresAt: now,
        expected: true,
      ),
      (
        description: 'valid when expiresAt is in the future',
        expiresAt: now.add(const Duration(seconds: 1)),
        expected: false,
      ),
      (
        description: 'valid when expiresAt is unknown',
        expiresAt: null,
        expected: false,
      ),
    ];

    for (final testCase in cases) {
      test('should be ${testCase.description}', () {
        // Arrange
        final credentials = ClaudeCredentials(
          accessToken: 'fake-token',
          expiresAt: testCase.expiresAt,
        );

        // Act
        final result = credentials.isExpiredAt(now);

        // Assert
        expect(result, testCase.expected);
      });
    }

    test('should redact the access token in toString', () {
      // Arrange
      const credentials = ClaudeCredentials(
        accessToken: 'fake-secret-token',
        subscriptionType: 'max',
      );

      // Act
      final text = credentials.toString();

      // Assert
      expect(text, isNot(contains('fake-secret-token')));
      expect(text, contains('<redacted>'));
      expect(text, contains('max'));
    });
  });
}

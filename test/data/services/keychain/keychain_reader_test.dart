import 'dart:convert';
import 'dart:io';

import 'package:ai_usage_bar/data/services/keychain/keychain_reader.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_process_runner.dart';

String _hex(String text) => utf8
    .encode(text)
    .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
    .join();

void main() {
  const service = 'Fake-credentials';

  group('KeychainReader.readGenericPassword', () {
    test('should run the security tool for the given service', () async {
      // Arrange
      final runner = FakeProcessRunner(stdout: '{}\n');
      final reader = KeychainReader(processRunner: runner);

      // Act
      await reader.readGenericPassword(service: service);

      // Assert
      expect(runner.calls, [
        ['/usr/bin/security', 'find-generic-password', '-s', service, '-w'],
      ]);
    });

    final outputCases =
        <({String description, String stdout, String expected})>[
          (
            description: 'trimmed printable output',
            stdout: '{"accessToken":"fake"}\n',
            expected: '{"accessToken":"fake"}',
          ),
          (
            description: 'hex-decoded output when it is hex-encoded',
            stdout: '${_hex('{"accessToken":"fake"}')}\n',
            expected: '{"accessToken":"fake"}',
          ),
          (
            description: 'uppercase hex-decoded output',
            stdout: _hex('{"a":1}').toUpperCase(),
            expected: '{"a":1}',
          ),
          (
            description: 'raw output when the hex has an odd length',
            stdout: 'abc',
            expected: 'abc',
          ),
          (
            description: 'raw output when the hex is not valid UTF-8',
            stdout: 'fffe',
            expected: 'fffe',
          ),
          (
            description: 'an empty string for empty output',
            stdout: '',
            expected: '',
          ),
        ];

    for (final testCase in outputCases) {
      test('should return ${testCase.description}', () async {
        // Arrange
        final reader = KeychainReader(
          processRunner: FakeProcessRunner(stdout: testCase.stdout),
        );

        // Act
        final result = await reader.readGenericPassword(service: service);

        // Assert
        expect(result, testCase.expected);
      });
    }

    test('should return null when the item is not found (exit 44)', () async {
      // Arrange
      final reader = KeychainReader(
        processRunner: FakeProcessRunner(
          exitCode: 44,
          stderr: 'security: The specified item could not be found.',
        ),
      );

      // Act
      final result = await reader.readGenericPassword(service: service);

      // Assert
      expect(result, isNull);
    });

    final failureCases =
        <({String description, int exitCode, String stderr, String message})>[
          (
            description: 'stderr text',
            exitCode: 51,
            stderr: 'User interaction is not allowed.\n',
            message:
                'Keychain read failed (exit 51): User interaction is not allowed.',
          ),
          (
            description: 'only the exit code when stderr is empty',
            exitCode: 1,
            stderr: '',
            message: 'Keychain read failed (exit 1)',
          ),
          (
            description: 'stderr shortened to 160 characters',
            exitCode: 2,
            stderr: 'x' * 200,
            message: 'Keychain read failed (exit 2): ${'x' * 160}…',
          ),
        ];

    for (final testCase in failureCases) {
      test(
        'should throw UnexpectedResponseFailure with ${testCase.description}',
        () async {
          // Arrange
          final reader = KeychainReader(
            processRunner: FakeProcessRunner(
              exitCode: testCase.exitCode,
              stdout: 'fake-secret-on-stdout',
              stderr: testCase.stderr,
            ),
          );

          // Act
          final result = reader.readGenericPassword(service: service);

          // Assert
          await expectLater(
            result,
            throwsA(UnexpectedResponseFailure(message: testCase.message)),
          );
        },
      );
    }

    test(
      'should throw UnexpectedResponseFailure when the tool cannot start',
      () async {
        // Arrange
        final reader = KeychainReader(
          processRunner: FakeProcessRunner(
            error: const ProcessException('/usr/bin/security', []),
          ),
        );

        // Act
        final result = reader.readGenericPassword(service: service);

        // Assert
        await expectLater(
          result,
          throwsA(
            const UnexpectedResponseFailure(
              message: 'Could not run the macOS security tool',
            ),
          ),
        );
      },
    );
  });
}

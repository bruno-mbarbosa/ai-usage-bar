import 'package:ai_usage_bar/data/services/process/process_runner.dart';
import 'package:ai_usage_bar/data/services/process/system_process_runner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SystemProcessRunner', () {
    test('should return exit code, stdout and stderr of the process', () async {
      // Arrange
      const runner = SystemProcessRunner();

      // Act
      final output = await runner.run('/bin/sh', [
        '-c',
        'printf out; printf err >&2; exit 3',
      ]);

      // Assert
      expect(output.exitCode, 3);
      expect(output.stdout, 'out');
      expect(output.stderr, 'err');
    });
  });

  group('ProcessOutput.toString', () {
    test('should not reveal stdout or stderr contents', () {
      // Arrange
      const output = ProcessOutput(
        exitCode: 0,
        stdout: 'fake-secret',
        stderr: 'fake-error',
      );

      // Act
      final text = output.toString();

      // Assert
      expect(text, isNot(contains('fake-secret')));
      expect(text, isNot(contains('fake-error')));
      expect(text, contains('exitCode: 0'));
    });
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:ai_usage_bar/data/services/process/process_runner.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';

class KeychainReader {
  const KeychainReader({required ProcessRunner processRunner})
    : _processRunner = processRunner;

  static const _securityExecutable = '/usr/bin/security';
  static const _notFoundExitCode = 44;
  static const _maxErrorLength = 160;
  static final _hexPattern = RegExp(r'^[0-9a-fA-F]+$');

  final ProcessRunner _processRunner;

  Future<String?> readGenericPassword({required String service}) async {
    final ProcessOutput output;
    try {
      output = await _processRunner.run(_securityExecutable, [
        'find-generic-password',
        '-s',
        service,
        '-w',
      ]);
    } on ProcessException {
      throw const UnexpectedResponseFailure(
        message: 'Could not run the macOS security tool',
      );
    }

    if (output.exitCode == _notFoundExitCode) return null;

    if (output.exitCode != 0) {
      throw UnexpectedResponseFailure(
        message: _failureMessage(output.exitCode, output.stderr),
      );
    }

    return _decodeHexIfNeeded(output.stdout.trim());
  }

  String _failureMessage(int exitCode, String stderr) {
    final prefix = 'Keychain read failed (exit $exitCode)';
    final detail = stderr.trim();
    if (detail.isEmpty) return prefix;
    final shortened = detail.length <= _maxErrorLength
        ? detail
        : '${detail.substring(0, _maxErrorLength)}…';
    return '$prefix: $shortened';
  }

  String _decodeHexIfNeeded(String value) {
    if (value.isEmpty || value.length.isOdd || !_hexPattern.hasMatch(value)) {
      return value;
    }
    final bytes = [
      for (var index = 0; index < value.length; index += 2)
        int.parse(value.substring(index, index + 2), radix: 16),
    ];
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return value;
    }
  }
}

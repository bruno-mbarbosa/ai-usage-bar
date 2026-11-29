import 'dart:convert';
import 'dart:io';

import 'package:ai_usage_bar/data/services/claude/claude_credentials.dart';
import 'package:ai_usage_bar/data/services/file_system/text_file_reader.dart';
import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/data/services/keychain/keychain_reader.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:path/path.dart' as p;

class ClaudeCredentialsReader {
  const ClaudeCredentialsReader({
    required KeychainReader keychainReader,
    required TextFileReader fileReader,
    required Map<String, String> environment,
  }) : _keychainReader = keychainReader,
       _fileReader = fileReader,
       _environment = environment;

  static const notLoggedInHint =
      'Run `claude` in a terminal and log in with your Claude subscription.';
  static const _keychainService = 'Claude Code-credentials';
  static const _configDirVariable = 'CLAUDE_CONFIG_DIR';
  static const _homeVariable = 'HOME';
  static const _defaultConfigDirName = '.claude';
  static const _credentialsFileName = '.credentials.json';
  static const _oauthKey = 'claudeAiOauth';
  static const _notLoggedIn = NotLoggedInFailure(hint: notLoggedInHint);
  static const _unreadable = UnexpectedResponseFailure(
    message: 'Claude credentials are not valid JSON',
  );

  final KeychainReader _keychainReader;
  final TextFileReader _fileReader;
  final Map<String, String> _environment;

  Future<ClaudeCredentials> read() async {
    final secret =
        await _keychainReader.readGenericPassword(service: _keychainService) ??
        await _readFirstCredentialsFile();
    if (secret == null) throw _notLoggedIn;
    return _parse(secret);
  }

  Future<String?> _readFirstCredentialsFile() async {
    for (final path in _credentialsFilePaths()) {
      final content = await _readFile(path);
      if (content != null) return content;
    }
    return null;
  }

  Iterable<String> _credentialsFilePaths() sync* {
    final configDir = _variable(_configDirVariable);
    if (configDir != null) yield p.join(configDir, _credentialsFileName);

    final home = _variable(_homeVariable);
    if (home != null) {
      yield p.join(home, _defaultConfigDirName, _credentialsFileName);
    }
  }

  String? _variable(String name) {
    final value = _environment[name]?.trim();
    if (value == null || value.isEmpty) return null;
    return value;
  }

  Future<String?> _readFile(String path) async {
    try {
      return await _fileReader.readIfExists(path);
    } on FileSystemException {
      throw UnexpectedResponseFailure(message: 'Could not read $path');
    }
  }

  ClaudeCredentials _parse(String secret) {
    final Object? decoded;
    try {
      decoded = jsonDecode(secret);
    } on FormatException {
      throw _unreadable;
    }

    final root = decoded.asJsonMap;
    if (root == null) throw _unreadable;

    final oauth = root[_oauthKey].asJsonMap ?? root;
    final accessToken = oauth['accessToken'].asJsonString;
    if (accessToken == null) throw _notLoggedIn;

    return ClaudeCredentials(
      accessToken: accessToken,
      expiresAt: oauth['expiresAt'].asJsonDateTime,
      subscriptionType: oauth['subscriptionType'].asJsonString,
      rateLimitTier: oauth['rateLimitTier'].asJsonString,
    );
  }
}

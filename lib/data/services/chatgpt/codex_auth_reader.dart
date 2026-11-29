import 'dart:convert';
import 'dart:io';

import 'package:ai_usage_bar/data/services/chatgpt/codex_auth.dart';
import 'package:ai_usage_bar/data/services/chatgpt/jwt_payload.dart';
import 'package:ai_usage_bar/data/services/file_system/text_file_reader.dart';
import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:path/path.dart' as p;

class CodexAuthReader {
  const CodexAuthReader({
    required TextFileReader fileReader,
    required Map<String, String> environment,
  }) : _fileReader = fileReader,
       _environment = environment;

  static const notLoggedInHint = 'Run `codex login` in a terminal.';
  static const apiKeyOnlyHint =
      'Run `codex login` and choose "Sign in with ChatGPT".';
  static const _codexHomeVariable = 'CODEX_HOME';
  static const _homeVariable = 'HOME';
  static const _defaultCodexDirName = '.codex';
  static const _authFileName = 'auth.json';
  static const _openAiAuthClaim = 'https://api.openai.com/auth';
  static const _notLoggedIn = NotLoggedInFailure(hint: notLoggedInHint);
  static const _apiKeyOnly = NotLoggedInFailure(hint: apiKeyOnlyHint);
  static const _unreadable = UnexpectedResponseFailure(
    message: 'Codex auth.json is not valid JSON',
  );

  final TextFileReader _fileReader;
  final Map<String, String> _environment;

  Future<CodexAuth> read() async {
    final path = _authFilePath();
    if (path == null) throw _notLoggedIn;

    final content = await _readFile(path);
    if (content == null) throw _notLoggedIn;

    return _parse(content);
  }

  String? _authFilePath() {
    final codexHome = _variable(_codexHomeVariable);
    if (codexHome != null) return p.join(codexHome, _authFileName);

    final home = _variable(_homeVariable);
    if (home == null) return null;
    return p.join(home, _defaultCodexDirName, _authFileName);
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

  CodexAuth _parse(String content) {
    final Object? decoded;
    try {
      decoded = jsonDecode(content);
    } on FormatException {
      throw _unreadable;
    }

    final root = decoded.asJsonMap;
    if (root == null) throw _unreadable;

    final tokens = root['tokens'].asJsonMap;
    final accessToken = tokens?['access_token'].asJsonString;
    if (tokens == null || accessToken == null) {
      if (root['OPENAI_API_KEY'].asJsonString != null) throw _apiKeyOnly;
      throw _notLoggedIn;
    }

    final idClaims = decodeJwtPayload(tokens['id_token'].asJsonString);
    final accessClaims = decodeJwtPayload(accessToken);
    final openAiAuth = idClaims?[_openAiAuthClaim].asJsonMap;

    return CodexAuth(
      accessToken: accessToken,
      accountId: tokens['account_id'].asJsonString,
      email: idClaims?['email'].asJsonString,
      planType: openAiAuth?['chatgpt_plan_type'].asJsonString,
      accessTokenExpiresAt: accessClaims?['exp'].asJsonDateTime,
    );
  }
}

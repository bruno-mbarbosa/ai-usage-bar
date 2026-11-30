import 'dart:io';

import 'package:ai_usage_bar/data/repositories/usage/dtos/claude_profile_response.dart';
import 'package:ai_usage_bar/data/repositories/usage/dtos/claude_usage_response.dart';
import 'package:ai_usage_bar/data/repositories/usage/plan_names.dart';
import 'package:ai_usage_bar/data/repositories/usage/usage_repository.dart';
import 'package:ai_usage_bar/data/services/claude/claude_api_client.dart';
import 'package:ai_usage_bar/data/services/claude/claude_credentials.dart';
import 'package:ai_usage_bar/data/services/claude/claude_credentials_reader.dart';
import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';

class ClaudeUsageRepository implements UsageRepository {
  ClaudeUsageRepository({
    required ClaudeCredentialsReader credentialsReader,
    required ClaudeApiClient apiClient,
    DateTime Function() now = DateTime.now,
  }) : _credentialsReader = credentialsReader,
       _apiClient = apiClient,
       _now = now;

  static const profileRefreshInterval = Duration(hours: 1);
  static const credentialsReuseInterval = Duration(minutes: 15);

  final ClaudeCredentialsReader _credentialsReader;
  final ClaudeApiClient _apiClient;
  final DateTime Function() _now;

  ClaudeProfileResponse? _profile;
  DateTime? _profileRequestedAt;
  _CachedCredentials? _cachedCredentials;

  @override
  UsageProvider get provider => UsageProvider.claude;

  @override
  Future<ProviderUsage> fetchUsage() async {
    final credentials = await _loadCredentials();
    final now = _now();
    if (credentials.isExpiredAt(now)) throw const LoginExpiredFailure();

    final usage = _parseUsage(
      await _send(
        () => _apiClient.fetchUsage(accessToken: credentials.accessToken),
      ),
    );
    final profile = await _loadProfile(credentials.accessToken, now);

    return ProviderUsage(
      provider: provider,
      planName:
          profile?.planName ??
          claudePlanName(
            subscriptionType: credentials.subscriptionType,
            rateLimitTier: credentials.rateLimitTier,
          ),
      accountEmail: profile?.email,
      windows: usage.toWindows(),
      isLimitReached: usage.isLimitReached,
      fetchedAt: now,
    );
  }

  Future<ClaudeCredentials> _loadCredentials() async {
    final cached = _cachedCredentials;
    if (cached != null && cached.isReusableAt(_now())) {
      return cached.credentials;
    }

    _cachedCredentials = null;
    final credentials = await _credentialsReader.read();
    _cachedCredentials = _CachedCredentials(
      credentials,
      readAt: _now(),
      maxAge: credentialsReuseInterval,
    );
    return credentials;
  }

  Future<Object?> _send(Future<Object?> Function() request) async {
    try {
      return await request();
    } on LoginExpiredFailure {
      _cachedCredentials = null;
      rethrow;
    }
  }

  ClaudeUsageResponse _parseUsage(Object? json) {
    final map = json.asJsonMap;
    if (map == null) {
      throw const UnexpectedResponseFailure(
        statusCode: HttpStatus.ok,
        message: 'Claude usage response is not a JSON object',
      );
    }
    try {
      return ClaudeUsageResponse.fromJson(map);
    } on FormatException catch (error) {
      throw UnexpectedResponseFailure(
        statusCode: HttpStatus.ok,
        message: error.message,
      );
    }
  }

  Future<ClaudeProfileResponse?> _loadProfile(
    String accessToken,
    DateTime now,
  ) async {
    final requestedAt = _profileRequestedAt;
    if (requestedAt != null &&
        now.difference(requestedAt) < profileRefreshInterval) {
      return _profile;
    }

    _profileRequestedAt = now;
    try {
      final json = await _send(
        () => _apiClient.fetchProfile(accessToken: accessToken),
      );
      final map = json.asJsonMap;
      if (map != null) _profile = ClaudeProfileResponse.fromJson(map);
    } on Exception {
      return _profile;
    }
    return _profile;
  }
}

final class _CachedCredentials {
  _CachedCredentials(
    this.credentials, {
    required this.readAt,
    required Duration maxAge,
  }) : reusableUntil = _earliest(readAt.add(maxAge), credentials.expiresAt);

  final ClaudeCredentials credentials;
  final DateTime readAt;
  final DateTime reusableUntil;

  bool isReusableAt(DateTime now) {
    return !now.isBefore(readAt) && now.isBefore(reusableUntil);
  }

  static DateTime _earliest(DateTime maxAgeReachedAt, DateTime? expiresAt) {
    if (expiresAt == null || maxAgeReachedAt.isBefore(expiresAt)) {
      return maxAgeReachedAt;
    }
    return expiresAt;
  }
}

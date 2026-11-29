import 'dart:io';

import 'package:ai_usage_bar/data/repositories/usage/dtos/chatgpt_usage_response.dart';
import 'package:ai_usage_bar/data/repositories/usage/plan_names.dart';
import 'package:ai_usage_bar/data/repositories/usage/usage_repository.dart';
import 'package:ai_usage_bar/data/services/chatgpt/chatgpt_api_client.dart';
import 'package:ai_usage_bar/data/services/chatgpt/codex_auth_reader.dart';
import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_failure.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';

class ChatGptUsageRepository implements UsageRepository {
  ChatGptUsageRepository({
    required CodexAuthReader authReader,
    required ChatGptApiClient apiClient,
    DateTime Function() now = DateTime.now,
  }) : _authReader = authReader,
       _apiClient = apiClient,
       _now = now;

  final CodexAuthReader _authReader;
  final ChatGptApiClient _apiClient;
  final DateTime Function() _now;

  @override
  UsageProvider get provider => UsageProvider.chatGpt;

  @override
  Future<ProviderUsage> fetchUsage() async {
    final auth = await _authReader.read();
    final now = _now();
    if (auth.isExpiredAt(now)) throw const LoginExpiredFailure();

    final usage = _parseUsage(
      await _apiClient.fetchUsage(
        accessToken: auth.accessToken,
        accountId: auth.accountId,
      ),
    );

    return ProviderUsage(
      provider: provider,
      planName: chatGptPlanName(usage.planType ?? auth.planType),
      accountEmail: usage.email ?? auth.email,
      windows: usage.toWindows(now: now),
      isLimitReached: usage.isLimitReached,
      fetchedAt: now,
    );
  }

  ChatGptUsageResponse _parseUsage(Object? json) {
    final map = json.asJsonMap;
    if (map == null) {
      throw const UnexpectedResponseFailure(
        statusCode: HttpStatus.ok,
        message: 'ChatGPT usage response is not a JSON object',
      );
    }
    try {
      return ChatGptUsageResponse.fromJson(map);
    } on FormatException catch (error) {
      throw UnexpectedResponseFailure(
        statusCode: HttpStatus.ok,
        message: error.message,
      );
    }
  }
}

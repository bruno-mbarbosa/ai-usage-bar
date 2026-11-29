import 'package:ai_usage_bar/data/services/http/http_json_client.dart';

class ChatGptApiClient {
  const ChatGptApiClient({required HttpJsonClient httpClient})
    : _httpClient = httpClient;

  static const _host = 'chatgpt.com';
  static const _usagePath = '/backend-api/wham/usage';
  static const _authorizationHeader = 'Authorization';
  static const _accountIdHeader = 'ChatGPT-Account-Id';

  final HttpJsonClient _httpClient;

  Future<Object?> fetchUsage({required String accessToken, String? accountId}) {
    return _httpClient.getJson(
      Uri.https(_host, _usagePath),
      headers: {
        _authorizationHeader: 'Bearer $accessToken',
        _accountIdHeader: ?accountId,
      },
    );
  }
}

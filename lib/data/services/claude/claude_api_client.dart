import 'package:ai_usage_bar/data/services/http/http_json_client.dart';

class ClaudeApiClient {
  const ClaudeApiClient({required HttpJsonClient httpClient})
    : _httpClient = httpClient;

  static const _host = 'api.anthropic.com';
  static const _usagePath = '/api/oauth/usage';
  static const _profilePath = '/api/oauth/profile';
  static const _authorizationHeader = 'Authorization';
  static const _betaHeader = 'anthropic-beta';
  static const _oauthBeta = 'oauth-2025-04-20';

  final HttpJsonClient _httpClient;

  Future<Object?> fetchUsage({required String accessToken}) {
    return _get(_usagePath, accessToken);
  }

  Future<Object?> fetchProfile({required String accessToken}) {
    return _get(_profilePath, accessToken);
  }

  Future<Object?> _get(String path, String accessToken) {
    return _httpClient.getJson(
      Uri.https(_host, path),
      headers: {
        _authorizationHeader: 'Bearer $accessToken',
        _betaHeader: _oauthBeta,
      },
    );
  }
}

import 'dart:convert';

String buildFakeJwt(Map<String, Object?> payload) {
  String encode(Map<String, Object?> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return '${encode({'alg': 'none', 'typ': 'JWT'})}.${encode(payload)}.'
      'fake-signature';
}

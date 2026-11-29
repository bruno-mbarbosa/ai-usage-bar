import 'dart:convert';

import 'package:ai_usage_bar/data/services/json/json_value.dart';

Map<String, Object?>? decodeJwtPayload(String? token) {
  if (token == null) return null;
  final segments = token.split('.');
  if (segments.length != 3) return null;
  try {
    final payload = base64Url.decode(base64Url.normalize(segments[1]));
    final Object? claims = jsonDecode(utf8.decode(payload));
    return claims.asJsonMap;
  } on FormatException {
    return null;
  }
}

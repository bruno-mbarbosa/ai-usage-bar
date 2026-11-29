import 'dart:convert';

import 'package:ai_usage_bar/data/services/chatgpt/jwt_payload.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_jwt.dart';

String _segment(String text) =>
    base64Url.encode(utf8.encode(text)).replaceAll('=', '');

void main() {
  group('decodeJwtPayload', () {
    final cases =
        <({String description, String? token, Map<String, Object?>? expected})>[
          (
            description: 'the payload claims of a well-formed token',
            token: buildFakeJwt({
              'email': 'user@example.com',
              'exp': 1767225600,
            }),
            expected: {'email': 'user@example.com', 'exp': 1767225600},
          ),
          (
            description: 'claims whose base64 needs one padding character',
            token: buildFakeJwt({'a': 'bc'}),
            expected: {'a': 'bc'},
          ),
          (
            description: 'claims whose base64 needs two padding characters',
            token: buildFakeJwt({'ab': 'c'}),
            expected: {'ab': 'c'},
          ),
          (description: 'null for a null token', token: null, expected: null),
          (
            description: 'null for a token without dots',
            token: 'not-a-jwt',
            expected: null,
          ),
          (
            description: 'null for a token with two segments',
            token: 'abc.def',
            expected: null,
          ),
          (
            description: 'null for an invalid base64 payload',
            token: 'header.%%%.signature',
            expected: null,
          ),
          (
            description: 'null for a payload that is not JSON',
            token: 'header.${_segment('not json')}.signature',
            expected: null,
          ),
          (
            description: 'null for a payload that is a JSON array',
            token: 'header.${_segment('[1, 2]')}.signature',
            expected: null,
          ),
        ];

    for (final testCase in cases) {
      test('should return ${testCase.description}', () {
        // Act
        final result = decodeJwtPayload(testCase.token);

        // Assert
        expect(result, testCase.expected);
      });
    }
  });
}

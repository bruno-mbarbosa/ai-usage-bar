import 'package:ai_usage_bar/ui/usage/utils/email_mask.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('maskEmail', () {
    final cases = <({String email, String expected})>[
      (email: 'jane.doe@example.com', expected: 'ja•••@example.com'),
      (email: 'user@example.com', expected: 'us•••@example.com'),
      (email: 'abcd@example.com', expected: 'ab•••@example.com'),
      (email: 'abc@example.com', expected: 'a•••@example.com'),
      (email: 'ab@example.com', expected: 'a•••@example.com'),
      (email: 'a@example.com', expected: '•••@example.com'),
      (
        email: 'first+tag@mail.example.co.uk',
        expected: 'fi•••@mail.example.co.uk',
      ),
      (email: '  user@example.com  ', expected: 'us•••@example.com'),
      (email: 'not-an-email', expected: 'no•••'),
      (email: '', expected: '•••'),
    ];

    for (final testCase in cases) {
      test('should mask "${testCase.email}" as "${testCase.expected}"', () {
        // Act
        final masked = maskEmail(testCase.email);

        // Assert
        expect(masked, testCase.expected);
      });
    }

    test('should hide the local part length behind a fixed mask', () {
      // Act
      final short = maskEmail('abcd@example.com');
      final long = maskEmail('abcdefghijklmnop@example.com');

      // Assert
      expect(short, long);
    });
  });
}

import 'package:ai_usage_bar/ui/core/theme/app_theme.dart';
import 'package:ai_usage_bar/ui/core/theme/usage_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UsageColors.of', () {
    final cases = [
      (
        description: 'the light app theme',
        theme: AppTheme.light,
        expected: UsageColors.light,
      ),
      (
        description: 'the dark app theme',
        theme: AppTheme.dark,
        expected: UsageColors.dark,
      ),
      (
        description: 'a light theme without the extension',
        theme: ThemeData(brightness: Brightness.light),
        expected: UsageColors.light,
      ),
      (
        description: 'a dark theme without the extension',
        theme: ThemeData(brightness: Brightness.dark),
        expected: UsageColors.dark,
      ),
    ];

    for (final testCase in cases) {
      testWidgets('should resolve colors for ${testCase.description}', (
        tester,
      ) async {
        // Arrange
        late UsageColors resolved;

        // Act
        await tester.pumpWidget(
          Theme(
            data: testCase.theme,
            child: Builder(
              builder: (context) {
                resolved = UsageColors.of(context);
                return const SizedBox();
              },
            ),
          ),
        );

        // Assert
        expect(resolved, same(testCase.expected));
      });
    }
  });

  group('UsageColors', () {
    test('should keep the logo accents in both modes', () {
      // Act & Assert
      expect(UsageColors.light.claudeAccent, const Color(0xFFE8784E));
      expect(UsageColors.light.chatGptAccent, const Color(0xFF2EC4A0));
      expect(UsageColors.dark.claudeAccent, UsageColors.light.claudeAccent);
      expect(UsageColors.dark.chatGptAccent, UsageColors.light.chatGptAccent);
    });

    test('should replace only the given colors in copyWith', () {
      // Act
      final copy = UsageColors.light.copyWith(critical: Colors.purple);

      // Assert
      expect(copy.critical, Colors.purple);
      expect(copy.warning, UsageColors.light.warning);
      expect(copy.track, UsageColors.light.track);
      expect(copy.separator, UsageColors.light.separator);
    });

    final lerpCases = [
      (t: 0.0, expected: UsageColors.light),
      (t: 1.0, expected: UsageColors.dark),
    ];

    for (final testCase in lerpCases) {
      test('should lerp to the ${testCase.t} end', () {
        // Act
        final lerped = UsageColors.light.lerp(UsageColors.dark, testCase.t);

        // Assert
        expect(lerped.normal, testCase.expected.normal);
        expect(lerped.track, testCase.expected.track);
        expect(lerped.skeletonHighlight, testCase.expected.skeletonHighlight);
        expect(lerped.separator, testCase.expected.separator);
      });
    }

    test('should return itself when lerping to null', () {
      // Act & Assert
      expect(UsageColors.light.lerp(null, 0.5), same(UsageColors.light));
    });
  });
}

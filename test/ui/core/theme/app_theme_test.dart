import 'package:ai_usage_bar/ui/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTheme', () {
    final cases = <({String name, ThemeData theme})>[
      (name: 'light', theme: AppTheme.light),
      (name: 'dark', theme: AppTheme.dark),
    ];

    for (final testCase in cases) {
      test('should turn off ink ripples in the ${testCase.name} theme', () {
        // Act
        final splashFactory = testCase.theme.splashFactory;

        // Assert
        expect(splashFactory, NoSplash.splashFactory);
      });
    }
  });
}

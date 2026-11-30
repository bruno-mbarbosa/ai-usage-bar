import 'package:ai_usage_bar/ui/core/components/highlight_pressable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Color? highlightColorOf(WidgetTester tester, Finder finder) {
  final pressable = find
      .descendant(
        of: finder,
        matching: find.byType(HighlightPressable),
        matchRoot: true,
      )
      .first;
  final box = tester.widget<DecoratedBox>(
    find.descendant(of: pressable, matching: find.byType(DecoratedBox)).first,
  );
  return (box.decoration as BoxDecoration).color;
}

Color onSurfaceWithAlpha(
  WidgetTester tester,
  Finder finder, {
  required double alpha,
}) {
  final colorScheme = Theme.of(tester.element(finder)).colorScheme;
  return colorScheme.onSurface.withValues(alpha: alpha);
}

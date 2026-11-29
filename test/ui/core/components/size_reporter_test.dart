import 'package:ai_usage_bar/ui/core/components/size_reporter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget buildReporter({
    required double height,
    required ValueChanged<Size> onSizeChanged,
  }) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizeReporter(
          onSizeChanged: onSizeChanged,
          child: SizedBox(width: 100, height: height),
        ),
      ),
    );
  }

  group('SizeReporter', () {
    testWidgets('should report the child size after the first frame', (
      tester,
    ) async {
      // Arrange
      final reported = <Size>[];

      // Act
      await tester.pumpWidget(
        buildReporter(height: 120, onSizeChanged: reported.add),
      );

      // Assert
      expect(reported, [const Size(100, 120)]);
    });

    testWidgets('should report again only when the size changes', (
      tester,
    ) async {
      // Arrange
      final reported = <Size>[];
      await tester.pumpWidget(
        buildReporter(height: 120, onSizeChanged: reported.add),
      );

      // Act
      await tester.pumpWidget(
        buildReporter(height: 120, onSizeChanged: reported.add),
      );
      await tester.pumpWidget(
        buildReporter(height: 300, onSizeChanged: reported.add),
      );

      // Assert
      expect(reported, [const Size(100, 120), const Size(100, 300)]);
    });

    testWidgets('should use the latest callback after a rebuild', (
      tester,
    ) async {
      // Arrange
      final first = <Size>[];
      final second = <Size>[];
      await tester.pumpWidget(
        buildReporter(height: 120, onSizeChanged: first.add),
      );

      // Act
      await tester.pumpWidget(
        buildReporter(height: 200, onSizeChanged: second.add),
      );

      // Assert
      expect(first, [const Size(100, 120)]);
      expect(second, [const Size(100, 200)]);
    });

    testWidgets('should not report after it is removed', (tester) async {
      // Arrange
      final reported = <Size>[];

      // Act
      await tester.pumpWidget(
        buildReporter(height: 120, onSizeChanged: reported.add),
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      // Assert
      expect(reported, [const Size(100, 120)]);
    });
  });
}

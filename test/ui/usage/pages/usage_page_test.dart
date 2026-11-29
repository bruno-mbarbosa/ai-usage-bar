import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:ai_usage_bar/ui/usage/pages/usage_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockStatusBarService extends Mock implements StatusBarService {}

void main() {
  late MockStatusBarService statusBarService;

  setUp(() {
    statusBarService = MockStatusBarService();
  });

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 440);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: UsagePage(statusBarService: statusBarService)),
    );
  }

  group('UsagePage', () {
    final expectedTexts = [
      (text: 'AI usage', matcher: findsOneWidget),
      (text: 'Claude', matcher: findsOneWidget),
      (text: 'ChatGPT', matcher: findsOneWidget),
      (text: 'Usage coming soon', matcher: findsNWidgets(2)),
      (text: 'Quit', matcher: findsOneWidget),
    ];

    for (final expected in expectedTexts) {
      testWidgets('should show "${expected.text}" at the popover size', (
        tester,
      ) async {
        // Arrange & Act
        await pumpPage(tester);

        // Assert
        expect(find.text(expected.text), expected.matcher);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('should call quit on the status bar when Quit is tapped', (
      tester,
    ) async {
      // Arrange
      when(() => statusBarService.quit()).thenAnswer((_) async {});
      await pumpPage(tester);

      // Act
      await tester.tap(find.text('Quit'));
      await tester.pump();

      // Assert
      verify(() => statusBarService.quit()).called(1);
      verifyNoMoreInteractions(statusBarService);
    });
  });
}

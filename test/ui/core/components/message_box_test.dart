import 'package:ai_usage_bar/ui/core/components/message_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/pump_themed.dart';

void main() {
  const message = 'Something to say';

  group('MessageBox', () {
    testWidgets('should show the icon in the muted color by default', (
      tester,
    ) async {
      // Arrange & Act
      await pumpThemed(
        tester,
        const MessageBox(icon: Icons.info_outline, message: message),
      );

      // Assert
      final context = tester.element(find.byType(MessageBox));
      final icon = tester.widget<Icon>(find.byIcon(Icons.info_outline));
      expect(icon.color, Theme.of(context).colorScheme.onSurfaceVariant);
      expect(find.text(message), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('should tint the icon with the given color', (tester) async {
      // Arrange & Act
      await pumpThemed(
        tester,
        const MessageBox(
          icon: Icons.error_outline,
          message: message,
          iconColor: Colors.orange,
        ),
      );

      // Assert
      final icon = tester.widget<Icon>(find.byIcon(Icons.error_outline));
      expect(icon.color, Colors.orange);
    });

    testWidgets('should show the action under the message', (tester) async {
      // Arrange
      var pressed = 0;
      await pumpThemed(
        tester,
        MessageBox(
          icon: Icons.info_outline,
          message: message,
          action: TextButton(
            onPressed: () => pressed++,
            child: const Text('Act'),
          ),
        ),
      );

      // Act
      await tester.tap(find.text('Act'));
      await tester.pump();

      // Assert
      expect(pressed, 1);
      expect(
        tester.getTopLeft(find.text('Act')).dy,
        greaterThan(tester.getBottomLeft(find.text(message)).dy - 1),
      );
    });
  });
}

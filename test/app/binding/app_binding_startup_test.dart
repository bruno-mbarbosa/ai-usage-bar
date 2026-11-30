import 'package:ai_usage_bar/app/binding/app_binding.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final binding = AppBinding();

  group('AppBinding startup', () {
    test('should be the binding the app runs on', () {
      // Act
      final instance = WidgetsBinding.instance;

      // Assert
      expect(instance, same(binding));
    });

    test('should send the first frame and schedule no more when the app starts '
        'with the view hidden', () async {
      // Arrange
      binding.isViewVisible = false;

      // Act
      runApp(const SizedBox());
      await pumpEventQueue();

      // Assert
      expect(binding.rootElement, isNotNull);
      expect(binding.debugDidSendFirstFrameEvent, isTrue);
      expect(binding.hasScheduledFrame, isFalse);
      expect(binding.framesEnabled, isFalse);
    });

    test(
      'should schedule a frame when the hidden view becomes visible',
      () async {
        // Arrange
        binding.isViewVisible = false;
        runApp(const SizedBox());
        await pumpEventQueue();

        // Act
        binding.isViewVisible = true;

        // Assert
        expect(binding.framesEnabled, isTrue);
        expect(binding.hasScheduledFrame, isTrue);
      },
    );
  });
}

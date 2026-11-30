import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/rebuild_counter.dart';
import '../../helpers/view_visibility_test_binding.dart';

class _Counter extends StatefulWidget {
  const _Counter({super.key});

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  var _count = 0;

  void increment() => setState(() => _count++);

  @override
  Widget build(BuildContext context) {
    return Text('$_count', textDirection: TextDirection.ltr);
  }
}

void main() {
  final binding = ViewVisibilityTestBinding();

  Future<_CounterState> pumpCounter(WidgetTester tester) async {
    final key = GlobalKey<_CounterState>();
    await tester.pumpWidget(_Counter(key: key));
    return key.currentState!;
  }

  group('ViewVisibilityBinding frames', () {
    testWidgets('should schedule no frame and rebuild nothing while hidden', (
      tester,
    ) async {
      // Arrange
      final counter = await pumpCounter(tester);
      binding.isViewVisible = false;

      // Act
      final rebuilds = await countRebuilds<_Counter>(() async {
        counter
          ..increment()
          ..increment();
        await tester.pump();
      });

      // Assert
      expect(binding.hasScheduledFrame, isFalse);
      expect(rebuilds, 0);
      expect(find.text('0'), findsOneWidget);
    });

    testWidgets(
      'should schedule a frame that builds the latest state once when the '
      'view becomes visible',
      (tester) async {
        // Arrange
        final counter = await pumpCounter(tester);
        binding.isViewVisible = false;
        counter
          ..increment()
          ..increment();
        await tester.pump();

        // Act
        binding.isViewVisible = true;
        final hasScheduledFrame = binding.hasScheduledFrame;
        final rebuilds = await countRebuilds<_Counter>(tester.pump);

        // Assert
        expect(hasScheduledFrame, isTrue);
        expect(rebuilds, 1);
        expect(find.text('2'), findsOneWidget);
      },
    );

    testWidgets(
      'should not schedule a frame when the visibility does not change',
      (tester) async {
        // Arrange
        await pumpCounter(tester);

        // Act
        binding.isViewVisible = true;

        // Assert
        expect(binding.hasScheduledFrame, isFalse);
      },
    );
  });

  group('ViewVisibilityBinding tickers', () {
    testWidgets('should keep an active ticker from ticking while hidden', (
      tester,
    ) async {
      // Arrange
      var ticks = 0;
      final ticker = Ticker((_) => ticks++)..start();
      await tester.pump();
      binding.isViewVisible = false;
      await tester.pump();
      final ticksWhenHidden = ticks;

      // Act
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(ticker.isActive, isTrue);
      expect(ticker.isTicking, isFalse);
      expect(ticks, ticksWhenHidden);
      expect(binding.hasScheduledFrame, isFalse);
      ticker.dispose();
    });

    testWidgets('should resume the ticker when the view becomes visible', (
      tester,
    ) async {
      // Arrange
      var ticks = 0;
      final ticker = Ticker((_) => ticks++)..start();
      await tester.pump();
      binding.isViewVisible = false;
      await tester.pump();
      final ticksWhenHidden = ticks;

      // Act
      binding.isViewVisible = true;
      await tester.pump(const Duration(milliseconds: 16));

      // Assert
      expect(ticker.isTicking, isTrue);
      expect(ticks, ticksWhenHidden + 1);
      expect(binding.hasScheduledFrame, isTrue);
      ticker.dispose();
    });
  });

  group('ViewVisibilityBinding with the app lifecycle', () {
    final cases = [
      (
        lifecycle: AppLifecycleState.resumed,
        isViewVisible: true,
        framesEnabled: true,
      ),
      (
        lifecycle: AppLifecycleState.inactive,
        isViewVisible: true,
        framesEnabled: true,
      ),
      (
        lifecycle: AppLifecycleState.resumed,
        isViewVisible: false,
        framesEnabled: false,
      ),
      (
        lifecycle: AppLifecycleState.inactive,
        isViewVisible: false,
        framesEnabled: false,
      ),
      (
        lifecycle: AppLifecycleState.hidden,
        isViewVisible: true,
        framesEnabled: false,
      ),
      (
        lifecycle: AppLifecycleState.hidden,
        isViewVisible: false,
        framesEnabled: false,
      ),
    ];

    for (final testCase in cases) {
      testWidgets(
        'should ${testCase.framesEnabled ? 'enable' : 'disable'} frames when '
        'the app is ${testCase.lifecycle.name} and the view is '
        '${testCase.isViewVisible ? 'visible' : 'hidden'}',
        (tester) async {
          // Arrange
          binding.simulateLifecycleState(testCase.lifecycle);

          // Act
          binding.isViewVisible = testCase.isViewVisible;

          // Assert
          expect(binding.framesEnabled, testCase.framesEnabled);
          expect(binding.lifecycleState, testCase.lifecycle);
        },
      );
    }
  });
}

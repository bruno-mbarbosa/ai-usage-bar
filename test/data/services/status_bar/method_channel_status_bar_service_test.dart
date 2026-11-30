import 'dart:async';

import 'package:ai_usage_bar/data/services/status_bar/method_channel_status_bar_service.dart';
import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('ai_usage_bar/status_bar');
  const codec = StandardMethodCodec();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late MethodChannelStatusBarService service;
  late List<MethodCall> sentCalls;

  Future<ByteData?> sendFromNative(String method) {
    final reply = Completer<ByteData?>();
    messenger.handlePlatformMessage(
      channel.name,
      codec.encodeMethodCall(MethodCall(method)),
      reply.complete,
    );
    return reply.future;
  }

  setUp(() {
    sentCalls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      sentCalls.add(call);
      return null;
    });
    service = MethodChannelStatusBarService();
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    await service.dispose();
  });

  group('MethodChannelStatusBarService outgoing calls', () {
    final cases =
        <
          ({
            String description,
            Future<void> Function(StatusBarService service) act,
            Matcher expected,
          })
        >[
          (
            description: 'setTitle with the title argument',
            act: (service) => service.setTitle('C 12% · O 34%'),
            expected: isMethodCall(
              'setTitle',
              arguments: {'title': 'C 12% · O 34%'},
            ),
          ),
          (
            description: 'setPopoverHeight with the height argument',
            act: (service) => service.setPopoverHeight(320.5),
            expected: isMethodCall(
              'setPopoverHeight',
              arguments: {'height': 320.5},
            ),
          ),
          (
            description: 'closePopover without arguments',
            act: (service) => service.closePopover(),
            expected: isMethodCall('closePopover', arguments: null),
          ),
          (
            description: 'quit without arguments',
            act: (service) => service.quit(),
            expected: isMethodCall('quit', arguments: null),
          ),
        ];

    for (final testCase in cases) {
      test('should send ${testCase.description}', () async {
        // Act
        await testCase.act(service);

        // Assert
        expect(sentCalls, [testCase.expected]);
      });
    }

    test(
      'should throw PlatformException when native rejects the call',
      () async {
        // Arrange
        messenger.setMockMethodCallHandler(
          channel,
          (call) async => throw PlatformException(code: 'invalid-arguments'),
        );

        // Act
        final result = service.setPopoverHeight(-1);

        // Assert
        await expectLater(
          result,
          throwsA(
            isA<PlatformException>().having(
              (error) => error.code,
              'code',
              'invalid-arguments',
            ),
          ),
        );
      },
    );
  });

  group('MethodChannelStatusBarService incoming calls', () {
    final cases = [
      (method: 'popoverWillShow', event: StatusBarEvent.popoverWillShow),
      (method: 'popoverDidShow', event: StatusBarEvent.popoverShown),
      (method: 'popoverDidClose', event: StatusBarEvent.popoverClosed),
      (method: 'systemDidWake', event: StatusBarEvent.systemDidWake),
    ];

    for (final testCase in cases) {
      test(
        'should emit ${testCase.event} when native sends ${testCase.method}',
        () async {
          // Arrange
          final emitted = expectLater(service.events, emits(testCase.event));

          // Act
          final reply = await sendFromNative(testCase.method);

          // Assert
          await emitted;
          expect(codec.decodeEnvelope(reply!), isNull);
        },
      );
    }

    test(
      'should reply not implemented and emit nothing for an unknown method',
      () async {
        // Arrange
        final events = <StatusBarEvent>[];
        final subscription = service.events.listen(events.add);
        addTearDown(subscription.cancel);

        // Act
        final reply = await sendFromNative('unknownMethod');

        // Assert
        expect(reply, isNull);
        expect(events, isEmpty);
      },
    );
  });

  group('MethodChannelStatusBarService.dispose', () {
    test(
      'should close the events stream and stop handling native calls',
      () async {
        // Arrange
        final done = expectLater(service.events, emitsDone);

        // Act
        await service.dispose();
        final reply = await sendFromNative('popoverDidShow');

        // Assert
        await done;
        expect(reply, isNull);
      },
    );
  });
}

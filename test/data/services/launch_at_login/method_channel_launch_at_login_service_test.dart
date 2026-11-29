import 'package:ai_usage_bar/data/services/launch_at_login/launch_at_login_service.dart';
import 'package:ai_usage_bar/data/services/launch_at_login/method_channel_launch_at_login_service.dart';
import 'package:ai_usage_bar/domain/models/launch_at_login_status.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/launch_at_login_mocks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('ai_usage_bar/launch_at_login');
  const service = MethodChannelLaunchAtLoginService();
  const enabledReply = {
    'supported': true,
    'enabled': true,
    'requiresApproval': false,
  };
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> sentCalls;
  late Object? reply;

  setUp(() {
    sentCalls = [];
    reply = enabledReply;
    messenger.setMockMethodCallHandler(channel, (call) async {
      sentCalls.add(call);
      return reply;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  group('MethodChannelLaunchAtLoginService outgoing calls', () {
    final cases =
        <
          ({
            String description,
            Future<void> Function(LaunchAtLoginService service) act,
            Matcher expected,
          })
        >[
          (
            description: 'getStatus without arguments',
            act: (service) => service.status(),
            expected: isMethodCall('getStatus', arguments: null),
          ),
          (
            description: 'setEnabled with enabled true',
            act: (service) => service.setEnabled(enabled: true),
            expected: isMethodCall('setEnabled', arguments: {'enabled': true}),
          ),
          (
            description: 'setEnabled with enabled false',
            act: (service) => service.setEnabled(enabled: false),
            expected: isMethodCall('setEnabled', arguments: {'enabled': false}),
          ),
          (
            description: 'openLoginItemsSettings without arguments',
            act: (service) => service.openLoginItemsSettings(),
            expected: isMethodCall('openLoginItemsSettings', arguments: null),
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
  });

  group('MethodChannelLaunchAtLoginService status decoding', () {
    final cases =
        <({String description, Object reply, LaunchAtLoginStatus expected})>[
          (
            description: 'an enabled login item',
            reply: enabledReply,
            expected: enabledStatus,
          ),
          (
            description: 'a login item that is not registered',
            reply: {
              'supported': true,
              'enabled': false,
              'requiresApproval': false,
            },
            expected: disabledStatus,
          ),
          (
            description: 'a login item waiting for approval',
            reply: {
              'supported': true,
              'enabled': false,
              'requiresApproval': true,
            },
            expected: approvalStatus,
          ),
          (
            description: 'an unsupported system',
            reply: {
              'supported': false,
              'enabled': false,
              'requiresApproval': false,
            },
            expected: unsupportedStatus,
          ),
        ];

    for (final testCase in cases) {
      test('should decode ${testCase.description} from getStatus', () async {
        // Arrange
        reply = testCase.reply;

        // Act
        final status = await service.status();

        // Assert
        expect(status, testCase.expected);
      });

      test('should decode ${testCase.description} from setEnabled', () async {
        // Arrange
        reply = testCase.reply;

        // Act
        final status = await service.setEnabled(enabled: true);

        // Assert
        expect(status, testCase.expected);
      });
    }

    final invalidCases = <({String description, Object? reply})>[
      (description: 'no reply', reply: null),
      (
        description: 'a missing key',
        reply: {'supported': true, 'enabled': true},
      ),
      (
        description: 'a value that is not a bool',
        reply: {'supported': true, 'enabled': 'yes', 'requiresApproval': false},
      ),
    ];

    for (final testCase in invalidCases) {
      test(
        'should throw FormatException for ${testCase.description}',
        () async {
          // Arrange
          reply = testCase.reply;

          // Act
          final result = service.status();

          // Assert
          await expectLater(result, throwsFormatException);
        },
      );
    }
  });

  group('MethodChannelLaunchAtLoginService native errors', () {
    final cases =
        <
          ({
            String description,
            Future<void> Function(LaunchAtLoginService service) act,
            String code,
          })
        >[
          (
            description: 'registration fails',
            act: (service) => service.setEnabled(enabled: true),
            code: 'failed',
          ),
          (
            description: 'the system is unsupported',
            act: (service) => service.openLoginItemsSettings(),
            code: 'unsupported',
          ),
        ];

    for (final testCase in cases) {
      test(
        'should throw PlatformException when ${testCase.description}',
        () async {
          // Arrange
          messenger.setMockMethodCallHandler(
            channel,
            (call) async => throw PlatformException(
              code: testCase.code,
              message: 'Operation not permitted',
            ),
          );

          // Act
          final result = testCase.act(service);

          // Assert
          await expectLater(
            result,
            throwsA(
              isA<PlatformException>()
                  .having((error) => error.code, 'code', testCase.code)
                  .having(
                    (error) => error.message,
                    'message',
                    'Operation not permitted',
                  ),
            ),
          );
        },
      );
    }
  });
}

import 'package:ai_usage_bar/data/repositories/usage_snapshot/usage_snapshot_repository.dart';
import 'package:ai_usage_bar/data/repositories/usage_snapshot/usage_snapshot_repository_impl.dart';
import 'package:ai_usage_bar/data/services/launch_at_login/launch_at_login_service.dart';
import 'package:ai_usage_bar/data/services/launch_at_login/method_channel_launch_at_login_service.dart';
import 'package:ai_usage_bar/data/services/status_bar/method_channel_status_bar_service.dart';
import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:ai_usage_bar/di/dependency_container.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(DependencyContainer.init);

  tearDown(() async {
    await DependencyContainer.sl.reset();
  });

  group('DependencyContainer', () {
    test('should wire the real services and repositories', () {
      // Act
      final statusBarService = DependencyContainer.sl<StatusBarService>();
      final snapshotRepository =
          DependencyContainer.sl<UsageSnapshotRepository>();
      final launchAtLoginService =
          DependencyContainer.sl<LaunchAtLoginService>();

      // Assert
      expect(statusBarService, isA<MethodChannelStatusBarService>());
      expect(snapshotRepository, isA<UsageSnapshotRepositoryImpl>());
      expect(launchAtLoginService, isA<MethodChannelLaunchAtLoginService>());
    });

    test('should build a fresh usage cubit without starting it', () async {
      // Act
      final first = DependencyContainer.sl<UsageCubit>();
      final second = DependencyContainer.sl<UsageCubit>();

      // Assert
      expect(first, isNot(same(second)));
      expect(first.state.providers.keys, UsageProvider.values);
      expect(first.state.isRefreshing, isFalse);
      await first.close();
      await second.close();
    });

    test(
      'should build a fresh launch at login cubit without starting it',
      () async {
        // Act
        final first = DependencyContainer.sl<LaunchAtLoginCubit>();
        final second = DependencyContainer.sl<LaunchAtLoginCubit>();

        // Assert
        expect(first, isNot(same(second)));
        expect(first.state.status, isNull);
        await first.close();
        await second.close();
      },
    );
  });
}

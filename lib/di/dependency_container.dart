import 'dart:io';

import 'package:ai_usage_bar/data/repositories/usage/chatgpt_usage_repository.dart';
import 'package:ai_usage_bar/data/repositories/usage/claude_usage_repository.dart';
import 'package:ai_usage_bar/data/repositories/usage_snapshot/usage_snapshot_repository.dart';
import 'package:ai_usage_bar/data/repositories/usage_snapshot/usage_snapshot_repository_impl.dart';
import 'package:ai_usage_bar/data/services/chatgpt/chatgpt_api_client.dart';
import 'package:ai_usage_bar/data/services/chatgpt/codex_auth_reader.dart';
import 'package:ai_usage_bar/data/services/claude/claude_api_client.dart';
import 'package:ai_usage_bar/data/services/claude/claude_credentials_reader.dart';
import 'package:ai_usage_bar/data/services/file_system/app_support_directory.dart';
import 'package:ai_usage_bar/data/services/file_system/local_text_file_reader.dart';
import 'package:ai_usage_bar/data/services/file_system/local_text_file_writer.dart';
import 'package:ai_usage_bar/data/services/file_system/path_provider_app_support_directory.dart';
import 'package:ai_usage_bar/data/services/file_system/text_file_reader.dart';
import 'package:ai_usage_bar/data/services/file_system/text_file_writer.dart';
import 'package:ai_usage_bar/data/services/http/http_json_client.dart';
import 'package:ai_usage_bar/data/services/keychain/keychain_reader.dart';
import 'package:ai_usage_bar/data/services/launch_at_login/launch_at_login_service.dart';
import 'package:ai_usage_bar/data/services/launch_at_login/method_channel_launch_at_login_service.dart';
import 'package:ai_usage_bar/data/services/process/process_runner.dart';
import 'package:ai_usage_bar/data/services/process/system_process_runner.dart';
import 'package:ai_usage_bar/data/services/status_bar/method_channel_status_bar_service.dart';
import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_cubit.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

abstract final class DependencyContainer {
  static final sl = GetIt.instance;

  static void init() {
    final environment = Platform.environment;
    const DateTime Function() now = DateTime.now;

    sl
      ..registerLazySingleton<http.Client>(http.Client.new)
      ..registerLazySingleton<ProcessRunner>(() => const SystemProcessRunner())
      ..registerLazySingleton<TextFileReader>(() => const LocalTextFileReader())
      ..registerLazySingleton<TextFileWriter>(() => const LocalTextFileWriter())
      ..registerLazySingleton<AppSupportDirectory>(
        () => const PathProviderAppSupportDirectory(),
      )
      ..registerLazySingleton<StatusBarService>(
        MethodChannelStatusBarService.new,
      )
      ..registerLazySingleton<LaunchAtLoginService>(
        () => const MethodChannelLaunchAtLoginService(),
      )
      ..registerLazySingleton(() => HttpJsonClient(client: sl()))
      ..registerLazySingleton(() => KeychainReader(processRunner: sl()))
      ..registerLazySingleton(
        () => ClaudeCredentialsReader(
          keychainReader: sl(),
          fileReader: sl(),
          environment: environment,
        ),
      )
      ..registerLazySingleton(
        () => CodexAuthReader(fileReader: sl(), environment: environment),
      )
      ..registerLazySingleton(() => ClaudeApiClient(httpClient: sl()))
      ..registerLazySingleton(() => ChatGptApiClient(httpClient: sl()))
      ..registerLazySingleton(
        () => ClaudeUsageRepository(
          credentialsReader: sl(),
          apiClient: sl(),
          now: now,
        ),
      )
      ..registerLazySingleton(
        () =>
            ChatGptUsageRepository(authReader: sl(), apiClient: sl(), now: now),
      )
      ..registerLazySingleton<UsageSnapshotRepository>(
        () => UsageSnapshotRepositoryImpl(
          directory: sl(),
          fileReader: sl(),
          fileWriter: sl(),
        ),
      )
      ..registerFactory(
        () => UsageCubit(
          repositories: [
            sl<ClaudeUsageRepository>(),
            sl<ChatGptUsageRepository>(),
          ],
          snapshotRepository: sl(),
          statusBarService: sl(),
          now: now,
        ),
      )
      ..registerFactory(
        () => LaunchAtLoginCubit(
          launchAtLoginService: sl(),
          statusBarService: sl(),
        ),
      );
  }
}

import 'package:ai_usage_bar/data/repositories/usage/usage_repository.dart';
import 'package:ai_usage_bar/data/repositories/usage_snapshot/usage_snapshot_repository.dart';
import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';

class MockUsageRepository extends Mock implements UsageRepository {}

class MockUsageSnapshotRepository extends Mock
    implements UsageSnapshotRepository {}

class MockStatusBarService extends Mock implements StatusBarService {}

class MockUsageCubit extends MockCubit<UsageState> implements UsageCubit {}

import 'package:ai_usage_bar/app/app.dart';
import 'package:ai_usage_bar/di/dependency_container.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:flutter/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  DependencyContainer.init();
  final usageCubit = DependencyContainer.sl<UsageCubit>();
  runApp(AiUsageBarApp(usageCubit: usageCubit));
  await usageCubit.start();
}

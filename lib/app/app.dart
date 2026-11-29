import 'package:ai_usage_bar/ui/core/theme/app_theme.dart';
import 'package:ai_usage_bar/ui/usage/bloc/usage_cubit.dart';
import 'package:ai_usage_bar/ui/usage/launch_at_login/bloc/launch_at_login_cubit.dart';
import 'package:ai_usage_bar/ui/usage/pages/usage_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AiUsageBarApp extends StatelessWidget {
  const AiUsageBarApp({
    super.key,
    required this.usageCubit,
    required this.launchAtLoginCubit,
  });

  final UsageCubit usageCubit;
  final LaunchAtLoginCubit launchAtLoginCubit;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: usageCubit),
          BlocProvider.value(value: launchAtLoginCubit),
        ],
        child: const UsagePage(),
      ),
    );
  }
}

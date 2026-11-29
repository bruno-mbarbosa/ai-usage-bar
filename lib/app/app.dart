import 'package:ai_usage_bar/data/services/status_bar/status_bar_service.dart';
import 'package:ai_usage_bar/ui/core/theme/app_theme.dart';
import 'package:ai_usage_bar/ui/usage/pages/usage_page.dart';
import 'package:flutter/material.dart';

class AiUsageBarApp extends StatelessWidget {
  const AiUsageBarApp({super.key, required this.statusBarService});

  final StatusBarService statusBarService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: UsagePage(statusBarService: statusBarService),
    );
  }
}

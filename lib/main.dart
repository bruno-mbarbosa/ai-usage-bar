import 'package:ai_usage_bar/app/app.dart';
import 'package:ai_usage_bar/data/services/status_bar/method_channel_status_bar_service.dart';
import 'package:flutter/widgets.dart';

const _placeholderTitle = 'C –% · O –%';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final statusBarService = MethodChannelStatusBarService();
  runApp(AiUsageBarApp(statusBarService: statusBarService));
  await statusBarService.setTitle(_placeholderTitle);
}

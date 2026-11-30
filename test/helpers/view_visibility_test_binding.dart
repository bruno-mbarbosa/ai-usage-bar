import 'package:ai_usage_bar/app/binding/app_binding.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class ViewVisibilityTestBinding extends AutomatedTestWidgetsFlutterBinding
    with ViewVisibilityBinding {
  @override
  Future<void> runTest(
    Future<void> Function() testBody,
    VoidCallback invariantTester, {
    String description = '',
  }) {
    return super.runTest(
      () async {
        try {
          await testBody();
        } finally {
          isViewVisible = true;
        }
      },
      invariantTester,
      description: description,
    );
  }

  void simulateLifecycleState(AppLifecycleState state) {
    handleAppLifecycleStateChanged(state);
  }
}

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

Future<TestGesture> hoverOver(WidgetTester tester, Finder finder) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: Offset.zero);
  addTearDown(gesture.removePointer);
  await gesture.moveTo(tester.getCenter(finder));
  await tester.pump();
  return gesture;
}

Future<TestGesture> pressDown(WidgetTester tester, Finder finder) async {
  final gesture = await hoverOver(tester, finder);
  await gesture.down(tester.getCenter(finder));
  await tester.pump();
  return gesture;
}

import 'package:flutter/widgets.dart';

Future<int> countRebuilds<T extends Widget>(
  Future<void> Function() body,
) async {
  var count = 0;
  debugOnRebuildDirtyWidget = (element, _) {
    if (element.widget is T) count++;
  };
  try {
    await body();
  } finally {
    debugOnRebuildDirtyWidget = null;
  }
  return count;
}

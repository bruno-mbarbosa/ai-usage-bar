import 'package:ai_usage_bar/domain/models/usage_window.dart';

const labelSeparator = ' · ';

final _nonAlphanumeric = RegExp(r'[^a-z0-9]+');
final _edgeUnderscores = RegExp(r'^_+|_+$');
final _wordSeparators = RegExp(r'[\s_\-]+');

String windowIdFor(String label) {
  final slug = label
      .toLowerCase()
      .replaceAll(_nonAlphanumeric, '_')
      .replaceAll(_edgeUnderscores, '');
  return slug.isEmpty ? label : slug;
}

String humanizeIdentifier(String raw) {
  final text = raw.trim().split(_wordSeparators).join(' ').trim();
  if (text.isEmpty) return raw;
  return '${text[0].toUpperCase()}${text.substring(1)}';
}

double clampPercent(double value) => value.clamp(0, 100).toDouble();

List<UsageWindow> withUniqueIds(Iterable<UsageWindow> windows) {
  final seen = <String, int>{};
  return List.unmodifiable([
    for (final window in windows) _uniqueWindow(window, seen),
  ]);
}

UsageWindow _uniqueWindow(UsageWindow window, Map<String, int> seen) {
  final count = seen.update(window.id, (count) => count + 1, ifAbsent: () => 1);
  if (count == 1) return window;
  return UsageWindow(
    id: '${window.id}_$count',
    label: window.label,
    kind: window.kind,
    usedPercent: window.usedPercent,
    resetsAt: window.resetsAt,
    duration: window.duration,
  );
}

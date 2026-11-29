import 'package:ai_usage_bar/data/services/json/json_value.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';

class UsageWindowSnapshotDto {
  const UsageWindowSnapshotDto(this.window);

  static const idKey = 'id';
  static const labelKey = 'label';
  static const kindKey = 'kind';
  static const usedPercentKey = 'usedPercent';
  static const resetsAtKey = 'resetsAt';
  static const durationSecondsKey = 'durationSeconds';

  final UsageWindow window;

  static UsageWindowSnapshotDto? tryFromJson(Map<String, Object?>? json) {
    if (json == null) return null;
    final id = json[idKey].asJsonString;
    final label = json[labelKey].asJsonString;
    final kind = _kindNamed(json[kindKey].asJsonString);
    final usedPercent = json[usedPercentKey].asJsonNumber;
    if (id == null || label == null || kind == null || usedPercent == null) {
      return null;
    }

    final durationSeconds = json[durationSecondsKey].asJsonNumber;
    return UsageWindowSnapshotDto(
      UsageWindow(
        id: id,
        label: label,
        kind: kind,
        usedPercent: usedPercent,
        resetsAt: json[resetsAtKey].asJsonDateTime,
        duration: durationSeconds == null
            ? null
            : Duration(seconds: durationSeconds.round()),
      ),
    );
  }

  Map<String, Object?> toJson() {
    final resetsAt = window.resetsAt;
    final duration = window.duration;
    return {
      idKey: window.id,
      labelKey: window.label,
      kindKey: window.kind.name,
      usedPercentKey: window.usedPercent,
      resetsAtKey: ?resetsAt?.toUtc().toIso8601String(),
      durationSecondsKey: ?duration?.inSeconds,
    };
  }

  static UsageWindowKind? _kindNamed(String? name) {
    return UsageWindowKind.values
        .where((kind) => kind.name == name)
        .firstOrNull;
  }
}

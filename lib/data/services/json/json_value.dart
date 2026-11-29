extension JsonValue on Object? {
  static const _millisecondsThreshold = 1e12;
  static const _maxEpochMilliseconds = 8.64e15;

  Map<String, Object?>? get asJsonMap {
    final value = this;
    return value is Map<String, Object?> ? value : null;
  }

  List<Object?>? get asJsonList {
    final value = this;
    return value is List<Object?> ? value : null;
  }

  String? get asJsonString {
    final value = this;
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  bool? get asJsonBool {
    final value = this;
    return value is bool ? value : null;
  }

  double? get asJsonNumber {
    final value = this;
    final number = switch (value) {
      num() => value.toDouble(),
      String() => double.tryParse(value.trim()),
      _ => null,
    };
    if (number == null || !number.isFinite) return null;
    return number;
  }

  DateTime? get asJsonDateTime {
    final epoch = asJsonNumber;
    if (epoch != null) return _fromEpoch(epoch);

    final text = asJsonString;
    if (text == null) return null;
    return DateTime.tryParse(text)?.toUtc();
  }

  static DateTime? _fromEpoch(double epoch) {
    final milliseconds = epoch > _millisecondsThreshold ? epoch : epoch * 1000;
    if (milliseconds.abs() > _maxEpochMilliseconds) return null;
    return DateTime.fromMillisecondsSinceEpoch(
      milliseconds.round(),
      isUtc: true,
    );
  }
}

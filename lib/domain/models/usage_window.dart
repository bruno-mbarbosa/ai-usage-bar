import 'package:equatable/equatable.dart';

enum UsageWindowKind { session, weekly, other }

class UsageWindow extends Equatable {
  const UsageWindow({
    required this.id,
    required this.label,
    required this.kind,
    required this.usedPercent,
    this.resetsAt,
    this.duration,
  });

  final String id;

  final String label;

  final UsageWindowKind kind;

  final double usedPercent;

  final DateTime? resetsAt;

  final Duration? duration;

  @override
  List<Object?> get props => [id, label, kind, usedPercent, resetsAt, duration];
}

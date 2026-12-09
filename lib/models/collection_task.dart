import 'package:foodprint_mobile/models/waste_report.dart';

class CollectionTask {
  const CollectionTask({
    required this.id,
    required this.report,
    required this.official,
    required this.status,
    required this.statusLabel,
    required this.isOpen,
    required this.scheduledFor,
    required this.notes,
    required this.closingNote,
    required this.claimedAt,
    required this.closedAt,
  });

  static const claimed = 'CLAIMED';
  static const inProgress = 'IN_PROGRESS';
  static const closed = 'CLOSED';

  final int id;
  final WasteReport report;
  final String official;
  final String status;
  final String statusLabel;
  final bool isOpen;
  final DateTime? scheduledFor;
  final String notes;
  final String closingNote;
  final DateTime claimedAt;
  final DateTime? closedAt;

  factory CollectionTask.fromJson(Map<String, dynamic> json) => CollectionTask(
    id: json['id'] as int,
    report: WasteReport.fromJson(json['report'] as Map<String, dynamic>),
    official: json['official'] as String? ?? '',
    status: json['status'] as String? ?? claimed,
    statusLabel: json['status_label'] as String,
    isOpen: json['is_open'] as bool,
    scheduledFor: json['scheduled_for'] == null
        ? null
        : DateTime.parse(json['scheduled_for'] as String),
    notes: json['notes'] as String? ?? '',
    closingNote: json['closing_note'] as String? ?? '',
    claimedAt: DateTime.parse(json['claimed_at'] as String),
    closedAt: json['closed_at'] == null
        ? null
        : DateTime.parse(json['closed_at'] as String),
  );

  /// Same rule as the website: the official who claimed it, or staff.
  bool canBeManagedBy(String? username, {required bool isStaff}) =>
      username != null && (username == official || isStaff);
}

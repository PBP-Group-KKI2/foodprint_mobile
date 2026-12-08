/// One food waste report, as returned by /api/v1/reports/.
///
/// Task Dispatch also parses reports through this class (CollectionTask.report),
/// so every field added after Checkpoint 1 is optional with a fallback.
class WasteReport {
  const WasteReport({
    required this.id,
    required this.title,
    required this.description,
    required this.wasteTypeLabel,
    required this.severity,
    required this.severityLabel,
    required this.statusLabel,
    required this.locationName,
    required this.city,
    required this.district,
    required this.reporter,
    required this.createdAt,
    this.wasteType = '',
    this.status = '',
    this.latitude,
    this.longitude,
    this.isOwner = false,
    this.canManage = false,
    this.updatedAt,
  });

  final int id;
  final String title;
  final String description;
  final String wasteTypeLabel;
  final String severity;
  final String severityLabel;
  final String statusLabel;
  final String locationName;
  final String city;
  final String district;
  final String reporter;
  final DateTime createdAt;

  // Added for the detail page, map, filters and edit/delete buttons.
  final String wasteType;
  final String status;
  final double? latitude;
  final double? longitude;
  final bool isOwner;

  /// Owner or staff: may edit and delete this report.
  final bool canManage;
  final DateTime? updatedAt;

  factory WasteReport.fromJson(Map<String, dynamic> json) => WasteReport(
    id: json['id'] as int,
    title: json['title'] as String,
    description: json['description'] as String? ?? '',
    wasteTypeLabel: json['waste_type_label'] as String,
    severity: json['severity'] as String,
    severityLabel: json['severity_label'] as String,
    statusLabel: json['status_label'] as String,
    locationName: json['location_name'] as String? ?? '',
    city: json['city'] as String? ?? '',
    district: json['district'] as String? ?? '',
    reporter: json['reporter'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    wasteType: json['waste_type'] as String? ?? '',
    status: json['status'] as String? ?? '',
    // num, not double: JSON sends -6 (an int) when the decimals are zero.
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    isOwner: json['is_owner'] as bool? ?? false,
    canManage:
        json['can_manage'] as bool? ?? json['is_owner'] as bool? ?? false,
    updatedAt: json['updated_at'] == null
        ? null
        : DateTime.parse(json['updated_at'] as String),
  );

  String get place => [
    locationName,
    district,
    city,
  ].where((part) => part.isNotEmpty).join(', ');

  bool get hasLocation => latitude != null && longitude != null;
}

/// A value the API accepts, plus the label shown to people.
class ReportChoice {
  const ReportChoice(this.value, this.label);

  final String value;
  final String label;
}

/// Same choices as WasteReport in the Django repo's main/models.py.
class ReportChoices {
  static const List<ReportChoice> wasteTypes = [
    ReportChoice('FOOD', 'Food waste'),
    ReportChoice('PACKAGING', 'Food packaging'),
    ReportChoice('MIXED', 'Mixed waste'),
    ReportChoice('OTHER', 'Other'),
  ];

  static const List<ReportChoice> severities = [
    ReportChoice('LOW', 'Low'),
    ReportChoice('MEDIUM', 'Medium'),
    ReportChoice('HIGH', 'High'),
  ];

  static const List<ReportChoice> statuses = [
    ReportChoice('REPORTED', 'Reported'),
    ReportChoice('IN_PROGRESS', 'In progress'),
    ReportChoice('RESOLVED', 'Resolved'),
  ];
}

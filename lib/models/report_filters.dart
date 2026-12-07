/// Filters for GET /api/v1/reports/. The names match the website's
/// ReportFilterForm, so the server does the filtering. Empty means "any".
///
/// city and district are left out on purpose: on the server they are choice
/// fields built from existing reports, and one unknown value makes Django
/// ignore every filter at once.
class ReportFilters {
  const ReportFilters({
    this.query = '',
    this.wasteType = '',
    this.severity = '',
    this.status = '',
    this.mineOnly = false,
  });

  final String query;
  final String wasteType;
  final String severity;
  final String status;
  final bool mineOnly;

  ReportFilters copyWith({
    String? query,
    String? wasteType,
    String? severity,
    String? status,
    bool? mineOnly,
  }) => ReportFilters(
    query: query ?? this.query,
    wasteType: wasteType ?? this.wasteType,
    severity: severity ?? this.severity,
    status: status ?? this.status,
    mineOnly: mineOnly ?? this.mineOnly,
  );

  bool get isEmpty =>
      query.trim().isEmpty &&
      wasteType.isEmpty &&
      severity.isEmpty &&
      status.isEmpty &&
      !mineOnly;

  Map<String, String> toQueryParameters() => {
    if (query.trim().isNotEmpty) 'q': query.trim(),
    if (wasteType.isNotEmpty) 'waste_type': wasteType,
    if (severity.isNotEmpty) 'severity': severity,
    if (status.isNotEmpty) 'status': status,
    // Needs a signed-in session; the server ignores it otherwise.
    if (mineOnly) 'mine': 'true',
  };
}

class DashboardPreset {
  const DashboardPreset({
    required this.id,
    required this.name,
    this.city,
    this.district,
    this.wasteType,
    this.severity,
    this.createdAt,
  });

  final int id;
  final String name;
  final String? city;
  final String? district;
  final String? wasteType;
  final String? severity;
  final DateTime? createdAt;

  factory DashboardPreset.fromJson(Map<String, dynamic> json) =>
    DashboardPreset(
      id: json['id'] as int,
      name: json['name'] as String,
      city: json['city'] as String?,
      district: json['district'] as String?,
      wasteType: json['waste_type'] as String?,
      severity: json['severity'] as String?,
      createdAt: json['created_at'] != null
        ? DateTime.tryParse(json['created_at'] as String)
        : null,
    );

  Map<String, dynamic> toJson() => {
    'name': name,
    'city': city ?? '',
    'district': district ?? '',
    'waste_type': wasteType ?? '',
    'severity': severity ?? '',
  };
}
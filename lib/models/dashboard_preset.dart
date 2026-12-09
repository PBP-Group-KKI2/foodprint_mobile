class DashboardPreset {
  const DashboardPreset({
    required this.id,
    required this.name,
    this.city,
    this.district,
    this.wasteType,
    this.severity
  });

  final int id;
  final String name;
  final String? city;
  final String? district;
  final String? wasteType;
  final String? severity;

  factory DashboardPreset.fromJson(Map<String, dynamic> json) =>
    DashboardPreset(
      id: json['id'] as int,
      name: json['name'] as String,
      city: json['city'] as String?,
      district: json['district'] as String?,
      wasteType: json['waste_type'] as String?,
      severity: json['severity'] as String?
    );

  Map<String, dynamic> toJson() => {
    'name': name,
    'city': city ?? '',
    'district': district ?? '',
    'waste_type': wasteType ?? '',
    'severity': severity ?? '',
  };
}
import 'package:flutter_test/flutter_test.dart';

import 'package:foodprint_mobile/models/analytics_summary.dart';
import 'package:foodprint_mobile/models/dashboard_preset.dart';

void main() {
  group('DashboardPreset', () {
    test('fromJson parses all fields', () {
      final preset = DashboardPreset.fromJson({
        'id': 10,
        'name': 'Jakarta Selatan Analysis',
        'city': 'Jakarta Selatan',
        'district': 'Kebayoran Lama',
        'waste_type': 'PACKAGING',
        'severity': 'MEDIUM',
      });

      expect(preset.id, 10);
      expect(preset.name, 'Jakarta Selatan Analysis');
      expect(preset.city, 'Jakarta Selatan');
      expect(preset.district, 'Kebayoran Lama');
      expect(preset.wasteType, 'PACKAGING');
      expect(preset.severity, 'MEDIUM');
    });

    test ('fromJson handles null optional fields', () {
      final preset = DashboardPreset.fromJson({
        'id': 9,
        'name': 'All Reports',
        'city': null,
        'district': null,
        'waste_type': null,
        'severity': null,
      });

      expect(preset.id, 9);
      expect(preset.name, 'All Reports');
      expect(preset.city, isNull);
      expect(preset.district, isNull);
      expect(preset.wasteType, isNull);
      expect(preset.severity, isNull);
    });

    test('toJson uses API keys, defaults nulls to empty strings, and omits id', () {
      final full = DashboardPreset(
        id: 8,
        name: 'Depok Analysis',
        city: 'Depok',
        district: 'Beji',
        wasteType: 'FOOD',
        severity: 'LOW',
      );

      expect(full.toJson(), {
        'name': 'Depok Analysis',
        'city': 'Depok',
        'district': 'Beji',
        'waste_type': 'FOOD',
        'severity': 'LOW',
      });

      const minimal = DashboardPreset(id: 0, name: 'Minimal');
      expect(minimal.toJson(), {
        'name': 'Minimal',
        'city': '',
        'district': '',
        'waste_type': '',
        'severity': '',
      });
    });
  });

  group('AnalyticsSummary', () {
    test('fromJson parses totals and all four breakdown lists', () {
      final summary = AnalyticsSummary.fromJson({
        'total_reports': 12,
        'resolved_reports': 5,
        'by_waste_type': [
          {'label': 'Food waste', 'total': 8},
          {'label': 'Other', 'total': 4},
        ],
        'by_severity': [
          {'label': 'High', 'total': 3},
        ],
        'by_city': [
          {'label': 'Depok', 'total': 12},
        ],
        'by_district': [
          {'label': 'Beji', 'total': 7},
          {'label': 'Kukusan', 'total': 5},
        ],
      });

      expect(summary.totalReports, 12);
      expect(summary.resolvedReports, 5);

      expect(summary.byWasteType, hasLength(2));
      expect(summary.byWasteType.first.label, 'Food waste');
      expect(summary.byWasteType.first.total, 8);

      expect(summary.bySeverity.single.label, 'High');
      expect(summary.byCity.single.label, 'Depok');
      expect(summary.byDistrict, hasLength(2));
      expect(summary.byDistrict.last.label, 'Kukusan');
      expect(summary.byDistrict.last.total, 5);
    });

    test('fromJson handles empty breakdown lists', () {
      final summary = AnalyticsSummary.fromJson({
        'total_reports': 0,
        'resolved_reports': 0,
        'by_waste_type': const [],
        'by_severity': const [],
        'by_city': const [],
        'by_district': const [],
      });

      expect(summary.totalReports, 0);
      expect(summary.resolvedReports, 0);
      expect(summary.byWasteType, isEmpty);
      expect(summary.bySeverity, isEmpty);
      expect(summary.byCity, isEmpty);
      expect(summary.byDistrict, isEmpty);
    });
  });
}
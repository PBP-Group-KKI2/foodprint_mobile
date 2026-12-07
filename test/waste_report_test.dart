import 'package:flutter_test/flutter_test.dart';

import 'package:foodprint_mobile/models/report_filters.dart';
import 'package:foodprint_mobile/models/waste_report.dart';

// Same shape as WasteReportSerializer in the Django repo (main/serializers.py).
Map<String, dynamic> _fullJson() => {
  'id': 7,
  'title': 'Leftover rice behind the canteen',
  'description': 'Two bags.',
  'waste_type': 'FOOD',
  'waste_type_label': 'Food waste',
  'severity': 'HIGH',
  'severity_label': 'High',
  'status': 'REPORTED',
  'status_label': 'Reported',
  'latitude': -6.364,
  'longitude': 106.828,
  'location_name': 'Kantin FASILKOM',
  'city': 'Depok',
  'district': 'Beji',
  'reporter': 'goran',
  'is_owner': true,
  'can_manage': true,
  'created_at': '2026-11-20T10:00:00+07:00',
  'updated_at': '2026-11-21T08:30:00+07:00',
};

void main() {
  group('WasteReport.fromJson', () {
    test('reads every field the API sends', () {
      final report = WasteReport.fromJson(_fullJson());
      expect(report.id, 7);
      expect(report.wasteType, 'FOOD');
      expect(report.status, 'REPORTED');
      expect(report.latitude, -6.364);
      expect(report.longitude, 106.828);
      expect(report.isOwner, isTrue);
      expect(report.canManage, isTrue);
      expect(report.updatedAt, isNotNull);
      expect(report.hasLocation, isTrue);
      expect(report.place, 'Kantin FASILKOM, Beji, Depok');
    });

    test('whole-number coordinates still parse as doubles', () {
      final report = WasteReport.fromJson({
        ..._fullJson(),
        'latitude': -6,
        'longitude': 107,
      });
      expect(report.latitude, -6.0);
      expect(report.longitude, 107.0);
    });

    test('staff can manage a report they did not write', () {
      final report = WasteReport.fromJson({
        ..._fullJson(),
        'is_owner': false,
        'can_manage': true,
      });
      expect(report.isOwner, isFalse);
      expect(report.canManage, isTrue);
    });

    test('older JSON without the new fields still parses', () {
      final json = _fullJson()
        ..remove('waste_type')
        ..remove('status')
        ..remove('latitude')
        ..remove('longitude')
        ..remove('is_owner')
        ..remove('can_manage')
        ..remove('updated_at');
      final report = WasteReport.fromJson(json);
      expect(report.wasteType, '');
      expect(report.hasLocation, isFalse);
      expect(report.isOwner, isFalse);
      expect(report.canManage, isFalse);
      expect(report.updatedAt, isNull);
    });
  });

  group('ReportFilters', () {
    test('sends nothing when empty', () {
      expect(const ReportFilters().toQueryParameters(), isEmpty);
      expect(const ReportFilters().isEmpty, isTrue);
    });

    test('copyWith changes only what is given', () {
      const filters = ReportFilters(query: 'rice', severity: 'HIGH');
      final changed = filters.copyWith(severity: '', mineOnly: true);
      expect(changed.query, 'rice');
      expect(changed.severity, '');
      expect(changed.mineOnly, isTrue);
    });

    test('uses the same names as the website filter form', () {
      const filters = ReportFilters(
        query: '  rice ',
        wasteType: 'FOOD',
        severity: 'HIGH',
        status: 'REPORTED',
        mineOnly: true,
      );
      expect(filters.toQueryParameters(), {
        'q': 'rice',
        'waste_type': 'FOOD',
        'severity': 'HIGH',
        'status': 'REPORTED',
        'mine': 'true',
      });
    });
  });
}

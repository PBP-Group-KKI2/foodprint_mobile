import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/waste_report.dart';
import 'package:foodprint_mobile/screens/login_page.dart';
import 'package:foodprint_mobile/screens/report_form_page.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/services/auth_service.dart';

WasteReport _sampleReport() => WasteReport(
  id: 3,
  title: 'Bread near the gate',
  description: 'Half a bag.',
  wasteType: 'PACKAGING',
  wasteTypeLabel: 'Food packaging',
  severity: 'HIGH',
  severityLabel: 'High',
  status: 'REPORTED',
  statusLabel: 'Reported',
  latitude: -6.36,
  longitude: 106.82,
  locationName: 'Main gate',
  city: 'Depok',
  district: 'Beji',
  reporter: 'goran',
  isOwner: true,
  canManage: true,
  createdAt: DateTime(2026, 12, 1),
);

void main() {
  group('ApiService.fieldErrorsFrom', () {
    test('turns DRF field errors into one message per field', () {
      final errors = ApiService.fieldErrorsFrom({
        'title': ['Title must be at least 3 characters.'],
        'latitude': ['A valid number is required.', 'Second problem.'],
        'detail': 'ignored',
      });
      expect(errors, {
        'title': 'Title must be at least 3 characters.',
        'latitude': 'A valid number is required. Second problem.',
      });
    });

    test('ignores bodies that are not field errors', () {
      expect(ApiService.fieldErrorsFrom(null), isEmpty);
      expect(ApiService.fieldErrorsFrom({'detail': 'Not found.'}), isEmpty);
      expect(ApiService.fieldErrorsFrom(['a list']), isEmpty);
    });
  });

  testWidgets('new report form asks for a title and a location', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ReportFormPage()));

    expect(find.text('Report food waste'), findsOneWidget);
    await tester.tap(find.text('Post report'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a title.'), findsOneWidget);
    expect(find.text('Pick the location on the map.'), findsOneWidget);
  });

  testWidgets('report form rejects a two-letter title', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReportFormPage()));

    await tester.enterText(find.byType(TextFormField).first, 'ab');
    await tester.tap(find.text('Post report'));
    await tester.pumpAndSettle();

    expect(find.text('Title must be at least 3 characters.'), findsOneWidget);
  });

  testWidgets('edit form starts with the report filled in', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: ReportFormPage(report: _sampleReport())),
    );

    expect(find.text('Edit report'), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);
    expect(find.text('Bread near the gate'), findsOneWidget);
    expect(find.text('Main gate'), findsOneWidget);
    expect(find.text('Food packaging'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    expect(find.text('-6.36000, 106.82000'), findsOneWidget);
  });

  testWidgets('login page asks for username and password', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your username.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(AuthService.isLoggedIn, isFalse);
  });
}

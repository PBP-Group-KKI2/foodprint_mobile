import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/dashboard_preset.dart';
import 'package:foodprint_mobile/screens/analytics_page.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/services/auth_service.dart';
import 'package:foodprint_mobile/widgets/state_views.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> _summaryJson({
  int total = 12,
  int resolved = 5,
  String city = 'Depok',
}) => {
  'total_reports': total,
  'resolved_reports': resolved,
  'by_waste_type': total == 0
      ? const []
      : [
          {'label': 'Food waste', 'total': total},
        ],
  'by_severity': total == 0
      ? const []
      : [
          {'label': 'High', 'total': total},
        ],
  'by_city': total == 0
      ? const []
      : [
          {'label': city, 'total': total},
        ],
  'by_district': total == 0
      ? const []
      : [
          {'label': 'Beji', 'total': total},
        ],
};

Map<String, dynamic> _presetJson({
  int id = 1,
  String name = 'Depok High',
  String? city = 'Depok',
  String? district = 'Beji',
  String? wasteType = 'PACKAGING',
  String? severity = 'HIGH',
}) => {
  'id': id,
  'name': name,
  'city': city,
  'district': district,
  'waste_type': wasteType,
  'severity': severity,
};

void main() {
  tearDown(AuthService.clear);

  group('ApiService analytics', () {
    test('fetchAnalyticsSummary sends preset or filter query parameters', () {
      final seenUris = <Uri>[];
      final client = MockClient((request) async {
        seenUris.add(request.url);
        return _json(_summaryJson());
      });

      return http.runWithClient(() async {
        await ApiService.fetchAnalyticsSummary();
        await ApiService.fetchAnalyticsSummary(presetId: 7);
        await ApiService.fetchAnalyticsSummary(
          city: 'Depok',
          wasteType: 'FOOD',
          severity: 'HIGH',
        );

        expect(seenUris[0].path, '/api/v1/analytics/summary/');
        expect(seenUris[0].queryParameters, isEmpty);

        expect(seenUris[1].queryParameters, {'preset': '7'});
        expect(seenUris[2].queryParameters, {
          'city': 'Depok',
          'waste_type': 'FOOD',
          'severity': 'HIGH',
        });
      }, () => client);
    });

    test('preset CRUD sends token header, methods, paths, and payloads', () {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/api/v1/auth/login/') {
          return _json({
            'token': 'abc123',
            'username': 'tester',
            'is_staff': false,
          });
        }
        if (request.method == 'GET') return _json([_presetJson()]);
        if (request.method == 'POST') return _json(_presetJson(id: 2), 201);
        if (request.method == 'PATCH') {
          return _json(_presetJson(id: 2, name: 'Renamed'));
        }
        if (request.method == 'DELETE') return http.Response('', 204);
        return http.Response('Not found', 404);
      });

      return http.runWithClient(() async {
        await AuthService.login('tester', 'secret');
        final list = await ApiService.fetchPresets();
        final created = await ApiService.createPreset(
          const DashboardPreset(id: 0, name: 'Depok High', city: 'Depok'),
        );
        final updated = await ApiService.updatePreset(
          created.id,
          const DashboardPreset(id: 2, name: 'Renamed'),
        );
        await ApiService.deletePreset(updated.id);

        expect(list, hasLength(1));
        expect(created.id, 2);
        expect(updated.name, 'Renamed');

        // Login omits Authorization; all four preset CRUD calls include it.
        expect(requests[0].headers.containsKey('Authorization'), isFalse);
        for (final req in requests.skip(1)) {
          expect(req.headers['Authorization'], 'Token abc123');
        }
        expect(requests[1].method, 'GET');
        expect(requests[2].method, 'POST');
        expect(requests[3].method, 'PATCH');
        expect(requests[3].url.path, '/api/v1/analytics/presets/2/');
        expect(requests[4].method, 'DELETE');
        expect(requests[4].url.path, '/api/v1/analytics/presets/2/');
      }, () => client);
    });

    test('maps 400 validation errors and clears stale tokens on 401', () {
      final client = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/login/') {
          return _json({
            'token': 'stale-token',
            'username': 'tester',
            'is_staff': false,
          });
        }
        if (request.method == 'POST') {
          return _json({
            'name': ['This field may not be blank.'],
          }, 400);
        }
        return _json({'detail': 'Invalid token.'}, 401);
      });

      return http.runWithClient(() async {
        await AuthService.login('tester', 'secret');

        await expectLater(
          ApiService.createPreset(const DashboardPreset(id: 0, name: '')),
          throwsA(
            isA<ApiValidationException>().having(
              (e) => e.fieldErrors['name'],
              'name error',
              'This field may not be blank.',
            ),
          ),
        );

        await expectLater(
          ApiService.fetchPresets(),
          throwsA(
            isA<ApiException>().having((e) => e.needsLogin, 'needsLogin', true),
          ),
        );
        expect(AuthService.isLoggedIn, isFalse);
      }, () => client);
    });
  });

  group('AnalyticsPage', () {
    testWidgets('shows summary cards and handles empty state', (tester) async {
      final client = MockClient((_) async => _json(_summaryJson(total: 12)));

      await http.runWithClient(() async {
        await tester.pumpWidget(const MaterialApp(home: AnalyticsPage()));
        await tester.pumpAndSettle();

        expect(find.text('12'), findsWidgets);
        expect(find.text('Food waste'), findsOneWidget);
      }, () => client);

      final emptyClient = MockClient(
        (_) async => _json(_summaryJson(total: 0, resolved: 0)),
      );
      await http.runWithClient(() async {
        await tester.pumpWidget(
          MaterialApp(home: AnalyticsPage(key: UniqueKey())),
        );
        await tester.pumpAndSettle();

        expect(find.byType(EmptyView), findsOneWidget);
        expect(find.text('There are no reports yet.'), findsOneWidget);
      }, () => emptyClient);
    });

    testWidgets('shows ErrorView on failure and reloads on retry', (
      tester,
    ) async {
      var attempts = 0;
      final client = MockClient((_) async {
        attempts++;
        if (attempts == 1) return _json({'detail': 'Server error'}, 500);
        return _json(_summaryJson(total: 9, resolved: 4));
      });

      await http.runWithClient(() async {
        await tester.pumpWidget(const MaterialApp(home: AnalyticsPage()));
        await tester.pumpAndSettle();

        expect(find.byType(ErrorView), findsOneWidget);

        final retryButton = find.descendant(
          of: find.byType(ErrorView),
          matching: find.bySubtype<ButtonStyleButton>(),
        );
        await tester.tap(retryButton.first);
        await tester.pumpAndSettle();

        expect(find.text('9'), findsWidgets);
        expect(find.text('4'), findsOneWidget);
      }, () => client);
    });

    testWidgets('prompts sign-in in drawer when logged out', (tester) async {
      final client = MockClient((_) async => _json(_summaryJson()));

      await http.runWithClient(() async {
        await tester.pumpWidget(const MaterialApp(home: AnalyticsPage()));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.bookmarks_outlined));
        await tester.pumpAndSettle();

        expect(find.text('Saved Presets'), findsOneWidget);
        expect(find.text('Sign in'), findsOneWidget);
      }, () => client);
    });

    testWidgets('selects, clears, and deletes an active preset', (
      tester,
    ) async {
      final presets = [_presetJson()];
      final summaryQueries = [];

      final client = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/login/') {
          return _json({
            'token': 'valid-token',
            'username': 'tester',
            'is_staff': false,
          });
        }
        if (request.url.path == '/api/v1/analytics/summary/') {
          summaryQueries.add(request.url.queryParameters);
          final isFiltered = request.url.queryParameters['preset'] == '1';
          return _json(_summaryJson(total: isFiltered ? 3 : 12, resolved: 1));
        }
        if (request.url.path == '/api/v1/analytics/presets/') {
          return _json(presets);
        }
        if (request.method == 'DELETE' &&
            request.url.path == '/api/v1/analytics/presets/1/') {
          presets.clear();
          return http.Response('', 204);
        }
        return http.Response('Not found', 404);
      });

      await http.runWithClient(() async {
        await AuthService.login('tester', 'secret');

        await tester.pumpWidget(const MaterialApp(home: AnalyticsPage()));
        await tester.pumpAndSettle();

        // Open right drawer and apply the saved preset.
        await tester.tap(find.byIcon(Icons.bookmarks_outlined));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Depok High'));
        await tester.pumpAndSettle();

        expect(find.text('Preset: Depok High'), findsOneWidget);
        expect(find.text('3'), findsWidgets);
        expect(summaryQueries.last, {'preset': '1'});

        // Clear the preset from the active banner.
        await tester.tap(find.text('Clear'));
        await tester.pumpAndSettle();

        expect(find.text('Preset: Depok High'), findsNothing);
        expect(find.text('12'), findsWidgets);

        // Re-select, then delete the active preset from the drawer menu.
        await tester.tap(find.byIcon(Icons.bookmarks_outlined));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Depok High'));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.bookmarks));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(PopupMenuButton<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(find.text('Delete preset?'), findsOneWidget);
        await tester.tap(find.text('Delete').last);
        await tester.pumpAndSettle();

        expect(presets, isEmpty);
        expect(find.text('Preset: Depok High'), findsNothing);
      }, () => client);
    });
  });
}
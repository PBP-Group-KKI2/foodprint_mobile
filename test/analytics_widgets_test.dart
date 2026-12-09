import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/analytics_summary.dart';
import 'package:foodprint_mobile/models/dashboard_preset.dart';
import 'package:foodprint_mobile/screens/preset_form_page.dart';
import 'package:foodprint_mobile/widgets/dashboard_analytics/preset_sidebar.dart';
import 'package:foodprint_mobile/widgets/dashboard_analytics/summary_cards.dart';

Widget _wrap(Widget child) => MaterialApp(home: child);

void main() {
  group('AnalyticsSummaryView', () {
    testWidgets('renders KPI totals and breakdown items', (tester) async {
      final summary = AnalyticsSummary.fromJson({
        'total_reports': 12,
        'resolved_reports': 5,
        'by_waste_type': [
          {'label': 'Food waste', 'total': 8},
        ],
        'by_severity': [
          {'label': 'High', 'total': 3},
        ],
        'by_city': [
          {'label': 'Depok', 'total': 12},
        ],
        'by_district': [
          {'label': 'Beji', 'total': 7},
        ],
      });

      await tester.pumpWidget(
        _wrap(Scaffold(body: AnalyticsSummaryView(summary: summary))),
      );

      expect(find.text('12'), findsWidgets);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('Food waste'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Beji'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Beji'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
    });

    testWidgets('handles empty breakdowns and zero totals safely', (
      tester,
    ) async {
      final emptySummary = AnalyticsSummary.fromJson({
        'total_reports': 0,
        'resolved_reports': 0,
        'by_waste_type': const [],
        'by_severity': const [],
        'by_city': const [],
        'by_district': const [],
      });

      await tester.pumpWidget(
        _wrap(Scaffold(body: AnalyticsSummaryView(summary: emptySummary))),
      );

      expect(find.text('0'), findsWidgets);
      expect(find.text('No data.'), findsWidgets);
    });
  });

  group('PresetSidebar', () {
    Widget buildSidebar({
      bool isLoggedIn = true,
      bool isLoading = false,
      List<DashboardPreset> presets = const [],
      int? activePresetId,
      Object? error,
      bool needsLogin = false,
      VoidCallback? onCreate,
      ValueChanged<DashboardPreset>? onSelect,
      ValueChanged<DashboardPreset>? onEdit,
      ValueChanged<DashboardPreset>? onDelete,
      VoidCallback? onRetry,
      VoidCallback? onLogin,
      VoidCallback? onClear,
    }) {
      return _wrap(
        Scaffold(
          body: PresetSidebar(
            isLoggedIn: isLoggedIn,
            isLoading: isLoading,
            presets: presets,
            activePresetId: activePresetId,
            error: error,
            needsLogin: needsLogin,
            onCreate: onCreate ?? () {},
            onSelect: onSelect ?? (_) {},
            onEdit: onEdit ?? (_) {},
            onDelete: onDelete ?? (_) {},
            onRetry: onRetry ?? () {},
            onLogin: onLogin ?? () {},
            onClear: onClear,
          ),
        ),
      );
    }

    testWidgets('shows sign-in prompt when logged out and triggers onLogin', (
      tester,
    ) async {
      var loginTapped = false;

      await tester.pumpWidget(
        buildSidebar(isLoggedIn: false, onLogin: () => loginTapped = true),
      );

      expect(find.text('New Preset'), findsNothing);
      expect(find.text('Sign in'), findsOneWidget);

      await tester.tap(find.text('Sign in'));
      expect(loginTapped, isTrue);
    });

    testWidgets('shows loading and empty states when signed in', (
      tester,
    ) async {
      await tester.pumpWidget(buildSidebar(isLoading: true));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      var createTapped = false;
      await tester.pumpWidget(
        buildSidebar(onCreate: () => createTapped = true),
      );

      expect(
        find.text('No presets yet. Tap "New Preset" to create one.'),
        findsOneWidget,
      );

      await tester.tap(find.text('New Preset'));
      expect(createTapped, isTrue);
    });

    testWidgets('formats labels and triggers select, edit, delete, and clear', (
      tester,
    ) async {
      const preset = DashboardPreset(
        id: 1,
        name: 'Depok High',
        city: 'Depok',
        district: 'Beji',
        wasteType: 'PACKAGING',
        severity: 'HIGH',
      );
      const allReports = DashboardPreset(id: 2, name: 'Everything');

      DashboardPreset? selected;
      DashboardPreset? edited;
      DashboardPreset? deleted;
      var cleared = false;

      await tester.pumpWidget(
        buildSidebar(
          presets: const [preset, allReports],
          activePresetId: 1,
          onSelect: (p) => selected = p,
          onEdit: (p) => edited = p,
          onDelete: (p) => deleted = p,
          onClear: () => cleared = true,
        ),
      );

      expect(find.text('Depok High'), findsOneWidget);
      expect(
        find.text('Depok · Beji · Food packaging · High'),
        findsOneWidget,
      );
      expect(find.text('All reports'), findsOneWidget);

      await tester.tap(find.text('Depok High'));
      expect(selected?.id, 1);

      await tester.tap(find.text('Clear Active Preset'));
      expect(cleared, isTrue);

      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(edited?.id, 1);

      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(deleted?.id, 1);
    });
  });

  group('PresetFormPage', () {
    testWidgets('validates empty and overly long preset names in create mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const PresetFormPage(cities: ['Depok'], districts: ['Beji']),
        ),
      );

      expect(find.text('New Preset'), findsOneWidget);
      expect(find.text('Create Preset'), findsOneWidget);

      await tester.ensureVisible(find.text('Create Preset'));
      await tester.tap(find.text('Create Preset'));
      await tester.pump();
      expect(find.text('Preset name is required.'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'a' * 101);
      await tester.ensureVisible(find.text('Create Preset'));
      await tester.tap(find.text('Create Preset'));
      await tester.pump();
      expect(find.text('Maximum 100 characters.'), findsOneWidget);
    });

    testWidgets('pre-fills values and keeps unknown saved city in edit mode', (
      tester,
    ) async {
      const existing = DashboardPreset(
        id: 4,
        name: 'Legacy Preset',
        city: 'Bandung',
        district: 'Beji',
        wasteType: 'PACKAGING',
        severity: 'HIGH',
      );

      await tester.pumpWidget(
        _wrap(
          const PresetFormPage(
            initialPreset: existing,
            cities: ['Depok'],
            districts: ['Beji'],
          ),
        ),
      );

      expect(find.text('Edit Preset'), findsOneWidget);
      expect(find.text('Save Changes'), findsOneWidget);
      expect(find.text('Legacy Preset'), findsOneWidget);
      expect(find.text('Bandung'), findsOneWidget);
      expect(find.text('Food packaging'), findsOneWidget);
      expect(find.text('High'), findsOneWidget);
    });

    testWidgets('updates dropdown selection when user picks a city', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const PresetFormPage(
            cities: ['Depok', 'Jakarta'],
            districts: ['Beji'],
          ),
        ),
      );

      await tester.tap(find.text('All cities'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Depok').last);
      await tester.pumpAndSettle();

      expect(find.text('Depok'), findsOneWidget);
    });
  });
}
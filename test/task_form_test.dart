import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/collection_task.dart';
import 'package:foodprint_mobile/screens/task_form_page.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';

CollectionTask makeTask({String? scheduledFor}) => CollectionTask.fromJson({
  'id': 1,
  'official': 'official_demo',
  'status': 'CLAIMED',
  'status_label': 'Claimed',
  'is_open': true,
  'scheduled_for': scheduledFor,
  'notes': '',
  'closing_note': '',
  'claimed_at': '2026-11-29T08:00:00Z',
  'closed_at': null,
  'report': {
    'id': 7,
    'title': 'Rice behind the canteen',
    'waste_type_label': 'Food waste',
    'severity': 'HIGH',
    'severity_label': 'High',
    'status_label': 'In progress',
    'reporter': 'citizen_demo',
    'created_at': '2026-11-28T08:00:00Z',
  },
});

void main() {
  final today = DateTime(2026, 11, 30);

  Future<void> pumpForm(WidgetTester tester, CollectionTask task) async {
    tester.view.physicalSize = const Size(
      1200,
      2400,
    ); // 400 x 800 logical, a phone
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: TaskFormPage(task: task, today: today),
      ),
    );
  }

  testWidgets('date picker does not let you pick a day before today', (
    tester,
  ) async {
    await pumpForm(tester, makeTask());
    expect(find.text('Not set'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pickup-date')));
    await tester.pumpAndSettle();

    // 28 Nov is in the past: tapping it changes nothing, today stays selected.
    await tester.tap(find.text('28'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Mon, 30 Nov 2026'), findsOneWidget);
    expect(find.text(pastDateError), findsNothing);
  });

  testWidgets('a future day can be picked', (tester) async {
    await pumpForm(tester, makeTask());
    await tester.tap(find.byKey(const Key('pickup-date')));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Wed, 2 Dec 2026'), findsOneWidget);
  });

  testWidgets('an old saved date is flagged and can be removed', (
    tester,
  ) async {
    await pumpForm(tester, makeTask(scheduledFor: '2026-11-28'));
    expect(find.text('Sat, 28 Nov 2026'), findsOneWidget);
    expect(find.text(pastDateError), findsOneWidget);

    await tester.tap(find.byTooltip('Remove pickup date'));
    await tester.pumpAndSettle(); // the error fades out
    expect(find.text('Not set'), findsOneWidget);
    expect(find.text(pastDateError), findsNothing);
  });

  testWidgets('a pickup date years ahead opens the picker', (tester) async {
    await pumpForm(tester, makeTask(scheduledFor: '2031-05-01'));
    await tester.tap(find.byKey(const Key('pickup-date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Thu, 1 May 2031'), findsOneWidget);
  });

  testWidgets('a date can still be picked after saving failed', (tester) async {
    await pumpForm(tester, makeTask());
    // There is no server in tests, so saving fails without field errors.
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('Save changes'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pickup-date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Mon, 30 Nov 2026'), findsOneWidget);
  });
}

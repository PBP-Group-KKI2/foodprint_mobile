import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/main.dart';
import 'package:foodprint_mobile/screens/task_close_page.dart';
import 'package:foodprint_mobile/screens/task_form_page.dart';
import 'package:foodprint_mobile/screens/tasks_page.dart';
import 'package:foodprint_mobile/models/collection_task.dart';
import 'package:foodprint_mobile/services/auth_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';

const _token = 'token-123';

Map<String, dynamic> reportJson(
  int id,
  String title, {
  String severity = 'HIGH',
}) => {
  'id': id,
  'title': title,
  'waste_type_label': 'Food waste',
  'severity': severity,
  'severity_label': severity == 'HIGH' ? 'High' : 'Low',
  'status_label': 'Reported',
  'city': 'Depok',
  'reporter': 'citizen_demo',
  'created_at': '2026-11-28T08:00:00Z',
};

Map<String, dynamic> taskJson(
  int id,
  Map<String, dynamic> report, {
  String official = 'official_demo',
  String status = 'CLAIMED',
}) => {
  'id': id,
  'report': report,
  'official': official,
  'status': status,
  'status_label': const {
    'CLAIMED': 'Claimed',
    'IN_PROGRESS': 'Crew on the way',
    'CLOSED': 'Closed',
  }[status],
  'is_open': status != 'CLOSED',
  'scheduled_for': null,
  'notes': '',
  'closing_note': '',
  'claimed_at': '2026-11-29T08:00:00Z',
  'closed_at': status == 'CLOSED' ? '2026-11-30T08:00:00Z' : null,
};

/// Answers like the Django API: token check, 403 for citizens, 409 on a lost
/// claim race, 400 with field errors.
class FakeServer {
  FakeServer({this.username = 'official_demo', this.isDispatcher = true});

  final String username;
  final bool isDispatcher;
  final requests = <http.Request>[];

  final pending = [
    reportJson(7, 'Rice behind the canteen'),
    reportJson(8, 'Bread by the gate', severity: 'LOW'),
  ];
  final tasks = <Map<String, dynamic>>[];

  bool tokenRevoked = false;

  /// Report ids another official claims first.
  final claimedElsewhere = <int>{};

  /// Body for a 400 answer to the next PATCH.
  Map<String, dynamic>? patchError;
  int _nextTaskId = 100;

  http.Response _json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path;
    final method = request.method;

    if (path == '/api/v1/auth/login/') {
      tokenRevoked = false;
      return _json({
        'token': _token,
        'username': username,
        'is_staff': false,
        'is_dispatcher': isDispatcher,
      });
    }
    if (path == '/api/v1/auth/logout/') return http.Response('', 204);

    if (tokenRevoked || request.headers['Authorization'] != 'Token $_token') {
      return _json({'detail': 'Invalid token.'}, 403);
    }
    if (!isDispatcher) {
      return _json({
        'detail': 'Only officials can manage collection tasks.',
      }, 403);
    }

    if (method == 'GET' && path == '/api/v1/tasks/pending/') {
      return _json(pending);
    }
    if (method == 'GET' && path == '/api/v1/tasks/') {
      final closed = request.url.queryParameters['show'] == 'closed';
      return _json([
        for (final task in tasks)
          if ((task['status'] == 'CLOSED') == closed) task,
      ]);
    }

    final claim = RegExp(r'^/api/v1/tasks/claim/(\d+)/$').firstMatch(path);
    if (method == 'POST' && claim != null) {
      final id = int.parse(claim.group(1)!);
      final report = pending.firstWhere((r) => r['id'] == id);
      pending.remove(report);
      if (claimedElsewhere.contains(id)) {
        return _json({
          'detail': '“${report['title']}” was already claimed.',
        }, 409);
      }
      final task = taskJson(_nextTaskId++, report, official: username);
      tasks.add(task);
      return _json(task, 201);
    }

    final match = RegExp(r'^/api/v1/tasks/(\d+)/(close/|release/)?$')
        .firstMatch(path);
    if (match == null) return _json({'detail': 'Not found.'}, 404);
    final task = tasks.firstWhere((t) => t['id'] == int.parse(match[1]!));
    final body = request.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;

    switch ((method, match[2])) {
      case ('GET', null):
        return _json(task);
      case ('PATCH', null):
        if (task['is_open'] == false) {
          return _json({'detail': 'This task is already closed.'}, 409);
        }
        final error = patchError;
        if (error != null) return _json(error, 400);
        task.addAll(body);
        return _json(task);
      case ('POST', 'close/'):
        task
          ..['status'] = 'CLOSED'
          ..['status_label'] = 'Closed'
          ..['is_open'] = false
          ..['closing_note'] = body['closing_note']
          ..['closed_at'] = '2026-11-30T08:00:00Z';
        return _json(task);
      case ('POST', 'release/'):
        tasks.remove(task);
        pending.add(task['report'] as Map<String, dynamic>);
        return http.Response('', 204);
    }
    return _json({'detail': 'Method not allowed.'}, 405);
  }
}

void main() {
  tearDown(AuthService.clear);

  /// Runs [body] with every ApiService request answered by [server].
  Future<void> withServer(FakeServer server, Future<void> Function() body) =>
      http.runWithClient(body, () => MockClient(server.handle));

  Future<void> pumpTasks(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400); // 400 x 800, a phone
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: appTheme, home: const TasksPage()),
    );
    await tester.pumpAndSettle();
  }

  Future<void> signInThroughForm(WidgetTester tester) async {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Username'),
      'official_demo',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
  }

  testWidgets('the drawer opens Task Dispatch, which asks to sign in', (
    tester,
  ) async {
    final server = FakeServer();
    await withServer(server, () async {
      await tester.pumpWidget(const FoodPrintApp());
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Task Dispatch'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Task Dispatch'), findsOneWidget);
      expect(find.text('Sign in required'), findsOneWidget);
      expect(server.requests, isEmpty);
    });
  });

  testWidgets('signed out: sign in, then the pending reports show', (
    tester,
  ) async {
    final server = FakeServer();
    await withServer(server, () async {
      await pumpTasks(tester);
      expect(find.text('Sign in required'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      await signInThroughForm(tester);

      expect(find.text('Pending reports'), findsOneWidget);
      expect(find.text('Rice behind the canteen'), findsOneWidget);
      expect(find.text('2 pending · 0 open tasks for you'), findsOneWidget);
      final pendingRequest = server.requests.lastWhere(
        (r) => r.url.path == '/api/v1/tasks/pending/',
      );
      expect(pendingRequest.headers['Authorization'], 'Token $_token');
    });
  });

  testWidgets('citizens see that Task Dispatch is for officials', (
    tester,
  ) async {
    final server = FakeServer(username: 'citizen_demo', isDispatcher: false);
    await withServer(server, () async {
      await AuthService.login('citizen_demo', 'secret');
      await pumpTasks(tester);

      expect(find.text('Officials only'), findsOneWidget);
      expect(find.textContaining('signed in as citizen_demo'), findsOneWidget);
      expect(find.byType(TabBar), findsNothing);
      // No task request is sent for someone who can't dispatch.
      expect(
        server.requests.where((r) => r.url.path.startsWith('/api/v1/tasks')),
        isEmpty,
      );
    });
  });

  testWidgets('claiming moves the report to My tasks', (tester) async {
    final server = FakeServer();
    await withServer(server, () async {
      await AuthService.login('official_demo', 'secret');
      await pumpTasks(tester);

      // Most severe first: the HIGH report is the first card.
      await tester.tap(find.widgetWithText(FilledButton, 'Claim').first);
      await tester.pumpAndSettle();

      expect(find.textContaining('You claimed “Rice'), findsOneWidget);
      expect(find.text('1 pending · 1 open task for you'), findsOneWidget);

      await tester.tap(find.text('My tasks'));
      await tester.pumpAndSettle();
      expect(find.text('Rice behind the canteen'), findsOneWidget);
      expect(find.text('Claimed'), findsOneWidget);
    });
  });

  testWidgets('a report someone else claimed first is explained and removed', (
    tester,
  ) async {
    final server = FakeServer()..claimedElsewhere.add(7);
    await withServer(server, () async {
      await AuthService.login('official_demo', 'secret');
      await pumpTasks(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Claim').first);
      await tester.pumpAndSettle();

      expect(
        find.text('“Rice behind the canteen” was already claimed.'),
        findsOneWidget,
      );
      expect(find.text('Rice behind the canteen'), findsNothing);
      expect(find.text('1 pending · 0 open tasks for you'), findsOneWidget);
    });
  });

  testWidgets('an expired sign-in asks to sign in again', (tester) async {
    final server = FakeServer();
    await withServer(server, () async {
      await AuthService.login('official_demo', 'secret');
      server.tokenRevoked = true;
      await pumpTasks(tester);

      expect(find.text('Sign in again'), findsWidgets);
      expect(AuthService.isLoggedIn, isFalse);

      await tester.tap(find.widgetWithText(FilledButton, 'Sign in').first);
      await tester.pumpAndSettle();
      await signInThroughForm(tester);

      expect(find.text('Rice behind the canteen'), findsOneWidget);
    });
  });

  testWidgets('the official who claimed a task can release it', (tester) async {
    final server = FakeServer();
    server.tasks.add(taskJson(1, server.pending.removeAt(0)));
    await withServer(server, () async {
      await AuthService.login('official_demo', 'secret');
      await pumpTasks(tester);
      await tester.tap(find.text('My tasks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rice behind the canteen'));
      await tester.pumpAndSettle();

      expect(find.text('Update'), findsOneWidget);
      expect(find.text('Close task'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Release'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Release'));
      await tester.pumpAndSettle();

      // Back on the list, which was refreshed.
      expect(server.tasks, isEmpty);
      expect(
        find.text(
          'You have no open tasks. '
          'Claim a pending report to get started.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Pending'));
      await tester.pumpAndSettle();
      expect(find.text('Rice behind the canteen'), findsOneWidget);
    });
  });

  testWidgets("someone else's task can be read but not changed", (
    tester,
  ) async {
    final server = FakeServer();
    server.tasks.add(
      taskJson(1, server.pending.removeAt(0), official: 'other_official'),
    );
    await withServer(server, () async {
      await AuthService.login('official_demo', 'secret');
      await pumpTasks(tester);
      await tester.tap(find.text('My tasks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rice behind the canteen'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Claimed by other_official'), findsOneWidget);
      expect(find.text('Update'), findsNothing);
      expect(find.text('Release'), findsNothing);
    });
  });

  group('update and close forms', () {
    final task = CollectionTask.fromJson(
      taskJson(1, reportJson(7, 'Rice behind the canteen')),
    );

    Future<void> pumpPage(WidgetTester tester, Widget page) async {
      tester.view.physicalSize = const Size(1200, 2400);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(theme: appTheme, home: page));
    }

    testWidgets('a server error shows under the pickup date', (tester) async {
      final server = FakeServer()
        ..tasks.add(taskJson(1, reportJson(7, 'Rice behind the canteen')))
        ..patchError = {
          'scheduled_for': [pastDateError],
        };
      await withServer(server, () async {
        await AuthService.login('official_demo', 'secret');
        await pumpPage(
          tester,
          TaskFormPage(task: task, today: DateTime(2026, 11, 30)),
        );
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();
        expect(find.text(pastDateError), findsOneWidget);
      });
    });

    testWidgets('a closed task is reported when saving', (tester) async {
      final server = FakeServer()
        ..tasks.add(
          taskJson(
            1,
            reportJson(7, 'Rice behind the canteen'),
            status: 'CLOSED',
          ),
        );
      await withServer(server, () async {
        await AuthService.login('official_demo', 'secret');
        await pumpPage(
          tester,
          TaskFormPage(task: task, today: DateTime(2026, 11, 30)),
        );
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();
        expect(find.text('This task is already closed.'), findsOneWidget);
        expect(find.text('Save changes'), findsOneWidget);
      });
    });

    testWidgets('closing needs a note of at least 5 characters', (
      tester,
    ) async {
      final server = FakeServer()
        ..tasks.add(taskJson(1, reportJson(7, 'Rice behind the canteen')));
      await withServer(server, () async {
        await AuthService.login('official_demo', 'secret');
        await pumpPage(tester, TaskClosePage(task: task));

        await tester.enterText(find.byType(TextFormField), 'ok');
        await tester.tap(find.text('Close and resolve'));
        await tester.pumpAndSettle();
        expect(find.textContaining('at least 5 characters'), findsOneWidget);
        expect(server.tasks.single['status'], 'CLAIMED');

        await tester.enterText(find.byType(TextFormField), 'Collected 3 bags');
        await tester.tap(find.text('Close and resolve'));
        await tester.pumpAndSettle();
        expect(server.tasks.single['status'], 'CLOSED');
        expect(server.tasks.single['closing_note'], 'Collected 3 bags');
      });
    });
  });
}

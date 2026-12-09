import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:foodprint_mobile/screens/login_page.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/widgets/state_views.dart';

void main() {
  testWidgets(
    'a page that needs an account offers to log in and reloads after',
    (tester) async {
      var reloads = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ErrorView(
              error: const ApiException(403, 'Not signed in.'),
              onRetry: () => reloads++,
            ),
          ),
        ),
      );

      expect(find.text('Log in required'), findsOneWidget);
      expect(find.textContaining('not available yet'), findsNothing);

      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);

      // The login page pops with true once the sign-in worked.
      Navigator.of(tester.element(find.byType(LoginPage))).pop(true);
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsNothing);
      expect(reloads, 1);
    },
  );

  testWidgets('other errors still offer Try again', (tester) async {
    var reloads = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErrorView(
            error: const ApiException(500, 'Server error.'),
            onRetry: () => reloads++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Try again'));
    expect(reloads, 1);
  });
}

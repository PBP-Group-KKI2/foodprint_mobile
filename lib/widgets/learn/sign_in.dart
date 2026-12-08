import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/screens/login_page.dart';
import 'package:foodprint_mobile/services/auth_service.dart';

void showLearnMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Liking, saving, commenting and writing need an account.
/// Returns true straight away when signed in; otherwise opens the shared
/// sign-in page and returns whether the user signed in there.
Future<bool> ensureSignedIn(BuildContext context) async {
  if (AuthService.isLoggedIn) return true;
  final signedIn = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (context) => const LoginPage()),
  );
  if (signedIn != true || !context.mounted) return false;
  showLearnMessage(context, 'Signed in as ${AuthService.username}.');
  return true;
}

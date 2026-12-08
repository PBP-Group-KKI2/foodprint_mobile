import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/modules.dart';
import 'package:foodprint_mobile/screens/login_page.dart';
import 'package:foodprint_mobile/screens/menu.dart';
import 'package:foodprint_mobile/services/auth_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';

class LeftDrawer extends StatelessWidget {
  const LeftDrawer({super.key, this.onAuthChanged});

  /// Lets the open page reload after signing in or out from the drawer.
  final VoidCallback? onAuthChanged;

  Future<void> _logIn(BuildContext context) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    navigator.pop(); // close the drawer
    final signedIn = await navigator.push<bool>(
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
    if (signedIn != true) return;
    messenger.showSnackBar(
      SnackBar(content: Text('Signed in as ${AuthService.username}.')),
    );
    onAuthChanged?.call();
  }

  Future<void> _logOut(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop(); // close the drawer
    await AuthService.logout();
    messenger.showSnackBar(const SnackBar(content: Text('Signed out.')));
    onAuthChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: AppColors.green800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'FoodPrint',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Report, track, and learn about food waste.',
                  style: TextStyle(color: AppColors.green100),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text('Home'),
            onTap: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const MyHomePage()),
              );
            },
          ),
          for (final module in appModules)
            ListTile(
              leading: Icon(module.icon),
              title: Text(module.title),
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => module.page),
                );
              },
            ),
          const Divider(),
          if (AuthService.isLoggedIn)
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Log out'),
              subtitle: Text('Signed in as ${AuthService.username}'),
              onTap: () => _logOut(context),
            )
          else
            ListTile(
              leading: const Icon(Icons.login),
              title: const Text('Log in'),
              onTap: () => _logIn(context),
            ),
        ],
      ),
    );
  }
}

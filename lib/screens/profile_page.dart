import 'package:flutter/material.dart';

import 'package:foodprint_mobile/models/user_profile.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/widgets/left_drawer.dart';
import 'package:foodprint_mobile/widgets/state_views.dart';
import 'package:foodprint_mobile/screens/login_page.dart';
import 'package:foodprint_mobile/services/auth_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<UserProfile> _profile;

  @override
  void initState() {
    super.initState();
    _profile = ApiService.fetchProfile();
  }

  Future<void> _reload() async {
    setState(() {
      _profile = ApiService.fetchProfile();
    });
  }

  Future<void> _openLogin() async {
    final signedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
    if (signedIn == true) {
      _reload();
    }
  }

  Future<void> _openEditDialog(UserProfile currentProfile) async {
    final emailController = TextEditingController(text: currentProfile.email);
    bool showEmail = currentProfile.showEmail;
    bool showRank = currentProfile.showRank;
    bool saving = false;
    String? errorMessage;

    final updated = await showDialog<UserProfile>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Profile'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show email'),
                value: showEmail,
                onChanged: saving
                    ? null
                    : (val) => setDialogState(() => showEmail = val),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show rank'),
                value: showRank,
                onChanged: saving
                    ? null
                    : (val) => setDialogState(() => showRank = val),
              ),
              if (errorMessage != null)
                Text(
                  errorMessage!,
                  style: const TextStyle(color: AppColors.severityHigh),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      setDialogState(() {
                        saving = true;
                        errorMessage = null;
                      });
                      try {
                        final result = await ApiService.updateProfile(
                          email: emailController.text.trim(),
                          showEmail: showEmail,
                          showRank: showRank,
                        );
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, result);
                        }
                      } on ApiException catch (e) {
                        setDialogState(() {
                          saving = false;
                          errorMessage = e.message;
                        });
                      }
                    },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    emailController.dispose();
    if (updated != null && mounted) {
      setState(() => _profile = Future.value(updated));
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (!AuthService.isLoggedIn)
            TextButton.icon(
              onPressed: _openLogin,
              icon: const Icon(Icons.login),
              label: const Text('Sign in'),
            )
          else
          IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Sign out',
              onPressed: () async {
                await AuthService.logout();
                _reload();
              },
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Profile',
            onPressed: _reload,
          ),
        ],
      ),
      drawer: const LeftDrawer(),
      body: FutureBuilder<UserProfile>(
        future: _profile,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error!, onRetry: _reload);
          }

          final profile = snapshot.data!;
          final initial = profile.username.isNotEmpty
              ? profile.username[0].toUpperCase()
              : '?';

          return RefreshIndicator(
            onRefresh: _reload,
            color: AppColors.green600,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // 1. Header Avatar & Role Badge
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.green600.withValues(alpha:0.3),
                        width: 3,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: AppColors.green600,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    profile.username,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.green600.withValues(alpha:0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      profile.roleLabel,
                      style: const TextStyle(
                        color: AppColors.green600,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // 2. Kartu Statistik (Points & Rank)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 18,
                      horizontal: 12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildStatColumn(
                            icon: Icons.stars_rounded,
                            label: 'Points',
                            value: '${profile.points}',
                          ),
                        ),
                        if (profile.showRank) ...[
                          Container(
                            height: 44,
                            width: 1,
                            color: Colors.grey.withValues(alpha:0.3),
                          ),
                          Expanded(
                            child: _buildStatColumn(
                              icon: Icons.military_tech_rounded,
                              label: 'Rank',
                              value: profile.rankLabel,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // 3. Kartu Detail Informasi Akun
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.green600.withValues(alpha:0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.mail_outline_rounded,
                            color: AppColors.green600,
                          ),
                        ),
                        title: const Text(
                          'Email',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.inkSoft,
                          ),
                        ),
                        subtitle: Text(
                          !profile.showEmail 
                              ? 'Hidden' 
                              : (profile.email.isEmpty ? 'Not set' : profile.email),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: 'Edit Profile',
                          onPressed: () => _openEditDialog(profile),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatColumn({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.green600, size: 28),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.inkSoft,
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import 'package:foodprint_mobile/models/user_profile.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/widgets/left_drawer.dart';
import 'package:foodprint_mobile/widgets/state_views.dart';

import 'package:foodprint_mobile/screens/analytics_page.dart';
import 'package:foodprint_mobile/screens/articles_page.dart';
import 'package:foodprint_mobile/screens/reports_page.dart';
import 'package:foodprint_mobile/screens/rewards_page.dart';
import 'package:foodprint_mobile/screens/tasks_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<UserProfile> _profileFuture;
  UserProfile? _currentProfile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() {
    setState(() {
      _currentProfile = null;
      _profileFuture = ApiService.fetchProfile();
    });
  }
  void _showEditEmailDialog(UserProfile profile) {
    final controller = TextEditingController(text: profile.email);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update Email'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email Address',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newEmail = controller.text.trim();
              Navigator.pop(context);
              try {
                final updated = await ApiService.updateProfile(email: newEmail);
                setState(() {
                  _currentProfile = updated;
                });
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Email updated')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  List<String> _getRoleCapabilities(UserProfile profile) {
    if (profile.isVisitor) {
      return [
        'Browse waste reports, articles, comments, and analytics summary.',
      ];
    }
    if (profile.isAdmin) {
      return [
        'Manage content and users.',
        'Moderate any report or article.',
        'Dispatch collection tasks.',
      ];
    }
    if (profile.isOfficial) {
      return [
        'Browse and post waste reports, articles, comments, and analytics.',
        'Manage profile, rewards, and analytics presets.',
        'Claim, update, close, and release collection tasks.',
      ];
    }
    if (profile.isOrganization) {
      return [
        'Browse and post waste reports, articles, comments, and analytics.',
        'Manage profile, rewards, and write/like/save/comment on articles.',
        'Use analytics data and saved presets to support campaigns.',
      ];
    }
    return [
      'Browse waste reports, articles, comments, and analytics summary.',
      'Post reports to earn points & manage profile and rewards.',
      'Write, like, save, and comment on articles.',
      'Save analytics presets.',
    ];
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      drawer: const LeftDrawer(),
      body: FutureBuilder<UserProfile>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error!, onRetry: _loadProfile);
          }

          _currentProfile ??= snapshot.data!;
          final profile = _currentProfile!;

          if (profile.isVisitor) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.account_circle_outlined, size: 72, color: AppColors.inkSoft),
                    const SizedBox(height: 16),
                    Text(
                      'Visitor Mode (Not Signed In)',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'You can browse waste reports, articles, comments, and the analytics summary. Sign in to unlock full features.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.green600,
                  child: Text(
                    profile.username.isNotEmpty ? profile.username[0].toUpperCase() : 'U',
                    style: const TextStyle(fontSize: 32, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  profile.username,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Center(
                child: Text(
                  profile.roleLabel,
                  style: const TextStyle(color: AppColors.inkSoft),
                ),
              ),
              const SizedBox(height: 24),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.mail_outline),
                      title: const Text('Email'),
                      subtitle: Text(
                        !profile.showEmail
                            ? 'Hidden from public'
                            : (profile.email.isEmpty ? 'Not set' : profile.email),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Edit Email',
                        onPressed: () => _showEditEmailDialog(profile),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.stars_outlined),
                      title: const Text('Points'),
                      subtitle: Text('${profile.points}'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.military_tech_outlined),
                      title: const Text('Rank'),
                      subtitle: Text(
                        profile.showRank ? profile.rankLabel : 'Hidden from public',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.visibility_outlined),
                      title: const Text('Show Email'),
                      subtitle: const Text('Allow others to view your email address'),
                      value: profile.showEmail,
                      activeColor: AppColors.green600,
                      onChanged: (value) async {
                        final previous = profile.showEmail;
                        setState(() => profile.showEmail = value);
                        try {
                          await ApiService.updateProfile(showEmail: value);
                        } catch (e) {
                          setState(() => profile.showEmail = previous);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          }
                        }
                      },
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.leaderboard_outlined),
                      title: const Text('Show Rank'),
                      subtitle: const Text('Display your rank on your profile'),
                      value: profile.showRank,
                      activeColor: AppColors.green600,
                      onChanged: (value) async {
                        final previous = profile.showRank;
                        setState(() => profile.showRank = value);
                        try {
                          await ApiService.updateProfile(showRank: value);
                        } catch (e) {
                          setState(() => profile.showRank = previous);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Role Permissions (${profile.roleLabel})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      ..._getRoleCapabilities(profile).map(
                        (capability) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.check_circle_outline, size: 18, color: AppColors.green600),
                              const SizedBox(width: 8),
                              Expanded(child: Text(capability)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Text(
                        'Feature Shortcuts',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    // Citizens, Organizations, Officials can access Reports, Rewards, Articles, Analytics
                    if (profile.isCitizen || profile.isOrganization || profile.isOfficial) ...[
                      ListTile(
                        leading: const Icon(Icons.report_outlined, color: AppColors.green600),
                        title: const Text('Waste Reports'),
                        subtitle: const Text('Browse & post reports to earn points'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ReportsPage()),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.card_giftcard_outlined, color: AppColors.green600),
                        title: const Text('My Rewards'),
                        subtitle: const Text('Manage and redeem your points'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const RewardsPage()),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.article_outlined, color: AppColors.green600),
                        title: const Text('Articles'),
                        subtitle: const Text('Write, like, save, and comment on articles'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ArticlesPage()),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.analytics_outlined, color: AppColors.green600),
                        title: const Text('Analytics & Presets'),
                        subtitle: Text(
                          profile.isOrganization
                              ? 'Campaign analytics data & saved presets'
                              : 'View analytics summary & saved presets',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AnalyticsPage()),
                        ),
                      ),
                    ],
                    // For Official: Collection Tasks
                    if (profile.isOfficial) ...[
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.local_shipping_outlined, color: AppColors.green600),
                        title: const Text('Collection Tasks'),
                        subtitle: const Text('Claim, update, close, and release tasks'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const TasksPage()),
                        ),
                      ),
                    ],
                    // For Admins / Staff Only: Moderation & Dispatch
                    if (profile.isAdmin) ...[
                      ListTile(
                        leading: const Icon(Icons.admin_panel_settings_outlined, color: AppColors.green600),
                        title: const Text('Moderate Reports & Articles'),
                        subtitle: const Text('Review and moderate user submissions'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ReportsPage()),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.assignment_ind_outlined, color: AppColors.green600),
                        title: const Text('Dispatch Collection Tasks'),
                        subtitle: const Text('Assign and manage collection tasks'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const TasksPage()),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

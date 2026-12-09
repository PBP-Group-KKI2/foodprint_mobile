import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/reward_status.dart';
import 'package:foodprint_mobile/models/user_profile.dart';
import 'package:foodprint_mobile/services/api_service.dart';
import 'package:foodprint_mobile/theme/app_theme.dart';
import 'package:foodprint_mobile/widgets/left_drawer.dart';
import 'package:foodprint_mobile/widgets/state_views.dart';

final ValueNotifier<bool> rankVisibleNotifier = ValueNotifier<bool>(true);

class RewardsData {
  const RewardsData({required this.profile, required this.rewards});

  final UserProfile profile;
  final RewardStatus rewards;
}

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key});

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  late Future<RewardsData> _dataFuture;

  Future<RewardsData> _loadData() async {
    final results = await Future.wait([
      ApiService.fetchProfile(),
      ApiService.fetchRewards(),
    ]);
    final profile = results[0] as UserProfile;
    final rewards = results[1] as RewardStatus;
    rankVisibleNotifier.value = rewards.showRank;
    return RewardsData(profile: profile, rewards: rewards);
  }

  @override
  void initState() {
    super.initState();
    _dataFuture = _loadData();
  }

  void _reload() {
    setState(() {
      _dataFuture = _loadData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rewards')),
      drawer: const LeftDrawer(),
      body: FutureBuilder<RewardsData>(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error!, onRetry: _reload);
          }

          final profile = snapshot.data!.profile;
          final rewards = snapshot.data!.rewards;
          final currentScore = rewards.points;
          final rankInfo = resolveRankFromScore(currentScore);

          return ValueListenableBuilder<bool>(
            valueListenable: rankVisibleNotifier,
            builder: (context, showRank, _) {
              final maxScoreLabel = rankInfo.scoreUpperbound == null
                  ? 'No maximum score'
                  : '${rankInfo.scoreUpperbound}';

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: AppColors.green800,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Text(
                            profile.username,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            profile.roleLabel,
                            style: const TextStyle(color: AppColors.green100),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Current Score',
                            style: TextStyle(color: AppColors.green100),
                          ),
                          Text(
                            '$currentScore',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 44,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (showRank)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: rankInfo.color,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${rankInfo.rankLabel} Rank',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          else
                            const Text(
                              'Rank hidden',
                              style: TextStyle(
                                color: AppColors.green100,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.flag_outlined),
                          title: const Text('Maximum score'),
                          subtitle: Text(maxScoreLabel),
                        ),
                        if (showRank && rankInfo.scoreUpperbound != null)
                          ListTile(
                            leading: Icon(
                              Icons.trending_up,
                              color: rankInfo.color,
                            ),
                            title: Text('Next rank: ${rankInfo.nextRank}'),
                            subtitle: Text(
                              '${rankInfo.scoreUpperbound! - currentScore} points to reach ${rankInfo.nextRank}',
                            ),
                          ),
                        ListTile(
                          leading: const Icon(Icons.add_location_alt_outlined),
                          title: const Text('Each report you post earns'),
                          subtitle: Text('${rewards.pointsPerReport} points'),
                        ),
                        ListTile(
                          leading: Icon(
                            showRank ? Icons.visibility : Icons.visibility_off,
                          ),
                          title: const Text('Rank visibility'),
                          subtitle: Text(
                            showRank ? 'Visible on menu, rewards & profile' : 'Hidden',
                          ),
                          trailing: OutlinedButton(
                            onPressed: () {
                              rankVisibleNotifier.value = !showRank;
                              // Optional: call ApiService to persist show_rank on Django
                            },
                            child: Text(showRank ? 'Hide rank' : 'Show rank'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
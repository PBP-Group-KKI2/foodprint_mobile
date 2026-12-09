import 'package:material_ui/material_ui.dart';

class RewardStatus {
  const RewardStatus({
    required this.points, //current point
    required this.rankLabel,  //current rank title
    required this.showRank, //show rank button
    required this.pointsPerReport,  //threshold point for each report
    required this.nextRank, //show the next rank
    required this.scoreUpperbound, //maximum score
    required this.color,  //color for the rank
  });

  final int points;
  final String rankLabel;
  final bool showRank;
  final int pointsPerReport;
  final String? nextRank;
  final int? scoreUpperbound;
  final Color color;

  factory RewardStatus.fromJson(Map<String, dynamic> json) {
    final map = json;

    return RewardStatus(
      points: (map['points'] as num?)?.toInt() ?? 0,
      rankLabel: (map['rank_label'] as String?) ?? '',
      showRank: (map['show_rank'] as bool?) ?? true,
      pointsPerReport: (map['points_per_report'] as num?)?.toInt() ?? 5,
      nextRank: map['next_rank'] as String?,
      scoreUpperbound: (map['points_to_next_rank'] as num?)?.toInt() ?? 0,
      color: (map['color'] as Color),
    );
  }
}

RewardStatus resolveRankFromScore(int score) {
  if (score < 100) {
    return const RewardStatus(
      points: 0,
      rankLabel: 'Common',
      showRank: true,
      pointsPerReport: 5,
      nextRank: 'Civic',
      scoreUpperbound: 100,
      color: Colors.green,
    );
  }
  if (score < 300) {
    return const RewardStatus(
      points: 100,
      rankLabel: 'Civic',
      showRank: true,
      pointsPerReport: 5,
      nextRank: 'Critical',
      scoreUpperbound: 300,
      color: Colors.blue,
    );
  }
  if (score < 500) {
    return const RewardStatus(
      points: 300,
      rankLabel: 'Critical',
      showRank: true,
      pointsPerReport: 5,
      nextRank: 'Concise',
      scoreUpperbound: 300,
      color: Colors.red,
    );
  }
  return const RewardStatus(
    points: 500,
    rankLabel: 'Concise',
    showRank: true,
    pointsPerReport: 5,
    nextRank: null,
    scoreUpperbound: null,
    color: Colors.yellow,
  );
}
//a+b=c
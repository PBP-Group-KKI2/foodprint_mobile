import 'package:flutter_test/flutter_test.dart';
import 'package:foodprint_mobile/models/reward_status.dart';

void main() {
  test('reads the rewards answer from the API, which has no colour', () {
    final status = RewardStatus.fromJson({
      'points': 420,
      'rank_label': 'Critical',
      'show_rank': true,
      'points_per_report': 5,
      'next_rank': 'Concise',
      'points_to_next_rank': 80,
    });

    expect(status.userPoints, 420);
    expect(status.rankLabel, 'Critical');
    expect(status.nextRank, 'Concise');
    expect(status.scoreUpperbound, 80);
    expect(status.color, isNull);
  });
}

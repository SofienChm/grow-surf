import 'run_stats.dart';

enum MissionGoal { collectCoins, collectCrystals, reachDistance, winRace }

/// Placeholder mission structure. Real content comes in a later step.
class Mission {
  const Mission({
    required this.id,
    required this.title,
    required this.goal,
    required this.target,
    required this.rewardCoins,
  });

  final String id;
  final String title;
  final MissionGoal goal;
  final int target;
  final int rewardCoins;

  int progressIn(RunStats stats) => switch (goal) {
    MissionGoal.collectCoins => stats.coins,
    MissionGoal.collectCrystals => stats.crystals,
    MissionGoal.reachDistance => stats.distance.floor(),
    MissionGoal.winRace => stats.outcome == RunOutcome.won ? 1 : 0,
  };

  bool isCompletedBy(RunStats stats) => progressIn(stats) >= target;
}

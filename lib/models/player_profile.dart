import 'dart:math' as math;

import 'evolution_stage.dart';

enum UpgradeKind { sled, grow, income }

/// Everything that is kept between runs, plus the abilities it grants.
class PlayerProfile {
  const PlayerProfile({
    this.coins = 0,
    this.wins = 0,
    this.sledLevel = 1,
    this.growLevel = 1,
    this.incomeLevel = 1,
    this.bestDistance = 0,
  });

  final int coins;

  /// Races won so far. The rival gets faster with each one.
  final int wins;
  final int sledLevel;
  final int growLevel;
  final int incomeLevel;

  /// Longest distance reached in one run, in metres.
  final int bestDistance;

  static const int _maxSpeedUpgradeLevel = 20;
  static const double _firstCost = 40;
  static const double _costGrowth = 1.22;

  int levelOf(UpgradeKind kind) => switch (kind) {
    UpgradeKind.sled => sledLevel,
    UpgradeKind.grow => growLevel,
    UpgradeKind.income => incomeLevel,
  };

  bool isMaxed(UpgradeKind kind) =>
      kind != UpgradeKind.income && levelOf(kind) >= _maxSpeedUpgradeLevel;

  int costOf(UpgradeKind kind) =>
      (_firstCost * math.pow(_costGrowth, levelOf(kind) - 1)).round();

  bool canBuy(UpgradeKind kind) => !isMaxed(kind) && coins >= costOf(kind);

  PlayerProfile buy(UpgradeKind kind) {
    assert(canBuy(kind));
    int bump(UpgradeKind k) => levelOf(k) + (k == kind ? 1 : 0);
    return PlayerProfile(
      coins: coins - costOf(kind),
      wins: wins,
      sledLevel: bump(UpgradeKind.sled),
      growLevel: bump(UpgradeKind.grow),
      incomeLevel: bump(UpgradeKind.income),
      bestDistance: bestDistance,
    );
  }

  PlayerProfile afterRun({
    required int earned,
    required bool won,
    required double distance,
  }) => PlayerProfile(
    coins: coins + earned,
    wins: wins + (won ? 1 : 0),
    sledLevel: sledLevel,
    growLevel: growLevel,
    incomeLevel: incomeLevel,
    bestDistance: math.max(bestDistance, distance.floor()),
  );

  // Abilities

  EvolutionStage get stage => EvolutionStage.forGrowLevel(growLevel);
  double get bodyScale => EvolutionStage.scaleForGrowLevel(growLevel);

  /// Multiplies everything earned in a run: x1.0, x1.2, x1.4...
  double get incomeMultiplier => incomeFor(incomeLevel);
  static double incomeFor(int level) => (10 + 2 * (level - 1)) / 10;

  /// Speed without any boost.
  double get cruiseSpeedKmh =>
      42 + 1.6 * (growLevel - 1) + 1.3 * (sledLevel - 1);

  /// Extra speed from a full-power slingshot launch.
  double get launchBoostKmh => 36 + 1.4 * (sledLevel - 1);

  /// Seconds for a boost to fade to about a third. Better sleds glide longer.
  double get boostFadeSeconds => 3 + 0.1 * (sledLevel - 1);

  /// A stronger creature recovers from obstacles sooner.
  double get stumbleSeconds => 1.2 - 0.03 * (growLevel - 1);

  double get rivalSpeedKmh => math.min(64.0 + 3.5 * wins, 94);
}

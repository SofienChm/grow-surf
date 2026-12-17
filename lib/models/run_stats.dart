import 'friends_match.dart';

enum RunOutcome { inProgress, won, lost }

/// Immutable snapshot of a run, published by the game and read by the UI.
class RunStats {
  const RunStats({
    required this.raceLength,
    this.distance = 0,
    this.botDistance = 0,
    this.speedKmh = 0,
    this.boost = 0,
    this.coins = 0,
    this.crystals = 0,
    this.airCoins = 0,
    this.isFlying = false,
    this.outcome = RunOutcome.inProgress,
    this.standings = const [],
    this.isOver = false,
  });

  final double raceLength;
  final double distance;
  final double botDistance;
  final double speedKmh;

  /// Strength of the current speed boost, 0..1.
  final double boost;

  /// Items collected during this run.
  final int coins;
  final int crystals;

  /// Earned by flying over ramps and crests.
  final int airCoins;

  /// In the middle of a jump that pays.
  final bool isFlying;
  final RunOutcome outcome;

  /// Race with friends only: everyone, the leader first.
  final List<RacerStanding> standings;

  /// Race with friends only: nobody is racing any more.
  final bool isOver;

  bool get isWithFriends => standings.isNotEmpty;

  /// 1 is the leader.
  int get place => standings.indexWhere((one) => one.isPlayer) + 1;

  double get playerProgress => (distance / raceLength).clamp(0.0, 1.0);
  double get botProgress => (botDistance / raceLength).clamp(0.0, 1.0);

  /// Positive when the player leads, negative when the bot leads.
  double get leadOverBot => distance - botDistance;
  bool get isPlayerAhead => leadOverBot >= 0;
}

/// What a finished run pays, win or lose.
class RunReward {
  RunReward.forRun(RunStats stats, {required this.multiplier})
    : fromDistance = (stats.distance / 10).floor(),
      fromItems = stats.coins * 5 + stats.crystals * 2,
      fromAir = stats.airCoins,
      winBonus = stats.outcome == RunOutcome.won ? 100 : 0;

  final int fromDistance;
  final int fromItems;
  final int fromAir;
  final int winBonus;
  final double multiplier;

  int get total =>
      ((fromDistance + fromItems + fromAir + winBonus) * multiplier).round();
}

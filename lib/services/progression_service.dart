import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/mission.dart';
import '../models/player_profile.dart';
import '../models/race_stage.dart';
import '../models/run_stats.dart';

/// Progress that outlives a single run. Each stage has its own coins, upgrades
/// and rival.
abstract interface class ProgressionService {
  /// Progress in the selected stage.
  ValueListenable<PlayerProfile> get profile;
  List<Mission> get activeMissions;

  /// Must complete before the first race.
  Future<void> load();

  /// Whether the race before [stage] has been won. A stage once won stays
  /// open (stage 2 was open from the start before 2026-12-22).
  bool isUnlocked(RaceStage stage);

  /// The stage to show when the app opens: the first open one that is not
  /// yet won, or the last open one.
  RaceStage get stageToPlay;

  /// Switches [profile] to the progress of [stage].
  void selectStage(RaceStage stage);

  /// Spends coins on one level of [kind]. Does nothing if unaffordable.
  void buyUpgrade(UpgradeKind kind);

  /// Called exactly once when a run finishes. Pays the player.
  RunReward recordRun(RunStats stats);
}

/// Keeps progress in memory only. Used by tests and as the base for saving.
// TODO(missions): provide real missions.
class InMemoryProgressionService implements ProgressionService {
  InMemoryProgressionService([PlayerProfile initial = const PlayerProfile()])
    : _profile = ValueNotifier(initial),
      _profiles = {RaceStage.slope: initial};

  final ValueNotifier<PlayerProfile> _profile;
  final Map<RaceStage, PlayerProfile> _profiles;
  RaceStage _stage = RaceStage.slope;

  @override
  ValueListenable<PlayerProfile> get profile => _profile;

  @override
  List<Mission> get activeMissions => const [];

  @override
  Future<void> load() async {}

  @override
  bool isUnlocked(RaceStage stage) =>
      stage.unlockedBy == null ||
      (_profiles[stage.unlockedBy]?.wins ?? 0) > 0 ||
      (_profiles[stage]?.wins ?? 0) > 0;

  @override
  RaceStage get stageToPlay {
    final open = RaceStage.solo.where(isUnlocked).toList();
    return open.firstWhere(
      (stage) => (_profiles[stage]?.wins ?? 0) == 0,
      orElse: () => open.last,
    );
  }

  @override
  void selectStage(RaceStage stage) {
    _stage = stage;
    _profile.value = _profiles[stage] ?? const PlayerProfile();
  }

  @override
  void buyUpgrade(UpgradeKind kind) {
    if (_profile.value.canBuy(kind)) _change(_profile.value.buy(kind));
  }

  @override
  RunReward recordRun(RunStats stats) {
    final reward = RunReward.forRun(
      stats,
      multiplier: _profile.value.incomeMultiplier,
    );
    _change(
      _profile.value.afterRun(
        earned: reward.total,
        won: stats.outcome == RunOutcome.won,
        distance: stats.distance,
      ),
    );
    return reward;
  }

  void _change(PlayerProfile next) {
    _profiles[_stage] = next;
    _profile.value = next;
    save(_stage, next);
  }

  @protected
  Future<void> save(RaceStage stage, PlayerProfile profile) async {}
}

/// Stores progress on the device.
class SavedProgressionService extends InMemoryProgressionService {
  static const String _coins = 'coins';
  static const String _wins = 'wins';
  static const String _sled = 'sledLevel';
  static const String _grow = 'growLevel';
  static const String _income = 'incomeLevel';
  static const String _best = 'bestDistance';

  /// Stage 1 has no prefix, so that progress from before stage 2 is kept.
  static String _prefix(RaceStage stage) => switch (stage) {
    RaceStage.slope => '',
    RaceStage.street => 'street.',
    RaceStage.city => 'city.',
    RaceStage.volcano => 'volcano.', // Never saved: friends only.
    RaceStage.junction => 'junction.', // Never saved: friends only.
    RaceStage.shrine => 'shrine.', // Never saved: friends only.
  };

  @override
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    for (final stage in RaceStage.solo) {
      int read(String key, int start) =>
          prefs.getInt(_prefix(stage) + key) ?? start;
      _profiles[stage] = PlayerProfile(
        coins: read(_coins, 0),
        wins: read(_wins, 0),
        sledLevel: read(_sled, 1),
        growLevel: read(_grow, 1),
        incomeLevel: read(_income, 1),
        bestDistance: read(_best, 0),
      );
    }
    _profile.value = _profiles[_stage]!;
  }

  @override
  Future<void> save(RaceStage stage, PlayerProfile profile) async {
    if (stage.friendsOnly) return;
    final prefs = await SharedPreferences.getInstance();
    Future<void> write(String key, int value) =>
        prefs.setInt(_prefix(stage) + key, value);
    await Future.wait([
      write(_coins, profile.coins),
      write(_wins, profile.wins),
      write(_sled, profile.sledLevel),
      write(_grow, profile.growLevel),
      write(_income, profile.incomeLevel),
      write(_best, profile.bestDistance),
    ]);
  }
}

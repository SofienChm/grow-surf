import 'dart:math' as math;
import 'dart:ui';

import 'friends_room.dart';
import 'player_profile.dart';
import 'race_stage.dart';

/// Who a racer in a race with friends is. Only looks: everyone has the same
/// power and the same size. Add new characters at the end, because rooms
/// store the index.
enum RacerLook {
  skritch('Skritch', Color(0xFF4FA8E8), 'baby'),
  bunny('Bunny', Color(0xFFF277B5), 'bunny', hasScarf: false),
  dino('Dino', Color(0xFF58C46A), 'dino', hasScarf: false),
  spark('Spark', Color(0xFFF5C842), 'spark', hasScarf: false),
  bear('Bear', Color(0xFFB0773F), 'bear', hasScarf: false);

  const RacerLook(this.title, this.color, this._name, {this.hasScarf = true});

  final String title;

  /// For the name, the race bar and the results.
  final Color color;

  final String _name;

  /// The scarf flutters. Only Skritch wears one.
  final bool hasScarf;

  /// Ten poses, see `Pose`. Relative to `assets/images/`.
  String get sheet => 'player/${_name}_sheet.png';

  /// The picture in the menu. A full asset path.
  String get picture =>
      'assets/images/player/${this == skritch ? 'skritch' : _name}_front.png';

  /// The sleds to choose from, plain to best. Relative to `assets/images/`.
  List<String> get sleds => [
    for (var i = 1; i <= sledCount; i++)
      this == skritch ? 'sleds/sled_$i.png' : 'sleds/${_name}_$i.png',
  ];

  static const int sledCount = 4;
}

/// One of the up to four racers.
class MatchRacer {
  const MatchRacer({
    required this.name,
    required this.look,
    this.sled = 0,
    this.id,
  });

  final String name;
  final RacerLook look;

  /// Which of the look's [RacerLook.sleds].
  final int sled;

  String get sledArt => look.sleds[sled.clamp(0, RacerLook.sledCount - 1)];

  /// The friend's id in the room. Null for a bot.
  final String? id;
}

/// Everything that must be the same on every phone in a race with friends.
class FriendsMatch {
  const FriendsMatch({
    required this.stage,
    required this.seed,
    required this.racers,
    required this.playerIndex,
    this.startAt,
  });

  /// A race in a room. [myId] must be one of its racers.
  factory FriendsMatch.fromRace(RoomRace race, String myId) => FriendsMatch(
    stage: race.stage,
    seed: race.seed,
    racers: [for (final one in race.racers) one.racer],
    playerIndex: race.racers.indexWhere((one) => one.id == myId),
    startAt: race.startAt,
  );

  /// What the room would race now, shown behind the waiting room.
  factory FriendsMatch.preview(FriendsRoom room, String myId) => FriendsMatch(
    stage: room.stage,
    seed: room.race?.seed ?? 0,
    racers: [for (final one in room.players) one.racer],
    playerIndex: math.max(0, room.players.indexWhere((one) => one.id == myId)),
  );

  /// For now the others are bots on this phone.
  factory FriendsMatch.withBots({
    required RaceStage stage,
    required int seed,
    RacerLook look = RacerLook.skritch,
    int sled = 0,
  }) {
    // Other characters each time, on other sleds.
    final others = RacerLook.values.where((other) => other != look).toList();
    final skip = seed % others.length;
    const names = ['Pip', 'Momo', 'Zuzu'];
    final racers = [
      for (final (i, name) in names.indexed)
        MatchRacer(
          name: name,
          look: others[(skip + i) % others.length],
          sled: (seed ~/ 7 + i) % RacerLook.sledCount,
        ),
    ];
    const playerIndex = 1;
    racers.insert(playerIndex, MatchRacer(name: 'You', look: look, sled: sled));
    return FriendsMatch(
      stage: stage,
      seed: seed,
      racers: racers,
      playerIndex: playerIndex,
    );
  }

  static const int maxRacers = 4;

  /// The same for everyone, whatever was bought in the stages.
  static const PlayerProfile equalPower = PlayerProfile(
    sledLevel: 9,
    growLevel: 9,
  );

  final RaceStage stage;

  /// Decides the whole track: slope, ramps, obstacles and pickups.
  final int seed;

  /// In the order of their places at the start line, from left to right.
  final List<MatchRacer> racers;

  /// Which of the [racers] is played on this phone.
  final int playerIndex;

  /// Server time of GO in a room, in milliseconds. Null for a race with bots
  /// and in the waiting room.
  final int? startAt;

  bool get isOnline => startAt != null;

  MatchRacer get player => racers[playerIndex];

  /// The pictures this race needs beyond the ones always loaded.
  Set<String> get art => {
    for (final racer in racers) ...[racer.look.sheet, racer.sledArt],
  };
}

/// One line of the ranking, during and after a race with friends.
class RacerStanding {
  const RacerStanding({
    required this.racer,
    required this.distance,
    required this.isPlayer,
    this.finishTime,
    this.hasLeft = false,
  });

  final MatchRacer racer;
  final double distance;
  final bool isPlayer;

  /// Seconds from the launch to the finish line. Null if not there yet.
  final double? finishTime;

  /// Gave up or lost the connection.
  final bool hasLeft;

  /// Who arrived goes first, by time; then who is further ahead.
  static int compare(RacerStanding a, RacerStanding b) {
    final timeA = a.finishTime ?? double.infinity;
    final timeB = b.finishTime ?? double.infinity;
    final byTime = timeA.compareTo(timeB);
    if (byTime != 0) return byTime;
    if (a.hasLeft != b.hasLeft) return a.hasLeft ? 1 : -1;
    return b.distance.compareTo(a.distance);
  }

  static String ordinal(int place) =>
      const {1: '1st', 2: '2nd', 3: '3rd'}[place] ?? '${place}th';
}

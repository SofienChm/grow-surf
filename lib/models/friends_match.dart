import 'dart:math' as math;
import 'dart:ui';

import 'evolution_stage.dart';
import 'friends_room.dart';
import 'player_profile.dart';
import 'race_stage.dart';

/// What a racer in a race with friends looks like. Only looks: everyone has
/// the same power and the same size. Own characters can be added here later.
enum RacerLook {
  blue('Blue', Color(0xFF4FA8E8)),
  pink('Pink', Color(0xFFF277B5), hue: 130),
  green('Green', Color(0xFF58C46A), hue: -75),
  orange('Orange', Color(0xFFF59B42), hue: 190);

  const RacerLook(this.title, this.color, {this.hue = 0});

  final String title;

  /// For the name, the race bar and the results.
  final Color color;

  /// Degrees that the colours of the picture are turned by.
  final double hue;

  EvolutionStage get creature => EvolutionStage.all.first;
}

/// One of the up to four racers.
class MatchRacer {
  const MatchRacer({required this.name, required this.look, this.id});

  final String name;
  final RacerLook look;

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
    RacerLook look = RacerLook.blue,
  }) {
    final others = RacerLook.values.where((other) => other != look).toList();
    const names = ['Pip', 'Momo', 'Zuzu'];
    final racers = [
      for (final (i, name) in names.indexed)
        MatchRacer(name: name, look: others[i]),
    ];
    const playerIndex = 1;
    racers.insert(playerIndex, MatchRacer(name: 'You', look: look));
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

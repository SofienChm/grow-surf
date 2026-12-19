import 'friends_match.dart';
import 'race_stage.dart';

/// Someone in a room, as stored under `rooms/{code}/players/{id}`.
class RoomPlayer {
  const RoomPlayer({
    required this.id,
    required this.name,
    required this.look,
    required this.slot,
    this.sled = 0,
  });

  final String id;
  final String name;
  final RacerLook look;

  /// Which of the look's sleds, 0..3.
  final int sled;

  /// Place at the start line, 0..3, kept from joining.
  final int slot;

  static RoomPlayer? fromJson(String id, Object? json) {
    if (json is! Map) return null;
    final look = json['look'];
    final slot = json['slot'];
    return RoomPlayer(
      id: id,
      name: _name(json['name']),
      look: RacerLook.values[_index(look, RacerLook.values.length)],
      slot: slot is num ? slot.toInt() : 0,
      sled: _index(json['sled'], RacerLook.sledCount),
    );
  }

  Map<String, Object> toJson() => {
    'name': name,
    'look': look.index,
    'slot': slot,
    'sled': sled,
  };

  MatchRacer get racer =>
      MatchRacer(name: name, look: look, sled: sled, id: id);
}

/// One race in a room: who takes part, on which track, and when it starts.
class RoomRace {
  const RoomRace({
    required this.startAt,
    required this.seed,
    required this.stage,
    required this.racers,
  });

  /// Server time of GO, in milliseconds since 1970. Also names the race.
  final int startAt;
  final int seed;
  final RaceStage stage;

  /// Sorted by slot.
  final List<RoomPlayer> racers;

  static RoomRace? fromJson(Object? json) {
    if (json is! Map) return null;
    final startAt = json['startAt'];
    final seed = json['seed'];
    if (startAt is! num || seed is! num) return null;
    return RoomRace(
      startAt: startAt.toInt(),
      seed: seed.toInt(),
      stage: RaceStage.values[_index(json['stage'], RaceStage.values.length)],
      racers: _players(json['racers']),
    );
  }

  Map<String, Object> toJson() => {
    'startAt': startAt,
    'seed': seed,
    'stage': stage.index,
    'racers': {for (final one in racers) one.id: one.toJson()},
  };
}

/// What a room looks like right now.
class FriendsRoom {
  const FriendsRoom({
    required this.code,
    required this.hostId,
    required this.stage,
    required this.players,
    this.race,
  });

  final String code;
  final String hostId;

  /// What the host has chosen for the next race.
  final RaceStage stage;

  /// Sorted by slot.
  final List<RoomPlayer> players;

  /// The last race started in this room, maybe already over.
  final RoomRace? race;

  static const int maxPlayers = FriendsMatch.maxRacers;

  bool get isFull => players.length >= maxPlayers;

  RoomPlayer? player(String? id) {
    for (final one in players) {
      if (one.id == id) return one;
    }
    return null;
  }

  /// The lowest start place that nobody has.
  int get freeSlot {
    final taken = {for (final one in players) one.slot};
    var slot = 0;
    while (taken.contains(slot)) {
      slot++;
    }
    return slot;
  }

  /// The first character that nobody has, or [wanted] if it is free.
  RacerLook freeLook(RacerLook wanted, {String? except}) {
    final taken = {
      for (final one in players)
        if (one.id != except) one.look,
    };
    if (!taken.contains(wanted)) return wanted;
    return RacerLook.values.firstWhere(
      (look) => !taken.contains(look),
      orElse: () => wanted,
    );
  }

  static FriendsRoom? fromJson(String code, Object? json) {
    if (json is! Map) return null;
    final players = _players(json['players']);
    if (players.isEmpty) return null; // Left behind by a closed app.
    return FriendsRoom(
      code: code,
      hostId: json['host'] is String ? json['host'] as String : '',
      stage: RaceStage.values[_index(json['stage'], RaceStage.values.length)],
      players: players,
      race: RoomRace.fromJson(json['race']),
    );
  }
}

/// Where a racer is, sent about ten times a second during a race.
class RacerPing {
  const RacerPing({
    required this.travelled,
    required this.lateral,
    required this.height,
    required this.speedKmh,
    this.finishTime,
    this.hasLeft = false,
    this.sentAt,
  });

  final double travelled;
  final double lateral;

  /// Of the jump, in design units.
  final double height;
  final double speedKmh;

  /// Seconds from GO to the finish line.
  final double? finishTime;

  /// Gave up this race.
  final bool hasLeft;

  /// Server time in milliseconds, filled in by the database.
  final int? sentAt;

  static RacerPing? fromJson(Object? json) {
    if (json is! Map) return null;
    double read(String key) {
      final value = json[key];
      return value is num ? value.toDouble() : 0;
    }

    final finish = json['f'];
    final sentAt = json['t'];
    return RacerPing(
      travelled: read('d'),
      lateral: read('x'),
      height: read('h'),
      speedKmh: read('v'),
      finishTime: finish is num ? finish.toDouble() : null,
      hasLeft: json['q'] == true,
      sentAt: sentAt is num ? sentAt.toInt() : null,
    );
  }

  /// Without the time, which the database fills in.
  Map<String, Object> toJson() => {
    'd': _round(travelled, 100),
    'x': _round(lateral, 1000),
    'h': _round(height, 10),
    'v': _round(speedKmh, 10),
    'f': ?finishTime,
    if (hasLeft) 'q': true,
  };

  static double _round(double value, int steps) =>
      (value * steps).roundToDouble() / steps;
}

String _name(Object? value) {
  final name = value is String ? value.trim() : '';
  return name.isEmpty ? 'Player' : name;
}

int _index(Object? value, int count) =>
    value is num ? value.toInt().clamp(0, count - 1) : 0;

List<RoomPlayer> _players(Object? json) {
  if (json is! Map) return const [];
  return [
    for (final MapEntry(:key, :value) in json.entries)
      ?RoomPlayer.fromJson('$key', value),
  ]..sort((a, b) => a.slot.compareTo(b.slot));
}

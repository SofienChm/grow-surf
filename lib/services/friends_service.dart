import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import '../models/friends_match.dart';
import '../models/friends_room.dart';
import '../models/race_stage.dart';

/// A message for the player when joining or creating a room fails.
class FriendsError implements Exception {
  const FriendsError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Rooms and live positions for races with friends.
abstract class FriendsService {
  /// The room this phone is in, or null.
  ValueListenable<FriendsRoom?> get room;

  /// This phone's id in rooms. Null before the first room.
  String? get myId;

  /// Server time in milliseconds since 1970, the same on every phone.
  int get serverNow;

  /// The latest position of everyone in the current race, by id.
  Map<String, RacerPing> get pings;

  Future<void> createRoom({
    required String name,
    required RacerLook look,
    required int sled,
    required RaceStage stage,
  });

  Future<void> joinRoom(
    String code, {
    required String name,
    required RacerLook look,
    required int sled,
  });

  Future<void> leaveRoom();

  /// Changes the own character, unless someone else in the room has it.
  Future<void> setLook(RacerLook look);

  /// Changes the own sled, 0..3. Anyone may have the same.
  Future<void> setSled(int sled);

  /// Host only.
  Future<void> setStage(RaceStage stage);

  /// Host only: everyone in the room races on the track of [seed].
  Future<void> startRace(int seed);

  void sendPing(RacerPing ping);

  /// Letters that cannot be mixed up: no I, L, O, 0 or 1.
  static const String codeLetters = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static const int codeLength = 4;

  /// Time from pressing START to GO.
  static const int countdownMs = 4500;

  /// Old rooms are cleared away when someone makes a new room: those nobody
  /// is in any more after [roomQuietMs], all of them after [roomMaxAgeMs].
  /// The same numbers are in `database.rules.json`.
  static const int roomQuietMs = 60 * 60 * 1000;
  static const int roomMaxAgeMs = 24 * 60 * 60 * 1000;
  static const int sweepLimit = 30;

  static String cleanCode(String code) => code.trim().toUpperCase();
}

/// The real thing: Firebase guest sign-in and the Realtime Database.
///
/// `rooms/{code}` holds `host`, `stage`, `players/{id}`, `race` and
/// `live/{id}`. See `database.rules.json` for who may write what.
class FirebaseFriendsService implements FriendsService {
  final ValueNotifier<FriendsRoom?> _room = ValueNotifier(null);
  final Map<String, RacerPing> _pings = {};
  final math.Random _random = math.Random();

  // Firebase is only touched once a room is used, so the game also runs
  // where it is not set up, like in tests.
  FirebaseDatabase get _database => FirebaseDatabase.instance;

  DatabaseReference? _roomRef;
  final List<StreamSubscription<Object?>> _listeners = [];
  StreamSubscription<DatabaseEvent>? _offsetListener;
  final Map<String, Object?> _raw = {};
  int _offset = 0;
  String? _myId;

  @override
  ValueListenable<FriendsRoom?> get room => _room;

  @override
  String? get myId => _myId;

  @override
  int get serverNow => DateTime.now().millisecondsSinceEpoch + _offset;

  @override
  Map<String, RacerPing> get pings => _pings;

  Future<String> _signIn() async {
    try {
      final auth = FirebaseAuth.instance;
      final user = auth.currentUser ?? (await auth.signInAnonymously()).user;
      if (user == null) throw const FriendsError('Could not sign in.');
      _offsetListener ??= _database
          .ref('.info/serverTimeOffset')
          .onValue
          .listen((event) {
            final offset = event.snapshot.value;
            if (offset is num) _offset = offset.round();
          });
      return _myId = user.uid;
    } on FriendsError {
      rethrow;
    } catch (error) {
      debugPrint('Sign in failed: $error');
      throw const FriendsError('No connection. Check the internet.');
    }
  }

  @override
  Future<void> createRoom({
    required String name,
    required RacerLook look,
    required int sled,
    required RaceStage stage,
  }) async {
    final id = await _signIn();
    await leaveRoom();
    unawaited(_sweepOldRooms());
    final me = RoomPlayer(id: id, name: name, look: look, sled: sled, slot: 0);
    for (var tries = 0; tries < 8; tries++) {
      final code = String.fromCharCodes([
        for (var i = 0; i < FriendsService.codeLength; i++)
          FriendsService.codeLetters.codeUnitAt(
            _random.nextInt(FriendsService.codeLetters.length),
          ),
      ]);
      final ref = _database.ref('rooms/$code');
      final taken = await _guard(() => ref.child('players').get());
      if (taken.exists) continue;
      await _guard(
        () => ref.set({
          'host': id,
          'stage': stage.index,
          'made': ServerValue.timestamp,
          'players': {id: me.toJson()},
        }),
      );
      await _enter(ref, id);
      return;
    }
    throw const FriendsError('Could not make a room. Try again.');
  }

  @override
  Future<void> joinRoom(
    String code, {
    required String name,
    required RacerLook look,
    required int sled,
  }) async {
    code = FriendsService.cleanCode(code);
    if (code.length != FriendsService.codeLength) {
      throw const FriendsError('A room code has 4 letters.');
    }
    final id = await _signIn();
    if (_room.value?.code == code) return;
    await leaveRoom();
    final ref = _database.ref('rooms/$code');
    final snapshot = await _guard(() => ref.get());
    final found = FriendsRoom.fromJson(code, snapshot.value);
    if (found == null) throw FriendsError('There is no room $code.');
    final before = found.player(id);
    if (before == null && found.isFull) {
      throw const FriendsError('This room is full.');
    }
    final me = RoomPlayer(
      id: id,
      name: name,
      look: found.freeLook(look, except: id),
      sled: sled,
      slot: before?.slot ?? found.freeSlot,
    );
    await _guard(() => ref.child('players/$id').set(me.toJson()));
    await _enter(ref, id);
  }

  /// Starts listening to the room. Who closes the app leaves it.
  Future<void> _enter(DatabaseReference ref, String id) async {
    _roomRef = ref;
    _raw.clear();
    _pings.clear();
    await _guard(() => ref.child('players/$id').onDisconnect().remove());
    await _guard(() => ref.child('live/$id').onDisconnect().remove());
    for (final part in ['host', 'stage', 'players', 'race']) {
      _listeners.add(
        ref.child(part).onValue.listen((event) {
          _raw[part] = event.snapshot.value;
          _update(ref, id);
        }, onError: (Object error) => debugPrint('Room: $error')),
      );
    }
    final live = ref.child('live');
    void ping(DatabaseEvent event) {
      final key = event.snapshot.key;
      final value = RacerPing.fromJson(event.snapshot.value);
      if (key != null && value != null) _pings[key] = value;
    }

    _listeners
      ..add(live.onChildAdded.listen(ping))
      ..add(live.onChildChanged.listen(ping))
      ..add(
        live.onChildRemoved.listen(
          (event) => _pings.remove(event.snapshot.key),
        ),
      );
  }

  void _update(DatabaseReference ref, String id) {
    if (_roomRef != ref || !_raw.containsKey('players')) return;
    final room = FriendsRoom.fromJson(ref.key ?? '', _raw);
    if (room == null || room.player(id) == null) {
      _close(); // The room was closed or we were removed.
      return;
    }
    // Someone has to start the races when the host is gone.
    if (_raw.containsKey('host') &&
        room.player(room.hostId) == null &&
        room.players.first.id == id) {
      ref.child('host').set(id);
    }
    _room.value = room;
  }

  @override
  Future<void> leaveRoom() async {
    final ref = _roomRef;
    final id = _myId;
    final room = _room.value;
    _close();
    if (ref == null || id == null) return;
    try {
      await ref.child('players/$id').onDisconnect().cancel();
      await ref.child('live/$id').onDisconnect().cancel();
      final others = room?.players.where((one) => one.id != id) ?? [];
      if (others.isEmpty) {
        if (room?.hostId != id) await ref.child('host').set(id);
        await ref.remove();
      } else {
        await ref.child('players/$id').remove();
      }
    } catch (error) {
      debugPrint('Leaving the room failed: $error');
    }
  }

  void _close() {
    for (final listener in _listeners) {
      listener.cancel();
    }
    _listeners.clear();
    _roomRef = null;
    _raw.clear();
    _pings.clear();
    _room.value = null;
  }

  /// Rooms stay in the database when everyone in them closed the app
  /// without leaving. Each new room removes some of those. Never fails.
  Future<void> _sweepOldRooms() async {
    try {
      final now = serverNow;
      // A minute of room for clocks that are a bit off.
      final quietBefore = now - FriendsService.roomQuietMs - 60 * 1000;
      final snapshot = await _database
          .ref('rooms')
          .orderByChild('made')
          .endAt(quietBefore)
          .limitToFirst(FriendsService.sweepLimit)
          .get()
          .timeout(const Duration(seconds: 12));
      for (final room in snapshot.children) {
        final made = room.child('made').value;
        final tooOld =
            made is num && made < now - FriendsService.roomMaxAgeMs - 60 * 1000;
        if (!room.child('players').exists || tooOld) await room.ref.remove();
      }
    } catch (error) {
      debugPrint('Clearing old rooms failed: $error');
    }
  }

  @override
  Future<void> setLook(RacerLook look) async {
    final room = _room.value;
    final id = _myId;
    if (room == null || id == null) return;
    final free = room.freeLook(look, except: id);
    if (free != look) return; // Someone else has it.
    await _guard(() => _roomRef!.child('players/$id/look').set(look.index));
  }

  @override
  Future<void> setSled(int sled) async {
    final id = _myId;
    if (_room.value?.player(id) == null) return;
    await _guard(() => _roomRef!.child('players/$id/sled').set(sled));
  }

  @override
  Future<void> setStage(RaceStage stage) async {
    if (_room.value?.hostId != _myId) return;
    await _guard(() => _roomRef!.child('stage').set(stage.index));
  }

  @override
  Future<void> startRace(int seed) async {
    final room = _room.value;
    final ref = _roomRef;
    if (room == null || ref == null || room.hostId != _myId) return;
    final race = RoomRace(
      startAt: serverNow + FriendsService.countdownMs,
      seed: seed,
      stage: room.stage,
      racers: room.players,
    );
    // Old positions go, so that nobody seems to be at the finish already.
    await _guard(() => ref.update({'race': race.toJson(), 'live': null}));
  }

  @override
  void sendPing(RacerPing ping) {
    final ref = _roomRef;
    final id = _myId;
    if (ref == null || id == null) return;
    _pings[id] = ping;
    ref
        .child('live/$id')
        .set({...ping.toJson(), 't': ServerValue.timestamp})
        .catchError((Object error) => debugPrint('Ping: $error'));
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(const Duration(seconds: 12));
    } on FriendsError {
      rethrow;
    } on TimeoutException {
      throw const FriendsError('No connection. Check the internet.');
    } catch (error) {
      debugPrint('Database: $error');
      throw const FriendsError('Something went wrong. Try again.');
    }
  }
}

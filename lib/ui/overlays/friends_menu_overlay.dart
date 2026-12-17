import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../game/grow_surfers_game.dart';
import '../../models/friends_match.dart';
import '../../models/friends_room.dart';
import '../../services/friends_service.dart';
import '../game_style.dart';
import 'stage_selector.dart';

/// Before a race with friends: name, colour and stage, then a room by code or
/// a practice race against bots. In a room it is the waiting room.
class FriendsMenuOverlay extends StatefulWidget {
  const FriendsMenuOverlay({super.key, required this.game});

  final GrowSurfersGame game;

  static const String nameKey = 'friends_name';
  static const int maxNameLength = 12;

  @override
  State<FriendsMenuOverlay> createState() => _FriendsMenuOverlayState();
}

class _FriendsMenuOverlayState extends State<FriendsMenuOverlay> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _code = TextEditingController();
  bool _busy = false;
  String? _error;

  GrowSurfersGame get game => widget.game;
  FriendsService get friends => game.friends;

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  Future<void> _loadName() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(
        FriendsMenuOverlay.nameKey,
      );
      if (mounted && saved != null && _name.text.isEmpty) _name.text = saved;
    } catch (error) {
      debugPrint('No saved name: $error');
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  /// The typed name, or null after telling the player to type one.
  String? _checkedName() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Type your name first.');
      return null;
    }
    SharedPreferences.getInstance()
        .then((saved) => saved.setString(FriendsMenuOverlay.nameKey, name))
        .catchError((Object _) => false);
    return name;
  }

  Future<void> _run(Future<void> Function() action) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on FriendsError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _create(FriendsMatch match) {
    final name = _checkedName();
    if (name == null) return;
    _run(
      () => friends.createRoom(
        name: name,
        look: match.player.look,
        stage: match.stage,
      ),
    );
  }

  void _join(FriendsMatch match) {
    final name = _checkedName();
    if (name == null) return;
    _run(
      () => friends.joinRoom(_code.text, name: name, look: match.player.look),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 12, 12, 12 + keyboard),
        child: LayoutBuilder(
          builder: (_, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: ValueListenableBuilder<FriendsRoom?>(
                valueListenable: friends.room,
                builder: (_, room, _) => ValueListenableBuilder<FriendsMatch?>(
                  valueListenable: game.match,
                  builder: (_, match, _) => match == null
                      ? const SizedBox.shrink()
                      : room == null
                      ? _entry(match)
                      : _waitingRoom(room),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(String text, {required VoidCallback onBack}) => Row(
    spacing: 12,
    children: [
      IconButton(
        tooltip: 'Back',
        onPressed: _busy ? null : onBack,
        iconSize: 30,
        color: Colors.white,
        style: IconButton.styleFrom(
          backgroundColor: GameStyle.slate,
          side: const BorderSide(color: Colors.white, width: 3),
          fixedSize: const Size.square(54),
        ),
        icon: const Icon(Icons.arrow_back),
      ),
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: GameText(text, size: 32, color: GameStyle.gold),
        ),
      ),
    ],
  );

  /// Not in a room yet.
  Widget _entry(FriendsMatch match) => Column(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Column(
        spacing: 12,
        children: [
          _title('PLAY WITH FRIENDS', onBack: game.closeFriends),
          StageSelector(
            selected: game.stage,
            onSelect: (stage) => game.changeMatch(stage: stage),
            isUnlocked: (_) => true,
          ),
          const FittedBox(
            child: GameText('Same power for everyone. No coins.', size: 17),
          ),
        ],
      ),
      const SizedBox(height: 24),
      _panel([
        _field(
          controller: _name,
          label: 'Your name',
          maxLength: FriendsMenuOverlay.maxNameLength,
        ),
        _colours(
          selected: match.player.look,
          onTap: (look) => game.changeMatch(look: look),
        ),
        FilledButton(
          onPressed: _busy ? null : () => _create(match),
          child: const Text('CREATE ROOM'),
        ),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: _field(
                controller: _code,
                label: 'Room code',
                maxLength: FriendsService.codeLength,
                isCode: true,
                onDone: () => _join(match),
              ),
            ),
            FilledButton(
              onPressed: _busy ? null : () => _join(match),
              child: const Text('JOIN'),
            ),
          ],
        ),
        _status(),
        OutlinedButton(
          onPressed: _busy ? null : game.prepareLaunch,
          child: const Text('PRACTICE WITH BOTS'),
        ),
      ]),
    ],
  );

  /// In a room, until the host starts.
  Widget _waitingRoom(FriendsRoom room) {
    final myId = friends.myId;
    final isHost = room.hostId == myId;
    final me = room.player(myId);
    final canStart = room.players.length >= 2;
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          spacing: 12,
          children: [
            _title('ROOM ${room.code}', onBack: () => _run(friends.leaveRoom)),
            StageSelector(
              selected: game.stage,
              // Only the host chooses; the others see the choice.
              onSelect: (stage) {
                if (isHost) _run(() => friends.setStage(stage));
              },
              isUnlocked: (_) => true,
            ),
          ],
        ),
        const SizedBox(height: 24),
        _panel([
          FittedBox(
            child: GameText(
              'Tell your friends the code ${room.code}',
              size: 20,
            ),
          ),
          for (final one in room.players) _playerLine(one, room, myId),
          if (me != null)
            _colours(
              selected: me.look,
              taken: {
                for (final one in room.players)
                  if (one.id != myId) one.look,
              },
              onTap: (look) => _run(() => friends.setLook(look)),
            ),
          _status(),
          if (isHost)
            FilledButton(
              onPressed: _busy || !canStart ? null : game.startRoomRace,
              child: Text(canStart ? 'START RACE' : 'WAITING FOR FRIENDS'),
            )
          else
            const FittedBox(
              child: GameText('Waiting for the host to start...', size: 18),
            ),
          OutlinedButton(
            onPressed: _busy ? null : () => _run(friends.leaveRoom),
            child: const Text('Leave room'),
          ),
        ]),
      ],
    );
  }

  Widget _playerLine(RoomPlayer one, FriendsRoom room, String? myId) => Row(
    spacing: 10,
    children: [
      _dot(one.look.color),
      Expanded(
        child: Text(
          one.id == myId ? '${one.name} (you)' : one.name,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 18),
        ),
      ),
      if (one.id == room.hostId) const GameText('HOST', size: 16),
    ],
  );

  Widget _status() {
    if (_busy) {
      return const Center(
        child: SizedBox.square(
          dimension: 28,
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }
    final error = _error;
    if (error == null) return const SizedBox.shrink();
    return Text(
      error,
      textAlign: TextAlign.center,
      style: const TextStyle(color: Color(0xFFFFB4A8), fontSize: 16),
    );
  }

  Widget _panel(List<Widget> children) => GestureDetector(
    // Taps on the panel must not reach the game.
    behavior: HitTestBehavior.opaque,
    onTap: () => FocusScope.of(context).unfocus(),
    child: Container(
      constraints: const BoxConstraints(maxWidth: 380),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: GameStyle.slate,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: children,
      ),
    ),
  );

  Widget _field({
    required TextEditingController controller,
    required String label,
    required int maxLength,
    bool isCode = false,
    VoidCallback? onDone,
  }) => TextField(
    controller: controller,
    enabled: !_busy,
    maxLength: maxLength,
    textCapitalization: isCode
        ? TextCapitalization.characters
        : TextCapitalization.words,
    autocorrect: false,
    enableSuggestions: false,
    textInputAction: onDone == null ? TextInputAction.done : TextInputAction.go,
    onSubmitted: onDone == null ? null : (_) => onDone(),
    inputFormatters: [
      if (isCode)
        FilteringTextInputFormatter.allow(
          RegExp('[${FriendsService.codeLetters}a-zA-Z0-9]'),
        ),
    ],
    style: TextStyle(fontSize: isCode ? 24 : 20, letterSpacing: isCode ? 4 : 0),
    decoration: InputDecoration(
      labelText: label,
      counterText: '',
      filled: true,
      fillColor: Colors.black26,
      isDense: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );

  Widget _colours({
    required RacerLook selected,
    required ValueChanged<RacerLook> onTap,
    Set<RacerLook> taken = const {},
  }) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 14,
    children: [
      for (final look in RacerLook.values)
        _colour(
          look,
          isSelected: look == selected,
          isTaken: taken.contains(look),
          onTap: onTap,
        ),
    ],
  );

  Widget _colour(
    RacerLook look, {
    required bool isSelected,
    required bool isTaken,
    required ValueChanged<RacerLook> onTap,
  }) => Semantics(
    button: true,
    enabled: !isTaken,
    selected: isSelected,
    label: look.title,
    child: GestureDetector(
      onTap: isTaken || _busy ? null : () => onTap(look),
      child: Opacity(
        opacity: isTaken ? 0.3 : 1,
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: look.color,
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? Colors.white : GameStyle.slate,
              width: isSelected ? 5 : 3,
            ),
          ),
          child: isSelected
              ? const Icon(Icons.check, color: Colors.white, size: 30)
              : null,
        ),
      ),
    ),
  );

  Widget _dot(Color color) => Container(
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 2),
    ),
  );
}

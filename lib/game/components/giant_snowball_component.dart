import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../models/race_stage.dart';
import '../../services/game_feedback.dart';
import '../game_sprites.dart';
import '../game_tuning.dart';
import '../grow_surfers_game.dart';
import '../perspective.dart';
import '../snowball_path.dart';

/// Stage 4: the giant snowball in the gully. Where it is comes only from
/// [SnowballPath] and the race clock. Each phone checks only its own player
/// against it; the others' sleds pass through, as they do everywhere.
class GiantSnowballComponent extends PositionComponent
    with HasGameReference<GrowSurfersGame>, PerspectivePlacement {
  GiantSnowballComponent()
    : super(
        size: Vector2.all(GameTuning.snowballWidth),
        anchor: Anchor.bottomCenter,
      );

  SnowballPath? _path;
  double _time = 0;
  double _travelled = 0;
  double _lateral = 0;
  double _sinceHit = double.infinity;
  double _sinceRumble = double.infinity;
  bool _shown = false;

  /// Seconds since it smashed, while the pieces fly. Null before.
  double? _burst;

  /// Where it is now, for tests. Null outside stage 4.
  ({double travelled, double lateral})? get place =>
      _path == null ? null : (travelled: _travelled, lateral: _lateral);

  SnowballPath? get path => _path;

  static final Paint _shadow = Paint()..color = const Color(0x40203060);
  static final Paint _art = Paint()..filterQuality = FilterQuality.medium;
  static final Paint _flake = Paint();

  void reset() {
    final course = game.perspective.course;
    _path = course.stage == RaceStage.volcano
        ? SnowballPath(game.track.snowballPhase)
        : null;
    _sinceHit = double.infinity;
    _sinceRumble = double.infinity;
    _burst = null;
    _shown = false;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final path = _path;
    if (path == null) return;
    _time += dt;
    final seconds = game.raceSeconds;
    final course = game.perspective.course;
    _travelled = path.travelled(seconds);
    _lateral = path.lateral(seconds, course.halfWidth(_travelled));
    final depth = _travelled - game.player.travelled;

    if (path.isSmashed(seconds)) {
      final burst = _burst;
      if (burst == null) {
        _burst = 0;
        _smash(depth);
      } else {
        _burst = burst + dt;
      }
    } else if (path.isRolling(seconds) && game.isRaceOn) {
      _hitPlayer(dt, depth);
      _rumble(dt, depth);
    }
    final burst = _burst;
    _shown =
        (path.isRolling(seconds) || burst != null && burst < 1.4) &&
        depth > GameTuning.despawnDepth &&
        depth < game.perspective.theme.spawnDepth;
    if (!_shown) return;
    size.y = size.x * game.sprites.aspect(Art.giantSnowball);
    placeOnTrack(game.perspective, lateral: _lateral, depth: depth);
  }

  void _hitPlayer(double dt, double depth) {
    _sinceHit += dt;
    final player = game.player;
    if (!game.isRunning || _sinceHit < 1.5) return;
    if (depth.abs() > GameTuning.snowballReach) return;
    if (player.jumpHeight > GameTuning.snowballClearance) return;
    final gap = GameTuning.snowballHalfWidth;
    if ((player.lateral - _lateral).abs() > gap + player.touchHalfWidth) {
      return;
    }
    _sinceHit = 0;
    player.runOver(from: _lateral, gap: gap);
  }

  void _rumble(double dt, double depth) {
    _sinceRumble += dt;
    final near = 1 - depth.abs() / GameTuning.snowballHearing;
    if (near <= 0 || _sinceRumble < 1.5) return;
    _sinceRumble = 0;
    game.feedback.play(Sfx.rumble, volume: near);
  }

  /// Heard and felt once, when it hits the wall.
  void _smash(double depth) {
    // Only heard and felt where the player is, not in the slingshot.
    if (!game.isRaceOn) return;
    final near = 1 - depth.abs() / (GameTuning.snowballHearing * 1.5);
    if (near > 0) game.feedback.play(Sfx.crunch, volume: near);
    if (depth.abs() < GameTuning.snowballFeeling) {
      game.feedback.buzz(Buzz.medium);
      game.perspective.shake(GameTuning.hitShake * 0.4);
    }
  }

  @override
  void render(Canvas canvas) {
    if (!_shown) return;
    final burst = _burst;
    canvas.save();
    if (clipBehindHill(canvas, size.y)) {
      if (burst == null) {
        _renderBall(canvas);
      } else {
        _renderBurst(canvas, burst);
      }
    }
    canvas.restore();
  }

  void _renderBall(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.x * 0.55, size.y - 6),
        width: size.x * 1.05,
        height: size.x * 0.16,
      ),
      _shadow,
    );
    _renderSpray(canvas);
    // Bumps along; a flat picture that spins would look wrong.
    final bob = (math.sin(_time * 9).abs()) * size.y * 0.025;
    final target = Rect.fromLTWH(0, -bob, size.x, size.y);
    final sprite = game.sprites[Art.giantSnowball];
    final theme = game.perspective.theme;
    final depth = _travelled - game.player.travelled;
    if (theme.fogCoversThings) {
      game.fogPainter.draw(
        canvas,
        sprite,
        target,
        fog: theme.fog,
        fogAmount: theme.fogAt(depth),
      );
    } else {
      sprite.renderRect(canvas, target, overridePaint: _art);
    }
  }

  /// Snow thrown off both sides.
  void _renderSpray(Canvas canvas) {
    for (var i = 0; i < 12; i++) {
      final t = (_time * 1.7 + i / 12) % 1;
      final side = i.isEven ? -1 : 1;
      final x = size.x / 2 + side * (size.x * (0.38 + 0.35 * t));
      final y = size.y * (0.92 - 0.45 * t + 0.55 * t * t);
      _flake.color = Color.fromRGBO(255, 255, 255, 0.85 * (1 - t));
      canvas.drawCircle(Offset(x, y), size.x * (0.05 - 0.03 * t), _flake);
    }
  }

  /// Chunks of snow flying away from the wall.
  void _renderBurst(Canvas canvas, double seconds) {
    final fade = (1 - seconds / 1.4).clamp(0.0, 1.0);
    for (var i = 0; i < 18; i++) {
      final angle = math.pi * (0.1 + 0.8 * ((i * 0.618) % 1));
      final speed = size.x * (0.6 + 0.5 * ((i * 0.37) % 1));
      final x = size.x / 2 + math.cos(angle) * speed * seconds;
      final y =
          size.y * 0.6 -
          math.sin(angle) * speed * seconds +
          size.x * 1.4 * seconds * seconds;
      _flake.color = Color.fromRGBO(
        i % 3 == 0 ? 225 : 255,
        i % 3 == 0 ? 236 : 255,
        255,
        fade,
      );
      canvas.drawCircle(
        Offset(x, math.min(y, size.y)),
        size.x * (0.05 + 0.04 * ((i * 0.53) % 1)),
        _flake,
      );
    }
  }
}

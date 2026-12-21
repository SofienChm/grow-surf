# Task: steering and chase camera like Sled Surfers

Written 2026-12-21 for Claude Code, after taking apart the inspiration APK
(`Sled+Surfers_1.15.3_APKPure.xapk`) and comparing it with our code.
The user does not like how the sled is steered today and wants the control
and the camera to feel like Sled Surfers. Read this whole file, then
`CLAUDE.md`, then change the code as described below.

---

## 0. Two things to know first

1. **`sled_control_reference.dart` (project root) is NOT from Sled Surfers.**
   It says it was "decompiled from Grow Surfers 1.15.3, Flutter". That is
   wrong: Sled Surfers is a **Unity 6 / IL2CPP** game
   (`libunity.so`, `libil2cpp.so`, `global-metadata.dat` v39), and the
   numbers in that file (15, 32, 4, 6.0, 455, 1300, 0.7..1.4) are simply
   our own `GameTuning` values. Do not use it as a reference. Ignore it (or
   delete it if the user agrees).
2. **The rule in `CLAUDE.md` "The sled follows the finger ... like Sled
   Surfers" (2026-12-19) is based on a wrong guess.** Sled Surfers does
   not move the sled to where the finger is. It uses a **floating virtual
   joystick** that **turns the sled** (changes its heading). The sled then
   travels in the direction it points. This is the main reason our control
   feels different.

---

## 1. What Sled Surfers really does (taken from the APK)

All values below were read from the game's serialized Unity data
(Addressables bundles `1_bundle_0_shared_*`), script names and field names
from `global-metadata.dat`. Lines marked **(inferred)** are how the code
most likely uses those values; the C# method bodies were not decompiled.

### 1.1 Input: floating joystick (`Snowgame.UI.OnScreenStick`, `Snowgame.InputManager`)

| Setting | Value | Meaning |
| --- | --- | --- |
| `_floating` | `1` | The stick appears where the finger touches down. |
| `_range` | `128` UI units | Finger offset for a full stick. The canvas is 1080 x 1920 (match height), so this is about **12% of the screen width** (6.7% of its height). |
| `_fadeDuration` | `0.5` s | Stick picture fades in/out. |
| Stick area | whole screen except the bottom 341 units | (HUD at the bottom.) |
| Input actions | `Move` (Vector2), `Jump`, `Boost`, `PointerPosition`, `PointerPress` | `InputManager` has `StickPress`, `StickMove`, `StickRelease`, `OnStickMoved`. |

So: **stick value = (finger x - touch-down x) / range, clamped to -1..1.**
Holding the finger to the right keeps turning right. Bringing the finger
back to where it touched down stops turning. Lifting the finger = 0 input.
A visible ring with a knob is drawn at the touch point (see
`docs/reference/insp_turn.jpg`, frames 6 to 9).

### 1.2 Steering (`Snowgame.Player.Modules.PlayerControlsModule`)

| Field | Value |
| --- | --- |
| `_steeringSensetivity` | `4` |
| `_steeringAirboneSensetivity` | `0.15` (steering in the air is 15% of the ground value) |
| `_steerSpeedFactor` | `0.1` |
| `_pitchAirboneSensetivity` | `10` (stick up/down tilts the sled in the air) |
| `_rollAirboneSensetivity` | `0` |
| Methods / fields | `ApplySteering`, `ApplyAirborne(relativeMove)`, `_inputSteering`, `_smoothDampAngularVelocity`, consts `VELOCITY_THRESHOLD`, `PITCH_INPUT_THRESHOLD`, `ROLL_INPUT_THRESHOLD` |

**(inferred)** `ApplySteering` sets the sled's **turning speed around its up
axis** from the stick (`_inputSteering * _steeringSensetivity`, with a speed
factor), smoothed with `Mathf.SmoothDamp` (`_smoothDampAngularVelocity`).
The stick never sets a position. Below `VELOCITY_THRESHOLD` there is no
steering.

### 1.3 Physics around the steering

| Thing | Value |
| --- | --- |
| Sled | real `Rigidbody` on a 3D terrain, mass `3`, angular damping `5` (air `0.05`, tricks `10`), centre of mass `(0, -1, 0)`, continuous collision |
| Gravity | `-19.62` (2 g) |
| Physics step | `0.005` s (200 Hz) |
| Sled material | friction `0.5`, combine = minimum |
| `PlayerFrictionModule` | `_frictionBase 0.5`, `_frictionMin 0.1`, `_frictionOnIce 0.1`, `_frictionLevelsToMax 50` (upgrades lower friction), `UpdateFrictionBasedOnVelocity` |
| `PlayerStabilizatorModule` | `_velocityToRotationSpeedFactor 0.0001`, `_predictionTime 2`; `GroundedStabilization`, `ForwardStabilization`, `AirborneStabilization` (turns the body to face where it is going) |

**What this feels like:** the sled points somewhere, and its speed bends
towards where it points because of friction with the snow (quick on snow,
slow on ice, where it slides on). Let go and the sled keeps its line for a
moment; gravity on the slope slowly brings it back down the fall line.
Moving across the slope comes from *heading x speed*, so the faster you
go, the faster you cross for the same turn. That gives the "carving"
weight that the user likes.

### 1.4 Camera (`Snowgame.CamerasManager`, `CameraFxController`, Cinemachine 2)

Race camera = `player_camera` (CinemachineVirtualCamera, follows and looks
at the `player` rigidbody):

| Setting | Value | Meaning |
| --- | --- | --- |
| Transposer binding | `SimpleFollowWithWorldUp` | Camera hangs behind the sled **like on a rope**: it trails behind the way the sled is going, it does not turn with every twitch of the sled, and it never rolls (world up). |
| Follow offset | `(0, 3, -15)` | 15 m behind, 3 m above. Looks slightly down (~11 degrees). |
| Damping X / Y / Z | `0.1 / 0.5 / 0.25` | Cinemachine damping (time to ~99%): sideways almost locked, height a little late, distance quick. |
| Aim | none in Cinemachine; `CameraFxController.UpdateAim` with `_aimOffset (0,0,0)` | Always looks straight at the sled, so **the sled stays in the middle of the screen**; the world turns around it. |
| Lens | FOV 60 base; `CameraFxController`: `_minFov 45`, `_maxFov 70` between `_velocityThreshold 5` and `_targetVelocity 75`; `_boosterFov +10`; `_magnetFov +5`; `_velocitySamples 4` | Strong speed zoom-out: at top speed everything is about 40% smaller than at low speed. |
| Noise | Perlin, amplitude `0.35`, frequency `0.1`, scaled by speed (`_maxAmplitude 1`) | Slow, soft sway at speed, not a shake. |
| `UpdateOffset`, `_velocityOffset 2` | **(inferred)** the follow offset shifts up to 2 m with the (averaged) velocity. |
| Collider | `CinemachineCollider`, radius 1 | Keeps the camera out of the terrain. |
| Slingshot camera | offset `(0, 5.3, -10.3)`, damping 1/1/1 | Then the brain blends to the race camera with **EaseInOut, 1.0 s**. |

---

## 2. What our game does today (and why it feels wrong)

| | Our game now | Sled Surfers |
| --- | --- | --- |
| Input | Sideways finger slide moves a *target position* (`SteeringInput` -> `_TouchControls.steer` -> `PlayerComponent.slide` -> `_targetLateral`). A finger held still does nothing. | Floating joystick; finger offset = turn rate. Holding to the side keeps turning. |
| What steering changes | Position across the slope (spring towards `_targetLateral`, `steerResponsiveness 15`, `snowGrip 32`). | Heading (direction). Position changes because the sled moves where it points. |
| Speed matters? | No. Crossing speed is the same at 30 or 120 km/h. | Yes. Faster = crosses faster for the same angle. |
| Releasing the finger | Sled stops exactly where the finger stopped. | Sled keeps its line, then drifts back to the fall line. |
| In the air | Full steering. | 15% steering. |
| Camera sideways | Follows only half of the sled's move (`cameraFollowShare 0.5`, `lateralLag 0.3`), so the sled wanders across the screen. | Sled stays in the middle; the slope turns around it. |
| Camera yaw | Follows only the track (`course.heading`). | Follows the sled's direction of travel, a bit late (rope). |
| Camera roll | Up to 4 degrees with turns and steering. | None. |
| Jumps | Camera follows height only in stage 3. | Camera follows height in every level, slightly late (damping Y 0.5). |
| Speed zoom | 12% between 60 and 110 km/h. | About 40% over the whole speed range, plus extra when boosting. |

---

## 3. What to change

Keep all numbers in `game_tuning.dart`. Keep the 1/60 s physics steps.
Bots (`BotComponent`) and remote friends keep their own movement: they only
need `lateral`, which still exists. Do not change the track, obstacles,
speed model or the slingshot pull.

### 3.1 Input: floating stick (replace "follow the finger")

Files: `lib/game/steering_input.dart`, `lib/game/touch_controls.dart`,
new `lib/game/components/stick_component.dart` (or a HUD widget).

- Rewrite `SteeringInput` as a floating stick for **one finger**: the first
  finger that touches down while racing (or while aiming, as today) owns
  the stick. Store its touch-down x (`originX`) and current x.
- `double get value => ((currentX - originX) / range).clamp(-1, 1)` with
  `range = GameTuning.stickRange * screenWidth / settings.steering.value`
  (a higher steering setting = shorter range = more sensitive).
- On release of that finger: value 0. If another finger is still down, it
  does not take over (same as a Unity on-screen stick).
- Swipes stay as they are (up = hop, down = dive). The vertical part of a
  drag must not change the stick value. A swipe finger may also be the
  stick finger.
- Draw the stick like the reference: a ring (radius = range) at the
  touch-down point and a knob at the clamped finger position, white,
  about 35% opaque, fading in/out over `stickFade` seconds. Drawn only
  while racing, never during the slingshot pull.
- Optional, off by default: `stickBaseFollows`. When the finger goes past
  `1.5 * range`, drag the origin along so that reversing never needs a long
  move back. Keep it `false` first (that is how Sled Surfers works) and let
  the user try both.

New tuning values:

```dart
/// Finger offset for a full stick, in screen widths (Sled Surfers: 128 of
/// a 1080-wide canvas).
static const double stickRange = 0.12;
static const double stickFade = 0.5;
static const bool stickBaseFollows = false;
```

### 3.2 Steering: turn the heading, move where the sled points

File: `lib/game/components/player_component.dart` (and `racer_component.dart`
for the looks). Remove `_targetLateral`, `slide`, `steerBy`, `steerTo` for the
player (keep a `steerTo`-like nudge only for `_slideOff` at big obstacles, or
turn it into a short sideways push, see below).

New player state:

```dart
double heading = 0;      // radians, 0 = straight down the track, + = right
double _turnRate = 0;    // rad/s
double _turnRateVel = 0; // SmoothDamp helper
double _sideways = 0;    // lateral units per second (already exists)
```

Every physics step (`_steer(dt, onIce:)`):

1. **Turn rate.**
   `target = stick * maxTurnRate * (isAirborne ? airSteer : 1)`, and 0 when
   the speed is below `minSteerKmh`.
   `_turnRate = smoothDamp(_turnRate, target, _turnRateVel, turnSmoothTime, dt)`.
2. **Heading.** `heading += _turnRate * dt`.
   Back towards the fall line (gravity):
   `heading *= exp(-(stick.abs() < 0.05 ? fallLineReturn : fallLineReturnSteering) * dt)`.
   Limit: `maxHeading` shrinks a little with speed so it stays controllable:
   `limit = lerp(maxHeadingSlow, maxHeadingFast, speed01)`, soft clamp
   (`heading = limit * tanh(heading / limit)` is fine).
   Bends do **not** change the heading (heading is relative to the track;
   this keeps the user's 2026-12-19 wish that bends do not push the sled out).
3. **Sideways speed follows the heading** (friction with the snow):
   `wanted = sin(heading) * metresPerSecond / metresPerLateral`
   `_sideways += (wanted - _sideways) * (1 - exp(-(onIce ? iceGrip : snowGrip) * dt))`
   `lateral += _sideways * dt`.
   `metresPerLateral = designPerLateral / designPerMetreUp` (= 3.75).
   In the air the sideways speed is kept (momentum) and only the 15% steer applies.
4. **Forward speed.** Use `metresPerSecond * cos(heading)` for `travelled`,
   so a sideways line costs a little ground. Rerun the career simulations
   in the tests afterwards; if the first wins come too late, reduce
   `maxHeadingFast` rather than touching the rival.
5. **Banks and walls.** Keep the half-pipe: past `edge - 0.05`, turn the
   heading back inside, `heading -= sign(lateral) * bankTurn * over * dt`,
   and keep the existing hard-hit check (now with `_sideways`), speed loss,
   sound, shake and spray. At the hard limit set `_sideways = 0` and
   `heading = 0` (no jitter against the wall).
6. **Launch aim.** `launch(power, aim)`: `heading = aim * launchAimHeading`
   instead of `steerBy(aim * launchAimLateral)`.
7. **Big obstacles (`_slideOff`).** Push sideways: set `_sideways` towards
   the free side and `heading` to a small angle that way, instead of a new
   target position.

SmoothDamp (same as Unity's `Mathf.SmoothDamp`), put it in `sled_motion.dart`
or a small helper:

```dart
/// Returns the new value; [vel] is read and written through the record.
({double value, double vel}) smoothDamp(
    double current, double target, double vel, double smoothTime, double dt) {
  smoothTime = math.max(0.0001, smoothTime);
  final omega = 2 / smoothTime;
  final x = omega * dt;
  final exp = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x);
  final change = current - target;
  final temp = (vel + omega * change) * dt;
  var newVel = (vel - omega * temp) * exp;
  var out = target + (change + temp) * exp;
  if ((target - current > 0) == (out > target)) {
    out = target;
    newVel = 0;
  }
  return (value: out, vel: newVel);
}
```

Starting values (these are **our** conversions, not numbers from the APK;
tune them on the phone):

```dart
// --------------------------------------------- Steering (Sled Surfers)
/// Turning speed at full stick, radians per second.
static const double maxTurnRate = 2.0;
/// SmoothDamp time of the turning speed. Small = instant, big = heavy.
static const double turnSmoothTime = 0.08;
/// Share of steering left in the air (Sled Surfers: 0.15).
static const double airSteer = 0.15;
/// No steering below this speed.
static const double minSteerKmh = 5;
/// Largest angle to the track, slow and fast, in radians (~37 and ~26 deg).
static const double maxHeadingSlow = 0.65;
static const double maxHeadingFast = 0.45;
/// Per second, how fast the heading returns down the slope without input,
/// and while steering.
static const double fallLineReturn = 1.2;
static const double fallLineReturnSteering = 0.3;
/// How fast the sideways speed follows the heading (friction).
static const double snowGrip = 10;   // was 32 (position spring)
static const double iceGrip = 2;     // was 4
/// Banks turn the sled back inside, per lateral unit past the edge.
static const double bankTurn = 6;
static const double launchAimHeading = 0.25;
```

Remove `steerAcrossScreen` and `steerResponsiveness` when nothing uses them.

**Looks** (`racer_component.dart`, `PlayerComponent.animate`):
- `steering` (the -1..1 value used for lean poses, ears, scarf) =
  `_turnRate / maxTurnRate`, not the sideways speed.
- Turn the sled picture a little with the heading
  (`canvas.rotate(heading * 0.35)` around the bowl, plus the existing lean),
  so the player sees the sled point where it goes, like the angled sled in
  `insp_big.jpg`.
- Snow spray and the trail come out on the outside of the turn, strength
  from `_turnRate.abs()` and speed.

**Settings / HUD:** the "Steering numbers" switch now shows stick value,
heading in degrees, turn rate and sideways speed. The steering slider
(0.7..1.4) keeps its meaning: more = more sensitive.

### 3.3 Camera: keep the sled centred, turn the world, follow like a rope

File: `lib/game/perspective.dart` (`update`), `game_tuning.dart`,
`stage_theme.dart`, `grow_surfers_game.dart` (the `perspective.update` call
must pass `heading`).

How our projection works: `screenX = W/2 + (lateral + bend(depth) -
_cameraLateral) * unit * depthScale(depth)` with `bend = centre(t+d) -
centre(t) - _yaw * d`. `_cameraLateral` is the point the camera looks at
**at the player's depth**, and `_yaw` is in lateral units per metre. So:

1. **Sideways: sled in the middle.**
   `_cameraLateral = follow(_cameraLateral, lateral, cameraSideLag)` with
   `cameraSideLag = 0.04` and `cameraFollowShare = 1`. Keep the
   `maxLateralLag` clamp as a safety. (The old complaint "pulled back to
   the middle" came from the position spring; with heading steering the
   world turning shows the movement, exactly as in Sled Surfers.)
2. **Yaw: follow the direction of travel, late like a rope.**
   `travelDir = math.tan(heading) / metresPerLateral` (lateral units per metre),
   `_yaw = follow(_yaw, course.heading(t) + travelDir * cameraHeadingShare, ropeLag)`
   with `ropeLag = (cameraRopeMetres / metresPerSecond).clamp(0.12, 0.45)`.
   This makes the slope edges and the trees swing when the player carves.
   Clamp `travelDir * cameraHeadingShare` so the far end of the slope
   stays on screen (about +-0.15 units/m to start).
3. **No roll.** Remove the steering part of `_roll`; keep at most a tiny
   roll from the track's own bends (`maxRoll` 0.07 -> 0.02), or 0.
4. **Jumps in every stage.** Set `cameraFollowsJumps` true for all stages
   (`StageTheme`). The player first rises a little in the picture
   (`airHeadroom` 3 -> 1.2 m), then the camera rises with `heightLag 0.12`
   (Cinemachine Y damping 0.5 ~ time constant 0.11 s). Keep
   `maxHeightLag`. Note: this replaces the old rule "the camera does not
   follow jumps except in stage 3" from 2026-12-16; the user asked on
   2026-12-21 for the camera to follow like Sled Surfers. Ask the user to
   confirm on the phone.
5. **Speed zoom like Sled Surfers.** `_kick` from `fovKickFromKmh 20` to
   `fovKickFullKmh 120`, `fovKick 0.12 -> 0.30` (Sled Surfers goes up to
   ~0.40; 2D sprites look better a bit less). Smooth it with a 0.15 s
   follow (their 4-sample average). Add a booster kick: crystals and ramps
   add `boostFovKick = 0.10` that fades with the boost.
6. **Slow sway at speed.** Add a soft sway, not a shake: horizontal offset
   `sin(clock * 1.3) * 3 px + sin(clock * 0.7) * 2 px`, scaled by `_kick`.
   Keep the existing hit/landing shake.
7. **Slingshot to chase.** Already close (smoothstep over
   `pullBackSeconds 1.1`; Sled Surfers: EaseInOut 1.0 s). Set 1.0 and keep it.

New / changed camera values:

```dart
static const double cameraFollowShare = 1;     // was 0.5
static const double cameraSideLag = 0.04;      // replaces lateralLag 0.3
static const double cameraHeadingShare = 1;
static const double cameraRopeMetres = 11;     // = cameraDepth
static const double maxRoll = 0.02;            // was 0.07, steering roll removed
static const double heightLag = 0.12;          // was 0.09
static const double airHeadroom = 1.2;         // was 3
static const double fovKick = 0.30;            // was 0.12
static const double fovKickFromKmh = 20;       // was 60
static const double fovKickFullKmh = 120;      // was 110
static const double boostFovKick = 0.10;       // new
static const double pullBackSeconds = 1.0;     // was 1.1
```

---

## 4. Order of work

1. Floating stick input + stick picture (3.1). Keep the old `slide` path
   until step 2 works, then delete it.
2. Heading steering (3.2) with the looks.
3. Camera (3.3), one point at a time, checking rendered frames.
4. Tests (below), `flutter analyze && flutter test` clean.
5. Update `CLAUDE.md`: replace the "sled follows the finger" and
   "camera follows only half" rules with the new ones (stick, heading,
   centred camera, jumps followed in all stages) and say that
   `sled_control_reference.dart` is not from Sled Surfers.

## 5. Tests to write or change (`test/game_test.dart`)

- Stick: touch at x, move +range/2 -> value 0.5; past range -> 1; release -> 0.
  Higher steering setting -> same move gives a bigger value.
- Holding full right for 0.5 s at race speed: heading > 0.3 rad, lateral
  increased; at double speed the lateral change is bigger.
- Releasing: heading goes back to below 0.05 rad within ~2.5 s; lateral then
  stops changing.
- On ice the sideways speed reaches the heading's speed later than on snow.
- In the air the same input turns 15% as much.
- Hitting the bank turns the heading back inside and never leaves the limit.
- Camera: with steady steering the player's screen x stays within 3% of
  the screen width from the middle; `perspective.yaw` changes sign with the
  heading; FOV scale is smaller at 110 km/h than at 40 km/h.
- Career simulations still show the planned balance (first 2 to 4 runs
  lost). Adjust `maxHeadingFast` if needed, not the rival.

Remove the old "follows the finger" tests.

## 6. What to tell the user afterwards

Say clearly what was only tested with unit tests and rendered frames and
what needs a phone. The feel numbers in 3.2 and the zoom in 3.3 are
starting values; ask the user to try on the phone and say "turns too
slowly / too fast", "too heavy / too twitchy", "zoom too much", and change
only `maxTurnRate`, `turnSmoothTime`, `snowGrip`, `stickRange`, `fovKick`.

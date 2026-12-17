# Grow Surfers

A 2.5D portrait sled racing game built with Flutter and Flame. Skritch is
launched from a slingshot and races a faster rival. Every run pays coins, which
buy SLED, GROW and INCOME upgrades until the rival can be beaten. The rival
gets faster after each win.

## Run

```sh
flutter pub get
flutter run            # phone or emulator
flutter run -d chrome  # quick check in the browser, steer with the mouse
```

## Check

```sh
flutter analyze
flutter test
```

## Layout

| Path | Contents |
| --- | --- |
| `lib/game/` | `GrowSurfersGame` (race loop), `Perspective`, `TrackManager`, `GameTuning` |
| `lib/game/components/` | Player, bot, obstacles, collectibles, ramps, background |
| `lib/models/` | `EvolutionStage`, `PlayerProfile` (upgrades, costs, abilities), `RunStats`, `Mission` |
| `lib/services/` | Saved progression, and a stub for rewarded ads |
| `lib/ui/overlays/` | Home menu with upgrade cards, launch, HUD, pause and game-over screens |

## Art

All graphics are PNGs in `assets/images/`. To replace one, overwrite the file
and rebuild. [ART_GUIDE.md](ART_GUIDE.md) lists every file and how to draw it.

## How it works

- **Track space:** everything has a lateral position (-1 to 1) and a depth in
  metres from the player. `Perspective` turns these into a screen position and
  scale, and the screen Y sets the drawing order.
- **Jumps:** the component stays on the ground. Only the drawn body moves up.
- **State:** the game publishes a `RunStats` snapshot through a
  `ValueListenable`, and the overlays listen to it.
- **Tuning:** track, jump and launch values are in `GameTuning`. Upgrade costs,
  speeds and the rival are in `PlayerProfile`. Stages are in
  `EvolutionStage.all`.
- **App icon:** replace `assets/images/icons/icon.jpeg`, then run
  `dart run flutter_launcher_icons`.

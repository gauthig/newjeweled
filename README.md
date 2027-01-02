# Jewel Cascade

[![CI](https://github.com/gauthig/newjeweled/actions/workflows/ci.yml/badge.svg)](https://github.com/gauthig/newjeweled/actions/workflows/ci.yml)
[![Lint](https://github.com/gauthig/newjeweled/actions/workflows/lint.yml/badge.svg)](https://github.com/gauthig/newjeweled/actions/workflows/lint.yml)
[![Security](https://github.com/gauthig/newjeweled/actions/workflows/security.yml/badge.svg)](https://github.com/gauthig/newjeweled/actions/workflows/security.yml)
[![Release](https://img.shields.io/github/v/release/gauthig/newjeweled)](https://github.com/gauthig/newjeweled/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478cbf)

An offline match-3 puzzle game for Android, written in GDScript with Godot 4.8. The
layout targets the Samsung Galaxy Z Fold8: the closed cover screen (1248 x 1972) first,
with a two-column layout when unfolded.

No network permission, ads, telemetry or accounts.

## Features

- 8x8 board with swipe or tap-to-swap, cascades with rising score multipliers, and
  automatic reshuffle when no move is left
- Five modes, four special jewels and special-plus-special combos
- Hints on demand, and automatically after a pause in Classic and Zen
- Auto-save with a backup copy for recovery from a corrupted save
- Separate music and effects volume, haptics toggle, effects quality, reduced motion and
  optional colorblind labels

### Game modes

| Mode | Rules |
| --- | --- |
| Classic | Reach the score target to advance a level; no timer |
| Timed | Countdown per level; matches, cascades and specials add time |
| Zen | Endless play with no target or timer |
| Challenge | 35 levels with move limits and objectives, rated 1 to 3 stars |
| Blitz | 60 seconds, 1.25x score |

### Special jewels

| Jewel | Created by | Effect |
| --- | --- | --- |
| Flame | 4 in a line | Clears a 3x3 area |
| Lightning | L or T shape | Clears its row and column |
| Rainbow | 5 in a line | Swap with a jewel to clear every jewel of that color |
| Nova | 6 or more connected | Clears a 5x5 area plus its row and column |

Swapping two adjacent specials combines them, with no color match needed:

| Combo | Effect |
| --- | --- |
| Flame + Flame | 5x5 blast |
| Flame + Lightning, Lightning + Lightning | Three rows and three columns |
| Nova + Flame, Lightning or Nova | 5x5 blast plus a three-wide cross |
| Rainbow + Flame, Lightning or Nova | Turns every jewel of that color into that special and detonates them |
| Rainbow + Rainbow | Clears the board |

## Install

Download the signed `release.apk` (arm64) from the
[latest release](https://github.com/gauthig/newjeweled/releases/latest). The `debug.apk`
also runs on x86_64 emulators. See [INSTALL_ANDROID.md](INSTALL_ANDROID.md) for ADB and
file-manager installation.

- Package ID: `com.jewelcascade.game`
- Permissions: `android.permission.VIBRATE` only
- Release certificate SHA-256:
  `bf1460f28566fdd3035ab19d851896c38ef8405f41f7942648d99707f15e2588`

## Development

Open the folder in Godot 4.8, or run the game and both headless test suites from a shell
where `godot` points to the 4.8 executable:

```sh
godot --path .
godot --headless --path . --import --quit        # first run only
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tests/ui_smoke_test.gd
```

The first suite covers the game rules, saves and Challenge levels. The second boots the
UI, starts every mode and checks the closed and unfolded layout geometry.

### Project layout

| Path | Contents |
| --- | --- |
| `scripts/core/` | Board model, matching, scoring and levels, with no UI dependencies |
| `scripts/systems/` | Autoloads for saves, audio and haptics |
| `scripts/ui/` | Screens, board view, effects and responsive layout |
| `tests/` | Headless test suites |
| `tools/` | Android build script and asset generators |

`BoardModel.try_swap()` resolves a whole move and returns it as an ordered list of steps,
which `BoardView` replays as animation. Game rules are therefore testable without a UI.

## Documentation

- [INSTALL_ANDROID.md](INSTALL_ANDROID.md): installing on a device
- [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md): toolchain, signing and APK builds
- [DEVELOPMENT_NOTES.md](DEVELOPMENT_NOTES.md): architecture and design decisions
- [CHANGELOG.md](CHANGELOG.md): release history
- [CONTRIBUTING.md](CONTRIBUTING.md): workflow for changes
- [SECURITY.md](SECURITY.md): reporting vulnerabilities

## License

[MIT](LICENSE). Asset origins and the Godot Engine notice are in
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Samsung and Galaxy Z Fold are trademarks of Samsung Electronics. This project is not
affiliated with or endorsed by Samsung or Google.

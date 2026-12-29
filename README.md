# Calm Streets

Calm Streets is a small VISE script for GTA VI story mode. It aims to make ordinary street encounters and traffic a little less frustrating without removing the consequences of provoking people.

[Download latest release](https://github.com/mayxum/calm-street/releases/latest) | [Report a problem](https://github.com/mayxum/calm-street/issues)

> **Experimental:** Version 0.2.2 has passed the developer's simulated-street tests and the developer reports a successful gameplay session. Its gameplay effects, especially police and mission behavior, need further testing. Use only in offline single-player. Keep a backup of your saves and remove the script if you encounter unexpected behavior.

## What it does

- Calms eligible street pedestrians who become hostile without clear provocation; a small proportion retain their temper.
- Leaves normal retaliation in place when the player hits, threatens or otherwise provokes people.
- Makes ordinary drivers less aggressive.
- Attempts to redirect nearby officers toward an unprovoked attacker, only when the player is not wanted and no active case or witness is known.
- Suspends new gameplay changes while a mission or cutscene is detected, or if the mission state is unknown.
- No menus, hotkeys or on-screen overlays.

The script does **not** remove wanted levels or erase crimes. Experimental lane keeping is disabled by default because the GTA VI driving-style flags have not been sufficiently verified.

## Installation

1. Close GTA VI and its launcher.
2. Obtain `calm_streets.luau` from the [Releases page](https://github.com/mayxum/calm-street/releases).
3. Place it in the `scripts` folder of your VISE-enabled runtime, alongside your other VISE scripts. The intended environment is GTA VI build 1.0.2.1 with VISE 1.2.0. It has loaded in a Tequila session; behavior across runtime versions still needs validation.
4. Launch the game normally. The script loads automatically.

To uninstall, close the game and delete `calm_streets.luau` from the scripts folder. Restart to discard lingering changes to nearby NPC behavior.

## Settings

Edit the values near the top of `calm_streets.luau` with the game closed.

| Setting | Default | Description |
| --- | --- | --- |
| `PEOPLE` | true | Reduce unprovoked pedestrian hostility |
| `HOT_HEADS` | 10 | Approximate percentage exempt from calming |
| `DRIVERS` | true | Calm eligible ordinary drivers |
| `POLICE` | true | Redirect police in eligible confrontations |
| `KEEP_LANE` | false | Experimental driving-style override; not recommended for normal play |
| `FAST` | 18 | Speed in m/s for the experimental lane feature |

## Testing and limitations

The developer's simulated street suite reports 89 passing cases; VISE's strict validator reported zero errors or warnings. These tests do not verify actual native behavior or game compatibility. Two sessions on 0.2.1 (roughly 22 and 15 minutes) recorded no script errors, three and five drivers calmed, and no fight or police interventions. Population type 6 accounted for most nearby people. Version 0.2.2 includes population types 1 through 6 as eligible ambient NPCs, while types 7 and 8 remain excluded and mission/cutscene protection remains in place. The developer reports that 0.2.2 worked well in a gameplay session, but more testing is needed. Police may redirect or stop targeting the player without actually arresting an attacker, because the arrest native's behavior is unverified. The pause/resume event was observed on 0.2.1, but a full mission was not confirmed. Mission protection relies on the game's mission flag, which may not cover every random event or pre-mission interaction. Driver behavior changes applied before a mission remain until the driver despawns. Existing officer tasks may also persist.

Check lines beginning with `calm_streets:` in `vise.log` for activity counts, population types, scan timings and mission pause/resume messages. The first periodic report appears after roughly two minutes of active game time. If you report a problem, include the runtime and game versions, what happened, and relevant sanitized log lines.

## Development

The `tests` folder contains a simulated street, not the game. The minimal host is `tests/host.cpp`, built against Luau 0.751 (commit 658989e). Run it using a compatible host that accepts several Luau files in order (the provided shell runner expects `cygpath`):

```sh
sh tests/run.sh <luau-host>
```

## License and credits

Calm Streets is released under the [MIT License](LICENSE).

Parts of the nearby-pedestrian reader and native wrapper are adapted from Lively NPCs by mirrox1337, copyright 2026. The original [MIT license notice](LICENSE-lively-npcs.txt) is included.

Calm Streets is an unofficial fan project and is not affiliated with Rockstar Games or Take-Two. It contains no game files.

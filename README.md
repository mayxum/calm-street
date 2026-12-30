# Calm Streets

Calm Streets is a small VISE script for GTA VI story mode. It aims to make ordinary street encounters and traffic a little less frustrating without removing the consequences of provoking people.

[Download latest release](https://github.com/mayxum/calm-street/releases/latest) | [Report a problem](https://github.com/mayxum/calm-street/issues)

> **Experimental:** Version 0.2.4 has passed the developer's simulated-street tests and was tested for 62 minutes in-game without logged script errors. Its gameplay effects, especially police and mission behavior, need further testing. Use only in offline single-player. Keep a backup of your saves and remove the script if you encounter unexpected behavior.

## What it does

- Calms eligible street pedestrians who become hostile without clear provocation; a small proportion retain their temper.
- Tries to preserve normal retaliation when the player hits, threatens or otherwise provokes people, including detected vehicle collisions, car theft and recent wanted levels.
- Makes ordinary drivers less aggressive, leaving the car the player rides in alone.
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

The developer's simulated street suite reports 109 passing cases; VISE's strict validator returned zero errors or warnings. Simulated tests do not establish actual native behavior or compatibility in the game.

In a 62-minute Tequila session with version 0.2.4, the script logged:

- No script errors, 3,379 driver calming actions and one fight ended. No police interventions were recorded.
- 38 scans with a detected car hit, one recorded death location and 69% of applicable scans with no recent provocation detected.
- Three mission/cutscene pauses followed by resumption.
- Scan duration: 0.25 ms average, 1.29 ms maximum. These are script scan timings, not frame-rate measurements.

It is not yet established whether driver adjustments noticeably improve traffic, or whether police redirection or arrest tasks work in real gameplay. The safeguards are based on observed nearby entities and recent damage; they cannot identify every provocation, death or witness. Armed NPCs and ragdolling pedestrians are excluded from calming. Mission protection relies on the game's mission flag, which may not cover every random event or pre-mission interaction. Driver behavior changes applied before a mission remain until the driver despawns. Existing officer tasks may also persist.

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

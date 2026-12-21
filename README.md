# Open Fire

An open-source, self-hostable multiplayer movement shooter built on Godot 4.
Fast low-poly visuals, server-authoritative netcode, bots, and content that is
plain data you can edit.

Open Fire is an original game: its maps, weapons, characters, sounds and
interface are its own. See `CREDITS.md`.

Status: **0.1, first playable.** One game mode (team deathmatch), two maps,
five weapons, bots. Everything on screen is a placeholder built from boxes and
everything you hear is synthesized, on purpose: the first milestone is the
feel of movement and the netcode, not art.

## Play

You need [Godot 4.8](https://godotengine.org/download) or newer. On macOS:
`brew install --cask godot`.

```sh
tools/play.sh                         # straight into a match against bots
tools/play.sh --bots=16 --skill=0.8   # bigger match, harder bots (0 easy .. 1 hard)
tools/play.sh --menu                  # main menu
```

Quick play starts a private server in the background, fills it with bots and
joins it. That server shuts itself down when you leave.

On Windows, or without the scripts:

```sh
godot --path . --import               # once, after cloning
godot --path . -- --quickplay         # options go after the bare "--"
```

### Controls

| | |
| --- | --- |
| Move | W A S D |
| Sprint | Shift |
| Crouch | C or Ctrl. Crouch while sprinting to slide |
| Jump | Space. Hold it against a ledge to climb up |
| Fire / aim | Left / right mouse |
| Reload | R |
| Primary / sidearm | 1 / 2 |
| Scoreboard | Tab |
| Network stats | F3 |
| Fullscreen | F11 |
| Menu (loadout, sensitivity, FOV, volume) | Esc |

Pick your primary weapon in the Esc menu. It applies from your next spawn.

## Host a server

```sh
tools/server.sh                                   # 10-player match on UDP 27565
tools/server.sh --port=27565 --bots=12 --skill=0.6 --max-players=16
tools/server.sh --map=crossdock --score-limit=75 --round-time=900
```

Players join from the main menu with your address (`host` or `host:port`), or
with `tools/play.sh --connect=host:port`. Open or forward the UDP port.

| Option | Default | Meaning |
| --- | --- | --- |
| `--port` | 27565 | UDP port |
| `--bots` | 0 (10 in `server.sh`) | Bots fill the match up to this many players and make room as people join |
| `--skill` | 0.5 | Bot difficulty, 0 to 1 |
| `--max-players` | 16 | Up to 32 |
| `--map` | crossdock | `crossdock` or `range` |
| `--score-limit` | 50 | Team kills to win a round |
| `--round-time` | 600 | Seconds |
| `--stats` | off | Print tick time and traffic every 5 seconds |

The server is the same project run with `--headless`. It needs no GPU. On an
Apple M4 a full 32-player match of bots costs about 3.3 ms of one core per
tick (the budget at 60 ticks per second is 16.7 ms).

## Make it yours

- **Weapons** are `.tres` files in `content/weapons/`. Each one holds the
  numbers for damage, range, fire rate, spread, recoil, handling, the shape and
  colours of the model, and the character of its sound. Copy a file, change
  the numbers, and the weapon shows up in the game. The file name sets the
  order. Server and clients must have the same files.
- **Maps** are scripts in `content/maps/` that place boxes, ramps, spawns and
  hotspots (see `range.gd` for a short one). Register a new map in
  `shared/maps/map_db.gd`. The bot navigation mesh is baked from the map's
  collision when it loads, so there is nothing else to set up.
- **Movement feel** is the block of constants at the top of
  `shared/sim/player_motor.gd`.
- **Bots** are in `server/bot_brain.gd`. They produce the same input commands
  as a player, so they obey the same movement and weapon rules.
- **First-person animation** is procedural (springs, not keyframes) and lives
  in `client/player/viewmodel.gd`.

## Layout

```
shared/    simulation used by both sides: movement, weapons, hit boxes, protocol, maps
server/    game server, match rules, bots
client/    prediction, interpolation, input, view, effects, audio, interface
content/   weapons and maps
tests/     headless tests
tools/     run and test scripts
docs/      how the netcode works
```

## Tests

```sh
tools/test.sh          # unit tests, then hit registration at several latencies
tools/test.sh quick    # unit tests only
```

The hit-registration test runs a real server and a real client with simulated
lag, jitter and packet loss, and counts how many on-target shots the server
confirms. You can add the same network conditions to any server or client
with `--net-lag=75 --net-jitter=10 --net-loss=0.02` (lag is one way, in ms).

## Known limits in 0.1

- Snapshots are sent whole, not as deltas: about 28 bytes per player, 30 times
  a second (roughly 29 KB/s per client in a 32-player match).
- Recoil is applied on the client, so a modified client could remove it.
  Movement, fire rate, spread, ammo and damage are enforced by the server.
- The first-person weapon is drawn in the world, so it can poke into a wall
  you are pressed against.
- Bots do not climb onto container tops.
- Only tested on macOS (Apple silicon) so far. Windows, Linux and old GPUs are
  untested. The renderer is Godot's Compatibility (OpenGL 3.3 / ES 3) path,
  which is the one meant for old hardware.
- No server browser, accounts, text chat or anti-cheat beyond server authority.

## Licence

Code: MIT (`LICENSE`). Assets: CC BY-SA 4.0 (`CREDITS.md`).

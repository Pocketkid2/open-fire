# Open Fire

An open-source, self-hostable multiplayer movement shooter built on Godot 4.
Fast low-poly visuals, server-authoritative netcode, bots, and content that is
plain data you can edit.

Open Fire is an original game: its maps, weapons, characters and interface
are its own, and its recorded sounds come from freely licensed libraries. See
`CREDITS.md`.

Status: **0.17, first playable.** One game mode (team deathmatch), five maps,
nineteen guns with sights, barrels, grips and shells to fit, a knife, grenades, bots,
ledges and windows to vault, and glass that breaks.
Everything on screen is a placeholder built in code from simple shapes, on
purpose: the first milestone is the feel of movement and the netcode, not art.
Gunshots, blasts, breaking glass, weapon handling and footsteps are recordings;
the rest of the sound is synthesized.

| Map | `--map` | What it is | Size |
| --- | --- | --- | --- |
| Crossdock | `crossdock` | A freight yard: containers, a covered dock, an office floor. The default | 104 × 68 m |
| Ridgeline | `ridgeline` | Open country: a hamlet, a farm, a dry river and a ridge between two bases. Sized for 24 to 32 players | 280 × 190 m |
| Coldstore | `coldstore` | One big warehouse: racking, cold rooms, mezzanines, catwalks and a service tunnel | 130 × 90 m |
| Vespers | `vespers` | A cathedral with galleries, a tower room, a crypt, cloisters and back rooms | 120 × 77 m |
| Range | `range` | Flat test ground used by the automated tests | 90 × 60 m |

Quick play has a map picker on the main menu and a server takes `--map`. That
is only the first map: after each round the players' votes decide the next.

## Install

You need two things on every platform: **Git** (with Git LFS) to get the
project, and **Godot 4.8 or newer** (the standard build, not the .NET one) to
run it. There is nothing to compile. The same Godot program runs the game and
the dedicated server.

After installing, open a new terminal and check that both of these print a
version, and that Godot's is 4.8 or higher:

```sh
git --version
godot --version
```

### macOS

With [Homebrew](https://brew.sh):

```sh
brew install git git-lfs
brew install --cask godot
```

### Windows

**The easy way** is the installer script. It finds or asks for Godot, offers
to install Git and Godot with winget if they are missing, downloads the game,
and puts an **Open Fire** icon on the desktop. Open PowerShell and run:

```powershell
iwr https://raw.githubusercontent.com/Pocketkid2/open-fire/main/tools/windows/install.ps1 -UseBasicParsing -OutFile "$env:TEMP\openfire-install.ps1"
powershell -ExecutionPolicy Bypass -File "$env:TEMP\openfire-install.ps1"
```

If you have already cloned the project, double-click
`tools\windows\install.bat` instead.

Every time you double-click the desktop icon it fetches the latest version
from the repository and then starts the game. The installer asks how the game
should start, and for each setting you can give a fixed answer or choose
"ask me every time", in which case the icon asks before starting:

| Setting | Choices |
| --- | --- |
| What the icon does | A match against bots, join a server, main menu, or ask |
| Players in a bot match | 1 to 32, or ask |
| Bot skill | 0 (easy) to 1 (hard), or ask |
| Server address | `host` or `host:port`, or ask |
| Player name | A name, the one saved in the game, or ask |
| Window | Windowed, fullscreen, or ask |
| Extra game options | Anything from the option tables below, e.g. `--net-lag=40` |

Run the installer again to change the answers. They are kept in
`%LOCALAPPDATA%\OpenFire\launcher.json`. To remove everything, delete the
desktop icon and the `%LOCALAPPDATA%\OpenFire` folder.

**By hand**, with winget (built into Windows 10 and 11):

```
winget install --id Git.Git -e
winget install --id GodotEngine.GodotEngine -e
```

Git for Windows includes Git LFS. Close and reopen the terminal afterwards so
the `git` and `godot` commands are found. If `godot` is still not recognised
(on some systems winget cannot create that short name), use the installer
script above, which looks in winget's folder itself, or the full path to the
Godot `.exe`.

If you use [Scoop](https://scoop.sh) instead:
`scoop install git`, `scoop bucket add extras`, `scoop install godot`.

### Linux

Install Git and the download tools from your distribution:

```sh
sudo apt install git git-lfs curl unzip        # Debian, Ubuntu, Mint
sudo dnf install git git-lfs curl unzip        # Fedora
sudo pacman -S git git-lfs curl unzip          # Arch
```

Then take Godot from the official release, because distribution and Flatpak
packages are often a version behind:

```sh
curl -LO https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip
unzip Godot_v4.8-stable_linux.x86_64.zip
mkdir -p ~/.local/bin
mv Godot_v4.8-stable_linux.x86_64 ~/.local/bin/godot
```

On a 64-bit ARM machine use `linux.arm64` in place of `linux.x86_64` in all
three lines. If `godot --version` is not found afterwards, `~/.local/bin` is
not on your `PATH`: log out and back in, or add
`export PATH="$HOME/.local/bin:$PATH"` to your shell profile.

A server with no desktop needs nothing more than this. To play, the machine
needs working graphics drivers with OpenGL 3.3 or newer.

### Get the project

```sh
git lfs install
git clone https://github.com/Pocketkid2/open-fire.git
cd open-fire
```

If Godot is installed somewhere that is not on your `PATH`, the scripts below
accept its location: `GODOT=/path/to/godot tools/play.sh`.

## Play

On macOS and Linux:

```sh
tools/play.sh                         # straight into a match against bots
tools/play.sh --bots=16 --skill=0.8   # bigger match, harder bots (0 easy .. 1 hard)
tools/play.sh --menu                  # main menu
```

On Windows, use the desktop icon from the installer, or run Godot directly
from the project folder. Game options go after a bare `--`:

```
godot --path . --import
godot --path . -- --quickplay
godot --path . -- --quickplay --bots=16 --skill=0.8
godot --path .
```

The first line is needed once after cloning, and again after pulling changes
that add scripts. The last line opens the main menu.

Quick play starts a private server in the background, fills it with bots and
joins it. That server shuts itself down when you leave.

Choose weapons on the right of the main menu or in the Esc menu during a
match, or on the command line:

```
tools/play.sh --primary="Wasp SMG" --sidearm="Ridgeback Revolver" --attach="Reflex Sight,Suppressor"
```

**Teams.** Pick a side next to your name on the main menu (or `--team=orange`,
`--team=blue`), or leave it on "Any team" to go where a player is needed. You
can change sides during a match in the Esc menu. Both work as long as there is
a bot on the side you want: it trades places with you, so the teams stay as
even as they were. With only people on that side you can still move to it if
it is the smaller one. Changing sides takes you out of the field for as long
as a death does, without counting as one, and you can do it once every ten
seconds.

### Bullets

Bullets are not instant. Each one leaves the barrel at its weapon's speed and
falls on the way, so a far target needs a little lead if it is moving and a
little height. How much depends on the gun:

| Weapon | Speed (m/s) | Time to 50 m | Drop at 25 m | 50 m | 100 m |
| --- | --- | --- | --- | --- | --- |
| Condor Heavy Rifle | 1000 | 50 ms | 1 cm | 4 cm | 14 cm |
| Goshawk Bolt Rifle | 940 | 53 ms | 1 cm | 5 cm | 16 cm |
| Harrier Sniper Rifle | 880 | 57 ms | 2 cm | 5 cm | 18 cm |
| Longreach DMR | 840 | 60 ms | 2 cm | 6 cm | 20 cm |
| Merlin Scout Rifle | 800 | 63 ms | 2 cm | 6 cm | 22 cm |
| Heron Battle Rifle | 720 | 69 ms | 2 cm | 7 cm | 26 cm |
| Badger LMG | 680 | 74 ms | 2 cm | 8 cm | 29 cm |
| Shrike Burst Rifle | 660 | 76 ms | 3 cm | 9 cm | 31 cm |
| Kestrel Carbine | 640 | 78 ms | 3 cm | 9 cm | 33 cm |
| Wasp SMG | 430 | 116 ms | 5 cm | 19 cm | 71 cm |
| Cicada SMG | 420 | 119 ms | 6 cm | 20 cm | 74 cm |
| Ridgeback Revolver | 410 | 122 ms | 6 cm | 21 cm | 78 cm |
| Locust LMG | 390 | 128 ms | 6 cm | 23 cm | 86 cm |
| Pocket Nine | 370 | 135 ms | 7 cm | 25 cm | 95 cm |
| Gnat Machine Pistol | 350 | 143 ms | 8 cm | 28 cm | 106 cm |
| Briar Double Barrel | 340 | 147 ms | 8 cm | 29 cm | 112 cm |
| Bramble Shotgun | 320 | 156 ms | 9 cm | 33 cm | 126 cm |
| Gorse Auto Shotgun | 310 | 161 ms | 10 cm | 35 cm | 134 cm |
| Nettle Pocket Shotgun | 300 | 167 ms | 10 cm | 37 cm | 143 cm |

A long barrel adds 12% to the speed and a suppressor takes 10% off. The
loadout screen shows each weapon's speed with the attachments you picked.
Bullets fall two and a half times as fast as real ones (24.5 m/s²): at real
gravity the carbine drops 13 cm in 100 m, about the longest shot any map but
Ridgeline has, and nobody would ever need to aim high. Both numbers are per weapon
(`muzzle_velocity`, `bullet_gravity`), see [Make it yours](#make-it-yours).

### Penetration

Bullets go through people, not through walls: whatever is solid stops them,
until there are materials to say how well. (`Projectile.through_walls` turns it
on as it was, by thickness alone.) Going through somebody slows a bullet
down, and its damage falls with its speed. What is left of it after one player
hit in the middle of the chest:

| Weapon | Left |
| --- | --- |
| Condor Heavy Rifle | 74% |
| Goshawk Bolt Rifle | 62% |
| Harrier Sniper Rifle | 58% |
| Longreach DMR | 54% |
| Heron Battle Rifle | 48% |
| Merlin Scout Rifle | 44% |
| Badger LMG | 41% |
| Shrike Burst Rifle | 33% |
| Kestrel Carbine | 31% |

Everything else stops there, unless it hits off centre, where there is less of
them in the way. Birdshot always stops. One bullet can hit several people, each
of them once.

### Sights

| Sight | Zoom | Fits | |
| --- | --- | --- | --- |
| Ring Sight | none | Anything with a stock | A ring over a thin post, the quickest to bring up |
| Reflex Sight | none | Every gun | |
| Micro Dot | none | Every gun | Small and light: it slows nothing down |
| Tube Sight | a little | Anything with a stock | Steadier, 8% slower to bring up |
| Holo Sight | a little | Anything with a stock | The widest window |
| Prism Sight | 2x | Anything with a stock | Cross-lines as well as a dot |
| Ranger Scope | 3x | Assault, marksman and sniper rifles, machine guns | |
| Field Scope | 4x | The same | |
| Long Scope | 6x | Marksman and sniper rifles | |
| Summit Scope | 10x | Sniper rifles | |
| Ladder Scope | 10x | Sniper rifles | Lines for the drop at 100, 200, 300 and 400 m |

The more a sight magnifies, the longer it takes to bring up and the wider the
gun shoots from the hip.

The four lines in the Ladder Scope show where a bullet doing 1000 m/s has
dropped to at 100, 200, 300 and 400 m; the widest is 100 m. Put the line for
the distance on the target. They are right for the Condor with a plain barrel.
The other sniper rifles shoot slower, so on them each line is the mark for a
shorter distance:

| Rifle | 1st line | 2nd | 3rd | 4th |
| --- | --- | --- | --- | --- |
| Condor Heavy Rifle | 100 m | 200 m | 300 m | 400 m |
| Goshawk Bolt Rifle | 87 m | 176 m | 264 m | 353 m |
| Harrier Sniper Rifle | 76 m | 153 m | 231 m | 308 m |
| Merlin Scout Rifle | 61 m | 125 m | 189 m | 253 m |

### Shotguns and shells

| Shotgun | Works by | Rounds | Buckshot | Birdshot | Slug |
| --- | --- | --- | --- | --- | --- |
| Bramble Shotgun | Pump, loaded shell by shell | 6 | 10 × 18 | 20 × 10 | 117 |
| Briar Double Barrel | A lever breaks it open for two new shells | 2 | 12 × 16 | 24 × 9 | 125 |
| Gorse Auto Shotgun | Self-loading, one shell per pull, box magazine | 8 | 9 × 12 | 18 × 7 | 70 |
| Nettle Pocket Shotgun (sidearm) | Two short barrels, breaks open | 2 | 9 × 21 | 18 × 12 | 123 |

The numbers are pellets × damage up close; a player has 100 health. Every
shotgun takes all three kinds of shell, picked in the Ammo row of the loadout
screen:

- **Buckshot** is what they come with.
- **Birdshot** has twice the pellets at about half the damage each. It spreads
  a third wider, kicks less and has lost its punch at 70% of the distance.
  It stops at the first thing it hits.
- **Slugs** are one heavy projectile instead of a pattern: 40% faster, almost
  dead straight with the sights up, over twice the range and hard on the
  shoulder. A headshot counts for more than with pellets.

Pellets crowd towards the middle of the pattern: a fifth of them land in the
inner fifth of the cone, so most shells put at least one close to where you
aim. Where the others go, out to the edge, is chance.

Shells picked up from other shotguns become the kind you carry.

### Controls

| | |
| --- | --- |
| Move | W A S D |
| Sprint | Shift, in any direction |
| Crouch | C or Ctrl. Crouch while sprinting to slide |
| Jump | Space |
| Spawn | Space, on joining and after a death, or the button in the Esc menu |
| Vault | Space, moving towards anything up to 1.5 m high: a low wall, a window sill, a crate. Thin things you go over without losing your pace, deep ones you end up standing on. A small arrow over the crosshair shows when you are close enough |
| Climb | Hold Space in the air against a ledge up to 2 m above your feet |
| Fire / aim | Left / right mouse |
| Reload | R. With a round still in the chamber, a reload leaves you one over the magazine size |
| Primary / sidearm / knife | 1 / 2 / 3 |
| Grenade | G. Two per life; it goes off 2.6 seconds after it leaves your hand |
| Ammo | Walk over a fallen player or their gun. You get the rounds that fit the guns you carry, no key needed |
| Swap gun | E, standing by a gun on the ground: it trades places with the one in your hands, each with its own rounds. The gun lies there for 30 seconds |
| Scoreboard | Tab |
| Stats bar | F3 |
| Fullscreen | F11 |
| Menu (team, map vote, loadout, sensitivity, FOV, view bob, volume, auto-respawn, stats bar) | Esc |

Pick your primary, your sidearm and what is fitted to each (sight, barrel,
grip) in the Esc menu. It applies from your next spawn. The knife is faster
on your feet than any gun and does more than double damage from behind.
Grenades hurt you as much as the enemy, never your own team, and unlike a
bullet a blast does not get through walls. Bots carry them but do not throw them.

**Points.** Besides the team score, every player has their own. A kill is
worth 100. If you hurt someone and another player finishes them, you get an
assist worth the health you took (10 to 80), as long as they had not healed
it back. Each award shows under the crosshair with the name of who it was
for, and in small print what it added to your team's score. For a kill with a
gun it also says how far the bullet flew. The list in the top right corner has
that and the gun, and so has the card you see of whoever got you. The scoreboard (Tab) lists players by points.

Some kills are worth more, on top of the 100:

| Bonus | For | Points |
| --- | --- | --- |
| Longshot | A bullet that flew 75 m or more | 25 |
| | 100 m | 50 |
| | 125 m | 75 |
| | 150 m | 100 |
| Snipe | 200 m or more, instead of the longshot | 200 |
| Headshot | The last hit was to the head | 50 |
| Melee | The knife, wherever it lands | 50 |
| Collateral | Each kill after the first with the same shot | 100 |

Ridgeline is the only map with clear shots much beyond 115 m, so the longer
ones are made there. A headshot adds to a longshot or a snipe. For a collateral
the bullet has to go through one player and kill another, or the pellets of
one shell have to kill two; a grenade does not count. Only the player's own
points go up: the team still gets one for each kill.

**The next map** is put to a vote in the Esc menu, all through the round and
while the scoreboard is up after it. Press a map to vote for it, another to
change your mind, or the same one again to take the vote back. The most votes
win, and the map you are on can win again. A tie is settled at random between
the maps that tied, and so is a vote nobody took part in, between all of them.
Bots have no vote. With nobody but bots on the server, it stays on its map. The
Range is never on the list.

**Coming back.** After a death you wait five seconds, then come back when you
say so: press Space, or Spawn in the Esc menu, where Resume was. Either can be
pressed before the wait is over. Until then you watch whoever got you. If the
five seconds run out and you have said nothing, you are back in the menu, where
you can take as long as you like to change your loadout. To come back by
yourself as soon as the five seconds are up, turn on **Auto-respawn** in either
menu; it is off to begin with.

Joining a match, on a server or your own, opens the same menu: pick a side, your
guns and a vote for the next map, then press Spawn or Space. With auto-respawn
on you go straight in. The start of a round puts everyone in who has been in
before.

**Windows** have glass in them. A bullet, a thrown grenade, a blast close by
or somebody going through one breaks it. Glass stops nothing: the bullet that
breaks it goes on a tenth slower and hits as hard as ever, and bots see through
it. Broken windows are put back when the next round starts.

**The stats bar** (F3, or the button in either menu; it stays the way you left
it) runs along the top of the window. Values turn orange, then red, when they
are likely to be felt.

| | |
| --- | --- |
| FPS, 1% low | Frames a second, and the same over the slowest hundredth of the last five seconds |
| Frame, Worst | Time from one frame to the next, and the longest in the last five seconds |
| CPU, Physics | Work the main thread does for one frame, without waiting for the screen; the part of that spent on simulation ticks |
| GPU | Work the graphics card does for one frame. Not every driver can say: on a Mac it is always `n/a` |
| Ping, Jitter | Round trip to the server, and how far it is from that on average |
| Loss | Share of the server's updates in the last five seconds that never came or came too late |
| In, Out, Updates | Traffic, and updates from the server a second (30 is right) |
| Corrections | Times the server put you somewhere other than where your game had you |
| Draws, Triangles, RAM, VRAM | What is drawn in a frame, and the memory the engine itself has in use |

**Names.** Teammates have their name over their head, through walls as well.
Beyond about 25 m, where it would be too small to read, it is a white dot.
Aiming brings names back from further away.

## Host a server

```sh
tools/server.sh                                   # 10-player match on UDP 27565
tools/server.sh --port=27565 --bots=12 --skill=0.6 --max-players=16
tools/server.sh --map=crossdock --score-limit=75 --round-time=900
tools/server.sh --help                            # every option and its default
```

On Windows the same server is:

```
godot_console --headless --path . -- --server --stats --bots=10
godot_console --headless --path . -- --server --help
```

(`godot_console` is the winget name for the build that prints to the terminal.
With Scoop, plain `godot` already does.)

Players join from the main menu with your address (`host` or `host:port`), or
with `tools/play.sh --connect=host:port` (Windows:
`godot --path . -- --connect=host:port`). Open or forward the UDP port.

**Everyone must run the same build as the server.** The server prints its
build id when it starts (`0.17.5-5b0216de`: the version, then a fingerprint of
the game's scripts, weapons and maps) and the main menu shows yours under the
title. A client with a different one is turned away with a message naming
both. The fix is the same on both machines: `git pull`, then
`godot --headless --path . --import`. Editing a weapon or a map changes the
id too, so a modified server needs clients with the same modified files.
`godot --headless --path . -- --build-id` prints the id without starting
anything.

| Option | Default | Meaning |
| --- | --- | --- |
| `--port` | 27565 | UDP port |
| `--bots` | 0 (10 in `server.sh`) | Bots fill the match up to this many players and make room as people join |
| `--skill` | 0.5 | Bot difficulty, 0 to 1 |
| `--max-players` | 16 | Up to 32 |
| `--map` | crossdock | The first map; players vote on the next. `crossdock`, `ridgeline`, `coldstore`, `vespers` or `range` |
| `--score-limit` | 50 | Team kills to win a round |
| `--round-time` | 600 | Seconds |
| `--stats` | off | Print tick time and traffic every 5 seconds |

The server is the same project run with `--headless`. It needs no GPU. On an
Apple M4 a full 32-player match of bots has measured between 3 and 7 ms of one
core per tick on different days (the budget at 60 ticks per second is 16.7 ms).

## Make it yours

- **Weapons** are `.tres` files in `content/weapons/`. Each one holds the
  numbers for damage, range, fire rate, bullet speed and drop, penetration, spread, recoil, handling, the shape and
  colours of the model (what kind of stock, fore-end, receiver and magazine it
  has; the magazine also decides how it is reloaded), and which sounds it uses. Copy a file, change the
  numbers, and the weapon shows up in the game. The file name sets the order.
  A weapon with `burst = 3` and `automatic = false` fires three rounds for
  each pull of the trigger at its `rpm`, then waits `burst_delay` seconds
  before it will fire again (the Shrike Burst Rifle is the one that ships).
  Server and clients must have the same files (the build id checks this).
- **Attachments** are `.tres` files in `content/attachments/`: a slot (sight,
  barrel, grip or ammo), what it adds to or takes from the weapon's numbers, and
  which weapon classes it fits, with room for fifteen in each slot. A shotgun's barrel slot also takes three
  chokes: a half choke (a quarter less spread) and a full choke (half the
  spread), which both handle slower and kick harder, and a duckbill, which
  flattens the pattern to half the height and half again the width.
  Ammunition is an attachment too: `pellets` multiplies how many a shell
  holds (0 makes it one solid slug), and `shell_near` and `shell_far` scale
  the damage of the whole shell, which the pellets share.
  `penetration` multiplies how deep they go.
- **Sounds** are files in `assets/audio/sfx/`, named after the sound they
  replace (`mag_in.wav`, or `shot_carbine_1.wav`, `shot_carbine_2.wav` for
  several takes; a weapon picks its shots with `sound_set`). Anything without
  a file is synthesized by `client/audio/sfx.gd`. `tools/make_sfx.py` is how
  the recordings that ship were cut from their source libraries. Under every
  recorded gunshot the game plays a short synthesized low thump (the
  recordings have little below 90 Hz); `PUNCH_DB_LIGHT` and `PUNCH_DB_HEAVY`
  in `sfx.gd` set how loud it is, and a weapon's `sound_body` picks between
  them. A grenade far off plays `explosion_far` in place of `explosion`, fading
  from one to the other between `BLAST_NEAR` and `BLAST_FAR` metres.
  To try sounds without touching the project, start the game with
  `--sounds=/path/to/folder` (after the bare `--`, or straight after
  `tools/play.sh`): `.wav`, `.ogg` and `.mp3` files in it, named the same way,
  are used instead of the game's own. Only you hear them, so you can still join
  anyone running the same build.
- **Maps** are scripts in `content/maps/` that place boxes, ramps, stairs, spawns,
  windows and hotspots (see `range.gd` for a short one). Ledges need no
  marking: the game feels for them with the player's own outline, so anything
  low enough can be vaulted or climbed. Register a new map in
  `shared/maps/map_db.gd`, with a title for the menu's map picker. That also
  puts it on the list players vote from, unless you add it to `NOT_VOTED`. The unit
  tests then check its navmesh, spawns and routes. The bot navigation mesh is baked from the map's
  collision when it loads, so there is nothing else to set up. Bullets stop
  at anything solid.
- **Movement feel** is the block of constants at the top of
  `shared/sim/player_motor.gd`.
- **Bots** are in `server/bot_brain.gd`. They produce the same input commands
  as a player, so they obey the same movement and weapon rules. How they
  work the trigger depends on the weapon's class (`fire_style()`): an
  assault rifle is held down, an SMG fires bursts of three to six rounds, a
  marksman rifle, shotgun or pistol fires single shots (one pull for each
  burst of a burst-fire rifle), a sniper rifle
  stops, holds the sights on you for one to two seconds (it starts over when you
  get out of sight) and takes one careful shot with a long wait before the
  next, and other automatics fire long bursts up close and short ones far
  off. Every shot knocks a bot's aim up a little, so long bursts climb off
  distant targets. A bot with a shotgun holds its fire and runs in until
  the target is close enough for the pattern to land (`engage_range()`):
  about 10 m with a bare barrel or any ordinary muzzle, 12 m with a
  duckbill, 13 m with a half choke and 20 m with a full choke for the pump
  shotgun, less with birdshot. With slugs it shoots from as far as they carry.
- **First-person animation** is procedural (springs, not keyframes) and lives
  in `client/player/viewmodel.gd`. Reloads are the exception: one short list
  of keyframes for each kind of magazine, in `client/player/reload_motion.gd`,
  used for your own hands and for the other players.

## Layout

```
shared/    simulation used by both sides: movement, weapons, hit boxes, protocol, maps
server/    game server, match rules, bots
client/    prediction, interpolation, input, view, effects, audio, interface
content/   weapons, attachments and maps
assets/    recorded sounds
tests/     headless tests and tools that render or measure things
tools/     run and test scripts; tools/windows/ has the Windows installer and launcher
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

Other checks, each run from the project folder:

```sh
godot --path . -- --quickplay --selftest-input              # keys and mouse through the real input path
godot --path . -- --quickplay --autopilot --duration=60 --hitch-log   # a match that plays itself, listing slow frames
godot --headless --fixed-fps 15 --path . --script tests/ragdoll_bench.gd   # what fallen bodies cost the physics
godot --headless --path . --script tests/sound_dump.gd -- --sound-dump=/tmp/sounds   # synthesized sounds as .wav
godot --path . --resolution 1920x1080 --script tests/visual_gallery.gd -- --out=/tmp/gallery.png   # also --guns, --held, --reloads, --characters, --glass, --ragdoll
```

## Known limits in 0.17

- Snapshots are sent whole, not as deltas: about 28 bytes per player, 30 times
  a second (roughly 29 KB/s per client in a 32-player match).
- Recoil is applied on the client, so a modified client could remove it.
  Movement, fire rate, spread, ammo and damage are enforced by the server.
- The first-person weapon is drawn in the world, so it can poke into a wall
  you are pressed against.
- Bots do not vault or climb, do not swap guns and do not throw grenades. They do pick up ammunition they walk over.
- Ridgeline, Coldstore and Vespers are new and have only been played by
  bots and test scripts, so their sightlines and balance are untested by
  people. Ridgeline is slow with fewer than about 24 players.
- Grenades cannot be held to shorten the fuse, and there is no quick-knife
  key: the knife is a weapon you switch to.
- Fallen bodies and dropped weapons are drawn by each client on its own, so
  two players see a body land in slightly different poses, and the gun may
  come to rest a step or two from the spot the server uses for picking it
  up. The ammunition and the gun itself are kept by the server.
- Sound files are stored with Git LFS. Without `git lfs` (or from GitHub's
  "Download ZIP") the game still runs and synthesizes the missing sounds.
- Only tested on macOS (Apple silicon) so far. Windows, Linux and old GPUs are
  untested. The renderer is Godot's Compatibility (OpenGL 3.3 / ES 3) path,
  which is the one meant for old hardware.
- No server browser, accounts, text chat or anti-cheat beyond server authority.

## Licence

Code: MIT (`LICENSE`). Assets: CC BY-SA 4.0 (`CREDITS.md`).

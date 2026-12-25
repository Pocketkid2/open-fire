<img src="assets/logo/start.png" alt="Open Fire" width="640">

# Open Fire

An open-source, self-hostable multiplayer movement shooter built on Godot 4:
fast low-poly visuals, server-authoritative netcode, and bots.

Open Fire is an original game: its maps, weapons, characters and interface
are its own, and its recorded sounds come from freely licensed libraries
(`CREDITS.md`). The art is built in code from simple shapes.

Status: **0.57, first playable.** Three modes on ten maps, with 25 guns
and their attachments, six melee weapons, eight kinds of grenade, bots, ledges and
windows to vault, walls to shoot through, and glass that breaks.

| Map | `--map` | What it is | Size |
| --- | --- | --- | --- |
| Coldstore | `coldstore` | A frozen-goods park in deep snow: one vast warehouse, a rail yard, docks and service tunnels | 320 × 260 m |
| Crossdock | `crossdock` | A rail and road terminal: wagons, container stacks under cranes, a long loading dock | 320 × 256 m |
| Deepwell | `deepwell` | Desert: dunes, cliffs and a dry river, a walled pumping station, compounds, water towers and wells, trenches and tunnels | 320 × 260 m |
| Drydock | `drydock` | A shipyard: a car ferry in an empty dock, workshops, a slipway and jetties | 320 × 256 m |
| Flyover | `flyover` | Two freeways, one over the other, with a market, an arcade, a car park and drains below | 320 × 256 m |
| Highsteel | `highsteel` | A tower going up in a deep pit: open floors, scaffolds, two cranes and a pipe tunnel | 320 × 260 m |
| Hothouse | `hothouse` | A botanical garden: a palm house full of panes to break, a lake, a hedge maze and tunnels | 320 × 256 m |
| Ridgeline | `ridgeline` | Hill country: a castle on a ridge with a rail tunnel under it, a hamlet, a farm and a quarry | 344 × 280 m |
| Terminus | `terminus` | A great station at dusk: the hall, the platforms below, shops and the streets around it | 320 × 250 m |
| Vespers | `vespers` | A cathedral on a hill, with its crypt and cloisters, and the walled town around it | 320 × 251 m |

They are made for 16 to 32 players. `--map=range` opens one more, a firing range with
every material in every thickness.

## Play

Download the game for your system, unpack it and start it. It gets every later
version by itself.

| | |
| --- | --- |
| **Windows** | [OpenFire-windows.zip](https://github.com/Pocketkid2/open-fire/releases/latest/download/OpenFire-windows.zip) |
| **Mac** | [OpenFire-mac.zip](https://github.com/Pocketkid2/open-fire/releases/latest/download/OpenFire-mac.zip) |
| **Linux** | [OpenFire-linux.tar.gz](https://github.com/Pocketkid2/open-fire/releases/latest/download/OpenFire-linux.tar.gz), or [for ARM](https://github.com/Pocketkid2/open-fire/releases/latest/download/OpenFire-linux-arm64.tar.gz) |

The first start needs a click more, because the game is not signed:

- **Windows** may say that it protected your PC. Click **More info**, then **Run anyway**.
- **Mac** says that it could not check the app. Click **Done**, open **System
  Settings > Privacy & Security**, scroll down and click **Open Anyway**.

To play with others, type the address of their server under **Join a server**. If it
has another version, the game gets that one and joins again.

Every round starts at a random hour, and a day goes by in 20 minutes. With
`--no-day-cycle` each map stays at its own time of day.

On an old machine, start with the **Low** preset on the **Graphics** page of
either menu: it turns the shadows off and draws at a lower resolution. **Ultra**
adds ambient occlusion and smoother edges. Everything there applies at once.

### Controls

| | |
| --- | --- |
| Move / sprint | W A S D / Shift, in any direction |
| Crouch | Hold C or Ctrl. While sprinting, it slides |
| Prone | Z, to lie down and to get up. Slow, but steadier: less spread and less kick. Your legs need room behind you |
| Jump | Space |
| Vault | Space, moving towards anything up to 1.5 m high, windows included. An arrow over the crosshair shows when you are close enough |
| Climb | Hold Space in the air against a ledge up to 2 m above your feet |
| Ladder | Walk into it to go up, back to come down, with Shift to go faster. Jump pushes off, crouch lets go. You can shoot from it |
| Fire / aim | Left / right mouse |
| Reload | R. A round left in the chamber is kept. A gun loaded shell by shell fires what is in it when you pull the trigger |
| Primary / sidearm / melee / grenade | 1 / 2 / 3 / 4, or the scroll wheel for the two guns (the **Controls** page can add the others) |
| Under the barrel | X, over to the grenade launcher or shotgun fitted there and back |
| Quick melee | F, without putting your gun away |
| Spot | Q. Enemies in view near the crosshair, once every 1.25 seconds |
| Grenade | Hold G, or the left mouse button with one in hand (4): the pin comes out. Let go to throw. The fuse runs from the pin on, in your hand too |
| Swap gun | E, by a gun on the ground. They lie there for 30 seconds |
| Ammo | Walk over a fallen player or their gun |
| Spawn | Space, or the button in the menu |
| Scoreboard / stats bar / fullscreen | Tab / F3 / F11 |
| Menu | Esc: team, vote for the next round, loadout and options. The **Controls** page chooses between holding crouch and prone and pressing them once |

### The match

| Mode | `--mode` | What scores for the team | Won at |
| --- | --- | --- | --- |
| Deathmatch | `deathmatch` | Every kill | 50 |
| Point | `point` | Holding A, B and C, three places drawn afresh each round: 1 every 2 seconds for each | 300 |
| Hill | `hill` | Holding H, a larger place in the middle of the map, on one of its levels: 1 a second | 200 |

A flare burns in the middle of each place and a fence of light runs round it, in
the colour of the team that has it. Stand inside to take it: 5 seconds for a
point and 6 for the hill, less with two or three of you, and as long again first
if the enemy has it. While both teams are inside it does not move, or score.

- **Teams.** Pick a side in either menu, or go where a player is needed. During
  a match you can change to a side that has a bot to trade places with, or
  fewer people, once every ten seconds.
- **Spawning.** After a death you wait five seconds, then come back when you
  press Space. **Auto-respawn**, on the Game page, does it for you. A new loadout
  applies from the next spawn.
- **The next round** is voted on all through this one, on the **Next round** page
  of the Esc menu: the mode and the map, each on its own. A tie is settled at
  random, and bots have no vote.
- **Spotting** an enemy marks them in red for your whole team, through walls
  too, until 5 seconds after the last of you had them in view. The line under
  the mark shows the time it has left. They are told. Bots never spot anyone.
- **Windows** break when shot, blasted or gone through, and are put back for
  the next round. The bullet that breaks one goes on a tenth slower.
- **Grenades** do to you what they do to the enemy, but nothing to your team, and
  nothing through walls. Shot with the pin out, or halfway out, you drop it live.

A kill is 100 points for you. An assist is worth the
health you took, and an enemy you spotted 10 when somebody else kills them, but
not when they fall or blow themselves up. On top of a kill's 100:

| Bonus | For | Points |
| --- | --- | --- |
| Longshot | A bullet that flew 75 / 100 / 125 / 150 m | 25 / 50 / 75 / 100 |
| Snipe | 200 m or more, instead of the longshot | 200 |
| Headshot | The last hit was to the head | 50 |
| Melee | Any melee weapon, wherever it lands | 50 |
| Collateral | Each kill after the first with the same shot | 100 |
| Defending | From inside a place your team has, a kill within 20 m of its middle. From anywhere, a kill on somebody inside it | 50 |

Taking a point is worth 300 and the hill 500, shared by everyone on your team
who is inside at that moment, but never less than 50 each. Staying in a place
your team has pays you 10 after 5 seconds, and then ever faster: after a minute
it is 10 every 2 seconds. Leave for more than 3 seconds, or die, and that starts
over. It waits while an enemy is inside too.

### Guns

The Loadout page lists them by kind, each labelled with how it fires: AUTO,
BURST, SEMI, BOLT or PUMP. Click one for its numbers, what you see when you aim
with it, and where its shots land on somebody 10 m away, from the hip and aimed.
That changes with the attachments; a grey ring shows the gun without them.

Bullets take time to arrive and fall on the way. They go through walls as far as
their momentum (weight times speed) lasts, losing speed and damage. Glass costs them
next to nothing, wood and carpet some, concrete and metal the most, and more of it the
thicker it is. People are between wood and concrete: only the Condor's bullet goes on
through somebody hit in the chest. Slugs are wide, so everything stops them sooner.
[docs/WALLBANG.md](docs/WALLBANG.md) has all the numbers and how to change them; on
the Range a panel tells you what each shot went through.

| Weapon | Speed | Time to 50 m | Drop at 50 m | At 100 m |
| --- | --- | --- | --- | --- |
| Condor Heavy Rifle | 1000 m/s | 50 ms | 4 cm | 14 cm |
| Goshawk Bolt Rifle | 940 m/s | 53 ms | 5 cm | 16 cm |
| Harrier Sniper Rifle | 880 m/s | 57 ms | 5 cm | 18 cm |
| Longreach DMR | 840 m/s | 60 ms | 6 cm | 20 cm |
| Merlin Scout Rifle | 800 m/s | 63 ms | 6 cm | 22 cm |
| Kite Rifle | 740 m/s | 68 ms | 7 cm | 25 cm |
| Heron Battle Rifle | 720 m/s | 69 ms | 7 cm | 26 cm |
| Badger LMG | 680 m/s | 74 ms | 8 cm | 29 cm |
| Shrike Burst Rifle | 660 m/s | 76 ms | 9 cm | 31 cm |
| Kestrel Carbine | 640 m/s | 78 ms | 9 cm | 33 cm |
| Hornet PDW | 610 m/s | 82 ms | 10 cm | 36 cm |
| Rook Rifle | 600 m/s | 83 ms | 10 cm | 37 cm |
| Swift Carbine | 590 m/s | 85 ms | 11 cm | 39 cm |
| Bison .50 | 440 m/s | 114 ms | 18 cm | 68 cm |
| Wasp SMG | 430 m/s | 116 ms | 19 cm | 71 cm |
| Cicada SMG | 420 m/s | 119 ms | 20 cm | 74 cm |
| Ridgeback Revolver | 410 m/s | 122 ms | 21 cm | 78 cm |
| Locust LMG | 390 m/s | 128 ms | 23 cm | 86 cm |
| Pocket Nine | 370 m/s | 135 ms | 25 cm | 95 cm |
| Gnat Machine Pistol | 350 m/s | 143 ms | 28 cm | 106 cm |
| Briar Double Barrel | 340 m/s | 147 ms | 29 cm | 112 cm |
| Bramble Shotgun | 320 m/s | 156 ms | 33 cm | 126 cm |
| Gorse Auto Shotgun | 310 m/s | 161 ms | 35 cm | 134 cm |
| Nettle Pocket Shotgun | 300 m/s | 167 ms | 37 cm | 143 cm |

The assault and marksman rifles can carry a **grenade launcher** or a **shotgun**
under the barrel. It costs them two magazines' worth of spare rounds, or one with a
drum; the rest is rounded to full magazines, and at least one is left. The launcher
has two grenades, which go off on whatever they hit; the marks under the crosshair
are for 25, 50 and 75 m. The shotgun has four shells, one in the chamber and three
to load by hand.

The **Bullfrog Launcher** is a gun of its own and breaks open for one 40 mm grenade
at a time. As a primary it comes with twelve, as a sidearm with five. Aim it and a
ladder stands up on the barrel, with a rung at each of those marks. Bots leave it
alone.

A long barrel adds 12% to the speed. A suppressor takes 10% off, and 15% off the
range; it muffles the shot and hides the flash, so bots only hear it from close by.

**Magazines** fit every gun that is loaded with one, except the machine guns. A
**bipod** halves the kick while you lie down, on any rifle or machine gun; the
Badger, the Harrier and the Condor come with one.

| Magazine | Rounds | Reload | Also |
| --- | --- | --- | --- |
| Light | a third fewer | 18% quicker | Aims and draws quicker |
| Extended | a third more | 15% slower | Aims and draws slower |
| Drum, for assault rifles and SMGs | twice as many | 50% slower | Slower to aim, draw and walk with |

**Shotguns** take three kinds of shell. Birdshot spreads a third wider, loses
its punch sooner and stops at the first thing it hits. Slugs are one heavy
projectile, 40% faster and good for over twice the range. Pellets × damage up close,
against 100 health:

| Shotgun | Rounds | Buckshot | Birdshot | Slug |
| --- | --- | --- | --- | --- |
| Bramble Shotgun, pump | 6 | 10 × 18 | 20 × 10 | 117 |
| Briar Double Barrel | 2 | 12 × 16 | 24 × 9 | 125 |
| Gorse Auto Shotgun | 8 | 9 × 12 | 18 × 7 | 70 |
| Nettle Pocket Shotgun, a sidearm | 2 | 9 × 21 | 18 × 12 | 123 |

**Sights** take longer to bring up the more they magnify, and widen fire from
the hip.

| Sight | Zoom | Fits |
| --- | --- | --- |
| Reflex Sight, Micro Dot | barely any | Every gun |
| Ring Sight | barely any | Anything with a stock |
| Tube Sight, Holo Sight | a little | Anything with a stock |
| Prism Sight | 2x | Anything with a stock |
| Ranger Scope, Field Scope | 3x, 4x | Assault, marksman and sniper rifles, machine guns |
| Long Scope | 6x | Marksman and sniper rifles |
| Summit Scope, Ladder Scope | 10x | Sniper rifles |

The Ladder Scope's four lines mark the drop at 100, 200, 300 and 400 m for the
Condor with a plain barrel. For the slower rifles they are at 87, 176, 264 and
353 m (Goshawk), 76, 153, 231 and 308 m (Harrier), and 61, 125, 189 and 253 m
(Merlin).

### Melee weapons and grenades

One of each goes with you, chosen on the Loadout page. Every melee weapon kills
from behind in one blow.

| Melee | Hits from the front | Swings a minute | Reach | Covers | Good for |
| --- | --- | --- | --- | --- | --- |
| Field Knife | 2 | 105 | 2.3 m | 75° across | A bit of everything |
| Hatchet | 2 | 75 | 2.4 m | 80° down | Finishing anyone who has lost a quarter of their health |
| Hook Knife | 3 | 165 | 2.1 m | 95° across | Running: 17% faster with it out |
| Lump Hammer | 1 | 46 | 2.3 m | 90° down | One blow, if you can wait a third of a second for it |
| Machete | 2 | 88 | 2.95 m | 120° across | Reach and a wide sweep |
| Trench Spike | 3 | 125 | 2.2 m | 34° ahead | The quickest F, gun in hand |

| Grenade | Carried | Fuse | What it does |
| --- | --- | --- | --- |
| Frag | 3 | 2.6 s | Bounces. Kills up close, wounds out to 7 m |
| Mini | 5 | 2.6 s | Thrown harder than a frag, and bounces about twice as far. A small blast, 4 m |
| Impact | 3 | none | Goes off on contact. A smaller blast than a frag, 4.8 m, but a harder one |
| Sticky Charge | 2 | 3.0 s | Holds on to walls, ceilings and enemies. The widest blast, 8 m |
| Flash | 3 | 1.6 s | Blinds for up to 3.6 s: longest up close and looking at it. The Game page has a black flash instead of a white one |
| Smoke | 4 | 3.0 s | 15 seconds of cloud that nobody can see, spot or be spotted through, bots included. Puts out fires |
| Incendiary | 2 | 4.0 s | Bounces. 10 seconds of burning floor, 4.1 m around, 28 damage a second |
| Molotov | 3 | none | Breaks on contact. 7 seconds of burning floor, 3.4 m around, 24 damage a second |

If somebody you blinded is killed by a team mate meanwhile, you get an assist.

## Host a server

A server is the same download. It gets new versions by itself when nobody is on it.

- **Windows**: double-click **Host a server**.
- **Linux**, also without a screen:
  ```sh
  curl -L https://github.com/Pocketkid2/open-fire/releases/latest/download/OpenFire-linux.tar.gz | tar xz
  OpenFire/host-a-server.sh --map=vespers --max-players=24
  ```
- **Mac**, in the Terminal:
  ```sh
  "/Applications/Open Fire.app/Contents/MacOS/Open Fire" --headless -- --server --bots=16
  ```

Players join from the main menu with your address. Open or forward the UDP port.

**Watch, kick and ban** on the **Players** page of the Esc menu. If you play on the
computer the server runs on, the buttons are just there. From another one, type the admin
word: the server says at the start which file it is in. A ban goes by the internet address
and by the copy of the game, and the same page takes it back. The page also points out
who shoots like a program; watch them before you decide.

| Option | Default | Meaning |
| --- | --- | --- |
| `--port` | 27565 | UDP port |
| `--bots` | 0 (16 in the scripts) | Bots fill the match up to this many players and make room as people join |
| `--skill` | 0.5 | Bot difficulty, 0 to 1. Better bots also carry more kinds of gun |
| `--damage` | 1.0 | Multiplies all damage, 0.5 to 2.0, for testing |
| `--toughness` | | How hard things are to shoot through, as in `wood:0.2,metal:1`, for testing |
| `--max-players` | 16 | Up to 32 |
| `--per-address` | 8 | Most players from one internet address |
| `--password` | none | As in `--password=swordfish`: only those who know it get in. The game asks for it once and remembers it. Without this anybody can join |
| `--map`, `--mode` | any | The first map and mode; players vote on the next |
| `--score-limit`, `--point-limit`, `--hill-limit` | 50, 300, 200 | The team score that wins a round of each mode |
| `--round-time` | 600 | Seconds |
| `--no-day-cycle` | off | Each map stays at its own time of day |
| `--stats` | off | Print tick time and traffic every 5 seconds |
| `--no-update` | off | Stay with this version |
| `--no-hibernate` | off | Bots play on with nobody there. Otherwise the match pauses until somebody connects, and the server uses next to nothing |

`--help` lists every option.

Everyone plays with exactly the version the server has. Downloads see to that by
themselves; for the project's files, use `git pull` on both sides.

## Development

You need **Git** with Git LFS, and **Godot 4.8** (the standard build, not the .NET
one). There is nothing to compile.

```sh
brew install git git-lfs && brew install --cask godot                          # macOS
winget install --id Git.Git -e; winget install --id GodotEngine.GodotEngine -e # Windows
```

On Linux, take Godot [from its site](https://godotengine.org/download/linux/), since
packages are often a version behind. Then:

```sh
git lfs install
git clone https://github.com/Pocketkid2/open-fire.git
cd open-fire
tools/play.sh                         # straight into a match against bots
tools/play.sh --connect=host:port     # join a server
tools/play.sh --menu                  # main menu
tools/server.sh                       # a server, with 16 players on UDP 27565
```

If Godot is not on your `PATH`, use `GODOT=/path/to/godot tools/play.sh`. On Windows,
run Godot from the project folder with the game's options after a bare `--`. The first
line is needed after cloning and after pulling changes:

```
godot --path . --import
godot --path . -- --quickplay --bots=16 --skill=0.8
```

`--team=orange` or `blue`, `--primary="Wasp SMG"`, `--sidearm="Pocket Nine"`,
`--melee="Hatchet"`, `--grenade="Smoke Grenade"` and
`--attach="Reflex Sight,Suppressor"` choose what the menus also let you choose.

```
boot/      what a download starts with: gets the newest version and runs it
shared/    simulation used by both sides: movement, weapons, hit boxes, protocol, maps
server/    game server, match rules, bots
client/    prediction, interpolation, input, view, effects, audio, interface
content/   weapons, attachments and maps
assets/    recorded sounds, pictures of the maps
tests/     headless tests and tools that render or measure things
tools/     run, test and packing scripts; tools/windows/ has an installer that uses Git
docs/      how the netcode and shooting through walls work
```

```sh
tools/test.sh          # unit tests, then hit registration at several latencies
tools/test.sh quick    # unit tests only
tools/wallbang.sh      # what goes through what: tests it and writes docs/WALLBANG.md
tools/package.sh       # the downloads, for every system (needs Godot's export templates)
godot --path . -- --quickplay --map=yard --selftest-input  # keys and mouse through the real input path
godot --path . -- --quickplay --autopilot --duration=60 --hitch-log   # a match that plays itself
godot --path . --resolution 1920x1080 --script tests/visual_gallery.gd -- --out=/tmp/gallery.png
```

`--net-lag=75 --net-jitter=10 --net-loss=0.02` gives any server or client a bad
connection (lag is one way, in ms).

**Releases** make themselves: whatever is pushed to `main` and passes the tests is
packed, tried on Windows and Linux, and published by
[GitHub](.github/workflows/release.yml). Everybody's game and every server then get it.
It is tried on a Mac after that.

## Licence

Code: MIT (`LICENSE`). Assets: CC BY-SA 4.0 (`CREDITS.md`).

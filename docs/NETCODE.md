# How the netcode works

Open Fire uses the model most competitive shooters use: the server owns the
truth, each client predicts its own player so input feels instant, other
players are shown slightly in the past so they move smoothly, and the server
rewinds time when judging shots so you hit what you saw.

The numbers live in `shared/net_config.gd`.

| | |
| --- | --- |
| Simulation rate | 60 ticks per second, both sides |
| Snapshot rate | 30 per second |
| Transport | ENet over UDP, used directly (no high-level multiplayer API) |
| Interpolation delay | 5 ticks (83 ms) |
| Lag compensation limit | 30 ticks (500 ms) |
| Input redundancy | each packet carries the last 3 commands |

## One simulation, shared

`shared/sim/` holds the code that moves a player and runs their weapon.
`PlayerSim.step(state, cmd)` takes a `PlayerState` and one `InputCmd` and
advances it by one tick. The server runs it for everyone. The client runs the
same function for its own player. Bots feed it too: a bot's output is an
`InputCmd`, the same 17 bytes a human sends.

Two things make the client and the server agree bit for bit:

- **No physics bodies per player.** Movement sweeps a shared cylinder through
  the static world (`MoveProbe`, using `body_test_motion`) and does its own
  slide, step-up, ground snap, slide, vault and mantle. Nothing depends on engine
  state from the previous frame, so any tick can be replayed from a saved
  `PlayerState`.
- **Everything is rounded to 32-bit floats** at the same points on both sides:
  inputs before use (`InputCmd.quantize`) and all state after each step
  (`PlayerState.snap_floats`). State travels as 32-bit floats, so without this
  a timer could cross a threshold one tick apart on the two machines.

A vault is planned once, on the tick it starts: where from, where to, how high
the top is and at what speed it is entered and left. That plan is part of
`PlayerState`, and every later tick works out the position from it and the
time left (`PlayerMotor._vault_plan`), so a client that is corrected halfway
over a wall carries on from the same place as the server.

Recoil is part of that state too. A command says where the hand points the gun, and
the simulation puts the kick on top (`PlayerState.aim`), so a client cannot leave it
out. It is a spring worked out in fixed steps, and the camera asks the same spring
where it is between two ticks (`recoil_in`).

Where in its cone a bullet goes is the one thing the two do not agree on. The server
draws it with a random number it tells nobody, or a client could work out beforehand
which way to aim so that it hits all the same. So your own tracers are a guess, and
differ from the real bullet by as much as the spread. On the Range, where the panel
shows each hole, both use the same hash of the player and the shot (`DetRng`). Single
bullets land anywhere in the cone with equal chance. Shells with several pellets
favour the middle, because an even spread of ten leaves it bare.

## Client: prediction and reconciliation

Every tick the client samples input, numbers the command, applies it locally
straight away and sends it. It keeps the commands the server has not
acknowledged yet.

Each snapshot carries the server's state for your player and the number of the
last command it processed. The client drops acknowledged commands, then
replays the rest on top of the server's state. If the result matches what it
predicted, nothing visible happens. If it differs (you were shoved, or a
packet burst was lost), the client adopts the replayed result and blends the
camera over a few frames instead of snapping (`GameClient._reconcile`).

The stats bar (F3) counts corrections. On a healthy connection it stays at zero;
with heavy packet loss an occasional small one is expected.

## Client: other players

Other players are buffered and drawn 5 ticks behind the newest snapshot,
interpolating between the two snapshots either side of that time
(`ClientPlayer.sample`). The delay rides out late or lost snapshots without
visible stutter.

An enemy can be missing from a snapshot, see "Whom a client is told about". They are
drawn up to that moment and then taken away. When they are back, they are drawn from
where they must have come from, by the speed they have.

## Server: inputs

Each human has a command queue, and the server runs one command per tick. When
the queue is backing up it runs two, but only for as many ticks as that player is
owed (`ServerPlayer.owed`): those in which nothing had come from them, because
their connection stalled, and those the server itself lost. What is owed lapses
within seconds. So a stall costs an honest player nothing, and a client that
sends more commands than there are ticks moves and fires no faster: what is too
much waits, and is thrown away from the twentieth on. A missing command is
covered by the copies in the next packet.

## Server: hit registration

Bullets are projectiles with travel time and drop, not instant rays. Each
leaves at its weapon's `muzzle_velocity` (300 m/s for the pocket shotgun up to
1000 for the heaviest rifle) and falls at `bullet_gravity`, 24.5 m/s² unless the weapon
says otherwise; `Projectile.advance()` moves it one tick at a time on the
server, and the client runs the same code to draw the tracer. Bots and the
self-playing test client aim with `WeaponDef.flight_time()` and `drop_at()`,
so they lead and hold over by the same numbers. When you
fire, your command says which tick you were looking at on screen. The server
keeps about a second of positions for every player. As your bullet flies, the
server tests each segment of its path against where other players *were* at
the time you saw them (`GameServer`, `ServerPlayer.history_at`), but not further back
than your connection explains. The server measures that itself, six times a second and
with ENet's own messages (`NetTransport.round_trip`), adds the interpolation delay and
5 ticks of slack, and stops at 500 ms in any case (`GameServer._measure`). Honest
players at 0 to 350 ms ping were 3 to 5 ticks below that limit.

A bullet's first step starts at the muzzle and covers the part of the tick
that was left when the trigger broke plus the whole of the next one, so
nothing standing right in front of the gun is stepped over.

A bullet that meets something, or somebody, may go through. `Projectile.go_through()`
keeps the account in momentum: the bullet's mass times its speed, less what the
material takes for each centimetre (`Surface`, and [WALLBANG.md](WALLBANG.md) for the
numbers). The rest of that tick's segment is shortened to match and tested again, so
one tick may take a bullet through several walls and people. `MoveProbe.through()`
measures a wall: it works out where the path leaves the shape it met and carries on
through any other that touches it, each at its own price. The client's tracers do the
same sums on the same map with the toughness the server named in its welcome, so they
come out where the server's bullets do; only the server deals damage. Target dummies
stop every bullet, so the test below counts one hit a shot.

Hit shapes are maths, not physics objects: three upright capsules, for the
head, the torso and the legs (`Hitbox`). Rewinding is a lookup, not a physics
rollback. The player figure is posed to fit them: whatever the lean, crouch
or slide, its head is drawn exactly where the head capsule is. A bullet that
passes through the head counts as a head hit unless it entered the torso
below the neck first. The shapes do not turn with the body, so they are a
loose fit around the arms and around the chest seen from the side.

Somebody lying down is the exception. The feet position is then under the
head, and the body is five capsules: the head, two side by side for the torso
and one for each leg, behind it along the way the player faces and along the
slope of the ground (`lie_tilt`). So the history the server rewinds to also
holds the yaw and the slope. Movement keeps a single low hull under the head;
`PlayerMotor.lie_room()` feels behind it for walls, moves the player forward
until the legs are clear of them, and refuses where there is no room.

Measured with `tools/test_netcode.sh` (a client that tracks strafing targets
perfectly and fires; every shot should land):

| One-way lag / jitter / loss | Ping | Shots | Confirmed hits |
| --- | --- | --- | --- |
| 0 / 0 / 0 | 13 ms | 85 | 85 |
| 30 ms / 0 / 0 | 82 ms | 86 | 86 |
| 75 ms / 10 ms / 2% | 182 ms | 85 | 85 |
| 150 ms / 20 ms / 5% | 351 ms | 86 | 86 |
| 75 ms / 10 ms / 2%, lag compensation off | 185 ms | 86 | 5 |

(`tools/test.sh` on an Apple M4, 15 seconds per row. Ping here includes the
simulated lag both ways plus tick and snapshot timing.)

### Whom a client is told about

A changed client can draw all it is sent, so an enemy who can be neither seen nor heard
is left out of the snapshot altogether (`server/sight.gd`). Ten times a second the server
looks for each enemy from the player's eye, and from a dozen spots that eye could be at by
the time the answer has got there: further along its way, a few steps to any side, higher
up. The longer the ping, the further those are. It is a ray to a random part of the enemy
from each. Whoever is found is sent for another second. Also sent are enemies who fired
within the last second and a half, whose feet can be heard (60 m running, 40 m walking),
who are marked, and whoever killed the player, whose view they see. Nobody's health is
sent but that killer's.

It is better to tell too much than too late, so if the looking takes more than 800 rays
a tick, players wait longer for their turn and it looks from further away, and whoever
has waited half a second is told everything.

In matches of 32 bots on four large maps, with 60 ms ping, 55 to 80% of the enemies were
kept back at any time. An enemy with more than a sliver in view was missing for 0.2 to
0.6% of the time they were in view, nearly always for less than 70 ms and beyond 100 m.
It cost 1 ms a tick for 8 people and 2 ms for 32, on an Apple M4. That what a ray
cannot reach is not in the picture either was checked with 30,000 pictures on all maps.

### Melee and grenades

A swing cuts everything in a flattened cone in front of the eye
(`shared/sim/melee_swing.gd`): a slice of a pie for a blade swung across, the
same slice on edge for something brought down from above, a narrow cone for a
thrust. `WeaponDef.swing_arc`, `swing_thick` and `swing_tilt` are its shape and
`reach` its length. The server looks through it for `swing_time` seconds from
the moment the swing lands, from wherever the player stands and looks by then,
with the same rewind as for bullets. It hits one player, the one nearest to the
crosshair, and never through a wall. From behind it does more. With
a gun in hand the same swing is one key, and a timer in the player's state
(`stab_left`) keeps the hands busy until it is over. Heavy ones land a moment
after the key (`WeaponDef.windup`), which both sides count in the same ticks.

The pin and the fuse of a grenade in the hand are part of the predicted state
too (`pin_left`, `cook`), so your own hands never wait for the server. Nothing
others are sent says that a pin is out. A grenade is owned by the server from
the moment it leaves the hand, with what is left of its fuse
(`shared/sim/grenade.gd`): it flies, bounces and rolls there, and the server
decides where it goes off and whom it hurts (distance, and whether anything
solid is in the way). Clients are told about the throw and run the same code
to draw the flight, then show the blast where the server says it happened.
One that sticks to somebody is a place on that person (`Grenade.hold`), sent once
(`S_STUCK`); each client then moves it with the player it draws.

Smoke and fire are patches fitted to the map with a few dozen rays
(`shared/sim/zone.gd`). Only the kind, the place and, for whoever joins late, the
age are sent; every client works out the same patches. So the smoke you see is
the smoke the server hides people in, from spotting and from bots. Whom a flash
blinds, and for how long, is for the server to say (`S_DAZZLED`).

The same goes for ammunition left by fallen players: the server keeps the
piles and decides who took what.

### Spotting

The key is one more button in the command. It works once every 75 ticks, which
is counted in the predicted state (`PlayerState.spot_wait`), so the arm goes up
to point at once and the server never has to refuse a press the player saw work.
It also caps what 32 people hammering the key can cost, at about a twentieth of
what it would be. The others get a `S_POINT`, to raise that player's arm.

The server decides whom it marks (`server/spotting.gd`): enemies near the
crosshair with nothing solid in between, standing where the player saw them, as
for a shot. Four times a second it asks whether anybody on the other team still has each marked player on their
screen, starting with whoever saw them last, so it is mostly one or two rays
each. With 27 players marked all the time that came to 0.04 ms a tick. Whoever
is out of view for five seconds is dropped. Everybody is sent the list of the
enemies they see marked, and whether they are marked themselves (`S_SPOTTED`),
each time one is added or dropped, goes out of view or comes back into it. With
each mark goes the time it has left, which the client counts down from there.
Clients draw the marks where the snapshots say those players are.

### Glass

Every pane of glass is numbered in the order its map is built, which is the
same on every machine. The server decides when one breaks and says which,
where and in which direction; a client joining later is sent the numbers of
the ones already gone. Panes sit on a physics layer that movement and sight
ignore. The bullet that breaks one loses a tenth of its speed and carries on;
the server works that out for the bullets that count, and a client for the
tracers it draws. No player's movement depends on whether a pane is whole, so a
client may break one the moment its own bullet or body goes through it, without
waiting to be told and without any risk of a wrong prediction.

### Changing sides

A client asks (`C_TEAM`); the server checks that a bot there can trade places
or that the side is the smaller one, moves both, and sends out their entries
in the player list again. Whoever moves is taken out of the field without a
death being recorded, and bullets and grenades they still had in the air no
longer hurt anyone. The answer goes back with the reason if it was refused.

### Points

The server remembers who took how much of each player's health and forgets
it again as that health comes back. When a player dies the killer gets 100
points, plus whatever the kill earned for distance, a headshot, a melee weapon
or being the second with one shot (`GameServer.kill_bonuses`), and for defending
a point or the hill (`defends`), and everyone else who still has a share gets an
assist worth that share (`GameServer._kill`). Whoever spotted the victim gets
10, unless the kill was theirs or nobody's, as with a fall or the victim's own
grenade; if several pressed the key, that is the first (`Spotting.spotter_of`). Each award is sent only to the player who earned
it; the totals travel with the scoreboard. All the pellets
of one shot share a list of whom it has killed (`Projectile.felled`). Awards and death notices carry
how far the bullet flew, in tenths of a metre, measured along its path by the
server.

### Going in and coming back

The server puts a player in when they ask for it or have auto-respawn on: at
once if they just joined, five seconds after a death (`RESPAWN_TICKS`). The
client says both with `C_SPAWN`, and again whenever the setting changes. Asking
early is remembered; asking while alive is ignored. A client that has not asked
by the end of the wait goes back to its menu, which the server need not know.
Bots need no asking, and
neither does the start of a round, except for players who have not been in the
field since they joined.

### Points and the hill

Which of the map's places are fought over is drawn by the server at the start of
a round (`MapBase.point_draws`, `hill_spots`; none of them is within
`MapBase.base_clearance` of a spawn) and sent as numbers in the map's own lists, with the mode and the score that ends the round (`S_ROUND`, and the
welcome). From then on only the server steps them (`Objective.step`, once a tick
after everybody has moved); every snapshot carries two bytes for each: who has
it, how many of each team are inside, and how far it is on its way. Clients draw
that and predict none of it. What players get for taking a place and for staying
in it (`taken_points`, `_step_holding`) are awards like any other.

### Changing the map

A vote (`C_VOTE`) is for a map, as a place in `MapDB.ballot()`, or for a mode.
Both lists are the same on both sides because the build is. The server keeps one
of each per player, throws away anything that is not on the list, and sends the
count to everybody, at most ten times a second (`S_VOTES`). It counts when the scoreboard has been up for its
eight seconds. Which team gets which end is drawn at random for every round. If
the map and the ends both stay, the next round starts at once. If not, the
server swaps them, says what comes next (`S_MAP`) and waits `MAP_LOAD_SECONDS`
before the round starts, so that slower machines have it built by then: an end
is painted in its team's colours, so clients build the map again for that too.
Nobody reconnects.

## What the server trusts

Only the 17-byte command: move axes, view angles, buttons, the tick the
player was looking at, and that only as far as it can be true. Position, speed, fire
rate, ammo, recoil, spread and damage are all computed by the server.

What it cannot rule out is a program that moves the mouse. That leaves traces, though,
which the server collects (`server/aim_record.gd`): hitting with nearly every shot from
over 15 m, hitting hardly anything but heads, turning onto people in an instant and
hitting at once, and undoing the kick of the gun to the hair, tick by tick. The limits
are well above what the best bots do. Admins are told (`S_AIM`), and can look through that
player's eyes with everybody's place marked. Nobody is thrown out by a program.

## Who gets in, and who is thrown out

Whoever connects has 5 seconds to say hello. ENet has room for four times as many
connections as there can be players, and one internet address gets 8 of them
(`--per-address`), so connections that never say a word do not keep anybody out.
Nothing more is read from a peer that has been turned away.

A server can have a password (`--password`); most have none. It answers the hello with
16 random bytes (`S_PASSWORD`), and the client says hello again with their HMAC, the
password being the key, so the password itself is never sent. The client tries what was
typed in, then what it remembers for that server, then the admin word, which opens the
door as well. After ten wrong ones an internet address has to wait a minute. Somebody
who can listen in on the connection could still try words against what they heard, so
take a long one if that matters.

An admin can watch, kick and ban (`server/door.gd`). The server makes up a word at its first
start and keeps it in `admin.txt`, in the folder with the settings. It is never sent:
the welcome carries 16 random bytes, and the client answers with their HMAC, the word
being the key. A client on the same computer reads the file, so whoever plays where
the server runs is an admin at once. The connection coming from the same computer would
not do as proof, since behind a tunnel everybody's does.

Bans are in `bans.txt` beside it, which may be edited while the server runs. Each has the
internet address, of an IPv6 one the first half, and the id that every copy of the game
makes up for itself and sends in its hello. Either is enough. This computer's own
address and that of an admin's household are never banned, only the id.

## Same build on both ends

Prediction only works if the client and the server run the same rules, so a
server admits only clients running exactly its own build. The first message a
client sends carries the protocol number (`NetConfig.PROTOCOL_VERSION`, for
the layout of the messages) and its build id (`BuildInfo.id()`), for example
`0.57.1-3fa91c07`: the project version followed by a fingerprint of every
script, scene, shader, weapon, attachment and map file the game is made of.
If either differs from the server's, the server answers with a message naming
both builds and drops the connection; the client shows it on the menu, and the
server's console says who it was and which side is behind. For that, the start
of the first message (protocol, build id, name) must never change its layout.

Sounds and settings are not part of the fingerprint. `godot --headless
--path . -- --build-id` prints a copy's id; the server prints its own when it
starts. The downloads have no script sources to fingerprint, so `tools/package.sh`
saves the id into `build_id.txt` before it packs them.

A download that is turned away starts again with the server's version, which it gets
from the project's releases under the build id, and joins (`shared/updates.gd`,
`boot/starter.gd`). The id stands behind the text of the refusal, and has to stay there.

## Packets

Every packet starts with a type byte (`shared/net/protocol.gd`).

- **Hello** (client to server, once, or until the password is right): protocol number, build id, name, chosen
  weapons, attachments and grenade (the attachments of one weapon are 32 bits, four for
  each of the five slots and the rest unused), the team they would like, the id of this
  copy of the game, 32 bytes to prove the password if it was asked for.
- **Input** (client to server, unreliable, 60/s): newest command number, a
  count, then that many 17-byte commands.
- **Snapshot** (server to client, unreliable, 30/s): tick, last command
  processed, round phase, scores, time left, 2 bytes for each point or the hill,
  your own full state (171 bytes), then 31 bytes for each other player you are told of.
- **Events** (reliable): shots, hits, hurt, deaths (with the ammunition left
  behind), ammunition taken, grenades thrown, sticking
  and going off, being blinded, points awarded,
  windows breaking, who is spotted, loadouts, joins, leaves, team changes, scores, round
  changes; for admins, how people shoot.
- **Goodbye** (client to server, three copies): sent by whoever leaves on
  purpose. Someone whose connection goes without it has dropped out, and the
  server's console says so, with how long it had heard nothing. Both ends give
  the other up after `GIVE_UP_SECONDS` (15) without a packet.

The time of day is never sent as it goes by. A client is told when it joins, and
again with each round, at what hour the clock started, and works the rest out
from the tick (`shared/day_clock.gd`).

Snapshots are sent whole. With 8 players a client receives about 8 KB/s;
with 32 it is 20 to 32 KB/s, depending on how many enemies are about. Delta compression
against the last acknowledged snapshot is the next step here.

ENet has a congestion throttle of its own that discards a share of unreliable
packets whenever its round-trip measurements look unsteady. Those are only
taken when the game polls, so on a fast link they always look unsteady, and the
packets it discards come in runs of two and three, long enough to lose a
command despite the repeats. Both ends switch it off when a connection opens
(`NetTransport._never_throttle`), and a unit test checks that they have.

## Testing bad connections

Either side accepts `--net-lag` (one way, ms), `--net-jitter` (ms) and
`--net-loss` (0 to 1), applied to everything that side sends:

```sh
tools/server.sh --net-lag=60 --net-jitter=10 --net-loss=0.02
tools/play.sh --connect=127.0.0.1 --net-lag=60 --net-jitter=10 --net-loss=0.02
```

A client started with `--hitch-log` also prints a `MISPREDICT` line for every
correction, listing what it had predicted beside what the server said
(`AMMO_TAKEN` instead when the difference is only ammunition picked up or a
gun swapped for one on the ground, which the server alone decides).

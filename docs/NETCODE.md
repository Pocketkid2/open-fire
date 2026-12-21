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
`InputCmd`, the same 16 bytes a human sends.

Two things make the client and the server agree bit for bit:

- **No physics bodies per player.** Movement sweeps a shared cylinder through
  the static world (`MoveProbe`, using `body_test_motion`) and does its own
  slide, step-up, ground snap, slide and mantle. Nothing depends on engine
  state from the previous frame, so any tick can be replayed from a saved
  `PlayerState`.
- **Everything is rounded to 32-bit floats** at the same points on both sides:
  inputs before use (`InputCmd.quantize`) and all state after each step
  (`PlayerState.snap_floats`). State travels as 32-bit floats, so without this
  a timer could cross a threshold one tick apart on the two machines.

Random spread comes from an integer hash of the player, the command number and
the pellet (`DetRng`), so the client draws the same tracer the server fires.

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

The F3 overlay counts corrections. On a healthy connection it stays at zero;
with heavy packet loss an occasional small one is expected.

## Client: other players

Other players are buffered and drawn 5 ticks behind the newest snapshot,
interpolating between the two snapshots either side of that time
(`ClientPlayer.sample`). The delay rides out late or lost snapshots without
visible stutter.

## Server: inputs

Each human has a command queue. The server normally runs one command per tick,
runs two when the queue is backing up, and skips ahead when a client floods
it, so nobody can bank time and spend it as a speed burst. A missing command
is covered by the copies in the next packet.

## Server: hit registration

Bullets are projectiles with travel time and drop, not instant rays. When you
fire, your command says which tick you were looking at on screen. The server
keeps about a second of positions for every player. As your bullet flies, the
server tests each segment of its path against where other players *were* at
the time you saw them, capped at 500 ms (`GameServer`, `ServerPlayer.history_at`).

Hit shapes are maths, not physics objects: three upright capsules, for the
head, the torso and the legs (`Hitbox`). Rewinding is a lookup, not a physics
rollback. The player figure is posed to fit them: whatever the lean, crouch
or slide, its head is drawn exactly where the head capsule is. A bullet that
passes through the head counts as a head hit unless it entered the torso
below the neck first. The shapes do not turn with the body, so they are a
loose fit around the arms and around the chest seen from the side.

Measured with `tools/test_netcode.sh` (a client that tracks strafing targets
perfectly and fires; every shot should land):

| One-way lag / jitter / loss | Ping | Shots | Confirmed hits |
| --- | --- | --- | --- |
| 0 / 0 / 0 | 14 ms | 57 | 57 |
| 30 ms / 0 / 0 | 90 ms | 57 | 57 |
| 75 ms / 10 ms / 2% | 182 ms | 58 | 58 |
| 150 ms / 20 ms / 5% | 354 ms | 60 | 60 |
| 75 ms / 10 ms / 2%, lag compensation off | 184 ms | 58 | 20 |

(`tools/test.sh` on an Apple M4, 15 seconds per row. Ping here includes the
simulated lag both ways plus tick and snapshot timing.)

## What the server trusts

Only the 16-byte command: move axes, view angles, buttons, the tick the
player was looking at. Position, speed, fire rate, ammo, spread and damage are
all computed by the server.

Known gap: recoil is added to the view angles on the client, so a modified
client can leave it out. Moving recoil into the shared simulation is planned.

## Packets

Every packet starts with a type byte (`shared/net/protocol.gd`).

- **Input** (client to server, unreliable, 60/s): newest command number, a
  count, then that many 16-byte commands.
- **Snapshot** (server to client, unreliable, 30/s): tick, last command
  processed, round phase, scores, time left, your own full state (103 bytes),
  then 28 bytes for each other player.
- **Events** (reliable): shots, hits, hurt, deaths, joins, leaves, scores,
  round changes.

Snapshots are sent whole. With 8 players a client receives about 9.4 KB/s;
with 32 it is about 29 KB/s. Delta compression against the last acknowledged
snapshot and sending only players near you are the next steps here.

## Testing bad connections

Either side accepts `--net-lag` (one way, ms), `--net-jitter` (ms) and
`--net-loss` (0 to 1), applied to everything that side sends:

```sh
tools/server.sh --net-lag=60 --net-jitter=10 --net-loss=0.02
tools/play.sh --connect=127.0.0.1 --net-lag=60 --net-jitter=10 --net-loss=0.02
```

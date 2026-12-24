# Shooting through things

This page is written by `tools/wallbang.sh`. Run it again after changing a number.

## How it works

```
momentum (N s) = mass of the bullet (kg) x its speed (m/s)
cost (N s)     = toughness of the material (N s per cm) x how much of it is in the way (cm) x area of the bullet
```

- A bullet with more momentum than something costs goes through and flies on with the rest. With less, it is stuck.
- Its mass stays the same, so its speed drops by the share of momentum it lost. Its damage drops by the same share.
- The area is 1 for every bullet and pellet, and 5 for a slug. That is so much wider that everything takes five times as much from it, and it slows down that much sooner.
- What counts is the way through: a wall hit at 45 degrees is 1.4 times as thick.
- Things that touch are paid for together. A gap ends one and starts the next, so a bullet can go through several walls while it has momentum left.
- Hollow things cost only their two sides: a crate is two boards, a car two sheets of metal, and its engine a solid block.
- Glass always breaks, even from a pellet that gets stuck in it.
- The ground has no other side, so nothing gets through it.
- Nothing slows a bullet in the air. How far it has flown changes its damage, not what it goes through.

## The numbers to change

All of them are in [`shared/sim/surface.gd`](../shared/sim/surface.gd), except the muzzle velocities, which are in `content/weapons/`, and the area of a slug, which is in `content/attachments/ammo_20_slugs.tres`. A gun can load heavier bullets than others of its ammunition (`mass_mult`), as the Locust does.

**Toughness**: the momentum one centimetre takes.

| Material | N s per cm | What it is in the game |
| --- | --: | --- |
| concrete | 0.50 | walls, floors, thick pillars, road blocks |
| metal | 0.80 | stairs, thin pillars, sheds, containers, vehicles, machines |
| wood | 0.12 | crates, railings, benches, poles, furniture, tree trunks |
| glass | 0.05 | windows |
| ground | 0.50 | grass, sand, earth, tiles, sandbags: the same as concrete |
| plant | 0.12 | leaves, hedges, hay: the same as wood, but there is little of it |
| body | 0.25 | a player: between wood and concrete |
| carpet | 0.12 | carpets and carpeted floors: the same as wood |

**Bullet weight**, by ammunition. For a shell it is all the shot in it, which the pellets share.

| Ammunition | Grams |
| --- | --: |
| 4.6 mm | 2.6 |
| 9 mm | 5.8 |
| 5.56 mm | 5.0 |
| .357 | 8.1 |
| 7.62 mm | 9.5 |
| .50 | 9.0 |
| 12.7 mm | 45.0 |
| 12 gauge | 32.0 |

**Trying other numbers** without changing a file:

```sh
tools/server.sh --toughness=wood:0.2,metal:1        # a server with these; players need nothing
tools/play.sh --map=range --bots=0                  # the Range, alone
tools/wallbang.sh --toughness=wood:0.2,metal:1      # this page with these, printed
```

The Range has a wall of every material in every thickness, and one of everything that stands about on the maps, each with a sign. After each shot there, a panel says what the bullet went through, what each thing took and what damage it had left. `--shot-report` shows that panel on every map.

## Every gun

How many centimetres of each material stop its bullet, hit straight on. At half of that it has half its damage left. A player is 74 cm through the chest and 45 cm through the head.

| Gun | Grams | m/s | N s | Area | Concrete | Metal | Wood | Glass | Players |
| --- | --: | --: | --: | --: | --: | --: | --: | --: | --: |
| Condor Heavy Rifle | 45.0 | 1000 | 45.00 | 1 | 90.0 | 56.2 | 375 | 900 | 180 |
| Goshawk Bolt Rifle | 9.5 | 940 | 8.93 | 1 | 17.9 | 11.2 | 74.4 | 179 | 35.7 |
| Harrier Sniper Rifle | 9.5 | 880 | 8.36 | 1 | 16.7 | 10.4 | 69.7 | 167 | 33.4 |
| Longreach DMR | 9.5 | 840 | 7.98 | 1 | 16.0 | 10.0 | 66.5 | 160 | 31.9 |
| Heron Battle Rifle | 9.5 | 720 | 6.84 | 1 | 13.7 | 8.5 | 57.0 | 137 | 27.4 |
| Rook Rifle | 9.5 | 600 | 5.70 | 1 | 11.4 | 7.1 | 47.5 | 114 | 22.8 |
| Merlin Scout Rifle | 5.0 | 800 | 4.00 | 1 | 8.0 | 5.0 | 33.3 | 80.0 | 16.0 |
| Bison .50 | 9.0 | 440 | 3.96 | 1 | 7.9 | 4.9 | 33.0 | 79.2 | 15.8 |
| Kite Rifle | 5.0 | 740 | 3.70 | 1 | 7.4 | 4.6 | 30.8 | 74.0 | 14.8 |
| Badger LMG | 5.0 | 680 | 3.40 | 1 | 6.8 | 4.2 | 28.3 | 68.0 | 13.6 |
| Ridgeback Revolver | 8.1 | 410 | 3.32 | 1 | 6.6 | 4.2 | 27.7 | 66.4 | 13.3 |
| Shrike Burst Rifle | 5.0 | 660 | 3.30 | 1 | 6.6 | 4.1 | 27.5 | 66.0 | 13.2 |
| Kestrel Carbine | 5.0 | 640 | 3.20 | 1 | 6.4 | 4.0 | 26.7 | 64.0 | 12.8 |
| Briar Double Barrel, slugs | 32.0 | 476 | 15.23 | 5 | 6.1 | 3.8 | 25.4 | 60.9 | 12.2 |
| Swift Carbine | 5.0 | 590 | 2.95 | 1 | 5.9 | 3.7 | 24.6 | 59.0 | 11.8 |
| Bramble Shotgun, slugs | 32.0 | 448 | 14.34 | 5 | 5.7 | 3.6 | 23.9 | 57.3 | 11.5 |
| Gorse Auto Shotgun, slugs | 32.0 | 434 | 13.89 | 5 | 5.6 | 3.5 | 23.1 | 55.6 | 11.1 |
| Nettle Pocket Shotgun, slugs | 32.0 | 420 | 13.44 | 5 | 5.4 | 3.4 | 22.4 | 53.8 | 10.8 |
| Wasp SMG | 5.8 | 430 | 2.49 | 1 | 5.0 | 3.1 | 20.8 | 49.9 | 10.0 |
| Cicada SMG | 5.8 | 420 | 2.44 | 1 | 4.9 | 3.0 | 20.3 | 48.7 | 9.7 |
| Locust LMG | 6.2 | 390 | 2.43 | 1 | 4.9 | 3.0 | 20.3 | 48.7 | 9.7 |
| Pocket Nine | 5.8 | 370 | 2.15 | 1 | 4.3 | 2.7 | 17.9 | 42.9 | 8.6 |
| Gnat Machine Pistol | 5.8 | 350 | 2.03 | 1 | 4.1 | 2.5 | 16.9 | 40.6 | 8.1 |
| Hornet PDW | 2.6 | 610 | 1.59 | 1 | 3.2 | 2.0 | 13.2 | 31.7 | 6.3 |
| Gorse Auto Shotgun (each of 9) | 3.6 | 310 | 1.10 | 1 | 2.2 | 1.4 | 9.2 | 22.0 | 4.4 |
| Nettle Pocket Shotgun (each of 9) | 3.6 | 300 | 1.07 | 1 | 2.1 | 1.3 | 8.9 | 21.3 | 4.3 |
| Bramble Shotgun (each of 10) | 3.2 | 320 | 1.02 | 1 | 2.0 | 1.3 | 8.5 | 20.5 | 4.1 |
| Briar Double Barrel (each of 12) | 2.7 | 340 | 0.91 | 1 | 1.8 | 1.1 | 7.6 | 18.1 | 3.6 |
| Gorse Auto Shotgun, birdshot (each of 18) | 0.2 | 310 | 0.06 | 1 | 0.1 | 0.1 | 0.5 | 1.1 | 0.2 |
| Nettle Pocket Shotgun, birdshot (each of 18) | 0.2 | 300 | 0.05 | 1 | 0.1 | 0.1 | 0.4 | 1.1 | 0.2 |
| Bramble Shotgun, birdshot (each of 20) | 0.2 | 320 | 0.05 | 1 | 0.1 | 0.1 | 0.4 | 1.0 | 0.2 |
| Briar Double Barrel, birdshot (each of 24) | 0.1 | 340 | 0.05 | 1 | 0.1 | 0.1 | 0.4 | 0.9 | 0.2 |

## Everything on the Range

Measured by firing at each of them. The columns on the right are the damage left behind it, for one bullet; "-" is stuck. Over them is what each has to get through things with: its momentum over its area.

| What | Goes through | N s | buckshot pellet (1.0) | 9 mm (2.1) | slug (2.9) | 5.56 mm (3.2) | 7.62 mm (5.7) | 7.62 mm, long barrel (8.4) | 12.7 mm (45.0) |
| --- | --- | --: | --: | --: | --: | --: | --: | --: | --: |
| concrete 20 cm | 20.0 cm of concrete | 10.00 | - | - | - | - | - | - | 78 % |
| concrete 25 cm | 25.0 cm of concrete | 12.50 | - | - | - | - | - | - | 72 % |
| concrete 30 cm | 30.0 cm of concrete | 15.00 | - | - | - | - | - | - | 67 % |
| concrete 40 cm | 40.0 cm of concrete | 20.00 | - | - | - | - | - | - | 56 % |
| concrete 50 cm | 50.0 cm of concrete | 25.00 | - | - | - | - | - | - | 44 % |
| concrete 60 cm | 60.0 cm of concrete | 30.00 | - | - | - | - | - | - | 33 % |
| concrete 80 cm | 80.0 cm of concrete | 40.00 | - | - | - | - | - | - | 11 % |
| concrete 100 cm | 100.0 cm of concrete | 50.00 | - | - | - | - | - | - | - |
| metal 2 mm | 2 mm of metal | 0.16 | 84 % | 93 % | 94 % | 95 % | 97 % | 98 % | 100 % |
| metal 5 mm | 5 mm of metal | 0.40 | 61 % | 81 % | 86 % | 87 % | 93 % | 95 % | 99 % |
| metal 1 cm | 10 mm of metal | 0.80 | 22 % | 63 % | 72 % | 75 % | 86 % | 90 % | 98 % |
| metal 2 cm | 2.0 cm of metal | 1.60 | - | 25 % | 44 % | 50 % | 72 % | 81 % | 96 % |
| metal 3 cm | 3.0 cm of metal | 2.40 | - | - | 16 % | 25 % | 58 % | 71 % | 95 % |
| metal 5 cm | 5.0 cm of metal | 4.00 | - | - | - | - | 30 % | 52 % | 91 % |
| metal 8 cm | 8.0 cm of metal | 6.40 | - | - | - | - | - | 23 % | 86 % |
| metal 12 cm | 12.0 cm of metal | 9.60 | - | - | - | - | - | - | 79 % |
| wood 2 cm | 20 mm of wood | 0.24 | 77 % | 89 % | 92 % | 93 % | 96 % | 97 % | 99 % |
| wood 3 cm | 3.0 cm of wood | 0.36 | 65 % | 83 % | 87 % | 89 % | 94 % | 96 % | 99 % |
| wood 5 cm | 5.0 cm of wood | 0.60 | 41 % | 72 % | 79 % | 81 % | 89 % | 93 % | 99 % |
| wood 8 cm | 8.0 cm of wood | 0.96 | 6 % | 55 % | 67 % | 70 % | 83 % | 89 % | 98 % |
| wood 12 cm | 12.0 cm of wood | 1.44 | - | 33 % | 50 % | 55 % | 75 % | 83 % | 97 % |
| wood 20 cm | 20.0 cm of wood | 2.40 | - | - | 16 % | 25 % | 58 % | 71 % | 95 % |
| wood 30 cm | 30.0 cm of wood | 3.60 | - | - | - | - | 37 % | 57 % | 92 % |
| wood 45 cm | 45.0 cm of wood | 5.40 | - | - | - | - | 5 % | 35 % | 88 % |
| wood 60 cm | 60.0 cm of wood | 7.20 | - | - | - | - | - | 14 % | 84 % |
| wood 80 cm | 80.0 cm of wood | 9.60 | - | - | - | - | - | - | 79 % |
| 1 pane | 4.0 cm of glass | 0.20 | 80 % | 91 % | 93 % | 94 % | 96 % | 98 % | 100 % |
| 2 panes | 8.0 cm of glass | 0.40 | 61 % | 81 % | 86 % | 88 % | 93 % | 95 % | 99 % |
| 4 panes | 16.0 cm of glass | 0.80 | 22 % | 63 % | 72 % | 75 % | 86 % | 90 % | 98 % |
| 8 panes | 32.0 cm of glass | 1.60 | - | 25 % | 44 % | 50 % | 72 % | 81 % | 96 % |
| earth bank | 160.0 cm of ground | 80.00 | - | - | - | - | - | - | - |
| hay bale | 130.4 cm of plant | 15.65 | - | - | - | - | - | - | 65 % |
| hedge | 4.0 cm of plant | 0.48 | 53 % | 78 % | 83 % | 85 % | 92 % | 94 % | 99 % |
| sandbags | 55.0 cm of ground | 27.50 | - | - | - | - | - | - | 39 % |
| carpeted floor | 30.0 cm of carpet | 3.60 | - | - | - | - | 37 % | 57 % | 92 % |
| wooden crate | 6.0 cm of wood | 0.72 | 30 % | 66 % | 75 % | 78 % | 87 % | 91 % | 98 % |
| two crates | 12.0 cm of wood | 1.44 | - | 33 % | 50 % | 55 % | 75 % | 83 % | 97 % |
| loaded pallet | 6.0 cm of wood | 0.72 | 30 % | 66 % | 75 % | 78 % | 87 % | 91 % | 98 % |
| drum | 11 mm of metal | 0.84 | 18 % | 61 % | 71 % | 74 % | 85 % | 90 % | 98 % |
| locker | 10 mm of metal | 0.80 | 22 % | 63 % | 72 % | 75 % | 86 % | 90 % | 98 % |
| machine | 2.4 cm of metal | 1.92 | - | 11 % | 33 % | 40 % | 66 % | 77 % | 96 % |
| partition | 2.0 cm of metal | 1.60 | - | 25 % | 44 % | 50 % | 72 % | 81 % | 96 % |
| shed wall | 2.4 cm of metal | 1.92 | - | 11 % | 33 % | 40 % | 66 % | 77 % | 96 % |
| container | 3.0 cm of metal | 2.40 | - | - | 16 % | 25 % | 58 % | 71 % | 95 % |
| board fence | 5.0 cm of wood | 0.60 | 41 % | 72 % | 79 % | 81 % | 89 % | 93 % | 99 % |
| bench | 8.4 cm of wood | 1.01 | 1 % | 53 % | 65 % | 68 % | 82 % | 88 % | 98 % |
| table top | 7.2 cm of wood | 0.87 | 15 % | 60 % | 70 % | 73 % | 85 % | 90 % | 98 % |
| counter | 6.0 cm of wood | 0.72 | 30 % | 66 % | 75 % | 78 % | 87 % | 91 % | 98 % |
| shelves | 6.0 cm of wood | 0.72 | 30 % | 66 % | 75 % | 78 % | 87 % | 91 % | 98 % |
| utility pole | 29.1 cm of wood | 3.50 | - | - | - | - | 39 % | 58 % | 92 % |
| tree trunk | 50.0 cm of wood | 6.00 | - | - | - | - | - | 28 % | 87 % |
| log pile | 164.9 cm of wood | 19.78 | - | - | - | - | - | - | 56 % |
| metal pillar | 10 mm of metal | 0.80 | 22 % | 63 % | 72 % | 75 % | 86 % | 90 % | 98 % |
| concrete pillar | 99.0 cm of concrete | 49.50 | - | - | - | - | - | - | - |
| road block | 110.0 cm of concrete | 55.00 | - | - | - | - | - | - | - |
| water tank | 2.4 cm of metal | 1.92 | - | 11 % | 33 % | 40 % | 66 % | 77 % | 96 % |
| skip | 10 mm of metal | 0.80 | 21 % | 63 % | 72 % | 75 % | 86 % | 90 % | 98 % |
| car: doors | 12 mm of metal | 0.96 | 6 % | 55 % | 67 % | 70 % | 83 % | 89 % | 98 % |
| car: engine | 71.2 cm of metal | 56.96 | - | - | - | - | - | - | - |
| car: windows | 2.1 cm of glass | 0.10 | 90 % | 95 % | 96 % | 97 % | 98 % | 99 % | 100 % |
| pickup: load bed | 4.0 cm of metal | 3.21 | - | - | - | - | 44 % | 62 % | 93 % |
| van: side | 12 mm of metal | 0.96 | 6 % | 55 % | 67 % | 70 % | 83 % | 89 % | 98 % |
| van: engine | 71.2 cm of metal | 56.96 | - | - | - | - | - | - | - |
| bus: side | 12 mm of metal | 0.96 | 6 % | 55 % | 67 % | 70 % | 83 % | 89 % | 98 % |
| lorry: box | 2.0 cm of metal | 1.60 | - | 25 % | 44 % | 50 % | 72 % | 81 % | 96 % |
| lorry: engine | 91.2 cm of metal | 72.96 | - | - | - | - | - | - | - |
| truck: load bed | 8 mm of metal | 0.64 | 37 % | 70 % | 78 % | 80 % | 89 % | 92 % | 99 % |
| forklift | 101.2 cm of metal | 80.96 | - | - | - | - | - | - | - |
| hay cart | 18.1 cm of wood | 2.17 | - | - | 24 % | 32 % | 62 % | 74 % | 95 % |

## The tests

`tools/wallbang.sh` and `tools/test.sh` run these. The numbers in them are what the server worked out, not what was typed in.

- of everything that fires, the heavy rifle hits hardest (Condor Heavy Rifle, standard, 45.0 N s)
- and birdshot by far the least (0.06 N s; the next least has 0.91)
- momentum is what the bullet weighs times how fast it leaves the barrel (5.0 g x 640 m/s = 3.20 N s for the carbine)
- a knife goes through nothing
- slugs are too wide to get further than a carbine's bullets, but further than an SMG's (2.69 to 3.05 N s against 3.20 and 2.49)
- the Bison gets further than the revolver and not as far as the big rifles (3.96 N s against 3.32 and 5.70)
- concrete and metal are the toughest, then wood, and glass the least
- the ground and grass are as tough as concrete, and leaves as wood
- a player is tougher than wood and less so than concrete
- and carpets are as tough as wood
- 6 cm of concrete take 3.00 N s: 0.5 for each
- and 4.24 at 45 degrees, where there is more of it in the way
- boards that touch are one (1.68 N s for 14 cm)
- where wood and metal are in the same place the metal counts (2.56 N s)
- a gap ends it
- with less momentum than that nothing gets through, with more it does
- nothing gets through what has no far side, such as the ground
- a crate of 1.2 m is two boards of 3 cm to a bullet (0.72 N s)
- a drum is two sheets of half a centimetre (0.80 N s)
- a player is 0.74 m through the chest and 0.45 through the head
- two on each side
- in the open a carbine bullet does 30
- behind 14 cm of wood 14 of that is left: the 48 % of its momentum it still has
- and the bullet flies on at 304 m/s, not 640
- so it gets there later (33 m in the time of 64)
- the heavy rifle keeps more behind the same boards (116 of 120)
- but not even that gets through 2 m of concrete, nor a slug
- a pistol bullet stays in 6 cm of concrete and gets through 2 cm of metal
- 2 cm of metal leave a slug 44 % of its speed, less than a carbine's bullet
- a crate leaves buckshot 30 % of its momentum, where a carbine keeps 78 %
- and stops birdshot
- and so does whoever it hits
- someone with their back to the far side of the boards is no safer
- two thin walls cost what they are thick together (25 % left)
- a wall someone leans on is not skipped (55 % left)
- a server can make wood and metal tougher and leave the rest
- and then those boards stop the carbine
- what makes no sense changes nothing
- a bullet through two windows does 26 behind them, not 30
- and both of them break
- any pellet breaks one, even one that stays in it
- it flies on at 560 m/s, not 640
- and has covered as much ground as it says
- the next one finds the windows gone and loses nothing
- one bullet through two people: 120 to the first, 71 to the second
- a player costs 18.50 N s through the chest
- and each of them is hit and paid for once
- the same when they stand inside each other's reach
- any other bullet stays in the first, and so does a slug ["Pocket Nine", "Kestrel Carbine", "Bison .50", "Goshawk Bolt Rifle"]
- one heavy bullet through two heads: two kills, and 400 points with the collateral
- only wounding the first pays nothing extra for the second (150)
- one shell counts as one shot, whichever pellet kills whom (2 kills, 400 points)
- two kills with two shots are just two kills (150, 150)

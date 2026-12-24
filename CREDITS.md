# Credits and licences

## Code

Everything under this repository that is source code (`.gd`, `.gdshader`,
`.sh`, project and scene files) is MIT licensed. See `LICENSE`.

## Assets

Game content (maps, weapon definitions, and any models, textures, sounds and
fonts added later) is licensed under
[Creative Commons Attribution-ShareAlike 4.0](https://creativecommons.org/licenses/by-sa/4.0/)
unless a row in the table below says otherwise.

Open Fire is an original game. Its name, maps, weapons, characters, sounds and
interface are its own. Nothing in this repository is taken from another game.

### What is in the repository today

Everything you see is built by code when the game starts. The gunshots,
blasts, footsteps, breaking glass and weapon-handling sounds are recordings
(listed further down); every other sound is synthesized:

| What | Where it comes from |
| --- | --- |
| Maps (Coldstore, Crossdock, Deepwell, Drydock, Flyover, Highsteel, Hothouse, Ridgeline, Terminus, Vespers, Range, Yard) | Built from simple shapes by `content/maps/*.gd` |
| Pictures of the maps in the vote (`assets/maps/`) | Taken in the game by `tests/map_pictures.gd` |
| Grid surface look, window glass, sky | `shared/maps/blockout.gdshader`, `shared/maps/glass.gdshader`, `client/fx/shatter.gdshader`, `shared/maps/sky.gdshader` |
| Weapons and first-person arms | Built from the numbers in `content/weapons/*.tres` by `client/player/gun_builder.gd` |
| Player characters | `client/player/character_model.gd`, `client/player/helmet_mesh.gd` |
| Gunshots, blasts, bouncing grenades, footsteps, breaking glass, and everything done to a gun by hand | Recordings in `assets/audio/sfx/`, cut and mixed by `tools/make_sfx.py` |
| The low note and the hiss in each blast and in the heavy rifle's shot, the knocks in the sounds of working it, the knock under each window, the notes and the knock in the kill sounds, the knock in each landing, and all of sliding (`slide_*.wav`) | Synthesized by `tools/make_sfx.py` and mixed with the recordings |
| Every other sound (hits, moving about, knife, throwing, interface) | Synthesized at startup by `client/audio/sfx.gd`, which also stands in for any recording that is missing |
| Interface | Godot's built-in font, laid out in `client/ui/` |
| Logo, icon and start screen (`assets/logo/`) | Drawn for Open Fire; the shapes are in `assets/logo/source/*.svg` |

### Rules for adding third-party assets

Add a row to the table below for every file or pack that you did not make.

- CC0 is preferred. CC BY and CC BY-SA are fine with attribution here.
- No "non-commercial" or "no-derivatives" licences. They are not open source.
- Nothing extracted from other games, and nothing with unclear redistribution
  terms (for example Mixamo animations or free sound-library bundles that
  forbid redistributing the raw files).

| Asset | Author | Licence | Source |
| --- | --- | --- | --- |
| `assets/audio/sfx/shot_*.wav` (all gunshots, plain and suppressed, except as below) | Still North Media: Ben Jaszczak et al., *The Free Firearm Sound Library* | CC0 1.0 | <https://opengameart.org/content/the-free-firearm-sound-library> |
| `assets/audio/sfx/shot_heavy_*.wav` (the heavy rifle: four shots of a real .50, with a rifle from the library above mixed in close by) | U.S. Marine Corps video by Lance Cpl. Oscar Ocampo, *V28 M107 .50-Caliber Rifle Range* (DOD_111640193). The appearance of U.S. Department of Defense visual information does not imply or constitute DoD endorsement | Public domain | <https://www.dvidshub.net/video/1003081/v28-m107-50-caliber-rifle-range> |
| the same files: the boom under each shot; and `mag_out_heavy.wav`, `mag_in_heavy.wav`, `bolt_action_heavy.wav` (the heavy rifle worked by hand) | USC Cinema and/or Sunset Editorial Collection, *SSE Library: GUNS* (Gun Shot very big, Loading a clip into a rifle, Cocking bolt action rifle indoors, Cock and fire empty rifle many takes) | CC0 1.0 | <https://archive.org/details/SSE_Library_GUNS> |
| `assets/audio/sfx/shot_carbine_short_*.wav` and `shot_pistol_heavy_*.wav` (the Swift and the Bison: an M4A1 and a .45 pistol) | U.S. Marine Corps video by Lance Cpl. Alexis B. Betances, *The 31st MEU's Force Reconnaissance Platoon Sends Rounds Down Range* (DOD_105856239). The appearance of U.S. Department of Defense visual information does not imply or constitute DoD endorsement | Public domain | <https://www.dvidshub.net/video/615204> |
| `assets/audio/sfx/shot_rifle_heavy_*.wav` (the Rook: an M110A1) | U.S. Air Force video by Airman 1st Class Delanie Brown, *M110A1 Squad Designated Marksmanship Rifle range day B-Roll* (DOD_110419343). The appearance of U.S. Department of Defense visual information does not imply or constitute DoD endorsement | Public domain | <https://www.dvidshub.net/video/929446> |
| `assets/audio/sfx/shot_rifle_long_*.wav` (the Kite: an M16A4) | U.S. Marine Corps video by Lance Cpl. Daniel Lobo, *India Company Table 2 Range* (DOD_103603126). The appearance of U.S. Department of Defense visual information does not imply or constitute DoD endorsement | Public domain | <https://www.dvidshub.net/video/480517> |
| `assets/audio/sfx/shot_pdw_*.wav` (the Hornet: an MP5) | U.S. Army video by Pierre-Etienne Courtejoie, *Healthcare Soldier Shoots with MP5 and M11 in PSD postures* (DOD_102383734). The appearance of U.S. Department of Defense visual information does not imply or constitute DoD endorsement | Public domain | <https://www.dvidshub.net/video/400111> |
| `assets/audio/sfx/shot_launcher_break_*.wav` (the Bullfrog: an M320) | U.S. Army video by Staff Sgt. Olivia Lauer, *B-ROLL: U.S. Army Soldiers conduct M320 and M500 qualification ranges in Estonia* (DOD_112220628). The appearance of U.S. Department of Defense visual information does not imply or constitute DoD endorsement | Public domain | <https://www.dvidshub.net/video/1033420/b-roll-us-army-soldiers-conduct-m320-and-m500-qualification-ranges-estonia> |
| `assets/audio/sfx/shot_launcher_[1-4].wav` (the launcher under a rifle: an M203), and two of the blasts of its grenades (`explosion_40mm_*.wav`) | U.S. Army video by Staff Sgt. Teddy Wade, *M203 Grenade Launcher Training at Forward Operating Base Airborne* (DOD_100056492). The appearance of U.S. Department of Defense visual information does not imply or constitute DoD endorsement | Public domain | <https://www.dvidshub.net/video/72137/m203-grenade-launcher-training-forward-operating-base-airborne> |
| the other two of those blasts | U.S. Marine Corps video by Lance Cpl. Christopher England, *3rd Force Recon Grenade Launcher Range: B-Roll* (DOD_107904028). The appearance of U.S. Department of Defense visual information does not imply or constitute DoD endorsement | Public domain | <https://www.dvidshub.net/video/760367/3rd-force-recon-grenade-launcher-range-b-roll> |
| `assets/audio/sfx/shot_*_sup_*.wav` (every suppressed shot: the crack on top, from a 7.62 mm rifle with a suppressor on) | U.S. Marine Corps video by Sgt. Trent A. Henry and Cpl. Joseph Helms, *B-Roll: Advanced Sniper Course 25-2* (DOD_111291052). The appearance of U.S. Department of Defense visual information does not imply or constitute DoD endorsement | Public domain | <https://www.dvidshub.net/video/976762> |
| the `carbine_short`, `pistol_heavy`, `rifle_heavy`, `rifle_long` and `pdw` sets: the thump under each, and the ring of the place after the two rifles | Still North Media, *The Free Firearm Sound Library* (as above) | CC0 1.0 | <https://opengameart.org/content/the-free-firearm-sound-library> |
| `assets/audio/sfx/mag_out.wav`, `mag_in.wav`, `rack.wav` | zer0_sol, *Handgun Reload Sound Effect* | CC0 1.0 | <https://opengameart.org/content/handgun-reload-sound-effect> |
| `assets/audio/sfx/pump.wav` | zer0_sol, *Shotgun Reload Sound Effects* | CC0 1.0 | <https://opengameart.org/content/shotgun-reload-sound-effects> |
| `assets/audio/sfx/bolt.wav` | Sound effects by DailySounds (<https://dailysounds.org>), *Real Foley SFX* (Rifle Cocking) | CC BY 4.0 | <https://dailysounds.org> |
| `assets/audio/sfx/bolt_light.wav`, `bolt_action.wav`, `cylinder.wav`, `shell_*.wav`, `dry_*.wav`, `equip.wav`, `ammo.wav` | Gary, *Handling Guns* (made for PARPG, submitted by qubodup) | CC BY-SA 3.0, adapted here under CC BY-SA 4.0 | <https://opengameart.org/content/handling-guns> |
| `assets/audio/sfx/step_*.wav`, `run_*.wav`, `land_*.wav` (boots walking, running and landing) | USC Cinema and/or Sunset Editorial Collection, *Red Library: Footsteps 2 and 4* (R10-50, R30-17) | CC0 1.0 | <https://archive.org/details/Red_Library_Footsteps_2>, <https://archive.org/details/Red_Library_Footsteps_4> |
| `assets/audio/sfx/glass_*.wav` (windows breaking) | USC Cinema and/or Sunset Editorial Collection, *Red Library: Crashes* (R28-11, R28-12, R28-13) | CC0 1.0 | <https://archive.org/details/Red_Library_Crashes> |
| the same files: the glass close by and the falling pieces | USC Cinema and/or Sunset Editorial Collection, *SSE Library: GLASS* (Small and medium glass breaking) | CC0 1.0 | <https://archive.org/details/SSE_Library_GLASS> |
| `assets/audio/sfx/explosion_*.wav` (grenades, near and far; under the films in the 40 mm ones) | USC Cinema and/or Sunset Editorial Collection, *SSE Library: EXPLOSIONS* (Grenade explodes, Hand grenade, Explosion good, Dynamite explosion, Single heavy explosions 1, Heavy explosions 2 takes, Incoming shells explosions) | CC0 1.0 | <https://archive.org/details/SSE_Library_EXPLOSIONS> |
| the same files: the crack at the front of the near ones | Still North Media, *The Free Firearm Sound Library* (as above) | CC0 1.0 | <https://opengameart.org/content/the-free-firearm-sound-library> |
| `assets/audio/sfx/bounce_*.wav` (a grenade landing), and the struck metal in `kill.wav` and `kill_head.wav` | rubberduck, *75 CC0 breaking / falling / hit sfx* | CC0 1.0 | <https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx> |

All of these were changed: cut to single events, mixed to one channel, faded,
filtered and levelled. `tools/make_sfx.py` holds every step and the exact
source file and time of each cut.

The `shot_*_sup_*.wav` files are how a gun sounds in the game with a suppressor on:
its own shot with the top rolled off, the crack of a real suppressed rifle in place
of that top, and 6 dB quieter in all.

Which real firearm each gun's shots were recorded from, as the library or the film names
them. The guns in the game are fictional and are not models of these. Each has a
recording of its own (two are of one shotgun, near and further away), and none
is made to sound like something else by playing it faster or slower. (Each shot
does vary by up to 4%, so that repeats do not sound alike.)

| Gun | Sound set | Recording |
| --- | --- | --- |
| Kestrel Carbine | `carbine` | AR-15, 5.56x45 |
| Swift Carbine | `carbine_short` | M4A1, 5.56x45 (film) |
| Shrike Burst Rifle | `burst` | Savage Model 10, .300 Blackout |
| Rook Rifle | `rifle_heavy` | M110A1, 7.62x51 (film) |
| Heron Battle Rifle | `battle` | Norinco SKS, 7.62x39 |
| Kite Rifle | `rifle_long` | M16A4, 5.56x45 (film) |
| Wasp SMG | `smg` | Carl Gustav M45, 9 mm |
| Cicada SMG | `smg_fast` | PPSh, 7.62x25 Tokarev |
| Hornet PDW | `pdw` | MP5, 9 mm (film) |
| Longreach DMR | `dmr` | Tikka T3, .30-06 |
| Merlin Scout Rifle | `scout` | Marlin 336, .30-30 |
| Goshawk Bolt Rifle | `bolt` | Mosin Nagant, 7.62x54 |
| Harrier Sniper Rifle | `sniper` | Arisaka, .30-06 |
| Condor Heavy Rifle | `heavy` | M107, .50 (the film), with Springfield 1917, .30-06 |
| Bramble Shotgun | `shotgun` | Benelli Nova, 12 gauge |
| Briar Double Barrel | `shotgun_double` | Mossberg Model 190, 12 gauge |
| Gorse Auto Shotgun | `shotgun_auto` | Winchester Model 12, 12 gauge |
| Bullfrog Launcher | `launcher_break` | M320 grenade launcher, 40 mm (film) |
| Grenade Launcher, under a rifle | `launcher` | M203 grenade launcher, 40 mm (film) |
| Badger LMG | `lmg` | AK-47, 7.62x39 |
| Locust LMG | `lmg_light` | Winchester Model 1894, .32 Special |
| Pocket Nine | `pistol` | Walther PPQ, 9 mm |
| Bison .50 | `pistol_heavy` | M45A1, .45 (film), with Mossberg Model 190, 12 gauge |
| Gnat Machine Pistol | `mpistol` | Bersa, .380 |
| Nettle Pocket Shotgun | `shotgun_short` | Mossberg Model 190 from further away, 12 gauge |
| Ridgeback Revolver | `revolver` | Smith & Wesson 642, .38 Special |

The boom under the Condor is a very big gun out of an old film library. The thump
under it, under the Ridgeback and under the Bison comes from the Mosin Nagant,
under the Shrike, the Swift and the Kite from the AR-15, under the Rook from the
Tikka T3, under the Hornet from the Carl Gustav and under the Gorse from the Benelli
Nova.

A note on the firearm library's licence: its own website is no longer online.
The CC0 terms above are as given on its OpenGameArt page, which was posted by
that site's administrator and quotes the project describing itself as an
"open source firearm sound effects library" funded on Kickstarter in 2013. A
copy on the Internet Archive carries the same CC0 tag.

## Engine

Open Fire runs on [Godot Engine](https://godotengine.org) (MIT), using the
Jolt physics module and ENet, both of which ship with Godot.

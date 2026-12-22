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
blasts, footsteps, breaking glass and most weapon-handling sounds are recordings
(listed further down); every other sound is synthesized:

| What | Where it comes from |
| --- | --- |
| Maps (Crossdock, Ridgeline, Coldstore, Vespers, Range) | Boxes and ramps placed by `content/maps/*.gd` |
| Grid surface look, window glass | `shared/maps/blockout.gdshader`, `shared/maps/glass.gdshader`, `client/fx/shatter.gdshader` |
| Weapons and first-person arms | Built from the numbers in `content/weapons/*.tres` by `client/player/gun_builder.gd` |
| Player characters | `client/player/character_model.gd`, `client/player/helmet_mesh.gd` |
| Gunshots, blasts, bouncing grenades, footsteps, breaking glass, magazine, slide, pump and bolt sounds | Recordings in `assets/audio/sfx/`, cut and mixed by `tools/make_sfx.py` |
| The low thump under each gunshot | Synthesized by `client/audio/sfx.gd` and played with the recording |
| The low note and the hiss in each blast, the knock under each window, the notes and the knock in the kill sounds | Synthesized by `tools/make_sfx.py` and mixed with the recordings |
| Every other sound (hits, knife, throwing, interface) | Synthesized at startup by `client/audio/sfx.gd`, which also stands in for any recording that is missing |
| Interface | Godot's built-in font, laid out in `client/ui/` |

### Rules for adding third-party assets

Add a row to the table below for every file or pack that you did not make.

- CC0 is preferred. CC BY and CC BY-SA are fine with attribution here.
- No "non-commercial" or "no-derivatives" licences. They are not open source.
- Nothing extracted from other games, and nothing with unclear redistribution
  terms (for example Mixamo animations or free sound-library bundles that
  forbid redistributing the raw files).

| Asset | Author | Licence | Source |
| --- | --- | --- | --- |
| `assets/audio/sfx/shot_*.wav` (all gunshots, plain and suppressed) | Still North Media: Ben Jaszczak et al., *The Free Firearm Sound Library* | CC0 1.0 | <https://opengameart.org/content/the-free-firearm-sound-library> |
| `assets/audio/sfx/mag_out.wav`, `mag_in.wav`, `rack.wav`, `bolt.wav` | zer0_sol, *Handgun Reload Sound Effect* | CC0 1.0 | <https://opengameart.org/content/handgun-reload-sound-effect> |
| `assets/audio/sfx/pump.wav` | zer0_sol, *Shotgun Reload Sound Effects* | CC0 1.0 | <https://opengameart.org/content/shotgun-reload-sound-effects> |
| `assets/audio/sfx/bolt_action.wav` | Gary, *Handling Guns* (made for PARPG, submitted by qubodup) | CC BY-SA 3.0, adapted here under CC BY-SA 4.0 | <https://opengameart.org/content/handling-guns> |
| `assets/audio/sfx/step_*.wav` (footsteps) | Fantozzi, *Fantozzi's Footsteps (Grass/Sand & Stone)*, the stone steps (submitted by qubodup) | CC0 1.0 | <https://opengameart.org/content/fantozzis-footsteps-grasssand-stone> |
| `assets/audio/sfx/glass_*.wav` (windows breaking) | USC Cinema and/or Sunset Editorial Collection, *Red Library: Crashes* (R28-11, R28-12, R28-13) | CC0 1.0 | <https://archive.org/details/Red_Library_Crashes> |
| the same files: the glass close by and the falling pieces | USC Cinema and/or Sunset Editorial Collection, *SSE Library: GLASS* (Small and medium glass breaking) | CC0 1.0 | <https://archive.org/details/SSE_Library_GLASS> |
| `assets/audio/sfx/explosion_*.wav` (grenades, near and far) | USC Cinema and/or Sunset Editorial Collection, *SSE Library: EXPLOSIONS* (Grenade explodes, Hand grenade, Explosion good, Dynamite explosion, Single heavy explosions 1, Heavy explosions 2 takes, Incoming shells explosions) | CC0 1.0 | <https://archive.org/details/SSE_Library_EXPLOSIONS> |
| the same files: the crack at the front of the near ones | Still North Media, *The Free Firearm Sound Library* (as above) | CC0 1.0 | <https://opengameart.org/content/the-free-firearm-sound-library> |
| `assets/audio/sfx/bounce_*.wav` (a grenade landing), and the struck metal in `kill.wav` and `kill_head.wav` | rubberduck, *75 CC0 breaking / falling / hit sfx* | CC0 1.0 | <https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx> |

All of these were changed: cut to single events, mixed to one channel, faded,
filtered and levelled. `tools/make_sfx.py` holds every step and the exact
source file and time of each cut.

Which real firearm each gunshot was recorded from (the weapons in the game are
fictional and are not models of these):

| Sound set | Recording |
| --- | --- |
| `carbine` | AR-15, 5.56 mm |
| `battle` | SKS, 7.62 mm |
| `lmg` | AK-47, 7.62 mm |
| `smg` | Carl Gustav M45, 9 mm |
| `dmr` | Tikka T3, .30-06 |
| `bolt` | Mosin Nagant, 7.62 mm |
| `shotgun` | Benelli Nova, 12 gauge |
| `pistol` | Walther PPQ, 9 mm |
| `mpistol` | PPSh, 7.62 mm Tokarev |
| `revolver` | Smith & Wesson 642, .38 Special |

A note on the firearm library's licence: its own website is no longer online.
The CC0 terms above are as given on its OpenGameArt page, which was posted by
that site's administrator and quotes the project describing itself as an
"open source firearm sound effects library" funded on Kickstarter in 2013. A
copy on the Internet Archive carries the same CC0 tag.

## Engine

Open Fire runs on [Godot Engine](https://godotengine.org) (MIT), using the
Jolt physics module and ENet, both of which ship with Godot.

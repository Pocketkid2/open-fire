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

There are no imported asset files yet. Everything you see and hear is built by
code when the game starts:

| What | Where it comes from |
| --- | --- |
| Maps (Crossdock, Range) | Boxes and ramps placed by `content/maps/*.gd` |
| Grid surface look | `shared/maps/blockout.gdshader` |
| Weapons and first-person arms | Built from the numbers in `content/weapons/*.tres` by `client/player/gun_builder.gd` |
| Player characters | `client/player/character_model.gd` |
| All sounds | Synthesized at startup by `client/audio/sfx.gd` |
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
| *(none yet)* | | | |

## Engine

Open Fire runs on [Godot Engine](https://godotengine.org) (MIT), using the
Jolt physics module and ENet, both of which ship with Godot.

class_name GameMode
extends RefCounted
## What a round is about. Where on a map it is fought over is up to the map
## (MapBase.point_spots and hill_spots), and how a place is taken to Objective.

const DEATHMATCH := 0
const POINT := 1
const HILL := 2

## What each is called on the command line.
const NAMES: Array[String] = ["deathmatch", "point", "hill"]
const TITLES: Array[String] = ["Deathmatch", "Point", "Hill"]
const ABOUT: Array[String] = [
	"Every elimination scores.",
	"Take A, B and C. Each one scores for as long as you hold it.",
	"Take the hill in the middle. It scores for as long as you hold it.",
]
## The team score that ends a round.
const LIMITS: Array[int] = [50, 300, 200]


static func title(mode: int) -> String:
	return TITLES[mode] if mode >= 0 and mode < TITLES.size() else ""


## The one called `mode_name`, or any of them.
static func pick(mode_name: String, rng: RandomNumberGenerator) -> int:
	var named := NAMES.find(mode_name.to_lower())
	return named if named >= 0 else rng.randi() % NAMES.size()


## Whether `map` has the places for it.
static func fits(mode: int, map: MapBase) -> bool:
	match mode:
		POINT:
			return not map.point_draws().is_empty()
		HILL:
			return not map.hill_spots.is_empty()
	return true

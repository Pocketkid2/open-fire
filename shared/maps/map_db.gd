class_name MapDB
extends RefCounted
## Known maps. A map is either a script that builds itself (blockout maps) or a
## scene whose root extends MapBase.

const MAPS := {
	"coldstore": "res://content/maps/coldstore.gd",
	"crossdock": "res://content/maps/crossdock.gd",
	"drydock": "res://content/maps/drydock.gd",
	"flyover": "res://content/maps/flyover.gd",
	"highsteel": "res://content/maps/highsteel.gd",
	"hothouse": "res://content/maps/hothouse.gd",
	"range": "res://content/maps/range.gd",
	"ridgeline": "res://content/maps/ridgeline.gd",
	"terminus": "res://content/maps/terminus.gd",
	"vespers": "res://content/maps/vespers.gd",
}
## What the map picker shows for each one.
const TITLES := {
	"coldstore": "Coldstore · warehouse, 130 × 90 m",
	"crossdock": "Crossdock · freight yard, 104 × 68 m",
	"drydock": "Drydock · ferry and gantry crane, 150 × 90 m",
	"flyover": "Flyover · stacked freeways, 150 × 100 m",
	"highsteel": "Highsteel · tower and cranes, 100 × 84 m",
	"hothouse": "Hothouse · glasshouses and gardens, 132 × 82 m",
	"range": "Range · open test ground, 90 × 60 m",
	"ridgeline": "Ridgeline · open country, 280 × 190 m",
	"terminus": "Terminus · underground station, 130 × 53 m",
	"vespers": "Vespers · cathedral, 120 × 77 m",
}
## What to expect there, in two short lines, for players who vote on the next one.
const ABOUT := {
	"coldstore": "A warehouse: tall racks, cold rooms, catwalks and a tunnel.",
	"crossdock": "A small freight yard: containers around a covered loading dock.",
	"drydock": "A ferry to fight through, from the engine room to the bridge.",
	"flyover": "Stacked freeways over a street market and its subways.",
	"highsteel": "A tower being built: five floors, open lift shafts and two cranes.",
	"hothouse": "Glasshouses full of panes to break, a treetop walk and gardens.",
	"range": "Flat open ground for testing.",
	"ridgeline": "Open country for big teams: a hamlet, a farm and a ridge.",
	"terminus": "An underground station: galleries above, trains below.",
	"vespers": "A cathedral with galleries, a tower room, a crypt and cloisters.",
}
## Made by tests/map_pictures.gd, for every map players can vote for.
const PICTURE := "res://assets/maps/%s.webp"
## Only played when somebody asks for them by name: never offered in a vote or in
## the menu, and never drawn. Crossdock is small, and the Range is for testing.
const BY_NAME_ONLY: Array[String] = ["crossdock", "range"]


static func title(map_name: String) -> String:
	return TITLES.get(map_name, map_name.capitalize())


## Just the name, without what it is and how big.
static func short_title(map_name: String) -> String:
	return title(map_name).get_slice(" · ", 0)


## How big it is, as in "130 × 90 m".
static func size_text(map_name: String) -> String:
	return title(map_name).get_slice(", ", 1)


static func about(map_name: String) -> String:
	return ABOUT.get(map_name, "")


## A view of the map, or null when there is none.
static func picture(map_name: String) -> Texture2D:
	var path := PICTURE % map_name
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## The maps to play on: what players vote between, and what a match starts on when
## nobody has said. A vote is sent as a place in this list, which is the same on
## both sides because both run the same build.
static func ballot() -> Array[String]:
	var out: Array[String] = []
	for map_name: String in MAPS:
		if not BY_NAME_ONLY.has(map_name):
			out.append(map_name)
	return out


## `map_name` if there is one called that, or any of the maps to play on.
static func pick(map_name: String, rng: RandomNumberGenerator) -> String:
	if MAPS.has(map_name):
		return map_name
	var from := ballot()
	return from[rng.randi() % from.size()]


static func instantiate(map_name: String) -> MapBase:
	var res := load(MAPS[map_name])
	var map: MapBase
	if res is PackedScene:
		map = res.instantiate() as MapBase
	else:
		map = res.new() as MapBase
	map.name = "Map"
	return map

class_name MapDB
extends RefCounted
## Known maps. A map is either a script that builds itself (blockout maps) or a
## scene whose root extends MapBase.

const MAPS := {
	"coldstore": "res://content/maps/coldstore.gd",
	"crossdock": "res://content/maps/crossdock.gd",
	"deepwell": "res://content/maps/deepwell.gd",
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
	"coldstore": "Coldstore · frozen-goods park, 320 × 260 m",
	"crossdock": "Crossdock · rail and road terminal, 320 × 256 m",
	"deepwell": "Deepwell · desert outposts, 320 × 260 m",
	"drydock": "Drydock · shipyard, 320 × 256 m",
	"flyover": "Flyover · stacked freeways, 320 × 256 m",
	"highsteel": "Highsteel · tower and cranes, 320 × 260 m",
	"hothouse": "Hothouse · botanical garden, 320 × 256 m",
	"range": "Range · test ground, 340 × 240 m",
	"ridgeline": "Ridgeline · castle and valleys, 344 × 280 m",
	"terminus": "Terminus · station and its quarter, 320 × 250 m",
	"vespers": "Vespers · cathedral and walled town, 320 × 251 m",
}
## What to expect there, in two short lines, for players who vote on the next one.
const ABOUT := {
	"coldstore": "A cold warehouse, rail yard and docks in snow.",
	"crossdock": "Wagons, containers and a long loading dock.",
	"deepwell": "A pumping station in the dunes, with tunnels.",
	"drydock": "A ferry in dry dock, with slipway and jetty.",
	"flyover": "Stacked freeways over a market and drains.",
	"highsteel": "A tower going up, with cranes and a pit.",
	"hothouse": "A palm house, a lake, a maze and tunnels.",
	"range": "Firing lanes, distances and every material to shoot through.",
	"ridgeline": "A castle and a farm over a rail tunnel.",
	"terminus": "A great station at dusk, trains below.",
	"vespers": "A cathedral, its crypt and the town round it.",
}
## Made by tests/map_pictures.gd, for every map players can vote for.
const PICTURE := "res://assets/maps/%s.webp"
## Only played when somebody asks for them by name: never offered in a vote or in
## the menu, and never drawn.
const BY_NAME_ONLY: Array[String] = ["range"]
## Not a map to play on: what is behind the main menu, and where tests run.
const YARD := "yard"
const YARD_PATH := "res://content/maps/yard.gd"


static func has(map_name: String) -> bool:
	return MAPS.has(map_name) or map_name == YARD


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
	if has(map_name):
		return map_name
	var from := ballot()
	return from[rng.randi() % from.size()]


static func instantiate(map_name: String) -> MapBase:
	var res := load(MAPS.get(map_name, YARD_PATH))
	var map: MapBase
	if res is PackedScene:
		map = res.instantiate() as MapBase
	else:
		map = res.new() as MapBase
	map.name = "Map"
	return map

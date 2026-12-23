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
const DEFAULT := "crossdock"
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
## Never offered when players vote on the next map: the Range is for testing.
const NOT_VOTED: Array[String] = ["range"]


static func title(map_name: String) -> String:
	return TITLES.get(map_name, map_name.capitalize())


## Just the name, without what it is and how big.
static func short_title(map_name: String) -> String:
	return title(map_name).get_slice(" · ", 0)


## The maps players can vote for. A vote is sent as a place in this list, which
## is the same on both sides because both run the same build.
static func ballot() -> Array[String]:
	var out: Array[String] = []
	for map_name: String in MAPS:
		if not NOT_VOTED.has(map_name):
			out.append(map_name)
	return out


static func instantiate(map_name: String) -> MapBase:
	var path: String = MAPS.get(map_name, MAPS[DEFAULT])
	var res := load(path)
	var map: MapBase
	if res is PackedScene:
		map = res.instantiate() as MapBase
	else:
		map = res.new() as MapBase
	map.name = "Map"
	return map

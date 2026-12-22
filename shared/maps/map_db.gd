class_name MapDB
extends RefCounted
## Known maps. A map is either a script that builds itself (blockout maps) or a
## scene whose root extends MapBase.

const MAPS := {
	"coldstore": "res://content/maps/coldstore.gd",
	"crossdock": "res://content/maps/crossdock.gd",
	"range": "res://content/maps/range.gd",
	"ridgeline": "res://content/maps/ridgeline.gd",
	"vespers": "res://content/maps/vespers.gd",
}
const DEFAULT := "crossdock"
## What the map picker shows for each one.
const TITLES := {
	"coldstore": "Coldstore · warehouse, 130 × 90 m",
	"crossdock": "Crossdock · freight yard, 104 × 68 m",
	"range": "Range · open test ground, 90 × 60 m",
	"ridgeline": "Ridgeline · open country, 280 × 190 m",
	"vespers": "Vespers · cathedral, 120 × 77 m",
}


static func title(map_name: String) -> String:
	return TITLES.get(map_name, map_name.capitalize())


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

class_name MapDB
extends RefCounted
## Known maps. A map is either a script that builds itself (blockout maps) or a
## scene whose root extends MapBase.

const MAPS := {
	"crossdock": "res://content/maps/crossdock.gd",
	"range": "res://content/maps/range.gd",
}
const DEFAULT := "crossdock"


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

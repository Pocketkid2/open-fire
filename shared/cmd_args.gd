class_name CmdArgs
extends RefCounted
## Command-line options, written as --name or --name=value. Put them after a
## bare "--" so the engine leaves them alone:
##   godot --headless --path . -- --server --bots=10

static var _args := {}
static var _parsed := false


static func _parse() -> void:
	if _parsed:
		return
	_parsed = true
	for a: String in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			continue
		var body := a.substr(2)
		var eq := body.find("=")
		if eq < 0:
			_args[body] = ""
		else:
			_args[body.substr(0, eq)] = body.substr(eq + 1)


static func has(name: String) -> bool:
	_parse()
	return _args.has(name)


static func get_string(name: String, fallback := "") -> String:
	_parse()
	var v: String = _args.get(name, "")
	return v if v != "" else fallback


static func get_int(name: String, fallback := 0) -> int:
	_parse()
	var v: String = _args.get(name, "")
	return int(v) if v.is_valid_int() else fallback


static func get_float(name: String, fallback := 0.0) -> float:
	_parse()
	var v: String = _args.get(name, "")
	return float(v) if v.is_valid_float() else fallback

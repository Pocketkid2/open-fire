extends Node
## Entry point. Decides from the command line whether this process is a
## dedicated server, a client joining a server, or the main menu.
##
## Options go after a bare "--":
##   godot --path . -- --quickplay
##
##   --server                 run a dedicated server (use with --headless)
##     --help                 with --server: list the server's options and quit
##     --port=27565           UDP port
##     --bots=32              bots top the match up to this many players
##     --skill=0.5            bot difficulty, 0 easy .. 1 hard
##     --damage=1.0           multiply all damage, 0.5 to 2, for testing
##     --toughness=wood:0.2   how hard things are to shoot through (see Surface)
##     --map=vespers          the first map (any of them otherwise); players vote on the
##                            ones after it
##     --mode=hill            the first mode: deathmatch, point or hill (any of them
##                            otherwise); players vote on the ones after it
##     --score-limit=50 --point-limit=300 --hill-limit=200 --round-time=600
##     --no-day-cycle         every map stays at its own time of day
##     --per-address=8        most connections from one internet address
##     --password=WORD        let in only those who know it
##     --stats                print a status line every 5 seconds
##     --quit-when-empty      shut down after the last human leaves
##     --no-hibernate         play on with nobody there (otherwise the match pauses)
##   --connect=host[:port]    join a server straight away
##     --password=WORD        what it asks for, if it does
##   --quickplay              start a private server with bots and join it
##     --map=vespers --mode=hill
##                            (the menu's pickers otherwise)
##     --damage=1.0           (the menu's slider otherwise)
##     --toughness=wood:0.2
##     --no-day-cycle
##     --name=Player
##     --team=orange          the side to ask for (orange or blue)
##     --primary="Wasp SMG" --sidearm="Pocket Nine" --attach="Reflex Sight,Suppressor"
##     --melee="Hatchet" --grenade="Smoke Grenade"
##   --sounds=/path/to/folder use the sound files in it instead of the game's own
##                            of the same names (several folders: a,b)
##   --build-id               print this copy's build id and quit (a server only
##                            admits clients with the same one)
##   --write-build-id         also save it to build_id.txt, for exported builds
##   --net-lag=40 --net-jitter=10 --net-loss=0.02
##                            simulate a bad connection on everything this side sends
##
## For automated tests:
##   --selftest-input         feed synthetic key and mouse events through the real
##                            input path and report what the game did with them
##   --autopilot              the client plays itself (--autopilot=range stands and shoots)
##   --bot-mode=strafe        server: bots become target dummies ("still" or "strafe")
##   --bot-team=1             server: all bots on one team, humans on the other
##   --no-lagcomp             server: turn lag compensation off, to measure its effect
##   --duration=30            quit after this many seconds
##   --screenshot=out.png --screenshot-at=5
##                            (--screenshot-at=score waits for the first points earned)
##   --menu-shot=out.png      screenshot the main menu and quit (--menu-page=3 for the graphics page)
##   --shot-report            say what each shot of yours went through, as on the Range
##   --hitch-log              print every frame that takes longer than 30 ms

const QUICKPLAY_PORT_BASE := 27600
## Behind the menu: small, so that it costs an old machine little.
const BACKDROP_MAP := MapDB.YARD
## What a dedicated server uses when an option is left out.
const SERVER_MAX_PLAYERS := 16
const SERVER_SKILL := 0.5
const SERVER_BOTS := 32
const SERVER_ROUND_TIME := 600

var _client: GameClient
var _menu: MainMenu
var _stats_bar: StatsBar
var _backdrop: Node3D
var _backdrop_map: MapBase
var _backdrop_cam: Camera3D
var _backdrop_t := 0.0
var _server_pid := -1
var _pending_message := ""
var _shot_on_score := ""


func _ready() -> void:
	Engine.physics_ticks_per_second = NetConfig.TICK_RATE
	Engine.max_physics_steps_per_frame = 8
	if CmdArgs.has("build-id") or CmdArgs.has("write-build-id"):
		if CmdArgs.has("write-build-id"):
			print("build_id.txt: ", error_string(BuildInfo.write_stamp()))
		print("BUILD ", BuildInfo.id())
		get_tree().quit()
		return
	if CmdArgs.has("server"):
		if CmdArgs.has("help"):
			print(server_help())
			get_tree().quit()
			return
		if CmdArgs.has("password") and CmdArgs.get_string("password").strip_edges() == "":
			# Better none than one that everybody can join, against somebody's wish.
			printerr("Which password? Write it like this: --password=WORD. Without the option anybody can join.")
			get_tree().quit(1)
			return
		_start_server()
		return

	Settings.load_settings()
	Settings.apply_volume()
	Graphics.apply(get_tree())
	ClientInput.setup_actions()
	WeaponDB.load_all()
	get_tree().set_auto_accept_quit(false)
	_stats_bar = StatsBar.new()
	add_child(_stats_bar)
	if Updates.packaged():
		add_child(Updates.new())
	if OS.has_feature("macos"):
		add_child(MacMouse.new())

	var duration := CmdArgs.get_float("duration")
	if duration > 0.0:
		get_tree().create_timer(duration).timeout.connect(_finish_test)
		# Stop a self-playing client shooting a little early, so every shot it
		# counted has been answered by the server when the totals are printed.
		get_tree().create_timer(maxf(duration - 1.5, 0.0)).timeout.connect(func() -> void:
			if _client and _client.input and _client.input.autopilot:
				_client.input.autopilot.cease_fire = true)
	# --screenshot-at takes one time or several: 5 or 5,9,13 (files get _1, _2 ...).
	var shot := CmdArgs.get_string("screenshot")
	if shot != "":
		var times := CmdArgs.get_string("screenshot-at", "4").split(",", false)
		if times.size() == 1 and times[0] == "score":
			times.clear()
			_shot_on_score = shot
		for i in times.size():
			var path := shot if times.size() == 1 else "%s_%d.%s" % [shot.get_basename(), i + 1, shot.get_extension()]
			get_tree().create_timer(float(times[i])).timeout.connect(func() -> void: _screenshot(path))

	if CmdArgs.has("connect"):
		_join(CmdArgs.get_string("connect", "127.0.0.1"))
	elif CmdArgs.has("quickplay"):
		_quick_play(CmdArgs.get_int("bots", Settings.bots), CmdArgs.get_float("skill", Settings.bot_skill),
				CmdArgs.get_float("damage", Settings.damage))
	else:
		_show_menu()
		var menu_shot := CmdArgs.get_string("menu-shot")
		if menu_shot != "":
			_menu.options.show_page(CmdArgs.get_int("menu-page"))
			get_tree().create_timer(1.5).timeout.connect(func() -> void:
				await _screenshot(menu_shot)
				_quit())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_F11 and not CmdArgs.has("server"):
		var win := get_window()
		win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _shot_on_score != "" and _client and _client.stat_score > 0:
		var path := _shot_on_score
		_shot_on_score = ""
		get_tree().create_timer(0.25).timeout.connect(func() -> void: _screenshot(path))
	if _backdrop_cam:
		# Slow orbit around the map behind the menu.
		_backdrop_t += delta * 0.045
		var r := 46.0
		_backdrop_cam.position = Vector3(cos(_backdrop_t) * r, 17.0 + sin(_backdrop_t * 0.7) * 3.0, sin(_backdrop_t) * r * 0.75)
		_backdrop_cam.look_at(Vector3(0.0, 2.0, 0.0), Vector3.UP)


# ------------------------------------------------------------------ server

func _start_server() -> void:
	# A dedicated server has nothing to draw, so cap the idle loop. 240 Hz keeps
	# tick timing within about 4 ms while leaving the CPU almost idle.
	Engine.max_fps = 240
	var server := GameServer.new()
	server.name = "Server"
	server.port = CmdArgs.get_int("port", NetConfig.DEFAULT_PORT)
	server.fill = clampi(CmdArgs.get_int("bots", SERVER_BOTS), 0, NetConfig.MAX_PLAYERS)
	server.max_players = clampi(CmdArgs.get_int("max-players", SERVER_MAX_PLAYERS), 1, NetConfig.MAX_PLAYERS)
	server.per_address = maxi(CmdArgs.get_int("per-address", server.per_address), 1)
	server.door = Door.new("user://")
	server.door.password = CmdArgs.get_string("password").strip_edges()
	server.bot_skill = clampf(CmdArgs.get_float("skill", SERVER_SKILL), 0.0, 1.0)
	server.damage_mult = clampf(CmdArgs.get_float("damage", 1.0), GameServer.DAMAGE_LEAST, GameServer.DAMAGE_MOST)
	server.map_name = CmdArgs.get_string("map")
	var draw := RandomNumberGenerator.new()
	draw.randomize()
	server.mode = GameMode.pick(CmdArgs.get_string("mode"), draw)
	server.limits = [CmdArgs.get_int("score-limit", GameMode.LIMITS[0]), CmdArgs.get_int("point-limit", GameMode.LIMITS[1]), CmdArgs.get_int("hill-limit", GameMode.LIMITS[2])]
	for i in server.limits.size():
		server.limits[i] = clampi(server.limits[i], 1, 65535)
	server.round_seconds = maxi(CmdArgs.get_int("round-time", SERVER_ROUND_TIME), 10)
	server.clock.running = not CmdArgs.has("no-day-cycle")
	server.print_stats = CmdArgs.has("stats")
	server.quit_when_empty = CmdArgs.has("quit-when-empty")
	server.hibernates = not CmdArgs.has("no-hibernate") and not server.quit_when_empty
	server.net_lag_ms = CmdArgs.get_float("net-lag")
	server.net_jitter_ms = CmdArgs.get_float("net-jitter")
	server.net_loss = CmdArgs.get_float("net-loss")
	server.bot_mode = CmdArgs.get_string("bot-mode")
	server.bot_team = CmdArgs.get_int("bot-team", -1)
	server.lag_compensation = not CmdArgs.has("no-lagcomp")
	for entry in Surface.use(CmdArgs.get_string("toughness")):
		push_warning("--toughness: '%s' is not <material>:<number>. The materials are %s." % [entry, ", ".join(Surface.NAMES)])
	add_child(server)
	if not server.quit_when_empty:
		print("You can kick and ban on the Players page of the Esc menu, from this computer. From another one it asks for the admin word, which is in %s" % server.door.word_file())
	if Updates.packaged():
		var updates := Updates.new()
		updates.server = server
		add_child(updates)
	var duration := CmdArgs.get_float("duration")
	if duration > 0.0:
		get_tree().create_timer(duration).timeout.connect(func() -> void: get_tree().quit())


## Every option a dedicated server takes, for `tools/server.sh --help`. A unit
## test checks that nothing _start_server() reads is missing from it.
static func server_help() -> String:
	var maps: PackedStringArray = []
	var names: Array = MapDB.MAPS.keys()
	names.sort()
	for map_name: String in names:
		maps.append("                                      %-10s %s" % [map_name, MapDB.title(map_name)])
	var row := func(option: String, fallback: String, meaning: String) -> String:
		return "  %-22s%-10s%s" % [option, fallback, meaning]
	var most := NetConfig.MAX_PLAYERS
	return "\n".join(PackedStringArray([
		"Open Fire dedicated server, build %s" % BuildInfo.id(),
		"",
		"  OpenFire --headless -- --server [options]           the download, which updates itself",
		"  tools/server.sh [options]                           the project's files",
		"  godot --headless --path . -- --server [options]     the same (Windows: godot_console)",
		"",
		"  Option                Default   Meaning",
		"",
		"Match",
		row.call("--map=NAME", "any", "The first map; players vote on the next in the Esc menu."),
		row.call("", "", "Never %s unless you ask for it. One of:" % " or ".join(MapDB.BY_NAME_ONLY)),
		"\n".join(maps),
		row.call("--mode=NAME", "any", "The first mode: %s. Voted on as well" % ", ".join(GameMode.NAMES)),
		row.call("--bots=N", str(SERVER_BOTS), "Bots fill the match up to N players and leave as people"),
		row.call("", "", "join, 0 to %d" % most),
		row.call("--skill=X", str(SERVER_SKILL), "Bot difficulty, 0 (easy) to 1 (hard)"),
		row.call("--max-players=N", str(SERVER_MAX_PLAYERS), "Most people let in, 1 to %d" % most),
		row.call("--score-limit=N", str(GameMode.LIMITS[0]), "A deathmatch ends when a team has this many eliminations"),
		row.call("--point-limit=N", str(GameMode.LIMITS[1]), "A round of Point ends at this score. A point pays 1 every"),
		row.call("", "", "%.0f seconds to the team that holds it" % Objective.POINT_PAYS),
		row.call("--hill-limit=N", str(GameMode.LIMITS[2]), "And one of Hill at this. The hill pays 1 a second"),
		row.call("--round-time=SECONDS", str(SERVER_ROUND_TIME), "or after this long, whichever comes first"),
		row.call("--no-day-cycle", "off", "Each map stays at its own time of day. Otherwise a round"),
		row.call("", "", "starts at any hour, and a day goes by in %.0f minutes" % DayClock.DAY_MINUTES),
		"",
		"Network",
		row.call("--port=N", str(NetConfig.DEFAULT_PORT), "UDP port. Open or forward it for players outside your network"),
		row.call("--per-address=N", "8", "Most people let in from one internet address"),
		row.call("--password=WORD", "none", "Let in only those who know it. The game asks for it once, and"),
		row.call("", "", "not at all on this computer. Without it anybody can join"),
		"",
		"Kick and ban: on the Players page of the Esc menu. From this computer you can at",
		"once. From another one, type the admin word there. It and the bans are in",
		"  " + ProjectSettings.globalize_path("user://" + Door.WORD),
		"  " + ProjectSettings.globalize_path("user://" + Door.BANS),
		"",
		"Running",
		row.call("--stats", "off", "Print tick time and traffic every 5 seconds. Always on"),
		row.call("", "", "in tools/server.sh"),
		row.call("--quit-when-empty", "off", "Shut down when the last person leaves"),
		row.call("--no-hibernate", "off", "Let the bots play on with nobody there. Otherwise the match"),
		row.call("", "", "pauses until somebody connects, and the server rests"),
		row.call("--no-update", "off", "Stay with this version. Otherwise the download gets new"),
		row.call("", "", "ones by itself when nobody is there"),
		row.call("--duration=SECONDS", "off", "Shut down after this long"),
		row.call("--build-id", "", "Print this copy's build id and quit. Players need the same one"),
		row.call("--help", "", "Print this and quit"),
		"",
		"Testing",
		row.call("--damage=X", "1.0", "Multiply all damage, %.1f to %.1f" % [GameServer.DAMAGE_LEAST, GameServer.DAMAGE_MOST]),
		row.call("--toughness=LIST", "", "How hard things are to shoot through, in N s for each cm:"),
		row.call("", "", "--toughness=concrete:%s,metal:%s,wood:%s,glass:%s" % [Surface.TOUGHNESS[Surface.CONCRETE], Surface.TOUGHNESS[Surface.METAL], Surface.TOUGHNESS[Surface.WOOD], Surface.TOUGHNESS[Surface.GLASS]]),
		row.call("", "", "is how it comes; see docs/WALLBANG.md"),
		row.call("--net-lag=MS", "0", "Delay everything the server sends by this much"),
		row.call("--net-jitter=MS", "0", "Vary that delay by up to this much"),
		row.call("--net-loss=X", "0", "Drop this share of what it sends, 0 to 1"),
		row.call("--bot-mode=MODE", "", "Bots become target dummies: still or strafe"),
		row.call("--bot-team=N", "", "All bots on team 0 or 1, people on the other"),
		row.call("--no-lagcomp", "off", "Turn lag compensation off"),
		"",
		"Examples",
		"  tools/server.sh --map=ridgeline --mode=point --bots=24 --max-players=32",
		"  tools/server.sh --port=27570 --bots=0 --score-limit=75 --round-time=900",
		"  tools/server.sh --map=coldstore --skill=0.8 --quit-when-empty",
	]))


# ------------------------------------------------------------------ menu

## `asks` is the address of a server that wants a password.
func _show_menu(message := "", asks := "") -> void:
	_drop_client()
	_stop_local_server()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _backdrop == null:
		_backdrop = Node3D.new()
		add_child(_backdrop)
		_backdrop_map = MapDB.instantiate(BACKDROP_MAP)
		_backdrop_map.for_bots = false
		_backdrop.add_child(_backdrop_map)
		_backdrop_cam = Camera3D.new()
		_backdrop_cam.fov = 55.0
		_backdrop.add_child(_backdrop_cam)
		_backdrop_cam.add_child(OcclusionSheet.new())
		_backdrop_cam.make_current()
	if _menu == null:
		var layer := CanvasLayer.new()
		layer.name = "MenuLayer"
		add_child(layer)
		_menu = MainMenu.new()
		layer.add_child(_menu)
		_menu.quick_play.connect(_quick_play)
		_menu.join_server.connect(_join)
		_menu.quit_game.connect(_quit)
	_menu.set_status(message)
	if asks != "":
		_menu.ask_password(asks)


func _hide_menu() -> void:
	if _menu:
		_menu.get_parent().queue_free()
		_menu = null
	if _backdrop:
		_backdrop.queue_free()
		_backdrop = null
		_backdrop_map = null
		_backdrop_cam = null


func _quick_play(players: int, skill: float, damage: float) -> void:
	_stop_local_server()
	var port := QUICKPLAY_PORT_BASE + randi() % 300
	var args := PackedStringArray(["--headless"])
	if not OS.has_feature("template"):
		# Running from the project folder rather than an exported build.
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--", "--server", "--port=%d" % port, "--bots=%d" % clampi(players, 1, NetConfig.MAX_PLAYERS),
			"--skill=%.2f" % skill, "--damage=%.2f" % damage,
			"--map=%s" % CmdArgs.get_string("map", Settings.map), "--mode=%s" % CmdArgs.get_string("mode", Settings.mode), "--quit-when-empty"])
	if Updates.packaged():
		args.append("--build=" + BuildInfo.id())
	if CmdArgs.has("no-day-cycle"):
		args.append("--no-day-cycle")
	if CmdArgs.has("toughness"):
		args.append("--toughness=%s" % CmdArgs.get_string("toughness"))
	_server_pid = OS.create_instance(args)
	if _server_pid <= 0:
		_server_pid = -1
		if _menu:
			_menu.set_status("Could not start a local server.")
		return
	_connect_to("127.0.0.1", port, "Starting a match…")


func _join(address: String, password := "") -> void:
	var host := address
	var port := NetConfig.DEFAULT_PORT
	var colon := address.rfind(":")
	if colon > 0 and address.substr(colon + 1).is_valid_int():
		host = address.substr(0, colon)
		port = int(address.substr(colon + 1))
	_connect_to(host, port, "Connecting to %s…" % address, password)


func _connect_to(host: String, port: int, message: String, password := "") -> void:
	_drop_client()
	if _menu:
		_menu.set_status(message, true)
	_client = GameClient.new()
	_stats_bar.client = _client
	_client.name = "Client"
	_client.address = host
	_client.port = port
	_client.password = (password if password.strip_edges() != "" else CmdArgs.get_string("password")).strip_edges()
	_client.player_name = CmdArgs.get_string("name", Settings.player_name)
	_client.use_autopilot = CmdArgs.has("autopilot")
	_client.autopilot_mode = CmdArgs.get_string("autopilot")
	_client.net_lag_ms = CmdArgs.get_float("net-lag")
	_client.net_jitter_ms = CmdArgs.get_float("net-jitter")
	_client.net_loss = CmdArgs.get_float("net-loss")
	_client.loadout = _wanted_loadout()
	_client.wish_team = _wanted_team()
	_client.joined.connect(_on_joined)
	_client.failed.connect(_on_client_gone)
	_client.closed.connect(_on_client_gone)
	add_child(_client)


## The saved loadout, unless the command line names something else:
##   --primary="Wasp SMG" --sidearm="Pocket Nine" --attach="Reflex Sight,Suppressor"
##   --melee="Hatchet" --grenade="Smoke Grenade"
func _wanted_loadout() -> PackedInt32Array:
	var lo := Settings.loadout()
	var primary := WeaponDB.find(CmdArgs.get_string("primary"), WeaponDB.primaries)
	if primary >= 0:
		lo[0] = primary
		lo[1] = Settings.mods_for(primary)
	var sidearm := WeaponDB.find(CmdArgs.get_string("sidearm"), WeaponDB.sidearms)
	if sidearm >= 0:
		lo[2] = sidearm
		lo[3] = Settings.mods_for(sidearm)
	var melee := WeaponDB.find(CmdArgs.get_string("melee"), WeaponDB.melees)
	if melee >= 0:
		lo[4] = melee
	var grenade := WeaponDB.find(CmdArgs.get_string("grenade"), WeaponDB.grenades)
	if grenade >= 0:
		lo[5] = grenade
	if CmdArgs.has("attach"):
		for slot_i in [0, 2]:
			var mods := 0
			for n in CmdArgs.get_string("attach").split(",", false):
				var att := WeaponDB.find_attachment(n.strip_edges())
				if att != null:
					mods = WeaponDB.with_mod(mods, att.slot, att.index)
			lo[slot_i + 1] = WeaponDB.clean_mods(lo[slot_i], mods)
	return lo


## The side to ask for: --team=orange or --team=blue, or the one picked in the menu.
func _wanted_team() -> int:
	var asked := CmdArgs.get_string("team")
	for i in NetConfig.TEAM_NAMES.size():
		if asked.to_lower() == NetConfig.TEAM_NAMES[i].to_lower():
			return i
	return Settings.team if asked == "" and Settings.team >= 0 else Protocol.ANY_TEAM


func _on_joined() -> void:
	_hide_menu()
	if CmdArgs.has("selftest-input"):
		_selftest_input.call_deferred()
	if _client.hud:
		_client.hud.leave_requested.connect(func() -> void: _show_menu.call_deferred())
		_client.hud.quit_requested.connect(_quit)
		_client.hud.loadout_chosen.connect(_client.choose_loadout)
		_client.hud.team_chosen.connect(_client.ask_team)
		_client.hud.map_voted.connect(_client.vote_map)
		_client.hud.mode_voted.connect(_client.vote_mode)


func _on_client_gone(reason: String) -> void:
	var theirs := _client.server_build if _client else ""
	if Updates.packaged() and theirs != "":
		if Updates.is_id(theirs) and Updates.missing() == "":
			_follow(theirs)
			return
		reason = Updates.sorry(theirs)
	if CmdArgs.has("connect") or CmdArgs.has("quickplay"):
		if CmdArgs.get_float("duration") > 0.0:
			print("CLIENT_ERROR ", reason)
			_quit(1)
			return
	_show_menu.call_deferred(reason, "%s:%d" % [_client.address, _client.port] if _client and _client.wants_password else "")


## Start again with version `build`, which the server we were joining has.
func _follow(build: String) -> void:
	var address := "%s:%d" % [_client.address, _client.port]
	print("The server has version %s. Starting again with that." % build)
	if _menu:
		_menu.set_status("The server has version %s. Getting that…" % build.get_slice("-", 0), true)
		await get_tree().create_timer(0.7).timeout
	OS.set_restart_on_exit(true, Updates.rejoin_args(build, address, OS.get_cmdline_user_args(), DisplayServer.get_name() == "headless"))
	_quit()


func _drop_client() -> void:
	if _client:
		_client.leave()
		_client.queue_free()
		_client = null


func _stop_local_server() -> void:
	if _server_pid > 0:
		OS.kill(_server_pid)
		_server_pid = -1


# ------------------------------------------------------------------ exit and tests

func _quit(code := 0) -> void:
	Settings.save_settings()
	_drop_client()
	_stop_local_server()
	get_tree().quit(code)


func _finish_test() -> void:
	if _client and _client.in_game:
		print(_client.stats_line())
	else:
		print("CLIENT_ERROR never joined")
	_quit()


## Checks the path a human uses: actions from the input map, relative mouse
## motion, firing, and the pause menu taking and returning control.
func _selftest_input() -> void:
	var c := _client
	var ok := true
	# Joining leaves us in the menu, with nobody in the field until we say so.
	if not Settings.auto_respawn:
		for i in 90:
			await get_tree().physics_frame
		var held: bool = c.hud.paused and not c.state.alive and c.hud.resume_text() == "Spawn" and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
		if CmdArgs.has("shots-dir"):
			DirAccess.make_dir_recursive_absolute(CmdArgs.get_string("shots-dir"))
			await _screenshot(CmdArgs.get_string("shots-dir").path_join("joined.png"))
		c.hud.resume_button.pressed.emit()
		print("SELFTEST joined_to_menu=", held)
		ok = ok and held
	# Wait to be alive and settled.
	for i in 600:
		await get_tree().physics_frame
		if c.state.alive and c.state.equip_left <= 0.0:
			break
	var start_pos := c.state.pos
	var start_yaw := c.input.yaw
	print("SELFTEST mouse_captured=", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	ok = ok and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

	Input.action_press("move_forward")
	for i in 90:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	var moved := c.state.pos.distance_to(start_pos)
	print("SELFTEST walked=%.2f m" % moved)
	ok = ok and moved > 4.0

	for i in 20:
		var motion := InputEventMouseMotion.new()
		motion.relative = Vector2(25, -6)
		motion.screen_relative = Vector2(25, -6)
		Input.parse_input_event(motion)
		await get_tree().process_frame
	var turned := rad_to_deg(absf(angle_difference(start_yaw, c.input.yaw)))
	print("SELFTEST turned=%.1f deg pitch=%.1f deg" % [turned, rad_to_deg(c.input.pitch)])
	ok = ok and turned > 5.0 and c.input.pitch > 0.0

	# Z to lie down and to get up, or as long as it is held.
	var was_toggle := Settings.prone_toggle
	for toggles: bool in [true, false]:
		Settings.prone_toggle = toggles
		var seen: Array[bool] = []
		for down: bool in [true, false, true, false]:
			var z := InputEventKey.new()
			z.physical_keycode = KEY_Z
			z.pressed = down
			Input.parse_input_event(z)
			for i in 45:
				await get_tree().physics_frame
			seen.append(c.state.prone)
			if CmdArgs.has("shots-dir") and toggles and seen.size() == 2:
				await _screenshot(CmdArgs.get_string("shots-dir").path_join("prone.png"))
		print("SELFTEST prone_%s=%s" % ["toggle" if toggles else "hold", seen])
		ok = ok and seen == ([true, true, false, false] if toggles else [true, false, true, false])
	Settings.prone_toggle = was_toggle

	# The stats bar, on and off again.
	var had_bar := Settings.stats_bar
	var bar_ok := true
	for want: bool in [not had_bar, had_bar]:
		var f3 := InputEventKey.new()
		f3.physical_keycode = KEY_F3
		f3.pressed = true
		Input.parse_input_event(f3)
		f3 = f3.duplicate()
		f3.pressed = false
		Input.parse_input_event(f3)
		for i in 60:
			await get_tree().process_frame
		bar_ok = bar_ok and Settings.stats_bar == want and _stats_bar.visible_now() == want
	print("SELFTEST stats_bar=", bar_ok)
	ok = ok and bar_ok

	var shots_before := c.stat_shots
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	Input.parse_input_event(click)
	for i in 40:
		await get_tree().physics_frame
	click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = false
	Input.parse_input_event(click)
	print("SELFTEST fired=%d ammo=%d" % [c.stat_shots - shots_before, c.state.ammo()])
	ok = ok and c.stat_shots > shots_before
	var shots_dir := CmdArgs.get_string("shots-dir")
	if shots_dir != "":
		DirAccess.make_dir_recursive_absolute(shots_dir)
		for i in 45:
			await get_tree().process_frame
		await _screenshot(shots_dir.path_join("fired.png"))

	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	for i in 5:
		await get_tree().process_frame
	var paused: bool = c.hud.paused and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not c.input.enabled
	print("SELFTEST pause_opens=", paused)
	ok = ok and paused
	if shots_dir != "":
		await _screenshot(shots_dir.path_join("pause.png"))
	# Vote for a map and a mode, and take the map back.
	c.hud.map_vote.cards[0].pressed.emit()
	c.hud.map_vote.modes[GameMode.HILL].pressed.emit()
	for i in 20:
		await get_tree().physics_frame
	var voted: bool = c.my_vote == 0 and c.votes[0] == 1 and c.my_mode_vote == GameMode.HILL and c.mode_votes[GameMode.HILL] == 1
	if shots_dir != "":
		await _screenshot(shots_dir.path_join("vote.png"))
	c.hud.map_vote.cards[0].pressed.emit()
	for i in 20:
		await get_tree().physics_frame
	voted = voted and c.my_vote == -1 and c.votes[0] == 0 and c.my_mode_vote == GameMode.HILL
	print("SELFTEST map_vote=", voted)
	ok = ok and voted
	# While paused, keys must do nothing.
	var held_pos := c.state.pos
	Input.action_press("move_forward")
	for i in 40:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	var drift := c.state.pos.distance_to(held_pos)
	print("SELFTEST moved_while_paused=%.2f m" % drift)
	ok = ok and drift < 0.6
	esc = InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	for i in 5:
		await get_tree().process_frame
	var resumed: bool = not c.hud.paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and c.input.enabled
	print("SELFTEST pause_closes=", resumed)
	ok = ok and resumed
	# The Resume button must hand control back just as Escape does.
	esc = InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	for i in 5:
		await get_tree().process_frame
	c.hud.resume_button.pressed.emit()
	for i in 5:
		await get_tree().process_frame
	var button_resumes: bool = not c.hud.paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and c.input.enabled
	print("SELFTEST resume_button=", button_resumes)
	ok = ok and button_resumes
	# Back the way we came: there is certainly room there.
	held_pos = c.state.pos
	Input.action_press("move_back")
	for i in 40:
		await get_tree().physics_frame
	Input.action_release("move_back")
	var walked := c.state.pos.distance_to(held_pos)
	print("SELFTEST moved_after_resume_button=%.2f m" % walked)
	ok = ok and walked > 0.6

	if shots_dir != "":
		Input.action_press("scoreboard")
		for i in 40:
			await get_tree().process_frame
		await _screenshot(shots_dir.path_join("scoreboard.png"))
		Input.action_release("scoreboard")

	# Switch weapon and reload.
	Input.action_press("slot_b")
	for i in 4:
		await get_tree().physics_frame
	Input.action_release("slot_b")
	for i in 30:
		await get_tree().physics_frame
	print("SELFTEST slot=", c.state.slot)
	ok = ok and c.state.slot == 1

	# F swings the knife and leaves the gun in hand.
	var f := InputEventKey.new()
	f.physical_keycode = KEY_F
	f.pressed = true
	Input.parse_input_event(f)
	for i in 4:
		await get_tree().physics_frame
	f = f.duplicate()
	f.pressed = false
	Input.parse_input_event(f)
	var stabbed := c.state.stab_left > 0.0 and c.state.slot == 1
	if shots_dir != "":
		await _screenshot(shots_dir.path_join("quick_knife.png"))
	for i in 60:
		await get_tree().physics_frame
	stabbed = stabbed and c.state.stab_left == 0.0 and c.state.slot == 1
	print("SELFTEST quick_knife=", stabbed)
	ok = ok and stabbed

	# Q points, once however soon it is pressed again.
	var pointed: Array[int] = []
	for press in 2:
		var q := InputEventKey.new()
		q.physical_keycode = KEY_Q
		q.pressed = true
		Input.parse_input_event(q)
		for i in 8:
			await get_tree().physics_frame
		q = q.duplicate()
		q.pressed = false
		Input.parse_input_event(q)
		for i in 8:
			await get_tree().physics_frame
		pointed.append(c.state.spot_wait)
	if shots_dir != "":
		await _screenshot(shots_dir.path_join("pointing.png"))
	print("SELFTEST spot_wait=", pointed)
	ok = ok and pointed[0] > 50 and pointed[1] > 30 and pointed[1] < pointed[0] - 10

	# 6 and 9 together, either one first, turn the ballistics tracker on and off.
	var tracker: Array[bool] = []
	for pair: Array in [[KEY_6, KEY_9], [KEY_9, KEY_6]]:
		for pressed: bool in [true, false]:
			for code: Key in pair:
				var k := InputEventKey.new()
				k.physical_keycode = code
				k.pressed = pressed
				Input.parse_input_event(k)
				for i in 3:
					await get_tree().process_frame
				if pressed:
					tracker.append(BallisticsTracker.on)
	print("SELFTEST tracker=", tracker)
	ok = ok and tracker == [false, true, true, false]

	# The wheel, from the sidearm: between the two guns, and never on to the knife.
	var slots: Array[int] = []
	for button: MouseButton in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_UP]:
		for down: bool in [true, false]:
			var turn := InputEventMouseButton.new()
			turn.button_index = button
			turn.pressed = down
			Input.parse_input_event(turn)
		for i in 15:
			await get_tree().physics_frame
		slots.append(c.state.slot)
	print("SELFTEST wheel=", slots)
	ok = ok and slots == [0, 1, 0, 1]

	# Knife out, then a grenade.
	Input.action_press("slot_c")
	for i in 4:
		await get_tree().physics_frame
	Input.action_release("slot_c")
	for i in 30:
		await get_tree().physics_frame
	print("SELFTEST knife_slot=", c.state.slot)
	ok = ok and c.state.slot == PlayerState.SLOT_MELEE
	if shots_dir != "":
		await _screenshot(shots_dir.path_join("knife.png"))
	# Face the open floor, so the throw has somewhere to go.
	c.input.yaw += PI
	for i in 20:
		await get_tree().physics_frame
	var had := c.state.grenades
	var blasts := c.stat_blasts
	Input.action_press("grenade")
	for i in 40:
		await get_tree().physics_frame
	var cooking := c.state.cook > 0 and c.state.grenades == had and c.grenades.is_empty()
	if shots_dir != "":
		await _screenshot(shots_dir.path_join("cooking.png"))
	Input.action_release("grenade")
	for i in 20:
		await get_tree().physics_frame
	print("SELFTEST cooking=", cooking)
	ok = ok and cooking
	print("SELFTEST grenades=%d -> %d in_flight=%d" % [had, c.state.grenades, c.grenades.size()])
	ok = ok and c.state.grenades == had - 1 and c.grenades.size() >= 1
	if shots_dir != "":
		await _screenshot(shots_dir.path_join("grenade.png"))
	for i in 240:
		await get_tree().physics_frame
		if c.stat_blasts > blasts:
			break
	print("SELFTEST blast_seen=", c.stat_blasts > blasts)
	ok = ok and c.stat_blasts > blasts
	if shots_dir != "":
		for i in 4:
			await get_tree().process_frame
		await _screenshot(shots_dir.path_join("blast.png"))

	# The other one in hand, thrown with the mouse.
	for i in 30:
		await get_tree().physics_frame
	Input.action_press("slot_d")
	for i in 4:
		await get_tree().physics_frame
	Input.action_release("slot_d")
	for i in 40:
		await get_tree().physics_frame
	var in_hand := c.state.slot == PlayerState.SLOT_GRENADE
	if shots_dir != "":
		await _screenshot(shots_dir.path_join("grenade_in_hand.png"))
	for down: bool in [true, false]:
		var trigger := InputEventMouseButton.new()
		trigger.button_index = MOUSE_BUTTON_LEFT
		trigger.pressed = down
		Input.parse_input_event(trigger)
		for i in 40:
			await get_tree().physics_frame
		in_hand = in_hand and (c.state.cook > 0) == down
	print("SELFTEST grenade_in_hand=%s left=%d slot=%d" % [in_hand, c.state.grenades, c.state.slot])
	ok = ok and in_hand and c.state.grenades == had - 2 and c.state.slot == (PlayerState.SLOT_GRENADE if had > 2 else PlayerState.SLOT_MELEE)

	# Change sides from the pause menu and come back on the other team.
	if c.other_side_open():
		var was := c.my_team
		var died := c.stat_deaths
		c._set_paused(true)
		c.hud.team_buttons[1 - was].pressed.emit()
		for i in 12:
			await get_tree().physics_frame
		if shots_dir != "":
			await _screenshot(shots_dir.path_join("team.png"))
		# Nobody is put back in until they say so. Whoever closes the menu and
		# says nothing is back in it after as long as a respawn takes.
		var asked := Settings.auto_respawn
		if not asked:
			c._set_paused(false)
			var waited := 0
			while not c.hud.paused and waited < GameServer.RESPAWN_TICKS + 60:
				await get_tree().physics_frame
				waited += 1
			if shots_dir != "":
				await _screenshot(shots_dir.path_join("back.png"))
			asked = c.hud.paused and c.sent_back and waited > GameServer.RESPAWN_TICKS - 30 and c.hud.resume_text() == "Spawn"
			print("SELFTEST back_to_menu=%s after=%d ticks" % [asked, waited])
		c.hud.resume_button.pressed.emit()
		asked = asked and not c.hud.paused and not c.waiting_to_spawn()
		print("SELFTEST spawn_button=", asked)
		ok = ok and asked
		for i in GameServer.RESPAWN_TICKS + 120:
			await get_tree().physics_frame
			if c.my_team != was and c.state.alive and not c.switched:
				break
		print("SELFTEST team=%d -> %d alive=%s deaths_counted=%d" % [was, c.my_team, c.state.alive, c.stat_deaths - died])
		ok = ok and c.my_team != was and c.state.alive and c.stat_switches == 1
	print("SELFTEST_RESULT ", "PASS" if ok else "FAIL")
	_finish_test()


func _screenshot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		print("SCREENSHOT_FAILED ", path)
		return
	var err := img.save_png(path)
	print("SCREENSHOT %s %dx%d %s" % [path, img.get_width(), img.get_height(), error_string(err)])

extends PropMap
## Range: a test ground, 340 x 240 m. It is only played when somebody asks for it
## (--map=range).
##
##   middle   the long lane: Orange comes in at the firing line, Blue at measured
##            distances in front of it, in plain view. tools/test_netcode.sh and its
##            marksman count on that, so nothing may stand there
##   south    everything there is to shoot through, in rows with a path before each:
##            walls of every material from thin to thick, then the things that stand
##            about on the maps, then vehicles. A sign says what each of them is.
##            tools/wallbang.sh fires at the same ones to write docs/WALLBANG.md
##   north    two houses to shoot through the walls of, and a yard with things to
##            climb, vault and slide down
##
## Shots fired here are explained on the screen: see ShotReport.

const LANE := 14.0 ## half as wide as the ground that stays clear

## What there is to shoot through: [what the sign says, a place in front of it,
## height included, to fire at it from, and which way: south, but steeply down at what
## lies flat].
var targets: Array = []


func _init() -> void:
	super()
	fixed_ends = true


func build() -> void:
	display_name = "Range"
	twin = ALONE
	edges(-70, 270, -120, 120)
	terrain(-90, 290, -140, 140, 5.0, _height, _color, [
		[40.0, 43.0, 60.0, 90.0, func(_x: float, z: float) -> float: return lerpf(0.0, -1.5, clampf(minf(z - 60.0, 90.0 - z) / 6.0, 0.0, 1.0))],
	])
	_lane()
	_walls()
	_things()
	_vehicles()
	_houses()
	_yard()
	_far_ground()
	_places()

	mood = DayLight.new()
	mood.own_hour = 11.0
	mood.sun_angles = Vector3(-52.0, 28.0, 0.0)
	mood.sun_energy = 0.75
	mood.sky_top = Color(0.24, 0.46, 0.78)
	mood.sky_horizon = Color(0.78, 0.86, 0.94)
	mood.fog_color = Color(0.76, 0.83, 0.9)
	mood.fog_density = 0.0012
	mood.shadow_distance = 90.0


func _height(x: float, z: float) -> float:
	# A bank all round, too steep to climb, and a mound in the yard.
	var y := 9.0 * smoothstep(0.0, 8.0, beyond(x, z, -70, 270, -120, 120)) + 1.4 * smoothstep(8.0, 20.0, beyond(x, z, -70, 270, -120, 120)) * sin(x * 0.1) * sin(z * 0.12)
	return y + 3.0 * smoothstep(15.0, 5.0, Vector2(x - 76.0, z - 76.0).length())


func _color(p: Vector3, up: Vector3) -> String:
	if up.y < 0.75:
		return "rock"
	if absf(p.z) < LANE:
		return "gravel"
	for z: float in [-22.5, -42.5, -62.5, -87.5]:
		if absf(p.z - z) < 2.6 and p.x > -45.0 and p.x < 70.0:
			return "gravel"
	return "meadow" if p.y > 0.5 or fposmod(p.x * 0.31 + p.z * 0.17, 5.0) < 1.6 else "grass"


## Words on a board, facing +Z before it is turned.
func words(text: String, place: Transform3D, high := 0.26, color := Color.WHITE) -> void:
	if not visual:
		return
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.outline_size = 10
	label.pixel_size = high / 64.0
	label.modulate = color
	label.transform = place * at(0, 0, 0.035)
	label.double_sided = false
	add_child(label)


## A low sign in front of something.
func label_for(text: String, x: float, z: float) -> void:
	var place := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-35.0)), Vector3(x, 0.42, z))
	detail(place, Vector3(maxf(0.17 * text.length(), 1.4), 0.42, 0.05), "dark")
	detail(at(x, 0.18, z - 0.08), Vector3(0.08, 0.4, 0.08), "steel")
	words(text, place)


# ------------------------------------------------------------------ the lane

func _lane() -> void:
	marking(Vector3(-28.5, 0, 0), 0.2, LANE * 2.0, "line_yellow")
	for i in range(1, 30):
		var x := -30.0 + i * 10.0
		marking(Vector3(x, 0, 0), 0.12, LANE * 2.0 if i % 5 == 0 else 6.0, "line")
		if i % 5 == 0 or i < 5:
			for s: float in [-1.0, 1.0]:
				var place := Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), Vector3(x, 1.3, s * (LANE - 0.6)))
				detail(place, Vector3(1.7, 0.7, 0.06), "dark")
				detail(at(x + 0.05, 0.5, s * (LANE - 0.6)), Vector3(0.08, 1.0, 0.08), "steel")
				words("%d m" % (i * 10), place, 0.5)
	# What stops a bullet at the end of it.
	box(Vector3(266, 2.4, 0), Vector3(3, 6, 34), "concrete")


# ------------------------------------------------------------------ what to shoot through

## A row of things `each` metres apart from `x`, with what() called for the
## middle of each. `list` is [what the sign says, how high to fire at it, what(), how
## steeply down if not level].
func _row(x: float, z: float, each: float, list: Array, sign_off := 1.5) -> void:
	for i in list.size():
		var here := x + i * each
		(list[i][2] as Callable).call(here, z)
		if list[i][0] != "":
			label_for(list[i][0], here, z + sign_off)
			var down: float = list[i][3] if list[i].size() > 3 else 0.0
			var aim := Vector3(0.0, -down, -1.0).normalized()
			targets.append([list[i][0], Vector3(here, list[i][1], z) - aim * 5.0, aim])


func _panel(thick: float, color: String) -> Callable:
	return func(x: float, z: float) -> void: fill(x - 1.1, x + 1.1, -0.2, 2.4, z - thick, z, color)


func _walls() -> void:
	var concrete := []
	for cm: int in [20, 25, 30, 40, 50, 60, 80, 100]:
		concrete.append(["concrete %d cm" % cm, 1.2, _panel(cm * 0.01, "concrete")])
	_row(-34, -30, 5.0, concrete)
	var metal := []
	for mm: int in [2, 5, 10, 20, 30, 50, 80, 120]:
		# The thin ones are two sheets on a frame, of half as much each.
		var color: String = ["yellow", "red", "green", "sky"][metal.size() % 4]
		metal.append(["metal %s" % ("%d mm" % mm if mm < 10 else "%d cm" % (mm / 10)), 1.2, _panel(mm * 0.001, color) if mm >= 30 else
				func(x: float, z: float) -> void: hollow(mm * 0.0005, func() -> void: _panel(0.05, color).call(x, z))])
	_row(12, -30, 5.0, metal)
	var wood := []
	for cm: int in [2, 3, 5, 8, 12, 20, 30, 45, 60, 80]:
		wood.append(["wood %d cm" % cm, 1.2, _panel(cm * 0.01, "plank" if cm < 10 else "timber")])
	_row(-34, -50, 5.0, wood)
	var glass := []
	for n: int in [1, 2, 4, 8]:
		glass.append(["%d pane%s" % [n, "" if n == 1 else "s"], 1.2, func(x: float, z: float) -> void:
			tint = [GlassPane.CLEAR, GlassPane.GREEN, GlassPane.GREY, GlassPane.AMBER][[1, 2, 4, 8].find(n)]
			for i in n:
				pane(at(x, 1.25, z - i * 0.3), Vector3(2.0, 2.3, GLASS_THICKNESS))
			for s: float in [-1.06, 1.06]:
				fill(x + s - 0.05, x + s + 0.05, -0.1, 2.45, z - n * 0.3 + 0.2, z + 0.1, "steel")
			tint = GlassPane.CLEAR])
	_row(18, -50, 5.0, glass)
	_row(40, -50, 5.0, [
		["earth bank", 0.8, func(x: float, z: float) -> void: extrude(at(x, 0, z - 1.0), [Vector2(-2.0, -0.2), Vector2(2.0, -0.2), Vector2(1.2, 1.6), Vector2(-1.2, 1.6)], 1.6, "dirt")],
		["hay bale", 0.6, func(x: float, z: float) -> void: bale(x, 0, z - 0.6)],
		["hedge", 0.9, func(x: float, z: float) -> void: hedge(x, 0, z - 0.4, 2.4)],
		["sandbags", 0.6, func(x: float, z: float) -> void: sandbags(x, 0, z - 0.4, 2.2)],
		["carpeted floor", 1.2, _panel(0.3, "carpet")],
	])


func _things() -> void:
	_row(-36, -70, 4.6, [
		["wooden crate", 0.6, func(x: float, z: float) -> void: crate(x, 0, z - 0.6, 1.2, 1.2)],
		["two crates", 0.6, func(x: float, z: float) -> void:
			crate(x, 0, z - 0.6, 1.2, 1.2)
			crate(x, 0, z - 2.0, 1.2, 1.2, 0.0, "plank")],
		["loaded pallet", 0.8, func(x: float, z: float) -> void: pallet(x, 0, z - 0.6, 0.0, 1.4)],
		["drum", 0.5, func(x: float, z: float) -> void: drum(x, 0, z - 0.4)],
		["locker", 1.2, func(x: float, z: float) -> void: lockers(x, 0, z - 0.4, 1.8)],
		["machine", 1.0, func(x: float, z: float) -> void: machine(x, 0, z - 0.8, 2.0, 1.8, 1.2)],
		["partition", 1.2, func(x: float, z: float) -> void: hollow(PARTITION, func() -> void: fill(x - 1.1, x + 1.1, 0, 2.5, z - 0.12, z, "teal"))],
		["shed wall", 1.2, func(x: float, z: float) -> void: hollow(SHED, func() -> void: fill(x - 1.1, x + 1.1, 0, 2.5, z - 0.16, z, "olive"))],
		["container", 1.2, func(x: float, z: float) -> void: container(x, 0, z - 3.0, 0.0, "orange")],
		["board fence", 0.6, func(x: float, z: float) -> void: boards(Vector3(x - 1.1, 0, z - 0.1), Vector3(x + 1.1, 0, z - 0.1))],
		["bench", 1.05, func(x: float, z: float) -> void: bench(x, 0, z - 0.4), 1.5],
		["table top", 1.5, func(x: float, z: float) -> void: table(x, 0, z - 0.5, 2.0), 1.5],
		["counter", 0.5, func(x: float, z: float) -> void: counter(x, 0, z - 0.4, 2.0)],
		["shelves", 0.5, func(x: float, z: float) -> void: rack(x, 0, z - 0.6, 3.0)],
		["utility pole", 1.2, func(x: float, z: float) -> void: utility_pole(x, 0, z - 0.4)],
		["tree trunk", 1.0, func(x: float, z: float) -> void: tree(x, 0, z - 0.4, 6.0, 3.2)],
		["log pile", 0.5, func(x: float, z: float) -> void: logs(x, 0, z - 0.8, 90.0, 2.4)],
		["metal pillar", 1.2, func(x: float, z: float) -> void: post(x, 0, z - 0.4, 3.0, 0.3, "steel")],
		["concrete pillar", 1.2, func(x: float, z: float) -> void: column(x, z - 0.5, 0, 3.0, 0.7, "concrete")],
		["road block", 0.5, func(x: float, z: float) -> void: dragon(x, 0, z - 0.8)],
		["water tank", 1.2, func(x: float, z: float) -> void: tank(x, 0, z - 1.4, 1.3, 2.4, "sky")],
		["skip", 0.7, func(x: float, z: float) -> void: skip(x, 0, z - 0.8)],
	])


func _vehicles() -> void:
	# Side on, their fronts to the east: [kind, colour, how far apart, [sign, how far ahead of the middle, height] ...].
	var x := -34.0
	for v: Array in [
			["car", "red", 7.0, ["car: doors", 0.0, 0.62], ["car: engine", 1.6, 0.7], ["car: windows", 0.1, 1.2]],
			["estate", "sky", 7.0],
			["pickup", "green", 8.0, ["pickup: load bed", -1.5, 0.8]],
			["van", "yellow", 8.0, ["van: side", -0.9, 1.2], ["van: engine", 1.95, 0.8]],
			["bus", "orange", 13.0, ["bus: side", -1.4, 0.7]],
			["lorry", "blue", 11.0, ["lorry: box", -1.2, 2.0], ["lorry: engine", 4.0, 1.25]],
			["truck", "olive", 9.0, ["truck: load bed", -1.4, 1.3]],
			["forklift", "yellow", 5.0, ["forklift", -1.1, 0.8]],
			["cart", "wood", 5.0, ["hay cart", 0.0, 1.0]]]:
		x += v[2] * 0.5
		vehicle(v[0], Vector3(x, 0, -98), 90.0, v[1])
		var i := 0
		for spot: Array in v.slice(3):
			targets.append([spot[0], Vector3(x + spot[1], spot[2], -92), Vector3.FORWARD])
			label_for(spot[0], x + (i - (v.size() - 4) * 0.5) * 2.4, -94.6)
			i += 1
		x += v[2] * 0.5


# ------------------------------------------------------------------ houses

func _houses() -> void:
	# Concrete outside, sheet metal inside, with an upper floor.
	var y := 0.15
	slab(-24, 0, 32, 48, y, "cement", 0.5)
	storey(-24, 0, 32, 48, y, 3.0, "pale", {
		"w": [door(36.0), win(43.0, 2.0)], "e": [door(44.0), win(36.0, 2.0)], "s": [win(-19, 2.4), door(-12.0), win(-5.0, 2.4)], "n": [win(-10, 2.0), win(-3.4, 2.0)]}, 0.35, "red")
	partition_x(40, -23.65, -0.35, y, y + 3.0, "teal", [door(-20.0), door(-9.0)])
	partition_z(-15, 32.35, 39.94, y, y + 3.0, "yellow", [door(37.4)])
	partition_z(-6, 40.06, 47.65, y, y + 3.0, "yellow", [door(42.0)])
	slab(-24, 0, 32, 48, y + 3.3, "cement", 0.3, [[-21.4, -16.6, 45.6, 47.65]])
	storey(-24, 0, 32, 48, y + 3.3, 2.9, "pale", {
		"w": [win(37, 2.0)], "e": [win(43, 2.0)], "s": [win(-19, 2.4), win(-12, 2.4), win(-5.0, 2.4)], "n": [win(-10, 2.0), win(-4, 2.0)]}, 0.35)
	flight(Vector3(-16.4, y, 46.65), Vector3(-21.4, y + 3.3, 46.65), 2.0, "steel", "steel", [-1])
	rail_x(45.54, -21.4, -16.5, y + 3.3, "plank")
	rail_z(-16.54, 45.5, 47.65, y + 3.3, "plank")
	partition_x(41, -23.65, -0.35, y + 3.3, y + 6.2, "teal", [door(-20.0), door(-5.0)])
	partition_z(-11, 32.35, 40.94, y + 3.3, y + 6.2, "red", [door(38.6)])
	lid(-24, 0, 32, 48, y + 6.2, "steel", 0.25)
	crates(-12.6, y, 46.4, 180)
	lockers(-8.4, y, 33.0, 2.4)
	table(-3.6, y, 35.8, 2.0)
	counter(-20.4, y, 33.4, 2.4)
	lockers(-3.4, y + 3.3, 41.5, 2.4, 0, "navy")
	crate(-14, y + 3.3, 35, 1.0, 1.0, 10)
	strip_light(-12, y + 3.0, 36, true, 12.0, 0.4, 1.1)
	strip_light(-12, y + 3.0, 44, true, 12.0, 0.4, 1.1)

	# And one of nothing but sheet metal.
	slab(8, 26, 34, 46, y, "cement", 0.5)
	hollow(SHED, func() -> void:
		storey(8, 26, 34, 46, y, 3.4, "olive", {
			"w": [[40.0, 2.4, 2.7]], "e": [[40.0, 2.4, 2.7]], "s": [win(13, 3.0), win(21, 3.0)], "n": [win(22.4, 3.0)]}, 0.16))
	gable(8, 26, 34, 46, y + 3.4, 1.8, true, "red", "olive")
	partition_z(17, 34.16, 45.84, y, y + 3.4, "sky", [door(37.0), door(43.4)])
	rack(12.6, y, 45.0, 5.0, 180, 2.4, 0.8)
	machine(22.4, y, 35.6, 2.2, 1.7, 1.2)
	crate(18.6, y, 45.0, 1.1, 1.1, 5)
	strip_light(13, y + 3.4, 40, true, 11.0, 0.4, 1.1)
	strip_light(22, y + 3.4, 40, true, 11.0, 0.4, 1.1)
	for p: Vector2 in [Vector2(-30, 40), Vector2(-28, 52), Vector2(4, 52), Vector2(30, 30)]:
		crates(p.x, 0, p.y, p.x * 9.0)
	street_lamp(4, 0, 30, 0)
	street_lamp(-26, 0, 28, 0)


# ------------------------------------------------------------------ a yard to move about in

func _yard() -> void:
	# Blocks to vault: how high they are is on them.
	var x := -52.0
	for high: float in [0.4, 0.8, 1.0, 1.2, 1.5, 1.8, 2.2]:
		fill(x - 1.2, x + 1.2, -0.2, high, 60, 62.4, "plank")
		label_for("%.1f m" % high, x, 64.0)
		x += 4.4
	# Slopes, steeper and steeper, on to one deck, with stairs and a ladder at its ends.
	fill(-52, -18, -0.2, 3.0, 84, 90, "steel")
	for i in 3:
		var run: float = [11.0, 7.0, 4.6][i]
		var at_x := -46.0 + i * 9.0
		ramp(Vector3(at_x, 0, 84 - run), Vector3(at_x, 3.0, 84), 3.0, "steel")
		for s: float in [-1.56, 1.56]:
			rail(Vector3(at_x + s, 0, 84 - run), Vector3(at_x + s, 3.0, 84), "yellow")
		label_for("%d degrees" % roundi(rad_to_deg(atan2(3.0, run))), at_x, 84 - run - 1.5)
	flight(Vector3(-11.8, 0, 87), Vector3(-18, 3.0, 87), 2.2, "steel", "yellow")
	ladder(Vector3(-52.04, 0, 87), 3.0, Vector3.LEFT, "yellow", 0.04)
	rail_x(90.06, -52, -18, 3.0, "yellow")
	# A tower with a ladder, a trench, a fence to look through.
	water_tower(6, 0, 92, 2.6, 6.0, 3.0, "red", "s")
	fence(Vector3(14, 0, 70), Vector3(34, 0, 70), 2.4)
	for z in [66.0, 84.0]:
		sandbags(38.6, 0, z, 3.0, 90.0, 0.9)
	for p: Array in [[4, 66, 20], [18, 80, -30], [26, 98, 50], [-60, 76, 0], [-40, 104, 40], [-10, 104, 15]]:
		crates(p[0], 0, p[1], p[2])
	container(20, 0, 60, 80, "teal", true)
	container(30, 0, 88, 20, "blue")
	container(-58, 0, 44, 0, "red")
	container(-46, 0, 36, 90, "green", true)


# ------------------------------------------------------------------ the far end

## Something to hide behind and to fire at from afar on either side of the lane.
func _far_ground() -> void:
	for p: Array in [
			[96, -34, 5.0, 2.8], [150, -96, 6.0, 3.4], [206, -40, 5.0, 2.6], [240, -84, 7.0, 4.0], [178, -62, 4.0, 2.2], [104, -100, 5.0, 3.0],
			[110, 98, 6.0, 3.6], [152, 36, 4.6, 2.4], [196, 92, 6.0, 3.4], [236, 44, 5.0, 2.8], [250, 100, 6.0, 3.0], [128, 66, 4.4, 2.4]]:
		rock(p[0], -0.1, p[1], p[2], p[3], p[0] * 5.0)
	for p: Array in [[90, -60, "red"], [122, -44, "teal"], [140, -72, "yellow"], [170, -30, "navy"], [190, -100, "olive"], [222, -62, "orange"], [252, -36, "sky"],
			[100, 40, "yellow"], [134, 100, "red"], [160, 72, "sky"], [182, 40, "green"], [214, 70, "teal"], [244, 74, "navy"]]:
		container(p[0], 0, p[1], p[0] * 13.0, p[2])
	for p: Array in [[84, -88], [112, -76], [130, -26], [160, -50], [184, -78], [204, -110], [228, -28], [254, -106], [92, -110], [150, -114], [214, -84],
			[90, 24], [118, 30], [116, 56], [144, 82], [170, 106], [176, 58], [204, 28], [222, 104], [228, 24], [256, 56], [92, 106]]:
		if int(p[0]) % 3 == 0:
			barrier(p[0], 0, p[1], p[0] * 17.0)
		else:
			crates(p[0], 0, p[1], p[0] * 17.0)
	for p: Array in [[-60, -30], [-58, -52], [-62, -76], [-50, -112], [84, -20], [146, -40], [198, -58], [232, -104], [262, -62], [-64, 100], [-62, 24], [56, 26], [60, 104], [84, 50], [146, 112], [190, 74], [226, 84], [264, 24]]:
		tree(p[0], 0, p[1], 6.0 + absf(p[0]) * 0.008, 4.2, p[1])
	for p: Array in [[106, -58, 6.0], [164, -84, 5.0], [216, -24, 6.0], [136, 48, 6.0], [204, 56, 5.0], [100, 84, 6.0]]:
		sandbags(p[0], 0, p[1], p[2], p[0] * 7.0, 1.2)
	_shed(118, -92, "red")
	_shed(196, -46, "sky")
	_shed(114, 78, "green")
	_shed(228, 58, "yellow")


func _shed(x: float, z: float, color: String) -> void:
	hollow(SHED, func() -> void:
		storey(x - 5, x + 5, z - 4, z + 4, 0, 3.0, color, {"w": [door(z)], "e": [door(z)], "s": [win(x, 3.0)], "n": [win(x, 3.0)]}, 0.16))
	lid(x - 5, x + 5, z - 4, z + 4, 3.0, "steel", 0.16)
	crate(x + 2.6, 0, z - 2.6, 1.0, 1.0, 8)


# ------------------------------------------------------------------ where it matters

func _places() -> void:
	for z: float in [-6.0, -2.0, 2.0, 6.0]:
		add_spawn(0, Vector3(-30.0, 0.0, z), -90.0)
	for x: float in [-10.0, 0.0, 10.0, 25.0]:
		for z: float in [-8.0, 0.0, 8.0]:
			add_spawn(1, Vector3(x, 0.0, z), 90.0)
	for p: Vector3 in [Vector3(-20, 0, 0), Vector3(10, 0, 0), Vector3(0, 0, -38), Vector3(30, 0, -60), Vector3(-5, 0, -84), Vector3(-12, 0.15, 38),
			Vector3(-5, 3.45, 38), Vector3(12, 0.15, 40), Vector3(-30, 3, 87), Vector3(20, 0, 74), Vector3(150, 0, -60), Vector3(150, 0, 60), Vector3(230, 0, 0)]:
		hotspot(p)
	# The middle between the two teams is not that of the map here.
	for x: float in [-28.0, -12.0, 4.0]:
		point_spot(Vector3(x, 0, 9))
		point_spot(Vector3(x, 0, -9))
	hill_spot(Vector3(-12, 0, 0))
	lookouts[0] = [Vector3(-44, 4, 10), deg_to_rad(-80.0)]
	lookouts[1] = [Vector3(40, 4, -10), deg_to_rad(100.0)]

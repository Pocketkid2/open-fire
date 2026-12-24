class_name DayLight
extends Node3D
## The light on a map at any time of day: sky, sun or moon, fog and lamps.
##
## A map says what it looks like at the hour it was made for (`own_hour`), and
## at that hour that is exactly what it looks like. The sun's path over the map
## goes through the place it has then. It is up from six to eighteen, and from
## eighteen to six there is a full moon opposite it.
##
## One light does for both, so a night costs no more to draw than a day. They
## change places when neither gives any light.

const SKY := preload("res://shared/maps/sky.gdshader")

## How the map looks at `own_hour`. Set these before adding it to the tree.
var own_hour := 15.0
var sun_angles := Vector3(-38.0, -52.0, 0.0) ## degrees, as for any light
var sun_color := Color(1.0, 0.93, 0.82)
var sun_energy := 0.72
## No sky, only this colour, if it is not see-through.
var plain_background := Color(0, 0, 0, 0)
var sky_top := Color(0.25, 0.42, 0.68)
var sky_horizon := Color(0.93, 0.74, 0.58)
var ground_bottom := Color(0.3, 0.27, 0.25)
var sun_glow := 12.0 ## degrees across the sky
var sun_glow_curve := 0.08
var ambient_color := Color.BLACK
var ambient_energy := 0.42
var ambient_sky := 1.0 ## how much of it comes from the sky rather than ambient_color
var fog_color := Color(0.9, 0.76, 0.64)
var fog_density := 0.0012
## How far shadows are drawn, in how many layers, and what keeps them off the
## surfaces that cast them.
var shadow_distance := 80.0
var shadow_layers := 4
var shadow_bias := 0.03
var shadow_normal_bias := 0.6
## How much of the ambient light is left at night, and of the lights that stand
## in for light bouncing about. An indoor map with its lamps on keeps more.
var night_ambient := 0.62
var night_ambient_color := Color(0.36, 0.5, 0.92)
var night_fill := 0.35
var moon_energy := 0.3

## What everything turns towards with the sun low, and at night.
const DUSK_TOP := Color(0.2, 0.24, 0.45)
const DUSK_HORIZON := Color(0.98, 0.5, 0.27)
const DUSK_FOG := Color(0.72, 0.42, 0.32)
const DUSK_AMBIENT := Color(0.8, 0.62, 0.7)
const DUSK_AMBIENT_LEAST := 0.6 ## there is little else to see by when the sun is right down
const LOW_SUN := Color(1.0, 0.5, 0.24)
const NIGHT_TOP := Color(0.008, 0.015, 0.045)
const NIGHT_HORIZON := Color(0.05, 0.08, 0.16)
const NIGHT_GROUND := Color(0.02, 0.025, 0.04)
const NIGHT_FOG := Color(0.035, 0.055, 0.11)
const MOON_COLOR := Color(0.6, 0.74, 1.0)
const MOON_GLOW := 9.0

## From how far off one still sees what a lamp lights up, in metres. Its bulb can be
## seen from anywhere.
const LAMP_SEEN := 60.0

const SHADOWS_OFF := 0
const SHADOWS_LOW := 1
const SHADOWS_MEDIUM := 2
const SHADOWS_HIGH := 3

## Lamps that are off reach everything for the first few frames on a map, with no
## light to give. The renderer needs a shader of its own for lamps, and would
## make it when the first one comes on at dusk: a frame of 50 to 150 ms.
const WARM_FRAMES := 12
const EVERYWHERE := 1000.0

## What the player has chosen, for the maps still to come.
static var shadow_level := SHADOWS_HIGH

var sun: DirectionalLight3D
var env: Environment
var hour := 0.0

var _sky: ShaderMaterial
var _noon := Vector3.UP
var _east := Vector3.RIGHT
var _fills: Array = [] # [light, colour, energy]
var _lamps: Array = [] # [light, energy by day, energy at night, bulb, reach]
var _glows: Array = [] # [material, what it is called there, by day, at night]
var _drawn_up := INF
var _warming := WARM_FRAMES


func _init() -> void:
	name = "DayLight"
	add_to_group("day_light")
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	env = Environment.new()


func _ready() -> void:
	_find_path()
	add_child(sun)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	if plain_background.a > 0.0:
		env.background_mode = Environment.BG_COLOR
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	else:
		_sky = ShaderMaterial.new()
		_sky.shader = SKY
		var sky := Sky.new()
		sky.sky_material = _sky
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	set_shadows(shadow_level)
	set_hour(own_hour)


func _process(_delta: float) -> void:
	_warming -= 1
	if _warming == 0:
		set_process(false)
		set_hour(hour)


## A light from everywhere on one side, without shadows, standing in for what
## bounces off walls.
func add_fill(angles: Vector3, color: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angles
	light.shadow_enabled = false
	light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(light)
	_fills.append([light, color, energy])
	set_hour(hour)


## A lamp that shines all round without shadows. With no `by_day` it only comes
## on when it gets dark, and with a `bulb` there is something there to see.
func add_lamp(pos: Vector3, reach: float, by_day: float, at_night: float, color := Color(1.0, 0.76, 0.48), bulb := Vector3.ZERO) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.2
	lamp.light_color = color
	lamp.shadow_enabled = false
	# There is a limit to how many can be lit at once, and it is not the nearest that
	# are picked when there are more.
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = LAMP_SEEN
	lamp.distance_fade_length = LAMP_SEEN * 0.3
	add_child(lamp)
	var glass: StandardMaterial3D = null
	if bulb != Vector3.ZERO:
		glass = StandardMaterial3D.new()
		glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.scale = bulb # the way every other block gets its size
		mi.material_override = glass
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos
		add_child(mi)
	_lamps.append([lamp, by_day, at_night, glass, reach])
	set_hour(hour)


## Something that glows by itself, like a skylight, with another colour at night.
func add_glow(material: ShaderMaterial, parameter: String, by_day: Color, at_night: Color) -> void:
	_glows.append([material, parameter, by_day, at_night])
	set_hour(hour)


## Where the sun is at `at`, as a direction to look in. Under the horizon at
## night, when the moon is right opposite.
func sun_at(at: float) -> Vector3:
	var turned := (at - 12.0) / 24.0 * TAU
	return _noon * cos(turned) + _east * sin(turned)


## The circle the sun goes round: level at six and at eighteen, and through the
## place the map wants it in at its own hour.
func _find_path() -> void:
	var own := Basis.from_euler(sun_angles * (PI / 180.0)) * Vector3.BACK
	var turned := (own_hour - 12.0) / 24.0 * TAU
	var level := Vector2(own.x, own.z)
	var between := acos(clampf(sin(turned) / level.length(), -1.0, 1.0))
	var way := level.normalized().rotated(between)
	_east = Vector3(way.x, 0.0, way.y)
	_noon = ((own - _east * sin(turned)) / cos(turned)).normalized()


## 0 to 24.
func set_hour(to: float) -> void:
	hour = fposmod(to, 24.0)
	var at := sun_at(hour)
	var up := at.y
	# How much of the look is the map's own, how much a low sun's, how much night's.
	var day := smoothstep(0.02, 0.38, up)
	var night := 1.0 - smoothstep(-0.22, 0.02, up)
	var dusk := 1.0 - day - night
	var mixed := func(a: Color, b: Color, c: Color) -> Color: return a * day + b * dusk + c * night

	var moon := up < 0.0
	var toward := -at if moon else at
	sun.basis = Basis.looking_at(-toward, Vector3.UP if absf(toward.y) < 0.99 else Vector3.RIGHT)
	if moon:
		sun.light_color = MOON_COLOR
		sun.light_energy = moon_energy * smoothstep(0.02, 0.2, -up)
	else:
		sun.light_color = sun_color.lerp(LOW_SUN, 1.0 - smoothstep(0.05, 0.42, up))
		sun.light_energy = sun_energy * smoothstep(0.0, 0.16, up)

	env.fog_light_color = mixed.call(fog_color, fog_color.lerp(DUSK_FOG, 0.8), NIGHT_FOG)
	env.fog_density = fog_density
	env.ambient_light_color = mixed.call(ambient_color, DUSK_AMBIENT, night_ambient_color)
	env.ambient_light_energy = ambient_energy * (day + night * night_ambient) + maxf(ambient_energy, DUSK_AMBIENT_LEAST) * dusk
	if _sky == null:
		env.background_color = mixed.call(plain_background, DUSK_HORIZON.lerp(plain_background, 0.4), NIGHT_HORIZON)
	else:
		env.ambient_light_sky_contribution = ambient_sky * day
		# A new sky has to be blurred for the ambient light, so not every frame.
		if absf(up - _drawn_up) > 0.004 or _drawn_up == INF:
			_drawn_up = up
			_sky.set_shader_parameter("sky_top", mixed.call(sky_top, DUSK_TOP, NIGHT_TOP))
			_sky.set_shader_parameter("sky_horizon", mixed.call(sky_horizon, DUSK_HORIZON, NIGHT_HORIZON))
			_sky.set_shader_parameter("ground_bottom", mixed.call(ground_bottom, ground_bottom * 0.6, NIGHT_GROUND))
			_sky.set_shader_parameter("ground_horizon", mixed.call(sky_horizon, DUSK_HORIZON, NIGHT_HORIZON))
			_sky.set_shader_parameter("glow_angle", cos(deg_to_rad(MOON_GLOW if moon else sun_glow)))
			_sky.set_shader_parameter("glow_curve", 0.6 / sun_glow_curve)
			_sky.set_shader_parameter("stars", night)
			_sky.set_shader_parameter("moon", 1.0 if moon else 0.0)
			_sky.set_shader_parameter("turn", Basis(_noon.cross(_east).normalized(), hour / 24.0 * TAU))

	for f: Array in _fills:
		var light: DirectionalLight3D = f[0]
		light.light_color = (f[1] as Color).lerp(MOON_COLOR, 0.7 * night)
		light.light_energy = f[2] * (day + dusk * 0.8 + night * night_fill)
	for g: Array in _glows:
		(g[0] as ShaderMaterial).set_shader_parameter(g[1], mixed.call(g[2], (g[2] as Color) * Color(0.8, 0.5, 0.42), g[3]))
	for l: Array in _lamps:
		var lamp: OmniLight3D = l[0]
		# They come on while the sun goes down.
		var lit := 1.0 - smoothstep(-0.02, 0.14, up)
		lamp.light_energy = lerpf(l[1], l[2], lit)
		var on := lamp.light_energy > 0.01
		lamp.visible = on or _warming > 0
		lamp.omni_range = l[4] if on or _warming == 0 else EVERYWHERE
		if l[3] != null:
			(l[3] as StandardMaterial3D).albedo_color = Color(0.34, 0.34, 0.33).lerp(lamp.light_color.lerp(Color.WHITE, 0.55), lit)


## The colour of something pale out in the open right now, for what is drawn
## without lights: smoke.
func glow() -> Color:
	var around := env.ambient_light_color.lerp(Color(0.92, 0.95, 1.0), env.ambient_light_sky_contribution) if _sky != null else env.ambient_light_color
	var sum := sun.light_color * sun.light_energy * 0.62 + around * env.ambient_light_energy * 1.05
	return Color(clampf(sum.r, 0.07, 1.0), clampf(sum.g, 0.08, 1.0), clampf(sum.b, 0.1, 1.0))


## One of SHADOWS_*. High is how the maps were made to look.
func set_shadows(level: int) -> void:
	sun.shadow_enabled = level > SHADOWS_OFF
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if shadow_layers == 4 and level >= SHADOWS_HIGH else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_blend_splits = shadow_layers == 4 and level >= SHADOWS_HIGH
	# The same map over less ground is as sharp with fewer dots.
	sun.directional_shadow_max_distance = shadow_distance * (1.0 if level >= SHADOWS_HIGH else (0.7 if level == SHADOWS_MEDIUM else 0.45))
	var softer := 1.0 if level >= SHADOWS_HIGH else 1.6
	sun.shadow_bias = shadow_bias * softer
	sun.shadow_normal_bias = shadow_normal_bias * softer

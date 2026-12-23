class_name Graphics
extends RefCounted
## Puts the graphics settings to work. They all take effect at once, in the
## middle of a match too.

const SHADOW_LEVELS: Array[String] = ["Off", "Low", "Medium", "High"] ## DayLight.SHADOWS_*
const OCCLUSION_LEVELS: Array[String] = ["Off", "Low", "High"]
const SMOOTHING_LEVELS: Array[String] = ["Off", "2x", "4x"]
const FRAME_LIMITS: Array[int] = [0, 60, 120, 144, 240]
const LEAST_SCALE := 0.5

## Dots along each side of the shadow map, and how soft its edges are.
const SHADOW_SIZES: Array[int] = [1024, 1024, 2048, 4096]
const SHADOW_EDGES: Array[int] = [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_HARD,
		RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW]

## Everything in one go: shadows, occlusion, smoothing, scale.
const PRESETS := {
	"Low": [0, 0, 0, 0.75],
	"Medium": [2, 0, 1, 1.0],
	"High": [3, 0, 1, 1.0],
	"Ultra": [3, 2, 2, 1.0],
}


static func apply(tree: SceneTree) -> void:
	var view := tree.root
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][Settings.smoothing]
	view.scaling_3d_scale = Settings.render_scale
	Engine.max_fps = Settings.frame_limit
	var sync := DisplayServer.VSYNC_ENABLED if Settings.vsync else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != sync:
		DisplayServer.window_set_vsync_mode(sync)
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_SIZES[Settings.shadows], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(SHADOW_EDGES[Settings.shadows] as RenderingServer.ShadowQuality)
	DayLight.shadow_level = Settings.shadows
	tree.call_group("day_light", "set_shadows", Settings.shadows)
	tree.call_group("occlusion", "set_level", Settings.occlusion)


## The name of the preset the settings amount to, or "" if they are nobody's.
static func preset() -> String:
	for title: String in PRESETS:
		var p: Array = PRESETS[title]
		if Settings.shadows == p[0] and Settings.occlusion == p[1] and Settings.smoothing == p[2] and is_equal_approx(Settings.render_scale, p[3]):
			return title
	return ""


static func use_preset(title: String) -> void:
	var p: Array = PRESETS[title]
	Settings.shadows = p[0]
	Settings.occlusion = p[1]
	Settings.smoothing = p[2]
	Settings.render_scale = p[3]

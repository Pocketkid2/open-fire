class_name OcclusionSheet
extends MeshInstance3D
## Ambient occlusion over what a camera sees, if it is switched on in the
## settings. Goes on the camera. See occlusion.gdshader.

## Looks per pixel at each of Graphics.OCCLUSION_LEVELS.
const TAPS: Array[int] = [0, 8, 20]
const DARKEST := 0.6
const DARKEST_SCALED := 0.34


func _init() -> void:
	name = "OcclusionSheet"
	add_to_group("occlusion")
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2.0, 2.0)
	mesh = sheet
	var material := ShaderMaterial.new()
	material.shader = preload("res://client/fx/occlusion.gdshader")
	# After everything solid, before anything see-through.
	material.render_priority = Material.RENDER_PRIORITY_MIN
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It covers the view wherever the camera looks, so it is never out of sight.
	custom_aabb = AABB(Vector3.ONE * -10000.0, Vector3.ONE * 20000.0)
	set_level(Settings.occlusion)


func set_level(level: int) -> void:
	visible = level > 0
	var material := material_override as ShaderMaterial
	material.set_shader_parameter("taps", TAPS[clampi(level, 0, TAPS.size() - 1)])
	# A scaled picture gets its tone curve after this rather than before, which
	# makes the same darkening look deeper.
	material.set_shader_parameter("darkest", DARKEST if Settings.render_scale >= 1.0 else DARKEST_SCALED)

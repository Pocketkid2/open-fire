shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// Light on the floor under a fire or a flare, without a light that every wall in reach
// would have to be drawn with.

uniform float full = 0.0;
uniform vec3 tint = vec3(0.95, 0.38, 0.08);

void fragment() {
	float far = length(UV - 0.5) * 2.0;
	float flicker = 0.85 + 0.1 * sin(TIME * 9.0) + 0.05 * sin(TIME * 23.0);
	ALBEDO = tint * full * flicker * pow(max(1.0 - far, 0.0), 1.6) * 0.8;
}

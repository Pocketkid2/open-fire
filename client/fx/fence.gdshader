shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The edge of a point or of the hill: a see-through fence of light, a lattice
// between two bright rails. UV.x runs along it and UV.y up it, both in metres.

uniform vec3 tint = vec3(1.0);
uniform float tall = 1.1;

float line(float at, float half_width) {
	float w = fwidth(at) + 0.0005;
	// Too far off to be drawn, a line thins out instead of shimmering.
	return (1.0 - smoothstep(half_width - w * 0.5, half_width + w, abs(at))) * clamp(half_width * 3.0 / w, 0.0, 1.0);
}

void fragment() {
	float up = UV.y / tall;
	float rails = max(line(UV.y - 0.04, 0.03), line(UV.y - tall + 0.03, 0.022));
	float a = abs(fract((UV.x + UV.y) * 1.6 + TIME * 0.12) - 0.5) / 1.6;
	float b = abs(fract((UV.x - UV.y) * 1.6 - TIME * 0.12) - 0.5) / 1.6;
	float lattice = max(line(a, 0.012), line(b, 0.012));
	float body = mix(0.34, 0.07, up);
	ALBEDO = mix(tint, vec3(1.0), rails * 0.35);
	ALPHA = clamp(body + lattice * mix(0.5, 0.25, up) + rails * 0.75, 0.0, 0.92);
}

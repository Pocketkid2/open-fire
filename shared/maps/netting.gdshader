shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Wire netting: crossed wires with nothing between, by the metres in its UV. From
// afar the wires would only shimmer, so there it thins out to a haze of dots.

uniform vec3 wire = vec3(0.09, 0.095, 0.105);

void fragment() {
	vec2 across = vec2(UV.x + UV.y, UV.x - UV.y) / 0.14;
	vec2 w = fwidth(across);
	vec2 near_wire = abs(fract(across) - 0.5);
	float thick = 0.045;
	float line = max(smoothstep(0.5 - thick - w.x, 0.5 - thick, near_wire.x), smoothstep(0.5 - thick - w.y, 0.5 - thick, near_wire.y));
	float blurred = clamp(max(w.x, w.y) * 1.6 - 0.3, 0.0, 1.0);
	float dots = step(fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453), 0.2);
	float bar = step(UV.y, 0.03);
	if (max(mix(line, dots, blurred), bar) < 0.5) {
		discard;
	}
	ALBEDO = wire;
	ROUGHNESS = 0.6;
}

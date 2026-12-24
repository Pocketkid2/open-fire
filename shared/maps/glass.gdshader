shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_back;
// Window glass: a see-through pane that gets paler and more solid the more
// edge-on it is seen, with a pair of slanting streaks of light so that it reads
// as glass from any distance. Used on a unit box scaled to each pane, many panes
// to a draw call. The colour of an instance is the tint of its glass and how much
// of it there is; its custom data says how far the upper corners lean.

uniform vec3 sheen : source_color = vec3(0.75, 0.87, 1.0);

varying vec2 on_pane; // -0.5..0.5 across and up the pane
varying float aspect;
varying vec4 tint;

void vertex() {
	on_pane = VERTEX.xy;
	aspect = length(MODEL_MATRIX[0].xyz) / max(length(MODEL_MATRIX[1].xyz), 0.001);
	VERTEX.x += (VERTEX.y + 0.5) * mix(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y, VERTEX.x + 0.5);
	tint = COLOR;
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge = pow(1.0 - facing, 3.0);
	float slant = on_pane.x * aspect + on_pane.y * 0.6;
	float w = fwidth(slant) + 0.002;
	float streak = smoothstep(0.1 - w, 0.1 + w, slant) - smoothstep(0.24 - w, 0.24 + w, slant);
	streak += 0.7 * (smoothstep(0.3 - w, 0.3 + w, slant) - smoothstep(0.345 - w, 0.345 + w, slant));
	float light = clamp(edge * 0.8 + streak * 0.22, 0.0, 1.0);
	ALBEDO = mix(tint.rgb, sheen, light);
	ALPHA = clamp(tint.a + edge * 0.45 + streak * 0.07, 0.0, 0.85);
}

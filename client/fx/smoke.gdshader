shader_type spatial;
render_mode unshaded, shadows_disabled;
// A cloud of smoke: one round puff per instance, solid all the way, so it costs
// no more to draw than anything else that hides what is behind it. Each one
// swells and drifts a little on its own. `glow` is how light it is out there.

uniform float full = 0.0;
uniform vec3 glow : source_color = vec3(1.0);

varying float height;

void vertex() {
	float own = float(INSTANCE_ID) * 2.39;
	VERTEX *= full * (1.0 + 0.045 * sin(TIME * 0.8 + own));
	VERTEX += 0.05 * full * sin(vec3(TIME * 0.5, TIME * 0.37, TIME * 0.43) + own);
	height = NORMAL.y;
}

void fragment() {
	ALBEDO = glow * (0.80 + 0.13 * height);
}

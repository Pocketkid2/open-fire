shader_type spatial;
render_mode unshaded, shadows_disabled;
// Flames: each instance is one tongue, a cone that leans, stretches and shrinks
// at its own pace. Yellow at the foot, red at the tip.

uniform float full = 0.0;

varying float height;

void vertex() {
	float own = float(INSTANCE_ID) * 1.71;
	height = VERTEX.y + 0.5;
	float tall = 0.62 + 0.25 * sin(TIME * 7.0 + own) + 0.13 * sin(TIME * 13.0 + own * 2.3);
	VERTEX.xz *= full * (0.8 + 0.2 * sin(TIME * 5.0 + own));
	VERTEX.y = height * tall * full;
	VERTEX.xz += height * height * 0.22 * vec2(sin(TIME * 4.0 + own), cos(TIME * 3.3 + own * 1.4));
}

void fragment() {
	vec3 low = vec3(1.0, 0.72, 0.16);
	vec3 high = vec3(0.92, 0.16, 0.03);
	ALBEDO = mix(low, high, smoothstep(0.1, 0.85, height));
}

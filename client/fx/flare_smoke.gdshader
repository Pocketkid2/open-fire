shader_type spatial;
render_mode unshaded, shadows_disabled;
// What a flare gives off: one puff per instance on its way up, over and over,
// getting larger and then thinner. Solid, like all smoke here.

uniform vec3 tint = vec3(1.0);
uniform vec3 glow : source_color = vec3(1.0);
uniform float many = 14.0;
uniform float tall = 5.0;
uniform float own = 0.0;

varying float lit;

void vertex() {
	float t = fract(TIME * 0.17 + float(INSTANCE_ID) / many);
	float sway = float(INSTANCE_ID) * 2.4 + own;
	// Every other one stays small, so that it is a cloud and not a string of beads.
	float size = mix(0.055, 0.27, sqrt(t)) * (0.75 + 0.35 * sin(sway * 3.1)) * (1.0 - smoothstep(0.55, 1.0, t));
	VERTEX = VERTEX * size + vec3(0.0, 0.42 + t * tall, 0.0);
	VERTEX.xz += t * vec2(0.6, 0.3) + (0.02 + 0.16 * t) * vec2(sin(sway), cos(sway * 1.3));
	lit = 0.84 + 0.16 * NORMAL.y;
}

void fragment() {
	ALBEDO = mix(tint, vec3(0.75), 0.18) * glow * lit;
}

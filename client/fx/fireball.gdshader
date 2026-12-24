shader_type spatial;
render_mode unshaded, shadows_disabled;
// The fire of a blast. Each instance is a lump of it, thrown out from the middle
// and soon slowed down by the air. It starts yellow and as it cools it goes orange,
// then red, then to soot, and shrinks away. INSTANCE_CUSTOM holds how far it gets
// (xyz) and a number of its own from 0 to 1.

uniform float age = 99.0;
uniform float size = 1.0;

varying float heat;

void vertex() {
	vec3 way = INSTANCE_CUSTOM.xyz;
	float own = INSTANCE_CUSTOM.w;
	float t = clamp(age / mix(0.75, 1.55, own), 0.0, 1.0);
	vec3 dir = normalize(way + vec3(0.0, 0.0001, 0.0));
	vec3 p = VERTEX * (1.0 + 0.24 * sin(dot(VERTEX, vec3(5.0, 7.0, 6.0)) + own * 40.0 + age * 9.0));
	// Drawn out along its path while it is fast, and upwards as it burns.
	p += dir * dot(p, dir) * 1.7 * exp(-age * 7.0);
	p.y *= 1.0 + 0.9 * t;
	float wide = mix(0.62, 0.34, fract(own * 7.3)) * mix(0.4, 1.0, smoothstep(0.0, 0.1, age)) * (1.0 - smoothstep(0.3, 1.0, t));
	VERTEX = way * (1.0 - exp(-age * 7.0)) + (p * wide + vec3(0.0, 0.55 * age * age, 0.0)) * size;
	heat = pow(1.0 - t, 1.35);
}

void fragment() {
	// Hottest in the middle of each.
	float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float h = heat * 1.12 - rim * 0.34;
	vec3 color = mix(vec3(0.05, 0.035, 0.03), vec3(0.62, 0.05, 0.012), smoothstep(0.0, 0.26, h));
	color = mix(color, vec3(1.0, 0.24, 0.02), smoothstep(0.24, 0.5, h));
	color = mix(color, vec3(1.0, 0.62, 0.1), smoothstep(0.5, 0.8, h));
	ALBEDO = mix(color, vec3(1.0, 0.92, 0.6), smoothstep(0.86, 1.0, h));
}

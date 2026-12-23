shader_type spatial;
// Ambient occlusion: darkens creases, corners and the foot of anything standing
// on a floor, where less light gets in from all round. A sheet over the whole
// view that is drawn right after everything solid and multiplies what is there.
//
// For each pixel it looks at the depth of `taps` others around it, and asks how
// far they stand out in front of the surface there and how near they are. What
// is further off than `radius` does not count, so nothing gets a dark halo from
// being in front of something far behind it. The four pixels of every 2 by 2
// square look at different places and then share what they found, which makes
// it as smooth as four times the taps.
render_mode unshaded, blend_mul, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform int taps = 12;
uniform float radius = 1.5; // metres
uniform float darkest = 0.6;
uniform float reach = 70.0; // metres; gone by here

const float BIAS = 0.02;
const float TURNS = 7.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec3 place(vec2 uv, mat4 unproject) {
	vec4 p = unproject * vec4(vec3(uv, textureLod(depth, uv, 0.0).r) * 2.0 - 1.0, 1.0);
	return p.xyz / p.w;
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec3 at = place(SCREEN_UV, INV_PROJECTION_MATRIX);
	float far = -at.z;
	float found = 0.0;
	vec2 square = mod(floor(FRAGCOORD.xy), 2.0);
	if (far < reach) {
		// The surface's normal, from whichever neighbours lie on the same surface.
		vec3 l = at - place(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
		vec3 r = place(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX) - at;
		vec3 d = at - place(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
		vec3 u = place(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX) - at;
		vec3 across = abs(l.z) < abs(r.z) ? l : r;
		vec3 up = abs(d.z) < abs(u.z) ? d : u;
		vec3 n = normalize(cross(across, up));
		n = dot(n, at) > 0.0 ? -n : n;

		// How large `radius` is on the screen, at that distance.
		vec2 spread = radius * 0.5 * vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]) / far;
		spread *= min(1.0, 0.25 / spread.y);
		float spin = (square.x + square.y * 2.0 + 0.5) / 4.0;
		float sum = 0.0;
		for (int i = 0; i < taps; i++) {
			float share = (float(i) + spin) / float(taps);
			float angle = share * TURNS * TAU;
			vec3 v = place(SCREEN_UV + vec2(cos(angle), sin(angle)) * share * spread, INV_PROJECTION_MATRIX) - at;
			float dist2 = dot(v, v);
			float near = max(1.0 - dist2 / (radius * radius), 0.0);
			sum += near * near * max(dot(v, n) - BIAS * (1.0 + far * 0.05), 0.0) / (sqrt(dist2) + 0.01);
		}
		found = sum / float(taps);
	}
	// What the other pixels of the square found, unless they lie on something
	// else. A derivative is the difference between the two sides of the square.
	vec2 side = square - 0.5;
	vec2 same = step(abs(vec2(dFdx(far), dFdy(far))), vec2(0.04 * far + 0.02));
	found -= dFdx(found) * side.x * same.x;
	found -= dFdy(found) * side.y * same.y;
	ALBEDO = vec3(1.0 - darkest * (1.0 - exp(-7.0 * max(found, 0.0))) * smoothstep(reach, reach * 0.6, far));
}

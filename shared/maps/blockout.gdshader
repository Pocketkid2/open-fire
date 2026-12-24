shader_type spatial;
// Flat colour with a faint world-space metre grid. It gives blockout geometry
// a sense of scale without any textures, and costs almost nothing on old GPUs.

uniform vec3 base_color : source_color = vec3(0.6, 0.6, 0.6);
// Take the colour of every vertex instead, for blocks put together in one mesh.
// Where its alpha is 0 there is no grid.
uniform bool vertex_colors = false;
uniform float grid_strength = 0.16;
uniform float roughness_value = 0.92;

varying vec3 world_pos;
varying vec3 world_nrm;
varying vec3 paint;
varying float ruled;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	paint = vertex_colors ? COLOR.rgb : base_color;
	ruled = vertex_colors ? COLOR.a : 1.0;
}

float grid(vec2 uv, float cell) {
	vec2 p = uv / cell;
	vec2 g = abs(fract(p - 0.5) - 0.5) / max(fwidth(p), vec2(0.0001));
	return 1.0 - clamp(min(g.x, g.y), 0.0, 1.0);
}

void fragment() {
	vec3 n = abs(world_nrm);
	vec2 uv = world_pos.xz;
	if (n.x > n.y && n.x > n.z) {
		uv = world_pos.zy;
	} else if (n.z > n.y) {
		uv = world_pos.xy;
	}
	float fine = grid(uv, 1.0) * 0.5;
	float coarse = grid(uv, 4.0);
	// Fade the grid out with distance so it never shimmers.
	float dist = length(VERTEX);
	float fade = clamp(1.0 - dist / 70.0, 0.0, 1.0);
	float line = max(fine, coarse) * grid_strength * fade * ruled;
	// A little top-down shading variation keeps large flat walls from looking pasted on.
	float tint = mix(0.9, 1.0, n.y);
	ALBEDO = paint * tint * (1.0 - line);
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
}

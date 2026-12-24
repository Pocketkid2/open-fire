shader_type spatial;
// Flat colour with faint lines in world space that say what a thing is made of:
// a metre grid on concrete, upright seams on metal, boards on wood. They give
// blockout geometry a sense of scale without any textures, and cost almost
// nothing on old GPUs.

uniform vec3 base_color = vec3(0.6, 0.6, 0.6);
// 0 no lines, 1 concrete, 2 metal, 3 wood.
uniform int pattern = 1;
// Take the colour of every vertex instead, for blocks put together in one mesh.
// Its alpha is the pattern in quarters.
uniform bool vertex_colors = false;
uniform float grid_strength = 0.16;

varying vec3 world_pos;
varying vec3 world_nrm;
varying vec3 paint;
varying float kind;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	paint = vertex_colors ? COLOR.rgb : base_color;
	kind = vertex_colors ? COLOR.a * 4.0 : float(pattern);
}

vec2 lines(vec2 uv, vec2 cell) {
	vec2 p = uv / cell;
	return clamp(1.0 - abs(fract(p - 0.5) - 0.5) / max(fwidth(p), vec2(0.0001)), 0.0, 1.0);
}

void fragment() {
	vec3 n = abs(world_nrm);
	bool flat_on = n.y >= n.x && n.y >= n.z;
	vec2 uv = flat_on ? world_pos.xz : (n.x > n.z ? world_pos.zy : world_pos.xy);
	// Fade the lines out with distance so they never shimmer.
	float fade = clamp(1.0 - length(VERTEX) / 70.0, 0.0, 1.0);
	float line = 0.0;
	if (kind > 2.5) {
		vec2 board = lines(uv, vec2(2.4, 0.2));
		line = max(board.y * 1.5, board.x * 0.6);
	} else if (kind > 1.5) {
		vec2 sheet = lines(uv, vec2(0.5, 2.5));
		line = max(sheet.x * 0.9, sheet.y * 0.8);
	} else if (kind > 0.5) {
		vec2 fine = lines(uv, vec2(1.0));
		vec2 coarse = lines(uv, vec2(4.0));
		line = max(max(fine.x, fine.y) * 0.5, max(coarse.x, coarse.y));
	}
	// A little top-down shading variation keeps large flat walls from looking pasted on.
	float tint = mix(0.9, 1.0, n.y);
	ALBEDO = paint * tint * (1.0 - line * grid_strength * fade);
	ROUGHNESS = kind > 1.5 && kind < 2.5 ? 0.55 : 0.92;
	METALLIC = 0.0;
}

shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// The glare of a flare: turned to whoever looks, white in the middle. It is a
// little in front of the flame, and gone before it meets the ground, which would
// cut it off along a line.

uniform vec3 tint = vec3(1.0);
uniform float own = 0.0;
// Metres from the flame down to the ground.
uniform float above = 0.37;

varying float up;

void vertex() {
	vec3 to_eye = normalize(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz) * 0.12;
	vec4 at = MODEL_MATRIX[3] + vec4(to_eye, 0.0);
	float size = length(MODEL_MATRIX[0].xyz);
	up = (INV_VIEW_MATRIX[0].y * VERTEX.x + INV_VIEW_MATRIX[1].y * VERTEX.y) * size + to_eye.y;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, at);
}

void fragment() {
	float far = length(UV - 0.5) * 2.0;
	float flicker = 0.82 + 0.1 * sin(TIME * 31.0 + own) + 0.08 * sin(TIME * 47.0 + own * 2.0);
	float halo = pow(max(1.0 - far, 0.0), 2.2) * smoothstep(-above, -above * 0.2, up);
	float core = 1.0 - smoothstep(0.05, 0.17, far);
	ALBEDO = (tint * halo + vec3(core)) * flicker;
}

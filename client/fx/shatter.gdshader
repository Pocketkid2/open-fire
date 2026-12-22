shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled, world_vertex_coords;
// The pieces of a broken window. Each instance is one triangle standing where
// it was in the pane. Everything after that is worked out here from `age`: it
// waits its moment, falls along its own arc turning over as it goes, lands on
// the floor on its side of the wall, lies there, and in the end shrinks away.
// INSTANCE_CUSTOM holds the speed it is thrown at (xyz) and how long it waits.

uniform float age = 0.0;
uniform float life = 7.0;
uniform vec3 front = vec3(0.0, 0.0, 1.0);
uniform float ground_front = 0.0;
uniform float ground_back = 0.0;
uniform vec3 tint : source_color = vec3(0.38, 0.64, 0.95);
uniform vec3 glint : source_color = vec3(0.92, 0.97, 1.0);

const float GRAVITY = 13.0;

varying float shine;

vec3 turned(vec3 v, vec3 axis, float angle) {
	return v * cos(angle) + cross(axis, v) * sin(angle) + axis * dot(axis, v) * (1.0 - cos(angle));
}

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	vec3 arm = VERTEX - home;
	vec3 throw = INSTANCE_CUSTOM.xyz;
	float pick = fract(sin(dot(home, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	float t = max(age - INSTANCE_CUSTOM.w, 0.0);
	float ground = (dot(throw, front) >= 0.0 ? ground_front : ground_back) + 0.01 + pick * 0.012;
	float height = max(home.y - ground, 0.0);
	float land = (throw.y + sqrt(throw.y * throw.y + 2.0 * GRAVITY * height)) / GRAVITY;
	float air = min(t, land);
	vec3 axis = normalize(vec3(pick - 0.5, fract(pick * 7.13) - 0.5, fract(pick * 13.71) - 0.5) + vec3(0.001));
	float angle = air * (5.0 + 15.0 * fract(pick * 5.31));
	arm = turned(arm, axis, angle);
	vec3 face = turned(front, axis, angle);
	// Once down it lies flat.
	float down = clamp((t - land) * 14.0, 0.0, 1.0);
	arm.y *= 1.0 - down;
	face = normalize(mix(face, vec3(0.0, 1.0, 0.0), down));
	arm *= 0.97 * (1.0 - smoothstep(life - 1.2, life - 0.1, age - pick * 0.1));
	vec3 at = home + throw * air + vec3(0.0, -0.5 * GRAVITY * air * air, 0.0);
	VERTEX = at + arm;
	NORMAL = face;
	vec3 look = normalize(CAMERA_POSITION_WORLD - at);
	shine = pow(abs(dot(face, look)), 6.0) * (0.35 + 0.65 * fract(pick * 3.77));
}

void fragment() {
	ALBEDO = mix(tint, glint, shine);
	ALPHA = 0.42 + 0.5 * shine;
}

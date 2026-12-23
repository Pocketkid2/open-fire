shader_type sky;
// The sky at any hour: a gradient with a glow round the sun or the moon, and
// stars when it is dark. By day it is what Godot's ProceduralSkyMaterial draws.
render_mode use_debanding;

uniform vec3 sky_top : source_color = vec3(0.25, 0.42, 0.68);
uniform vec3 sky_horizon : source_color = vec3(0.93, 0.74, 0.58);
uniform vec3 ground_bottom : source_color = vec3(0.3, 0.27, 0.25);
uniform vec3 ground_horizon : source_color = vec3(0.93, 0.74, 0.58);
uniform float glow_angle = 0.98; // cosine of how far the glow reaches
uniform float glow_curve = 7.5;
uniform float stars = 0.0; // 0 by day, 1 at night
uniform mat3 turn; // the stars go round with the hour
uniform float moon = 0.0; // 1 when the light is the moon

const float SKY_CURVE = 4.0;
const float GROUND_CURVE = 30.0;
const float MOON_SIZE = 0.99965; // cosine of its radius, one and a half degrees

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	float up = clamp(EYEDIR.y, -1.0, 1.0);
	vec3 sky = mix(sky_top, sky_horizon, clamp(pow(1.0 - up, SKY_CURVE), 0.0, 1.0));
	if (stars > 0.0 && up > 0.0 && !AT_CUBEMAP_PASS) {
		vec3 p = turn * EYEDIR * 110.0;
		vec3 cell = floor(p);
		float h = hash(cell);
		if (h > 0.982) {
			vec3 at = cell + 0.3 + 0.4 * vec3(hash(cell + 7.0), hash(cell + 13.0), hash(cell + 29.0));
			float bright = 0.25 + 0.75 * pow(hash(cell + 41.0), 3.0);
			sky += stars * bright * smoothstep(0.32, 0.05, distance(p, at)) * smoothstep(0.0, 0.25, up);
		}
	}
	if (LIGHT0_ENABLED) {
		float along = dot(LIGHT0_DIRECTION, EYEDIR);
		vec3 shine = LIGHT0_COLOR * LIGHT0_ENERGY;
		if (moon > 0.5 && along > MOON_SIZE) {
			sky = mix(sky, vec3(0.86, 0.9, 1.0), smoothstep(MOON_SIZE, MOON_SIZE + 0.00006, along) * clamp(LIGHT0_ENERGY * 8.0, 0.0, 1.0));
		} else if (along > glow_angle) {
			sky = mix(sky, shine, clamp(pow((along - glow_angle) / (1.0 - glow_angle), glow_curve), 0.0, 1.0));
		}
	}
	vec3 ground = mix(ground_bottom, ground_horizon, clamp(pow(1.0 + up, GROUND_CURVE), 0.0, 1.0));
	COLOR = mix(ground, sky, step(0.0, EYEDIR.y));
}

shader_type spatial;
// Every gun is drawn with this one shader. The colour of each part is in its
// vertices, with how rough it is in the alpha; UV.x is how metallic, UV.y how
// much it glows by itself (sight dots).

varying vec3 tint;

void vertex() {
	tint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		tint = mix(pow((tint + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), tint * (1.0 / 12.92), lessThan(tint, vec3(0.04045)));
	}
}

void fragment() {
	ALBEDO = tint * (1.0 - UV.y);
	ROUGHNESS = COLOR.a;
	METALLIC = UV.x;
	EMISSION = tint * UV.y * 1.6;
}

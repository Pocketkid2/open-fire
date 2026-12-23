shader_type spatial;
render_mode unshaded;
// One flat colour that no light or shadow changes, for lamps and skylights.

uniform vec3 base_color : source_color = vec3(1.0);

void fragment() {
	ALBEDO = base_color;
}

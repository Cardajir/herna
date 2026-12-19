shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;

#include "res://scripts/toon.gdshaderinc"

uniform vec4 ambient : source_color = vec4(0.55, 0.58, 0.8, 1.0);

void fragment() {
	vec4 c = base_color(UV);
	ALBEDO = c.rgb;
	ROUGHNESS = 1.0;
	// flat ambient so shadows keep their tint instead of going grey
	EMISSION = c.rgb * ambient.rgb * 0.32 + emission.rgb * emission_energy;
}

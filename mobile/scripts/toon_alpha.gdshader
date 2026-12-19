shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_disabled, ambient_light_disabled;

#include "res://scripts/toon.gdshaderinc"

uniform vec4 ambient : source_color = vec4(0.55, 0.58, 0.8, 1.0);
uniform float fresnel_alpha = 0.5;

void fragment() {
	vec4 c = base_color(UV);
	ALBEDO = c.rgb;
	ROUGHNESS = 1.0;
	EMISSION = c.rgb * ambient.rgb * 0.32 + emission.rgb * emission_energy;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALPHA = clamp(c.a * alpha_mul + f * fresnel_alpha, 0.0, 1.0);
}

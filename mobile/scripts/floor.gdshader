// Studio floor: a soft radial gradient that receives tinted shadows.
shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;

uniform vec4 center_color : source_color = vec4(0.5, 0.6, 0.9, 1.0);
uniform vec4 edge_color : source_color = vec4(0.25, 0.3, 0.6, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.42, 0.45, 0.72, 1.0);
uniform float radius = 18.0;
uniform vec2 origin = vec2(0.0);
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float tex_scale = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = length(wpos.xz - origin) / radius;
	vec3 c = mix(center_color.rgb, edge_color.rgb, smoothstep(0.0, 1.0, d));
	if (tex_scale > 0.0) {
		c *= texture(tex, wpos.xz * tex_scale).rgb;
	}
	ALBEDO = c;
}

void light() {
	vec3 tone = mix(mix(vec3(1.0), shadow_color.rgb, 0.6), vec3(1.0), ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * tone;
}

// Photo-scanned ground (albedo, normal, roughness) projected from above in world space, so separate
// floor pieces line up. A second, much larger sample of the same texture breaks up the visible tiling.
shader_type spatial;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float size_m = 2.0;          // metres one texture tile covers
uniform float normal_depth = 1.0;
uniform float rough_mul = 1.0;
uniform float macro = 0.45;          // how strongly the large-scale variation shows
uniform float saturation = 1.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz / size_m;
	vec3 c = texture(albedo_tex, uv).rgb;
	// same texture, 5.3x larger and turned: soft patches instead of a repeating grid
	vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 0.19;
	vec3 m = texture(albedo_tex, uv2).rgb;
	float ml = dot(m, vec3(0.333));
	c *= mix(1.0, ml * 2.2, macro);
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation) * tint.rgb;
	ALBEDO = c;
	NORMAL_MAP = texture(normal_tex, uv).rgb;
	NORMAL_MAP_DEPTH = normal_depth;
	ROUGHNESS = clamp(texture(rough_tex, uv).r * rough_mul, 0.05, 1.0);
	SPECULAR = 0.4;
}

// Stylised lighting shared by every game: one flat lit tone, one tinted shadow tone with a soft
// band between, a crisp glossy highlight and a rim light that lifts shapes off the background.
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool use_tex = false;
uniform bool world_uv = false;
uniform float uv_scale = 1.0;
uniform vec4 shade : source_color = vec4(0.42, 0.45, 0.72, 1.0);
uniform float shade_mix = 0.55;
uniform float band_lo = -0.15;
uniform float band_hi = 0.45;
uniform float spec = 0.35;
uniform float gloss = 60.0;
uniform float rim = 0.25;
uniform vec4 rim_color : source_color = vec4(1.0);
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform float alpha_mul = 1.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec4 base_color(vec2 uv) {
	vec4 c = albedo;
	if (use_tex) {
		c *= texture(tex, world_uv ? wpos.xz * uv_scale : uv);
	}
	return c;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(band_lo, band_hi, ndl) * ATTENUATION;
	vec3 tone = mix(mix(vec3(1.0), shade.rgb, shade_mix), vec3(1.0), lit);
	vec3 lc = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += lc * tone;
	vec3 h = normalize(VIEW + LIGHT);
	float s = smoothstep(0.55, 0.62, pow(max(dot(NORMAL, h), 0.0), gloss)) * spec * ATTENUATION;
	SPECULAR_LIGHT += lc * s;
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += lc * rim_color.rgb * smoothstep(0.35, 0.6, r) * rim * (0.35 + 0.65 * lit);
}

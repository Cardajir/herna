// Realistic ground for the Compatibility renderer: one baked texture (grass, soil or sand, height in
// alpha) mapped in world space, sampled twice at different scales and angles and mixed by a large
// noise so the tiling never shows, plus an optional second layer (e.g. soil in worn grass) blended
// by height: the lower material shows first in the gaps, like real ground. Cheap: 5 texture reads.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform vec4 tint_a : source_color = vec4(1.0);
uniform vec4 tint_b : source_color = vec4(1.0);
uniform float scale_a = 3.0;      // metres per texture repeat
uniform float scale_b = 2.5;
uniform float patches = 0.0;      // 0 = no second layer, 1 = lots of it
uniform float patch_size = 14.0;  // metres across one patch
uniform float macro_size = 45.0;  // metres across the large light and dark variation
uniform float macro_amount = 0.22;
uniform float rough_a = 0.92;
uniform float rough_b = 0.95;

varying vec2 wxz;

void vertex() {
	wxz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

vec4 untiled(sampler2D t, vec2 p, float s, float m) {
	// two reads of the same texture, the second turned ~37 degrees and scaled, mixed by noise
	vec2 uv1 = p / s;
	vec2 uv2 = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80)) * p / (s * 1.37) + vec2(0.31, 0.57);
	return mix(texture(t, uv1), texture(t, uv2), smoothstep(0.35, 0.65, m));
}

void fragment() {
	vec3 mac = texture(macro, wxz / macro_size).rgb;
	vec4 a = untiled(tex_a, wxz, scale_a, mac.g);
	a.rgb *= tint_a.rgb;
	vec3 c = a.rgb;
	float rough = rough_a;
	if (patches > 0.0) {
		vec4 b = untiled(tex_b, wxz + vec2(17.0, 5.0), scale_b, mac.b);
		b.rgb *= tint_b.rgb;
		float cover = texture(macro, wxz / patch_size + vec2(0.5, 0.25)).b;
		float ob = smoothstep(1.0 - patches, 1.0 - patches + 0.35, cover);
		// height blend (depth window 0.2): b wins where it is "taller" than a, plus its coverage
		float ha = a.a + (1.0 - ob);
		float hb = b.a * 0.6 + ob;
		float top = max(ha, hb) - 0.2;
		float wa = max(ha - top, 0.0);
		float wb = max(hb - top, 0.0);
		float k = wb / (wa + wb);
		c = mix(c, b.rgb, k);
		rough = mix(rough, rough_b, k);
	}
	// large-scale variation: sun-bleached and darker, damper parts of the field
	c *= 1.0 + macro_amount * (mac.r - 0.5) * 2.0;
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}

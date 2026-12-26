// Leaf cards from the farm atlas. The normals in the models point away from the middle of the plant, so a
// crown is shaded like one round, soft body instead of a pile of flat cards.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float sway = 0.02;     // metres of movement one metre above the ground
uniform float glow = 0.35;     // how much sun shines through a leaf

varying vec3 soft_normal;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.6 + w.x * 0.5 + w.z * 0.35;
	float h = clamp(w.y, 0.0, 4.0);
	w.x += (sin(t) + 0.4 * sin(t * 2.7 + w.z * 3.0)) * sway * h;
	w.z += cos(t * 0.8) * sway * 0.6 * h;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	soft_normal = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec4 c = texture(atlas, UV);
	// mipmaps thin the leaves out in the distance; give some of the coverage back
	vec2 texel = fwidth(UV) * 1024.0;
	ALPHA = c.a * (1.0 + 0.25 * max(0.0, log2(max(texel.x, texel.y))));
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALBEDO = c.rgb * COLOR.rgb;
	NORMAL = normalize(soft_normal);
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	BACKLIGHT = c.rgb * glow;
}

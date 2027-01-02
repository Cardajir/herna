// People of the horde: the animation is a texture (a row per frame, positions in the upper half, normals in
// the lower one), so every copy can be at its own moment of it. INSTANCE_CUSTOM: this frame, the next one,
// how far between them, and white flash of a hit (0..1) or the burnt look of a blast (-1..0).
shader_type spatial;
render_mode cull_back;

uniform sampler2D vat : filter_nearest, repeat_disable;
uniform float frames = 1.0;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);
uniform vec3 glow : source_color = vec3(0.45, 1.0, 0.1);
uniform float glow_power = 2.2;
uniform vec3 rim_color : source_color = vec3(0.55, 0.68, 0.9);
uniform float rim = 0.35;

varying float hit;

void vertex() {
	int v = int(UV2.x + 0.5);
	int n = int(frames + 0.5);
	int a = int(INSTANCE_CUSTOM.x + 0.5);
	int b = int(INSTANCE_CUSTOM.y + 0.5);
	float k = INSTANCE_CUSTOM.z;
	VERTEX = mix(texelFetch(vat, ivec2(v, a), 0).xyz, texelFetch(vat, ivec2(v, b), 0).xyz, k);
	NORMAL = normalize(mix(texelFetch(vat, ivec2(v, a + n), 0).xyz, texelFetch(vat, ivec2(v, b + n), 0).xyz, k));
	hit = INSTANCE_CUSTOM.w;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	float sore = clamp(c.a * 2.0 - 1.0, 0.0, 1.0);
	vec3 col = c.rgb * tint;
	float burnt = clamp(-hit, 0.0, 1.0);
	col = mix(col, vec3(0.03, 0.027, 0.025), burnt * 0.85);
	float flash = clamp(hit, 0.0, 1.0);
	ALBEDO = mix(col, vec3(1.0), flash * 0.55);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = glow * sore * glow_power * (1.0 - burnt) + rim_color * f * rim * (0.25 + NORMAL.y * 0.5 + 0.5) * (1.0 - burnt) + vec3(1.0, 0.75, 0.55) * flash * 0.5;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
}

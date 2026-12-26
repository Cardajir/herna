// The whole farm on one plane: grass, bare yard and trodden paths, blended by a small map that farm.gd paints
// (red: trodden, green: grass, blue: dark damp soil next to things). The photo textures decide the ragged edge.
shader_type spatial;

uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D map_tex : filter_linear, repeat_disable;
uniform vec4 map_rect;          // x, z of the corner and the size in metres
uniform vec4 grass_tint : source_color = vec4(1.0);
uniform vec4 dirt_tint : source_color = vec4(1.0);
uniform vec4 path_tint : source_color = vec4(1.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	vec2 far = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;
	vec3 grass = texture(grass_tex, p / 3.4).rgb;
	vec3 broad = texture(grass_tex, far / 19.0).rgb;   // the same photo, huge: patches of drier and fresher ground
	vec3 dirt = texture(dirt_tex, p / 2.6).rgb;
	vec3 path = texture(path_tex, far / 3.1).rgb;
	float patchy = dot(broad, vec3(0.333)) * 2.75;
	float grain = dot(dirt, vec3(0.333));

	vec3 m = texture(map_tex, (p - map_rect.xy) / map_rect.zw).rgb;
	// rough up the painted edges with the textures themselves
	float rag = (grain - 0.33) * 1.5 + (patchy - 1.0) * 0.55;
	float g = smoothstep(0.36, 0.64, m.g + rag * 0.6);
	float w = smoothstep(0.2, 0.75, m.r + rag * 0.45);

	// fresh and dry grass
	vec3 gc = grass * grass_tint.rgb * mix(vec3(1.12, 1.0, 0.75), vec3(0.82, 1.0, 0.8), smoothstep(0.75, 1.2, patchy));
	vec3 dc = dirt * dirt_tint.rgb * mix(0.8, 1.15, clamp(patchy - 0.45, 0.0, 1.0));
	dc = mix(dc, path * path_tint.rgb, w * 0.8);
	vec3 c = mix(dc, gc * mix(0.86, 1.1, clamp(patchy - 0.5, 0.0, 1.0)), g);
	c *= mix(1.0, 0.42, m.b);

	// slow cloud shadows
	vec2 cp = p * 0.022 + vec2(TIME * 0.006, TIME * 0.0035);
	float cloud = texture(dirt_tex, cp, 3.0).g + texture(grass_tex, cp * 0.6 + 0.3, 3.0).g;
	c *= mix(1.0, 0.8, smoothstep(0.72, 0.8, cloud));

	ALBEDO = c;
	NORMAL_MAP = texture(dirt_normal, p / 2.6).rgb;
	NORMAL_MAP_DEPTH = mix(0.9, 0.35, max(g, w));
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}

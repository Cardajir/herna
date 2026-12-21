shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
// Thin clear glass: the edges catch the light, the middle only shows reflections and one soft
// window streak down the left side.

uniform vec3 tint : source_color = vec3(0.86, 0.95, 0.97);

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - facing, 2.5);
	float side = NORMAL.x;
	float streak = smoothstep(0.10, 0.0, abs(side + 0.55)) + 0.45 * smoothstep(0.05, 0.0, abs(side - 0.68));
	streak *= step(abs(NORMAL.y), 0.5);
	ALBEDO = tint * 0.35;
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
	EMISSION = tint * (edge * 0.35 + streak * 0.5);
	ALPHA = clamp(0.07 + edge * 0.6 + streak * 0.4, 0.0, 1.0);
}

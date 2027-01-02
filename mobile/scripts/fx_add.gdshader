// Puffs of fire, smoke, glow and sparks: quads placed by scripts/fx.gd, one picture of the atlas each.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
varying flat float cell;

void vertex() {
	cell = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec4 t = texture(atlas, vec2((clamp(UV.x, 0.02, 0.98) + cell) * 0.25, UV.y));
	ALBEDO = t.rgb * COLOR.rgb;
	ALPHA = t.a * COLOR.a;
}

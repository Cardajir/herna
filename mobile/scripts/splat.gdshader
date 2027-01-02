// Blood and scorch marks that stay on the road (scripts/fx.gd).
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec2 look;

void vertex() {
	look = INSTANCE_CUSTOM.xy;
}

void fragment() {
	vec4 t = texture(atlas, vec2((clamp(UV.x, 0.01, 0.99) + look.x) * 0.25, UV.y));
	ALBEDO = t.rgb;
	ALPHA = t.a * look.y;
	ROUGHNESS = look.x > 2.5 ? 1.0 : 0.3;
	SPECULAR = 0.35;
}

// Progress bar lying on the ground, in the same painted style as the pads.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

uniform vec4 tint : source_color = vec4(0.4, 0.85, 0.3, 1.0);
uniform float fill : hint_range(0.0, 1.0) = 0.0;
const vec2 HALF = vec2(0.7, 0.13);

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * HALF;
	vec2 q = vec2(max(abs(p.x) - (HALF.x - HALF.y), 0.0), p.y);
	float d = length(q) - HALF.y;
	float aa = fwidth(d) + 0.001;
	float inside = 1.0 - smoothstep(-aa, 0.0, d);
	float core = 1.0 - smoothstep(-0.04 - aa, -0.04, d);
	float on = core * step(p.x, mix(-HALF.x + 0.04, HALF.x - 0.04, fill));
	ALBEDO = mix(mix(vec3(0.9, 0.87, 0.78), vec3(0.05, 0.04, 0.03), core), tint.rgb, on);
	ALPHA = inside * 0.92;
}

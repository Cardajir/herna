// A place to stand on and pay: a chalk outline on the ground, filling with colour as the money goes in.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

uniform vec4 tint : source_color = vec4(0.4, 0.8, 0.3, 1.0);
uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform float lit : hint_range(0.0, 1.0) = 1.0;     // 1 when the player can pay

float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = box(p, vec2(0.93), 0.24);
	float aa = fwidth(d) + 0.004;
	float inside = 1.0 - smoothstep(-aa, aa, d);
	float edge = inside * smoothstep(-0.075 - aa, -0.075 + aa, d);
	float band = inside * (1.0 - smoothstep(-0.36 - aa, -0.36 + aa, p.y));
	float full = inside * step(1.0 - fill * 2.0, p.y);
	vec3 key = mix(vec3(0.36, 0.35, 0.34), tint.rgb, lit);
	vec3 c = mix(vec3(0.035, 0.03, 0.025), key * 0.8, max(full * 0.9, 0.0));
	float a = inside * mix(0.62, 0.9, full);
	c = mix(c, key, band);
	a = mix(a, 0.95, band);
	c = mix(c, vec3(0.93, 0.9, 0.82), edge);
	a = mix(a, mix(0.6, 0.95, lit), edge);
	ALBEDO = c;
	ALPHA = a;
}

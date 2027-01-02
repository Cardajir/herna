// Where the next blow lands: a red mark that fills up until it does. Acid pools use the same mark in green.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float fill = 0.0;
uniform float box = 0.0;              // 0 circle, 1 rectangle
uniform vec2 size = vec2(2.0);
uniform vec3 color : source_color = vec3(1.0, 0.16, 0.08);
uniform float acid = 0.0;
uniform float fade = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge;
	float inside;
	if (box > 0.5) {
		vec2 m = (1.0 - abs(p)) * size * 0.5;   // metres from the border
		float d = min(m.x, m.y);
		edge = 1.0 - smoothstep(0.05, 0.13, d);
		inside = step(UV.y, fill);
		inside = mix(0.16, 0.5, inside) * (0.75 + 0.25 * step(0.5, fract((UV.y * size.y - UV.x * size.x) * 0.9)));
	} else {
		float r = length(p);
		float wob = acid * 0.07 * (sin(atan(p.y, p.x) * 5.0 + TIME * 1.5) + sin(atan(p.y, p.x) * 9.0 - TIME));
		if (r > 1.0 - acid * 0.14 + wob) { discard; }
		edge = smoothstep(0.86, 0.92, r);
		inside = mix(0.16, 0.5, step(r, fill));
	}
	float a = max(edge * 0.95, inside);
	vec3 c = color;
	if (acid > 0.5) {
		float b = sin(p.x * 9.0 + TIME * 2.0) * sin(p.y * 8.0 - TIME * 1.6);
		a = 0.62 + 0.2 * b;
		c = mix(vec3(0.16, 0.36, 0.02), vec3(0.62, 1.0, 0.12), smoothstep(0.1, 0.9, b));
	}
	ALBEDO = c;
	ALPHA = a * fade;
}

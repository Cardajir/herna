// Menu card picture: rounded corners and a dark fade at the bottom for the title.
shader_type canvas_item;
uniform vec2 size = vec2(664.0, 380.0);
uniform float radius = 34.0;
uniform vec4 fade : source_color = vec4(0.04, 0.06, 0.12, 1.0);
uniform float fade_from = 0.42;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = UV * size;
	vec2 q = abs(p - size * 0.5) - (size * 0.5 - vec2(radius));
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	float f = smoothstep(fade_from, 1.0, UV.y);
	c.rgb = mix(c.rgb, fade.rgb, f * 0.88);
	COLOR = vec4(c.rgb, c.a * clamp(0.5 - d, 0.0, 1.0));
}

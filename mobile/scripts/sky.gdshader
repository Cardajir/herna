// Three-stop gradient sky for side and behind views.
shader_type sky;

uniform vec4 top : source_color = vec4(0.3, 0.55, 0.95, 1.0);
uniform vec4 horizon : source_color = vec4(0.75, 0.9, 1.0, 1.0);
uniform vec4 bottom : source_color = vec4(0.6, 0.75, 0.95, 1.0);

void sky() {
	float y = EYEDIR.y;
	vec3 c = y > 0.0 ? mix(horizon.rgb, top.rgb, smoothstep(0.0, 0.55, y)) : mix(horizon.rgb, bottom.rgb, smoothstep(0.0, 0.25, -y));
	COLOR = c;
}

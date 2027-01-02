// A picture with rounded corners.
shader_type canvas_item;
uniform vec2 size = vec2(120.0);
uniform float radius = 30.0;

void fragment() {
	vec2 q = abs(UV * size - size * 0.5) - (size * 0.5 - vec2(radius));
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
	COLOR.a *= clamp(0.5 - d, 0.0, 1.0);
}

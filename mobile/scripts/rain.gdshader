// Rain around the camera: every streak falls on its own and comes back at the top.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 area = vec3(14.0, 11.0, 26.0);

void vertex() {
	float id = float(INSTANCE_ID);
	vec3 r = fract(vec3(id * 0.754877, id * 0.569840, id * 0.381966));
	float y = fract(r.y - TIME * (1.5 + r.x * 0.5)) * area.y;
	VERTEX.y += y;
	VERTEX.x += (r.x - 0.5) * area.x + y * 0.06;
	VERTEX.z += -r.z * area.z;
}

void fragment() {
	ALBEDO = vec3(0.62, 0.72, 0.86);
	ALPHA = 0.2 * (1.0 - abs(UV.y * 2.0 - 1.0));
}

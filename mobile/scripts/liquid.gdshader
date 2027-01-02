// Coloured water in a glass tube, without any real refraction: deep and saturated in the middle, darker where the
// glass bends the view at the sides, lit through from the window side, a bright meniscus and a few rising bubbles.
shader_type spatial;

uniform vec4 color : source_color = vec4(0.8, 0.1, 0.1, 1.0);
uniform float layer = 0.43;   // height of one portion
uniform float line = 1.0;     // 0 when the same colour goes on above, so the two read as one

varying vec3 local;
varying vec3 up;

void vertex() {
	local = VERTEX;
	up = NORMAL;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float side = NORMAL.x;
	float top = smoothstep(0.6, 0.9, up.y);
	float h = local.y / layer + 0.5;
	vec3 deep = color.rgb * mix(vec3(0.75), color.rgb, 0.35);
	vec3 c = mix(deep * 0.85, color.rgb, pow(facing, 0.6));
	// light gathered on the side away from the window, as a full tube does
	float gather = smoothstep(0.15, 0.75, side) * smoothstep(1.0, 0.72, side);
	float rim = smoothstep(0.07, 0.0, abs(h - 0.965)) * (1.0 - top) * line;
	// bubbles: one per cell at most, rising slowly
	vec2 q = vec2(atan(local.x, local.z) * 2.6, local.y * 7.0 - TIME * 0.22);
	vec2 id = floor(q);
	vec2 f = fract(q) - vec2(0.3 + 0.4 * hash(id), 0.3 + 0.4 * hash(id + 7.0));
	float r = 0.05 + 0.07 * hash(id + 3.0);
	float d = length(f);
	float on = step(0.72, hash(id + 11.0)) * (1.0 - top);
	float bubble = on * (smoothstep(r, r * 0.75, d) * 0.25 + smoothstep(0.03, 0.0, length(f + vec2(0.03, -0.04))) * 0.9);
	ALBEDO = mix(c, mix(color.rgb, vec3(1.0), 0.18), top);
	EMISSION = color.rgb * (0.95 * (0.45 + 0.55 * facing) + 0.4 * gather * (1.0 - top) + 0.5 * rim + 0.12 * top) + vec3(0.5) * bubble * mix(color.rgb, vec3(1.0), 0.4);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}

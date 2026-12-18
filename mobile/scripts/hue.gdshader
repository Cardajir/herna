// Recolours the green cloak of the KayKit farmer so every customer and helper looks different.
// Only greenish pixels of the atlas change hue; skin, hair and boots keep their colours.
shader_type spatial;
render_mode cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float hue = -1.0; // degrees 0..360, negative = keep the original colours
uniform float brightness = 1.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	if (hue >= 0.0) {
		vec3 h = rgb2hsv(c);
		float deg = h.x * 360.0;
		if (deg > 70.0 && deg < 175.0 && h.y > 0.15) {
			c = hsv2rgb(vec3(hue / 360.0, min(1.0, h.y * 1.1), h.z));
		}
	}
	ALBEDO = c * brightness;
	ROUGHNESS = 0.75;
}

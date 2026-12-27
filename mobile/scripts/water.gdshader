// The sea of the harbour: two sliding wave maps over a dark teal that turns lighter in the shallows, and foam that
// comes and goes along the beach. The hole is the fish pen, which has its own see-through water.
shader_type spatial;

uniform sampler2D waves : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 hole = vec4(0.0);        // x, z of the corner and size: nothing is drawn there
uniform vec4 deep : source_color = vec4(0.045, 0.19, 0.24, 1.0);
uniform vec4 shallow : source_color = vec4(0.18, 0.46, 0.44, 1.0);
uniform float shore = 3.3;            // z where the beach meets the water

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	vec2 h = p - hole.xy;
	if (h.x > 0.0 && h.y > 0.0 && h.x < hole.z && h.y < hole.w) {
		discard;
	}
	vec3 a = texture(waves, p / 5.5 + vec2(TIME * 0.018, TIME * 0.026)).rgb;
	vec3 b = texture(waves, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 2.7 + vec2(-TIME * 0.03, TIME * 0.02)).rgb;
	vec3 n = (a + b) * 0.5;
	float lift = (n.x - 0.5) + (n.y - 0.5);
	float d = shore + 0.35 * sin(p.x * 0.45) + 0.2 * sin(p.x * 1.1 + 1.0) - p.y;   // metres out from the beach
	vec3 c = mix(shallow.rgb, deep.rgb, smoothstep(0.0, 6.0, d + lift * 2.0));
	c *= 1.0 + lift * 0.5;
	float swash = 0.35 + 0.3 * sin(TIME * 0.9 + p.x * 0.35);
	float foam = smoothstep(0.22, 0.0, abs(d - swash) - 0.06 + lift * 0.5) * 0.8 + smoothstep(0.35, 0.0, d) * 0.7;
	foam *= smoothstep(-0.25, 0.25, lift + 0.12);
	ALBEDO = mix(c, vec3(0.8, 0.85, 0.85), clamp(foam, 0.0, 0.9));
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 0.45;
	ROUGHNESS = mix(0.13, 0.8, clamp(foam, 0.0, 1.0));
	SPECULAR = 0.5;
}

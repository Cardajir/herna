// A game's poster over the whole screen: cropped to fit, drifting slowly, darkened where the text stands.
shader_type canvas_item;
uniform vec2 size = vec2(720.0, 1560.0);
uniform vec2 art = vec2(900.0, 1950.0);
uniform vec2 shift = vec2(0.0); // share of the screen width the picture lags behind its page
uniform float zoom = 1.0;
uniform float dark = 0.0;
uniform vec4 ink : source_color = vec4(0.04, 0.055, 0.085, 1.0);

void fragment() {
	float cover = max(size.x / art.x, size.y / art.y) * 1.06 * zoom;
	vec2 span = size / (art * cover); // the part of the picture that is on the screen
	vec2 uv = vec2(0.5, 0.42) + (UV - vec2(0.5, 0.42)) * span + shift * span;
	vec3 c = texture(TEXTURE, clamp(uv, vec2(0.001), vec2(0.999))).rgb;
	float foot = smoothstep(0.40, 0.70, UV.y);
	float head = (1.0 - smoothstep(0.0, 0.16, UV.y)) * 0.45;
	c = mix(c, ink.rgb, max(foot * 0.94, head));
	COLOR = vec4(mix(c, ink.rgb, dark), COLOR.a);
}

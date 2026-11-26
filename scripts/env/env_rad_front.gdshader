shader_type spatial;
// Environment lane: the radiation front. Works on every renderer, including the web's
// Compatibility (GL) one: no depth or screen textures, only two scrolled noise samples.
// wall = 1: a standing bank of toxic haze, thick and glowing at the ground, ragged above.
// wall = 0: the haze lying on the ground past the line (UV.y 0 at the line, 1 far out).
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.52, 0.78, 0.24, 1.0);
uniform vec4 glow : source_color = vec4(0.62, 1.0, 0.28, 1.0);
uniform float strength = 0.9;
uniform float wall = 1.0;
uniform float night = 0.3;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

void fragment() {
	float t = TIME;
	vec2 uv1 = vec2(UV.x * 5.0 + t * 0.015, UV.y * 0.8 - t * 0.04);
	vec2 uv2 = vec2(UV.x * 11.0 - t * 0.025, UV.y * 1.6 - t * 0.07);
	float n = texture(noise_tex, uv1).r * 0.6 + texture(noise_tex, uv2).r * 0.4;
	float a;
	if (wall > 0.5) {
		float height = 1.0 - UV.y;
		a = smoothstep(n * 0.85 + 0.2, n * 0.85 - 0.3, height);
		// A bright band where the bank meets the ground keeps the line readable from above.
		a = max(a, smoothstep(0.82, 1.0, UV.y) * 0.9);
	} else {
		a = smoothstep(0.2, 0.75, n) * (1.0 - UV.y) * 0.85 + (1.0 - smoothstep(0.0, 0.12, UV.y)) * 0.5;
	}
	vec3 col = mix(tint.rgb, tint.rgb * 0.45, night) + glow.rgb * (0.25 + 0.35 * n) * (0.5 + 0.5 * night);
	ALBEDO = col * (0.8 + 0.4 * n);
	ALPHA = clamp(a * strength * (0.65 + 0.5 * n), 0.0, 1.0);
}

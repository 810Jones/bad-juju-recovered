shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

// A buzz cut: a thin shell over the scalp, tinted with the hair colour and see-through, with speckled
// stubble. The mesh's colour channel fades it out towards the hairline.
uniform vec3 tint : source_color = vec3(0.1);
uniform vec3 tint_ref : source_color = vec3(1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float speck = value_noise(UV * 900.0) * 0.6 + value_noise(UV * 260.0) * 0.4;
	ALBEDO = tint * (0.5 + 0.3 * speck);
	ALPHA = COLOR.r * clamp(0.8 + 0.2 * speck, 0.0, 1.0);
	ROUGHNESS = 0.9;
}

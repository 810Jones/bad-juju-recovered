shader_type spatial;
render_mode depth_draw_opaque, cull_back;

// Seasonal layer over the dirt: puddles, dust, fallen leaves or snow. Sampled in world
// space so the pattern stays put as the player walks, and cut out rather than blended so
// the layer stays in the cheap opaque pass on phones.

uniform sampler2D patches : repeat_enable, filter_linear_mipmap;
uniform sampler2D detail : repeat_enable, filter_linear_mipmap;
uniform float coverage : hint_range(0.0, 1.0) = 0.0;
uniform float patch_scale = 14.0;
uniform float detail_scale = 2.0;
uniform float detail_mix : hint_range(0.0, 1.0) = 0.2;
uniform vec3 color_a : source_color = vec3(1.0);
uniform vec3 color_b : source_color = vec3(0.8);
// The thin rim of each patch: wet dirt round a puddle, slush round snow.
uniform vec3 edge_color : source_color = vec3(0.4);
uniform float edge_rough : hint_range(0.0, 1.0) = 0.9;
uniform float rough : hint_range(0.0, 1.0) = 0.9;
uniform float spec : hint_range(0.0, 1.0) = 0.5;
// The sky has no radiance to reflect, so standing water borrows the sky colour directly.
uniform vec3 sky : source_color = vec3(0.5);
uniform float reflect_sky : hint_range(0.0, 1.0) = 0.0;
// Rain soaks dust and leaves: darker and glossier while wet.
uniform float wet : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float p = texture(patches, world_pos.xz / patch_scale).r;
	float d = texture(detail, world_pos.xz / detail_scale).r;
	float field = mix(p, d, detail_mix);
	// Stretched past 1 so full coverage really leaves no dirt showing.
	float c = coverage * 1.08;
	float inside = clamp((c - field) * 7.0, 0.0, 1.0);
	vec3 body = mix(color_a, color_b, d) + sky * reflect_sky;
	ALBEDO = mix(edge_color, body, smoothstep(0.1, 0.55, inside)) * (1.0 - 0.35 * wet);
	ROUGHNESS = mix(mix(edge_rough, rough, inside), 0.22, wet);
	SPECULAR = spec;
	ALPHA = clamp((c - field) * 14.0 + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = world_pos.xz * 8.0;
}

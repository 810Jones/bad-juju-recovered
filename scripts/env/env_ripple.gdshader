shader_type spatial;
// Environment lane (v1.0.2): one expanding ripple ring on the water, drawn on a flat quad.
// age runs 0..1 over the ring's life (EnvFx drives it); the ring grows and fades out.
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

uniform float age = 1.0;
uniform vec4 color : source_color = vec4(0.82, 0.88, 0.84, 0.55);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ring_r = mix(0.15, 0.95, age);
	float w = mix(0.08, 0.03, age);
	float ring = 1.0 - smoothstep(0.0, w, abs(r - ring_r));
	float inner = (1.0 - smoothstep(0.0, w * 1.5, abs(r - ring_r * 0.6))) * 0.5;
	ALBEDO = color.rgb;
	ALPHA = (ring + inner * step(0.2, age)) * color.a * (1.0 - age);
}
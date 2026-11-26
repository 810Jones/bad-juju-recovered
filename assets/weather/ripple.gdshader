shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// A flat ring that spreads and fades over the particle's life: a splash where a drop lands,
// or a ripple on standing water. Puddle ripples sample the ground cover's own puddle pattern
// so rings only appear on water, never on dry dirt.

#include "res://assets/weather/shelter.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.82, 0.86, 0.92, 0.6);
// A bright centre at the moment of impact; splashes use it, puddle ripples do not.
uniform float burst : hint_range(0.0, 1.0) = 0.0;
uniform bool puddle_mask = false;
uniform sampler2D patches : repeat_enable, filter_linear_mipmap;
uniform sampler2D detail : repeat_enable, filter_linear_mipmap;
uniform float coverage = 0.0;
uniform float patch_scale = 9.0;
uniform float detail_scale = 3.0;
uniform float detail_mix = 0.04;

varying float age;
varying vec3 world_pos;

void vertex() {
	// Particles keep their life fraction in CUSTOM.y.
	age = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (sheltered(world_pos.xz)) {
		discard;
	}
	float r = length(UV * 2.0 - 1.0);
	float radius = mix(0.1, 0.92, sqrt(age));
	float ring = 1.0 - smoothstep(0.0, 0.06, abs(r - radius));
	float a = ring * (1.0 - age);
	a += burst * (1.0 - smoothstep(0.0, 0.4, r)) * (1.0 - smoothstep(0.0, 0.35, age));
	if (puddle_mask) {
		float p = texture(patches, world_pos.xz / patch_scale).r;
		float d = texture(detail, world_pos.xz / detail_scale).r;
		float field = mix(p, d, detail_mix);
		a *= clamp((coverage * 1.08 - field) * 14.0, 0.0, 1.0);
	}
	ALBEDO = tint.rgb;
	ALPHA = clamp(a, 0.0, 1.0) * tint.a;
}

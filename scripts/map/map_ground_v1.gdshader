shader_type spatial;
// map-zones-v1: one ground for the whole lane. Zone weights come from world z/x exactly like
// scripts/map/zones_v1.gd (noise wobbles the borders so they never read as lines): forest floor
// at the spawn, scorched dead earth in the barren woods, moss in the overgrown band, then mud,
// puddles and standing flood water. Rain darkens it, lowers roughness and rings the water.
// Compatibility-renderer safe (no screen or depth textures).
render_mode cull_back;

uniform sampler2D tex_forest : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_dead : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_mud : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 borders = vec4(-118.0, -8.0, 22.0, 44.0);
uniform vec4 blends = vec4(14.0, 10.0, 8.0, 8.0);
uniform float barren_x_end = -250.0;
uniform float barren_x_blend = 12.0;
uniform float barren_x_start = -400.0;
uniform float tile = 6.0;
uniform float rain = 0.3;
uniform float ripple_layers = 2.0;
uniform vec4 tint_forest : source_color = vec4(0.62, 0.72, 0.58, 1.0);
uniform vec4 tint_dead : source_color = vec4(0.42, 0.40, 0.40, 1.0);
uniform vec4 tint_moss : source_color = vec4(0.48, 0.62, 0.40, 1.0);
uniform vec4 tint_mud : source_color = vec4(0.55, 0.55, 0.47, 1.0);
uniform vec4 water_col : source_color = vec4(0.05, 0.07, 0.065, 1.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// One layer of rain rings: a ring per cell, each on its own clock.
vec2 rings(vec2 q, float cell, float speed) {
	vec2 c = floor(q / cell);
	vec2 f = fract(q / cell) - 0.5;
	float h = hash(c);
	vec2 o = vec2(hash(c + 3.1), hash(c + 7.7)) - 0.5;
	vec2 d = f - o * 0.6;
	float r = length(d);
	float t = fract(TIME * speed + h);
	float w = sin((r - t * 0.55) * 42.0) * (1.0 - t) * (1.0 - smoothstep(t * 0.55, t * 0.55 + 0.08, r));
	return d / max(r, 0.001) * w;
}

void fragment() {
	vec2 q = wpos.xz;
	float n = texture(noise_tex, q * 0.011).r;
	float z = q.y + (n - 0.5) * 14.0;
	float s0 = smoothstep(borders.x - blends.x, borders.x + blends.x, z);
	float s1 = smoothstep(borders.y - blends.y, borders.y + blends.y, z);
	float s2 = smoothstep(borders.z - blends.z, borders.z + blends.z, z);
	float s3 = smoothstep(borders.w - blends.w, borders.w + blends.w, z);
	float wb = 1.0 - s0;
	float wd = s0 - s1;
	float wo = s1 - s2;
	float wp = s2 - s3;
	float wf = s3;
	float bx = 1.0 - smoothstep(barren_x_end - barren_x_blend, barren_x_end + barren_x_blend, q.x + (n - 0.5) * 10.0);
	bx *= smoothstep(barren_x_start - barren_x_blend, barren_x_start + barren_x_blend * 0.5, q.x + (n - 0.5) * 10.0);
	wd += wb * (1.0 - bx);
	wb *= bx;
	vec2 uv = q / tile;
	vec3 forest = texture(tex_forest, uv).rgb * tint_forest.rgb;
	vec3 moss = texture(tex_moss, uv * 1.13).rgb * tint_moss.rgb;
	vec3 dead = texture(tex_dead, uv * 0.8).rgb * tint_dead.rgb;
	vec3 mud = texture(tex_mud, uv * 0.9).rgb * tint_mud.rgb;
	vec3 col = mix(forest, moss, 0.25) * wd + dead * wb + moss * wo + mix(moss, mud, 0.6) * wp + mud * wf;
	float wet = clamp((0.15 * wd + 0.55 * wo + 0.85 * wp + wf + 0.1 * wb) * (0.45 + 0.55 * rain), 0.0, 1.0);
	col *= mix(1.0, 0.58, wet);
	float rough = mix(0.95, 0.5, wet);
	// Puddles grow out of the low spots of the noise as the band gets wetter; flooded is all water.
	float pn = texture(noise_tex, q * 0.047 + vec2(n * 0.3)).r;
	float level = wo * 0.08 + wp * 0.42 + wf * 0.95;
	float puddle = smoothstep(1.0 - level, 1.0 - level + 0.06, pn) * step(0.01, level);
	vec2 rip = vec2(0.0);
	if (puddle > 0.0 && rain > 0.02) {
		rip = rings(q, 0.9, 0.85);
		if (ripple_layers > 1.5) {
			rip += rings(q + vec2(0.37, 0.61), 0.7, 1.1) * 0.8;
		}
		rip *= rain * puddle;
	}
	col = mix(col, water_col.rgb + col * 0.12, puddle * 0.9);
	rough = mix(rough, 0.05, puddle);
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = mix(0.4, 0.85, max(wet * 0.6, puddle));
	NORMAL_MAP = vec3(clamp(0.5 + rip.x * 0.35, 0.0, 1.0), clamp(0.5 + rip.y * 0.35, 0.0, 1.0), 1.0);
}

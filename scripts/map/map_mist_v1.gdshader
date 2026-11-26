shader_type spatial;
// map-zones-v1: one flat layer of drifting mist over the lane. Density follows the zones (thin in
// the Deep Forest, thick at the swamp, moonlit blue-grey in the barren woods) and fades out near
// the camera so the layer never reads as a sheet. Unshaded, no depth/screen textures (web safe).
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 borders = vec4(-118.0, -8.0, 22.0, 44.0);
uniform vec4 blends = vec4(14.0, 10.0, 8.0, 8.0);
uniform float barren_x_end = -250.0;
uniform float barren_x_blend = 12.0;
uniform float barren_x_start = -400.0;
// Mist per zone: barren, deep forest, overgrown, puddles, flooded (MapZonesV1.PROFILES mist).
uniform vec4 mist_a = vec4(0.55, 0.2, 0.4, 0.6);
uniform float mist_flooded = 0.9;
uniform vec4 moon_col : source_color = vec4(0.40, 0.46, 0.58, 1.0);
uniform vec4 swamp_col : source_color = vec4(0.62, 0.66, 0.64, 1.0);
uniform float brightness = 1.0;
uniform float strength = 0.32;
uniform float lane_end_x = -170.0;
uniform float lane_start_x = -400.0;
uniform float seed = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = wpos.xz;
	float s0 = smoothstep(borders.x - blends.x, borders.x + blends.x, q.y);
	float s1 = smoothstep(borders.y - blends.y, borders.y + blends.y, q.y);
	float s2 = smoothstep(borders.z - blends.z, borders.z + blends.z, q.y);
	float s3 = smoothstep(borders.w - blends.w, borders.w + blends.w, q.y);
	float wb = 1.0 - s0;
	float bx = 1.0 - smoothstep(barren_x_end - barren_x_blend, barren_x_end + barren_x_blend, q.x);
	bx *= smoothstep(barren_x_start - barren_x_blend, barren_x_start + barren_x_blend * 0.5, q.x);
	float wd = s0 - s1 + wb * (1.0 - bx);
	wb *= bx;
	float density = wb * mist_a.x + wd * mist_a.y + (s1 - s2) * mist_a.z + (s2 - s3) * mist_a.w + s3 * mist_flooded;
	density *= 1.0 - smoothstep(lane_end_x, lane_end_x + 24.0, q.x);
	density *= smoothstep(lane_start_x - 24.0, lane_start_x, q.x);
	float t = TIME;
	float n = texture(noise_tex, q * 0.012 + vec2(t * 0.004 + seed, t * 0.002)).r * 0.65
		+ texture(noise_tex, q * 0.031 - vec2(t * 0.006, seed - t * 0.003)).r * 0.35;
	float near = smoothstep(3.0, 14.0, length(VERTEX));
	float a = smoothstep(0.32, 0.8, n) * density * strength * near;
	ALBEDO = mix(swamp_col.rgb, moon_col.rgb, wb) * brightness;
	ALPHA = clamp(a, 0.0, 0.85);
}

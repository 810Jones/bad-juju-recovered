shader_type spatial;
// Radiation smoke front: an open cylinder wall of drifting toxic haze. It fades out toward the
// top and wherever it meets the ground or other geometry, so it reads as a cloud bank rather than a
// solid green sheet. Unshaded, but its own glow is kept low and is darkened by the night.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

uniform vec4 tint : source_color = vec4(0.55, 0.66, 0.30, 1.0);
uniform vec4 glow : source_color = vec4(0.42, 0.62, 0.18, 1.0);
uniform float strength = 0.5;
// 0 = full daylight look, 1 = night (darker body, a faint sickly glow keeps it visible).
uniform float night = 1.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float soft_dist = 3.0;

void fragment() {
	// UV.x wraps around the wall, UV.y runs top (0) to bottom (1).
	float t = TIME;
	vec2 uv1 = vec2(UV.x * 6.0 + t * 0.012, UV.y * 0.9 - t * 0.03);
	vec2 uv2 = vec2(UV.x * 13.0 - t * 0.02, UV.y * 1.7 - t * 0.05);
	float n = texture(noise_tex, uv1).r * 0.65 + texture(noise_tex, uv2).r * 0.35;
	// Billowing top edge: thick at ground level, ragged and thin above.
	float height = 1.0 - UV.y;
	float body = smoothstep(n * 0.9 + 0.15, n * 0.9 - 0.25, height);
	// Soft where the wall meets the ground or anything in front of it.
	float scene_depth = texture(depth_tex, SCREEN_UV).r;
	vec4 world = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene_depth, 1.0);
	world.xyz /= world.w;
	float soft = clamp((VERTEX.z - world.z) / soft_dist, 0.0, 1.0);
	// Thin it out when seen edge-on from far above, so the camera never looks through a flat sheet.
	float facing = clamp(abs(dot(NORMAL, VIEW)) * 1.4, 0.25, 1.0);
	vec3 col = mix(tint.rgb, tint.rgb * 0.35, night) + glow.rgb * (0.12 + 0.18 * n) * night;
	ALBEDO = col * (0.75 + 0.5 * n);
	ALPHA = clamp(body * soft * facing * strength * (0.6 + 0.6 * n), 0.0, 1.0);
}

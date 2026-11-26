shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// A distant sheet of rain or blowing snow, so heavy weather reads in the background and not
// only in the drops close to the camera. Stretched noise scrolls down (rain) or sideways
// (snow), and the sheet fades where it meets the ground so it never shows a hard edge.

uniform sampler2D streaks : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 tint : source_color = vec4(0.7, 0.74, 0.8, 0.0);
uniform vec2 stretch = vec2(14.0, 0.9);
uniform vec2 scroll = vec2(0.0, 1.4);

void fragment() {
	vec2 uv = UV * stretch + scroll * TIME;
	float s = texture(streaks, uv).r;
	float s2 = texture(streaks, uv * vec2(1.7, 1.3) + vec2(0.37, TIME * 0.4)).r;
	float sheet = smoothstep(0.3, 0.85, max(s, s2));
	float edge = smoothstep(0.0, 0.3, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float scene_z = -view.z / view.w;
	float soft = clamp((scene_z + VERTEX.z) / 4.0, 0.0, 1.0);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * mix(0.45, 1.0, sheet) * edge * soft;
}

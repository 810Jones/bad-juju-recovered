shader_type spatial;
// Environment lane (v1.0.2): window bands on the big site shells. Dark glass in frames by day;
// at night (uniform night, 0..1, set by EnvFx) a share of the windows glow warm, picked by a hash
// of the window's world cell so every shell gets its own pattern from one shared material.
// Renderer-safe for the web's Compatibility renderer: no screen or depth textures.
render_mode cull_disabled, specular_schlick_ggx;

uniform float night = 0.0;
uniform float pitch = 3.0;
uniform float lit_share = 0.45;
uniform vec4 frame_color : source_color = vec4(0.16, 0.15, 0.14, 1.0);
uniform vec4 glass : source_color = vec4(0.07, 0.09, 0.11, 1.0);
uniform vec4 lamp : source_color = vec4(1.0, 0.76, 0.42, 1.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float along = (wpos.x + wpos.z) / pitch;
	float fx = fract(along);
	float pane = step(0.14, fx) * step(fx, 0.86) * step(0.12, UV.y) * step(UV.y, 0.88);
	vec2 cell = vec2(floor(along), floor(wpos.y / 4.0));
	float on = step(1.0 - lit_share, hash(cell));
	// A dim few flicker like failing tubes.
	float flick = 1.0 - 0.6 * step(0.93, hash(cell + 7.0)) * step(0.5, fract(TIME * 1.7 + hash(cell) * 9.0));
	ALBEDO = mix(frame_color.rgb, glass.rgb, pane);
	ROUGHNESS = mix(0.9, 0.12, pane);
	METALLIC = 0.1 * pane;
	EMISSION = lamp.rgb * pane * on * night * flick * 2.4;
}
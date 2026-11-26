shader_type spatial;
// Environment lane: swamp water. A transparent, glossy surface with drifting ripples and a
// fresnel sheen toward the sky colour, so it reads as water (not ground) from the top camera.
// Renderer-safe: no screen or depth textures, so it runs the same on the web's Compatibility
// renderer; the ripples are a runtime NoiseTexture2D normal map (no image files shipped).
// v1.0.2: murkier and more alive. Three ripple layers at different scales and speeds, slow
// drifting scum and algae patches (from the same ripple map, read at a large scale), a brown
// silt tint in the shallows, sun glints, and a slow swell in the colour so still water breathes.
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;

uniform vec4 shallow : source_color = vec4(0.20, 0.32, 0.26, 1.0);
uniform vec4 deep : source_color = vec4(0.05, 0.12, 0.12, 1.0);
uniform vec4 silt : source_color = vec4(0.27, 0.25, 0.17, 1.0);
uniform vec4 scum : source_color = vec4(0.28, 0.34, 0.16, 1.0);
uniform vec4 sky : source_color = vec4(0.62, 0.72, 0.76, 1.0);
uniform float depth_mix = 0.0;
uniform float clarity = 0.62;
uniform float ripple_scale = 0.08;
uniform float scum_amount = 0.45;
uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz * ripple_scale;
	float t = TIME;
	vec3 n1 = texture(ripples, w + vec2(t * 0.02, t * 0.013)).rgb;
	vec3 n2 = texture(ripples, w * 1.7 + vec2(-t * 0.017, t * 0.021)).rgb;
	vec3 n3 = texture(ripples, w * 4.3 + vec2(t * 0.045, -t * 0.03)).rgb;
	NORMAL_MAP = normalize(n1 * 0.4 + n2 * 0.35 + n3 * 0.25);
	NORMAL_MAP_DEPTH = 0.8;
	// Large, slow patches: scum floats on the shallows and thins out over deep water.
	float blot = texture(ripples, w * 0.18 + vec2(t * 0.003, t * 0.002)).r;
	float scum_k = smoothstep(0.52, 0.68, blot) * scum_amount * (1.0 - depth_mix * 0.8);
	float swell = 0.5 + 0.5 * sin(t * 0.35 + w.x * 3.0 + w.y * 2.0);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 body = mix(mix(shallow.rgb, silt.rgb, 0.35 * (1.0 - depth_mix)), deep.rgb, depth_mix);
	body *= 0.92 + 0.12 * swell;
	body = mix(body, scum.rgb, scum_k);
	ALBEDO = mix(body, sky.rgb, clamp(fres * 0.7 + 0.1, 0.0, 1.0) * (1.0 - scum_k));
	ROUGHNESS = mix(0.05, 0.6, scum_k);
	METALLIC = 0.15;
	SPECULAR = mix(0.95, 0.3, scum_k);
	ALPHA = clamp(mix(clarity, 0.97, fres) + depth_mix * 0.22 + scum_k * 0.3, 0.0, 1.0);
}
shader_type sky;
// Environment lane (v1.0.2): the day/night sky. A Poly Haven cloud panorama (tone-mapped to an
// 8-bit JPEG at 1024x512, assets/env/textures/sky_clouds.jpg) lit by the colour the weather lane
// picks for the sky each frame (tint), so the clouds follow dawn, day, dusk, night and storms.
// Stars come through at night. Cheap: one texture read, no radiance work in the cubemap pass.

uniform sampler2D clouds : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(0.51, 0.6, 0.61, 1.0);
uniform float night = 0.0;
uniform float cloud_strength = 0.85;
// The fog colour: the sky melts into it at the horizon so the depth fog has no seam.
uniform vec4 horizon : source_color = vec4(0.51, 0.6, 0.61, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.31, 289.17))) * 15731.743);
}

void sky() {
	if (AT_CUBEMAP_PASS) {
		COLOR = tint.rgb;
	} else {
		vec2 uv = SKY_COORDS + vec2(TIME * 0.0015, 0.0);
		vec3 c = texture(clouds, uv).rgb;
		float lum = dot(c, vec3(0.299, 0.587, 0.114));
		float up = clamp(EYEDIR.y * 2.5, 0.0, 1.0);
		vec3 lit = tint.rgb * mix(0.75, 1.55, lum);
		vec3 col = mix(tint.rgb, lit, up * cloud_strength);
		// Stars where the clouds are thin, only at night and only overhead.
		vec2 sc = floor(EYEDIR.xz / max(EYEDIR.y, 0.05) * 120.0);
		float star = step(0.9985, hash(sc)) * (1.0 - smoothstep(0.35, 0.6, lum)) * up;
		col += vec3(0.85, 0.9, 1.0) * star * night * 1.4;
		COLOR = mix(horizon.rgb, col, smoothstep(-0.02, 0.28, EYEDIR.y));
	}
}
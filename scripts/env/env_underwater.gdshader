shader_type canvas_item;
// Environment lane (v1.0.2): the murky underwater look while the survivor is under (EnvFx).
// Green-brown murk, a dark vignette and drifting caustic light, all procedural (no screen texture,
// so it runs on the web's Compatibility renderer). strength fades it in and out.

uniform float strength = 0.0;
uniform vec4 murk : source_color = vec4(0.11, 0.2, 0.14, 1.0);

float wave(vec2 p, float t) {
	return sin(p.x * 9.0 + t * 1.3 + sin(p.y * 7.0 + t)) * sin(p.y * 11.0 - t * 1.1 + sin(p.x * 5.0 - t * 0.7));
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	float caustic = pow(abs(wave(uv, t) + wave(uv * 1.7 + 3.1, t * 0.8)) * 0.5, 3.0);
	float v = length(uv - 0.5) * 1.35;
	float vignette = smoothstep(0.35, 1.0, v);
	vec3 col = murk.rgb + vec3(0.25, 0.32, 0.2) * caustic * (1.0 - vignette);
	col *= 1.0 - vignette * 0.75;
	COLOR = vec4(col, strength * mix(0.62, 0.92, vignette));
}
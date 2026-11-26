shader_type canvas_item;
// Radiation exposure on screen: a sickly haze creeping in from the edges with film grain, instead
// of a flat green wash. amount 0..1 comes from UI.set_radiation_tint.
uniform float amount = 0.0;
uniform vec3 haze : source_color = vec3(0.50, 0.62, 0.22);

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 c = UV - 0.5;
	float edge = smoothstep(0.25, 0.75, length(c * vec2(1.25, 1.0)));
	float grain = hash(floor(UV * vec2(640.0, 360.0)) + floor(TIME * 24.0)) - 0.5;
	float a = amount * (0.35 + 0.65 * edge) + grain * 0.06 * amount;
	COLOR = vec4(haze * (0.85 + 0.3 * grain), clamp(a, 0.0, 0.85));
}

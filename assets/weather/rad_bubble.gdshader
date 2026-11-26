shader_type spatial;
// The machine's safe bubble: clear glass with a faint rim and a slow scan shimmer, so the inside is
// not tinted. Only the edges seen at a glancing angle show colour.
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;

uniform vec4 rim_color : source_color = vec4(0.30, 0.85, 0.45, 1.0);
uniform float strength = 0.35;

void fragment() {
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	// Faint horizontal bands drifting upward, like heat haze on a field.
	float band = 0.5 + 0.5 * sin(UV.y * 60.0 - TIME * 1.5);
	float a = fres * strength * (0.75 + 0.25 * band);
	ALBEDO = rim_color.rgb * a;
	ALPHA = 1.0;
}

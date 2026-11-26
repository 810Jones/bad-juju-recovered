shader_type spatial;
// map-zones-v1: the moon over the barren woods. A billboard disc with a soft halo; `show` fades
// it in toward the barren side. Unshaded, no fog, web safe.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled, shadows_disabled;

uniform float show = 1.0;
uniform vec4 moon : source_color = vec4(0.92, 0.94, 1.0, 1.0);

void vertex() {
	vec3 centre = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 world = centre + (right * VERTEX.x + up * VERTEX.y) * s;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float disc = 1.0 - smoothstep(0.34, 0.37, r);
	float halo = (1.0 - smoothstep(0.3, 1.0, r)) * 0.35;
	float craters = 0.9 + 0.1 * sin(p.x * 23.0) * sin(p.y * 19.0);
	ALBEDO = moon.rgb * mix(1.0, craters, disc);
	ALPHA = clamp((disc + halo) * show, 0.0, 1.0);
}

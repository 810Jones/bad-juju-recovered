shader_type spatial;
// Environment lane (v1.0.2): radioactive ash and sparks drifting up off the lethal side of the
// radiation line. One MultiMesh of tiny billboard quads per wall run; the motion is all in the
// vertex shader (instance colour alpha is each mote's phase), so the CPU does nothing per frame.
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

uniform vec4 glow : source_color = vec4(0.35, 1.0, 0.4, 1.0);
uniform float rise = 9.0;
uniform float speed = 0.07;

varying float fade;

void vertex() {
	float phase = COLOR.a;
	float life = fract(TIME * speed + phase);
	vec3 drift = vec3(sin(TIME * 0.6 + phase * 40.0) * 0.8, life * rise, cos(TIME * 0.5 + phase * 31.0) * 0.8);
	vec3 centre = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + drift;
	// Billboard: the quad faces the camera.
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 world = centre + (right * VERTEX.x + up * VERTEX.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	fade = sin(life * 3.14159);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = 1.0 - smoothstep(0.2, 1.0, length(p));
	ALBEDO = glow.rgb * d * fade;
	ALPHA = d * fade;
}
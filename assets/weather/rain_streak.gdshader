shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

// A falling drop drawn as a thin streak along its velocity. The particle's Y axis is its
// velocity (align_y) scaled by the particle's random scale, so streak length varies per drop;
// the quad turns about that axis to face the camera, so a streak never goes edge-on.

#include "res://assets/weather/shelter.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.78, 0.84, 0.95, 0.4);
uniform float width = 0.012;
uniform float length_mult = 1.0;

varying vec3 center_world;

void vertex() {
	vec3 axis = MODEL_MATRIX[1].xyz;
	float len = max(length(axis), 0.0001);
	vec3 up = axis / len;
	vec3 center = MODEL_MATRIX[3].xyz;
	center_world = center;
	vec3 to_cam = normalize(CAMERA_POSITION_WORLD - center);
	vec3 side = normalize(cross(up, to_cam));
	vec3 world = center + side * VERTEX.x * width * 2.0 + axis * VERTEX.y * length_mult;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(to_cam, 0.0)).xyz);
}

void fragment() {
	if (sheltered(center_world.xz)) {
		discard;
	}
	// UV.y is 0 at the leading (lower) end: bright head, tail thinning out behind it.
	float head = smoothstep(0.0, 0.08, UV.y);
	float tail = pow(1.0 - UV.y, 1.4);
	float across = 1.0 - pow(abs(UV.x - 0.5) * 2.0, 2.0);
	ALBEDO = tint.rgb * COLOR.rgb;
	ALPHA = tint.a * COLOR.a * head * tail * across;
}

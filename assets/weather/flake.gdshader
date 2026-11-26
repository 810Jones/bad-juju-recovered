shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://assets/weather/shelter.gdshaderinc"

// A snowflake: a soft round sprite turned to face the camera, sized by the particle's scale.

uniform sampler2D flake_tex : source_color, filter_linear;
uniform vec4 tint : source_color = vec4(0.86, 0.89, 0.94, 0.95);

varying vec3 center;

void vertex() {
	center = MODEL_MATRIX[3].xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	if (sheltered(center.xz)) {
		discard;
	}
	vec4 t = texture(flake_tex, UV);
	ALBEDO = tint.rgb * t.rgb * COLOR.rgb;
	ALPHA = tint.a * t.a * COLOR.a;
}

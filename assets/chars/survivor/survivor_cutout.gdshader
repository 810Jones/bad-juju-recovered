shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;

// Hair, brows and lashes: textured cards whose alpha cuts out the strands. Tinted like survivor.gdshader.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform bool use_normal = false;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 tint_ref : source_color = vec3(1.0);

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	ALBEDO = min(c.rgb * tint / max(tint_ref, vec3(0.02)), vec3(1.0));
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;  // the far side of a hair card faces the viewer too
	}
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
}

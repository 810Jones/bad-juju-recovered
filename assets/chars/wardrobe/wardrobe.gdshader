shader_type spatial;

// Recolours the character atlas by region: mask R = skin, G = hair (head) / cloth (shirt),
// B = eyes (head) / cloth (pants). Each tint replaces the flat reference colour, keeping shading.
uniform sampler2D base_tex : source_color, filter_linear;
uniform sampler2D mask_tex : filter_nearest;
uniform vec3 skin_tint : source_color = vec3(0.93, 0.6, 0.47);
uniform vec3 skin_ref : source_color = vec3(0.93, 0.6, 0.47);
uniform vec3 head_skin_ref : source_color = vec3(0.93, 0.6, 0.47);
uniform vec3 hair_tint : source_color = vec3(0.12, 0.08, 0.06);
uniform vec3 hair_ref : source_color = vec3(0.12, 0.08, 0.06);
uniform vec3 eye_tint : source_color = vec3(0.2, 0.15, 0.1);
uniform vec3 eye_ref : source_color = vec3(0.2, 0.15, 0.1);
uniform vec3 shirt_tint : source_color = vec3(1.0);
uniform vec3 shirt_ref : source_color = vec3(1.0);
uniform vec3 pants_tint : source_color = vec3(0.3, 0.4, 0.6);
uniform vec3 pants_ref : source_color = vec3(0.3, 0.4, 0.6);
uniform vec3 flash : source_color = vec3(0.0);

vec3 retint(vec3 c, vec3 tint, vec3 ref) {
	return clamp(c * tint / max(ref, vec3(0.02)), vec3(0.0), vec3(1.0));
}

void fragment() {
	vec4 b = texture(base_tex, UV);
	vec4 m = texture(mask_tex, UV);
	bool head = UV.x < 0.625 && UV.y < 0.46875;
	bool shirt = UV.x < 0.625 && UV.y >= 0.46875;
	bool pants = UV.x >= 0.625 && UV.y >= 0.7421875;
	vec3 c = b.rgb;
	if (m.r > 0.5) {
		c = retint(c, skin_tint, head ? head_skin_ref : skin_ref);
	} else if (m.g > 0.5) {
		c = head ? retint(c, hair_tint, hair_ref) : (shirt ? retint(c, shirt_tint, shirt_ref) : c);
	} else if (m.b > 0.5) {
		c = head ? retint(c, eye_tint, eye_ref) : (pants ? retint(c, pants_tint, pants_ref) : c);
	}
	ALBEDO = c;
	ROUGHNESS = 0.9;
	EMISSION = flash;
}

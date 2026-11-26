shader_type spatial;

// Recolours an opaque survivor part. Each tint replaces a reference colour measured from the texture
// (refs.json), so the photographic shading and detail carry through.
// mode 0: the whole texture takes tint.
// mode 1: eyes; only the iris and pupil (the darker middle of the eye texture) take tint.
// mode 2: tee and jeans in one texture; blue pixels (the jeans) take tint2, the rest take tint.
// polish-pass item 9 (Brandon t297u "need better player assets"): same CC0 MakeHuman textures, better
// surface: a soft rim light so the survivor reads against dark woods, a gentle local-contrast lift that
// restores the photo detail the recolour flattens, a cloth sheen on the outfit, and wetter eyes.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform bool use_normal = false;
uniform int mode = 0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 tint_ref : source_color = vec3(1.0);
uniform vec3 tint2 : source_color = vec3(1.0);
uniform vec3 tint2_ref : source_color = vec3(1.0);
uniform float roughness = 0.75;
uniform float rim_amount = 0.22;
uniform float detail_contrast = 1.12;
uniform float normal_strength = 1.25;
// atlas-omj-intro: 0 = as before; 1 = old (Old Man Jones). Skin goes a little ashy and dry, eyes cloud.
uniform float age = 0.0;

vec3 retint(vec3 c, vec3 t, vec3 r) {
	return min(c * t / max(r, vec3(0.02)), vec3(1.0));
}

void fragment() {
	vec3 src = texture(albedo_tex, UV).rgb;
	vec3 c = src;
	if (mode == 1) {
		float lum = dot(c, vec3(0.333));
		c = mix(c, retint(c, tint, tint_ref), 0.8 * smoothstep(0.62, 0.45, lum));
	} else if (mode == 2) {
		float jeans = smoothstep(0.02, 0.08, c.b - c.r);
		c = mix(retint(c, tint, tint_ref), retint(c, tint2, tint2_ref), jeans);
	} else {
		c = retint(c, tint, tint_ref);
	}
	// Local contrast around a blurred (low mip) copy: folds, seams and pores come back.
	vec3 blur = textureLod(albedo_tex, UV, 5.0).rgb;
	float l0 = dot(src, vec3(0.299, 0.587, 0.114));
	float l1 = dot(blur, vec3(0.299, 0.587, 0.114));
	c *= clamp(1.0 + (l0 - l1) * (detail_contrast - 1.0) * 4.0, 0.7, 1.35);
	if (age > 0.0) {
		float lum = dot(c, vec3(0.299, 0.587, 0.114));
		if (mode == 1) {
			// Arcus: a pale ring round the iris, and the whites a touch yellow.
			c = mix(c, vec3(lum) * vec3(1.05, 1.0, 0.9), 0.3 * age);
		} else {
			c = mix(c, vec3(lum) * vec3(1.06, 1.0, 0.94), 0.22 * age);
			// Dry, uneven skin: slow blotches from the low mip.
			c *= 1.0 + (l0 - l1) * 0.8 * age;
		}
	}
	ALBEDO = clamp(c, vec3(0.0), vec3(1.0));
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = normal_strength;
	}
	ROUGHNESS = mode == 1 ? 0.18 : roughness;
	SPECULAR = mode == 1 ? 0.8 : 0.45;
	RIM = rim_amount;
	RIM_TINT = 0.55;
	if (mode == 2) {
		// Cotton and denim catch a little light at grazing angles.
		RIM = rim_amount + 0.12;
	}
}

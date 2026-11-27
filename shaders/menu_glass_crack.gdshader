// Phone-glass break: one impact, a tight shatter cluster, and a few long jagged cracks.
// The glass between the lines stays clear. Lines are thin and silver, not a spider web.
shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform vec2 impact = vec2(0.62, 0.48);
uniform float aspect = 0.45;
uniform float grow = 1.0;
uniform float flash = 0.0;
uniform float seed = 4.0;

const float RAYS = 7.0;

float h1(float n) {
	return fract(sin(n * 127.1 + seed * 311.7) * 43758.5453);
}

float ray_dist(vec2 p, float r, float a, float kid) {
	float base = (kid + 0.35) / RAYS * TAU;
	// One bend partway out, plus a small continuous wobble, so the crack stays one line.
	float bend = smoothstep(0.2, 0.45, r) * (h1(kid + 4.0) - 0.5) * 0.26;
	float jag = sin(r * 6.0 + kid * 1.7) * 0.02;
	float ang = base + bend + jag;
	float d = abs(atan(sin(a - ang), cos(a - ang))) * r;
	return d;
}

void fragment() {
	vec2 p = (SCREEN_UV - impact) * vec2(aspect, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	float px = SCREEN_PIXEL_SIZE.y;
	float g = grow * (2.0 - grow);
	float reach = mix(0.15, 1.35, g);

	float best = 1e3;
	float best_id = 0.0;
	for (int i = 0; i < 7; i++) {
		float kid = float(i);
		float lr = reach * mix(0.78, 1.0, h1(kid + 2.0));
		float d = ray_dist(p, r, a, kid);
		if (r > lr) {
			d = 1e3;
		}
		if (d < best) {
			best = d;
			best_id = kid;
		}
	}

	// A few pixels wide, so the lines stay thin but still read on a phone.
	float w_line = max(px * 2.1, 0.0032);
	float radial = 1.0 - smoothstep(0.0, w_line, best);

	// A few short cross cracks, not rings around the whole impact.
	float cross = 0.0;
	for (int i = 0; i < 3; i++) {
		float id = float(i);
		float along = mix(0.18, 0.62, h1(id + 8.0)) * reach;
		float side = (h1(id + 4.0) - 0.5) * 0.9;
		float ang = (id + 0.2) / 3.0 * TAU + side;
		vec2 origin = vec2(cos(ang), sin(ang)) * along;
		vec2 dir = vec2(-sin(ang), cos(ang));
		vec2 rel = p - origin;
		float t = clamp(dot(rel, dir), -0.02, mix(0.08, 0.22, h1(id + 1.7)));
		float d = length(rel - dir * t);
		float ww = px * 1.3;
		float on = 1.0 - smoothstep(ww * 0.2, ww, d);
		on *= step(0.04, r);
		on *= step(r, reach);
		cross = max(cross, on * (h1(id + 6.0) > 0.28 ? 1.0 : 0.0));
	}

	// Dense shattered cluster: short irregular cracks, only around the impact.
	float cluster = 0.0;
	if (r < 0.06) {
		for (int k = 0; k < 14; k++) {
			float kk = float(k);
			float ang = h1(kk + 2.0) * TAU;
			float len = mix(0.01, 0.045, h1(kk + 5.0));
			vec2 dir = vec2(cos(ang), sin(ang));
			vec2 origin = dir * h1(kk + 9.0) * 0.018;
			float t = clamp(dot(p - origin, dir), 0.0, len);
			float cd = length((p - origin) - dir * t);
			cluster = max(cluster, 1.0 - smoothstep(0.0, 0.0024, cd));
		}
	}

	float line = clamp(max(radial, max(cross, cluster)), 0.0, 1.0);
	float edge = clamp(max(
		(1.0 - smoothstep(w_line, w_line * 2.2, best)) * (1.0 - radial),
		cluster * 0.35
	), 0.0, 1.0);
	vec3 silver = vec3(0.93, 0.96, 1.0);
	vec3 shade = vec3(0.55, 0.62, 0.68);
	vec3 col = mix(shade, silver, line);
	float alpha = clamp(line * 0.92 + edge * 0.28, 0.0, 1.0);
	alpha *= step(0.001, grow);
	col += vec3(1.0) * flash * (1.0 - smoothstep(0.0, 0.12, r));
	COLOR = vec4(col, alpha);
}

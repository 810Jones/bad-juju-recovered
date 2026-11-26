// atlas-menu-polish (Brandon pt26u "way more realistic crack"): shattered safety glass over the menu.
// Polar spider-web fracture around the impact: wobbly radial cracks, broken concentric rings, each
// shard refracting the scene a little differently, thin bright edges with a dark halo, crushed centre.
// One screen read, no textures, no per-frame CPU work (only `grow` / `flash` animate for ~0.1 s).
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec2 impact = vec2(0.6, 0.55);   // 0..1 screen
uniform float aspect = 1.777;            // width / height
uniform float grow = 1.0;                // 0..1 crack races out
uniform float flash = 0.0;
uniform float seed = 4.0;

const float N = 23.0;       // radial cracks

float h1(float n) { return fract(sin(n * 127.1 + seed * 311.7) * 43758.5453); }

void fragment() {
	vec2 p = (SCREEN_UV - impact) * vec2(aspect, 1.0);   // screen heights
	float r = length(p);
	float a = atan(p.y, p.x);
	float px = SCREEN_PIXEL_SIZE.y;                      // one pixel in screen heights
	float g = grow * (2.0 - grow);
	float reach = 0.5 * g;
	// Radial cracks: nearly straight with small kinks; each line keeps its own wobble so it never breaks.
	float u = a / TAU * N;
	float k0 = floor(u);
	float d_rad = 1e3;
	float line_reach = reach;
	for (int j = 0; j < 2; j++) {
		float k = k0 + float(j);
		float kid = mod(k, N);
		float w = sin(r * 9.0 + kid * 1.9) * 0.10 + sin(r * 26.0 + kid * 3.7) * 0.035 + (h1(kid + 11.0) - 0.5) * 0.5;
		float lr_k = reach * mix(0.3, 1.0, h1(kid + 3.0));
		float dk = abs(u - k - w) * (TAU / N) * r;
		dk = r > lr_k ? 1e3 : dk;
		if (dk < d_rad) { d_rad = dk; line_reach = lr_k; }
	}
	float sector = k0;
	// Concentric fractures, spaced out geometrically, broken (not every sector has every ring).
	float lr = log(max(r, 1e-4) / 0.028) / log(1.6) + (h1(sector) - 0.5) * 0.55 + sin(a * 3.0 + sector) * 0.08;
	float ring = floor(lr);
	float fr = fract(lr);
	float d_ring = min(fr, 1.0 - fr) * r * 0.47;
	float ring_on = step(0.0, ring) * step(ring, 4.0) * step(h1(sector * 7.0 + ring * 13.0), 0.72);
	float zone = 1.0 - smoothstep(reach * 0.92, reach, r);
	float rad_on = 1.0;
	// Crack width: thick and chipped near the impact, hairline at the ends.
	float w_rad = px * mix(2.6, 0.7, clamp(r / max(line_reach, 1e-3), 0.0, 1.0));
	float w_ring = px * mix(1.8, 0.8, clamp(ring / 4.0, 0.0, 1.0));
	float d = 1e3;
	d = mix(d, min(d, d_rad), rad_on);
	d = mix(d, min(d, d_ring), ring_on * zone);
	float core = 1.0 - smoothstep(0.0, max(w_rad, w_ring), d);
	float halo = (1.0 - smoothstep(0.0, max(w_rad, w_ring) * 3.5, d)) * (1.0 - core);
	// Each shard tilts a little: refraction offset and a brightness step.
	float cell = sector * 17.0 + clamp(ring, -1.0, 5.0) * 5.0;
	vec2 off = (vec2(h1(cell), h1(cell + 9.1)) - 0.5) * 0.007 * zone * smoothstep(0.02, 0.06, r);
	vec3 col = textureLod(screen_tex, SCREEN_UV + off, 0.0).rgb;
	col *= 1.0 + (h1(cell + 4.4) - 0.5) * 0.22 * zone;
	// Light catches some shard faces (sheen toward the upper left).
	float sheen = h1(cell + 2.2) > 0.78 ? 0.08 : 0.0;
	col += vec3(0.7, 0.8, 0.9) * sheen * zone * clamp(0.5 - p.x - p.y, 0.0, 1.0);
	col = mix(col, col * 0.45, halo * 0.6 * zone);
	col = mix(col, vec3(0.93, 0.97, 1.0), core * mix(0.95, 0.55, clamp(r / max(reach, 1e-3), 0.0, 1.0)));
	// Crushed centre: milky powdered glass with tiny chips.
	float crush = 1.0 - smoothstep(0.012, 0.05, r);
	float chip = step(0.6, h1(floor(p.x / (px * 3.0)) * 0.37 + floor(p.y / (px * 3.0)) * 1.13));
	col = mix(col, vec3(0.86, 0.9, 0.94), crush * (0.45 + 0.3 * chip));
	col += vec3(1.0) * flash * 0.25 * (1.0 - smoothstep(0.0, 0.2, r));
	float alpha = clamp(zone * 1.0 + crush, 0.0, 1.0) * step(0.001, grow);
	COLOR = vec4(col, alpha);
}

// Building footprints near the player as (min x, min z, max x, max z). Precipitation is cut
// inside them so no rain or snow falls through a cut-away roof onto an interior floor.
uniform vec4 rooms[16];
uniform int room_count = 0;

bool sheltered(vec2 p) {
	for (int i = 0; i < room_count; i++) {
		vec4 r = rooms[i];
		if (p.x > r.x && p.x < r.z && p.y > r.y && p.y < r.w) {
			return true;
		}
	}
	return false;
}

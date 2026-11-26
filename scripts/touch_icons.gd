class_name TouchIcons
extends RefCounted




static func texture(kind: String, size: = 64) -> ImageTexture:
	var img: = Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match kind:
		"smiley":
			_disc(img, size * 0.5, size * 0.5, size * 0.44, Color(0.95, 0.82, 0.25, 0.95))
			_disc(img, size * 0.35, size * 0.4, size * 0.07, Color(0.12, 0.09, 0.05, 1))
			_disc(img, size * 0.65, size * 0.4, size * 0.07, Color(0.12, 0.09, 0.05, 1))
			_arc(img, size * 0.5, size * 0.52, size * 0.22, 0.15, 0.85, Color(0.12, 0.09, 0.05, 1), 3)
		"jump":
			_stick(img, size * 0.5, size * 0.58, size, true)
		"crouch":
			_stick(img, size * 0.5, size * 0.72, size, false)
		"pistol":
			_gun(img, size, false)
		"revolver":
			_gun(img, size, true)
		"rifle", "hunting_rifle", "auto", "shotgun":
			_rifle(img, size, kind == "shotgun")
		"melee":
			_melee(img, size)
		_:
			_gun(img, size, false)
	return ImageTexture.create_from_image(img)


static func for_weapon(weapon: String, gun_name: String = "") -> ImageTexture:
	if weapon == "melee":
		return texture("melee")
	var key: = gun_name.to_lower().replace(" ", "_")
	if key.find("revolver") >= 0:
		return texture("revolver")
	if key.find("shotgun") >= 0:
		return texture("shotgun")
	if key.find("hunting") >= 0 or key.find("rifle") >= 0 or key.find("smg") >= 0 or key.find("auto") >= 0:
		return texture("rifle")
	return texture("pistol")


static func _plot(img: Image, x: int, y: int, c: Color) -> void :
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	img.set_pixel(x, y, c)


static func _disc(img: Image, cx: float, cy: float, r: float, c: Color) -> void :
	var R: = int(ceil(r))
	for y in range(int(cy) - R, int(cy) + R + 1):
		for x in range(int(cx) - R, int(cx) + R + 1):
			if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r:
				_plot(img, x, y, c)


static func _bar(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void :
	var xa: = mini(x0, x1)
	var xb: = maxi(x0, x1)
	var ya: = mini(y0, y1)
	var yb: = maxi(y0, y1)
	for y in range(ya, yb + 1):
		for x in range(xa, xb + 1):
			_plot(img, x, y, c)


static func _arc(img: Image, cx: float, cy: float, r: float, t0: float, t1: float, c: Color, width: int) -> void :
	var steps: = 48
	for i in steps:
		var t: = t0 + (t1 - t0) * i / float(steps)
		var ang: = PI * t
		var x: = int(cx + cos(ang) * r)
		var y: = int(cy + sin(ang) * r)
		_disc(img, x, y, width, c)


static func _stick(img: Image, cx: float, foot_y: float, size: int, jumping: bool) -> void :
	var ink: = Color(0.95, 0.9, 0.8, 1)
	var head_y: = size * (0.22 if jumping else 0.36)
	_disc(img, cx, head_y, size * 0.1, ink)
	var hip: = foot_y - size * (0.28 if jumping else 0.18)
	_bar(img, int(cx) - 2, int(head_y + size * 0.1), int(cx) + 2, int(hip), ink)
	if jumping:
		_bar(img, int(cx) - 2, int(hip), int(cx - size * 0.2), int(hip - size * 0.12), ink)
		_bar(img, int(cx) + 2, int(hip), int(cx + size * 0.2), int(foot_y), ink)
		_bar(img, int(cx) - 2, int(head_y + size * 0.16), int(cx - size * 0.22), int(head_y + size * 0.08), ink)
		_bar(img, int(cx) + 2, int(head_y + size * 0.16), int(cx + size * 0.22), int(head_y + size * 0.28), ink)
	else:
		_bar(img, int(cx) - 2, int(hip), int(cx - size * 0.22), int(foot_y), ink)
		_bar(img, int(cx) + 2, int(hip), int(cx + size * 0.18), int(hip + size * 0.08), ink)
		_bar(img, int(cx + size * 0.16), int(hip + size * 0.08), int(cx + size * 0.16), int(foot_y), ink)
		_bar(img, int(cx) - 2, int(head_y + size * 0.14), int(cx - size * 0.2), int(hip - 2), ink)
		_bar(img, int(cx) + 2, int(head_y + size * 0.14), int(cx + size * 0.2), int(hip - 2), ink)


static func _gun(img: Image, size: int, heavy: bool) -> void :
	var ink: = Color(0.2, 0.18, 0.15, 1)
	var steel: = Color(0.75, 0.72, 0.65, 1)
	var y: = size * 0.48
	var barrel: = size * (0.55 if heavy else 0.42)
	_bar(img, int(size * 0.18), int(y) - (3 if heavy else 2), int(size * 0.18 + barrel), int(y) + (3 if heavy else 2), steel)
	_bar(img, int(size * 0.22), int(y) + 2, int(size * 0.34), int(y + size * 0.22), ink)
	if heavy:
		_disc(img, size * 0.32, y + 2, size * 0.1, ink)


static func _rifle(img: Image, size: int, fat: bool) -> void :
	var wood: = Color(0.42, 0.28, 0.14, 1)
	var steel: = Color(0.7, 0.7, 0.66, 1)
	var y: = size * 0.45
	_bar(img, int(size * 0.08), int(y) - (3 if fat else 2), int(size * 0.88), int(y) + (3 if fat else 2), steel)
	_bar(img, int(size * 0.28), int(y) + 2, int(size * 0.7), int(y + size * 0.14), wood)
	_bar(img, int(size * 0.4), int(y + size * 0.12), int(size * 0.5), int(y + size * 0.28), wood)


static func _melee(img: Image, size: int) -> void :
	var wood: = Color(0.45, 0.3, 0.14, 1)
	var steel: = Color(0.8, 0.8, 0.78, 1)
	_bar(img, int(size * 0.46), int(size * 0.2), int(size * 0.54), int(size * 0.78), wood)
	_bar(img, int(size * 0.22), int(size * 0.18), int(size * 0.78), int(size * 0.3), steel)

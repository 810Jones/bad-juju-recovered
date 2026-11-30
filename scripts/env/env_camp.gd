class_name EnvCamp
extends Node












signal notice_used(lines: Array)

const SOCKETS: = [Vector3(22, 0, -7), Vector3(22, 0, 7), Vector3(14, 0, -14), Vector3(14, 0, 14)]
const SNAP_RANGE: = 2.5
const PAD_Y: = 0.012
const BOARD_AT: = Vector3(7, 0, -10)
const BOARD_RANGE: = 2.2

const FOOTPRINTS: = {"east_road": [Vector3(-158, 0, -3), Vector3(-158, 0, 3), Vector3(-152, 0, 0)], 
	"north_road": [Vector3(-120, 0, -14), Vector3(-124, 0, -20), Vector3(-116, 0, -20)]}

var game: Node
var board: Node3D
var notice_lines: Array = ["THE WATCH IS QUIET", "No other survivors on this frequency.", "Co-op — coming soon."]
var dressing: Node3D
var _label: Label3D
var _lv_key: = ""
var _poll: = 0.0


static func socket_points(spawn: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for s in SOCKETS:
		out.append(spawn + s)
	return out


static func footprint_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in FOOTPRINTS:
		for p in FOOTPRINTS[k]:
			out.append(p)
	return out



static func snap_cover(run: Dictionary, at: Vector3, spawn: Vector3) -> Vector3:
	return _snap(run.get("covers", []), at, socket_points(spawn))


static func snap_defense(run: Dictionary, at: Vector3) -> Vector3:
	return _snap(run.get("defenses", []), at, footprint_points())


static func _snap(taken: Array, at: Vector3, spots: Array[Vector3]) -> Vector3:
	var best: = at
	var best_d: = SNAP_RANGE
	for s in spots:
		var free: = true
		for e in taken:
			if typeof(e) == TYPE_DICTIONARY and Vector2(float(e.get("x", 0)), float(e.get("z", 0))).distance_to(Vector2(s.x, s.z)) < 0.5:
				free = false
		var d: = Vector2(at.x, at.z).distance_to(Vector2(s.x, s.z))
		if free and d < best_d:
			best = Vector3(s.x, 0.0, s.z)
			best_d = d
	return best


func setup(g: Node) -> void :
	game = g
	var spawn: Vector3 = g.world.get_spawn_point()
	var root: = Node3D.new()
	root.name = "EnvCampProps"
	g.world.add_child(root)
	_pads(root, spawn)
	board = _board(spawn + BOARD_AT)
	root.add_child(board)
	dressing = Node3D.new()
	dressing.name = "CampUpgradeDressing"
	root.add_child(dressing)


func _pads(root: Node3D, spawn: Vector3) -> void :
	var pad: = EnvAssets.cyl(0.9, 0.02, Color("6a6a62"), 16)
	var xf: Array = []
	for p in socket_points(spawn):
		xf.append(Transform3D(Basis(), p + Vector3(0, PAD_Y / 2, 0)))
	var mm: = EnvAssets.multi(root, pad, xf, "CoverSockets", EnvAssets.NEAR)
	mm.add_to_group("env_cover_sockets")
	# Town-road defense pads sit outside the sealed forest. Skip them.
	if game and game.get("world") and not bool(game.world.get_meta("forest_only", true)):
		var foot: = EnvAssets.box(Vector3(1.4, 0.02, 0.5), Color("5a4a36"))
		var fx: Array = []
		for p in footprint_points():
			fx.append(Transform3D(Basis(), p + Vector3(0, PAD_Y / 2, 0)))
		var fm: = EnvAssets.multi(root, foot, fx, "DefenseFootprints", EnvAssets.NEAR)
		fm.add_to_group("env_defense_footprints")


func bench_socket() -> Vector3:
	var wb: Variant = game.get("workbench")
	return (wb as Node3D).position if wb else Vector3.INF


func _board(at: Vector3) -> Node3D:
	var root: = Node3D.new()
	root.name = "NoticeBoard"
	root.position = at
	root.rotation.y = PI / 2
	root.add_to_group("env_notice_board")
	for side: float in [-1.0, 1.0]:
		var post: = MeshInstance3D.new()
		post.mesh = EnvAssets.box(Vector3(0.12, 2.0, 0.12), Color("4a3a2a"))
		post.position = Vector3(side * 0.8, 1.0, 0)
		root.add_child(post)
	var panel: = MeshInstance3D.new()
	panel.mesh = EnvAssets.box(Vector3(1.8, 1.1, 0.06), Color("6a5236"))
	panel.position = Vector3(0, 1.45, 0)
	root.add_child(panel)
	for k in 3:
		var paper: = MeshInstance3D.new()
		paper.mesh = EnvAssets.box(Vector3(0.36, 0.46, 0.01), Color("d8d0b8"))
		paper.position = Vector3(-0.55 + k * 0.55, 1.45 + (0.1 if k == 1 else -0.05), 0.04)
		paper.rotation.z = 0.06 * (k - 1)
		root.add_child(paper)
	var radio: = EnvAssets.tinted("furniture/radio", Color(0.6, 0.6, 0.55))
	if radio:
		var ra: = radio.get_aabb()
		root.add_child(EnvAssets.instance("", radio, EnvDressing.stand(radio, Vector3(1.2, 0, 0.3), 0.0, 0.35 / maxf(ra.size.y, 0.01)), EnvAssets.NEAR))
	_label = Label3D.new()
	_label.name = "ComingSoonText"
	_label.font_size = 36
	_label.pixel_size = 0.006
	_label.outline_size = 6
	_label.modulate = Color("7dffb0")
	_label.outline_modulate = Color("0a1a12")
	_label.position = Vector3(0, 1.62, 0.06)
	_label.width = 320
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	root.add_child(_label)
	_label.text = "\n".join(notice_lines)
	root.set_meta("coming_soon", true)
	root.name = "ComingSoonBoard"
	return root



func set_notice(lines: Array) -> void :
	notice_lines = lines.duplicate()
	if _label:
		_label.text = "\n".join(notice_lines.slice(0, 6))


func near_board(p: Vector3) -> bool:
	return board != null and Vector2(p.x - board.position.x, p.z - board.position.z).length() < BOARD_RANGE


func interact_text(p: Vector3) -> String:
	return "Read the notice board" if near_board(p) else ""


func interact(text: String) -> bool:
	if text != "Read the notice board":
		return false
	notice_used.emit(notice_lines.duplicate())
	if game and game.get("ui") and notice_used.get_connections().is_empty():
		for line in notice_lines.slice(0, 3):
			game.ui.toast(str(line))
	return true




func update(delta: float) -> void :
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = 1.0
	var m: Variant = game.get("machine")
	if m == null or game.run.is_empty() or typeof(game.run.get("machine", null)) != TYPE_DICTIONARY:
		return
	var lv: Dictionary = game.run.machine.get("lv", {})
	var key: = "%s|%s" % [var_to_str(lv), (m as Node3D).position]
	if key == _lv_key:
		return
	_lv_key = key
	for c in dressing.get_children():
		c.queue_free()
	var r: float = m.radius() if m.has_method("radius") else RadMachine.BASE_RADIUS
	var d: = upgrade_dressing(lv, r)
	d.position = (m as Node3D).position
	dressing.add_child(d)




static func upgrade_dressing(lv: Dictionary, radius: float) -> Node3D:
	var root: = Node3D.new()
	root.name = "UpgradeDressing"
	var names: = {"radius": "Radius", "health": "Armor", "defense": "Defense", "fuel": "Fuel"}
	for b in RadMachine.BRANCHES:
		var n: = Node3D.new()
		n.name = names[b]
		var level: = int(lv.get(b, 0))
		n.set_meta("level", level)
		root.add_child(n)
		match b:
			"radius":

				var count: = 4 + level * 2
				var post: = EnvAssets.cyl(0.06, 1.2, Color("8a8a80"), 6)
				var xf: Array = []
				for k in count:
					var a: = TAU * k / count
					xf.append(Transform3D(Basis(), Vector3(cos(a) * radius, 0.6, sin(a) * radius)))
				EnvAssets.multi(n, post, xf, "Posts", EnvAssets.NEAR)
				n.set_meta("count", count)
			"health":

				var plate: = EnvAssets.box(Vector3(1.0, 1.1, 0.08), Color("5a5f64"))
				var xf: Array = []
				for k in level:
					var a: = TAU * k / maxf(level, 1) + 0.4
					xf.append(Transform3D(Basis(Vector3.UP, - a) * Basis(Vector3.RIGHT, -0.18), Vector3(cos(a) * 1.4, 0.55, sin(a) * 1.4)))
				if not xf.is_empty():
					EnvAssets.multi(n, plate, xf, "Plates", EnvAssets.NEAR)
				n.set_meta("count", level)
			"defense":

				if level > 0:
					var mast: = MeshInstance3D.new()
					mast.mesh = EnvAssets.cyl(0.05, 1.0 + level, Color("7c8186"), 6)
					mast.position = Vector3(-0.9, (1.0 + level) / 2 + 1.0, -0.9)
					n.add_child(mast)
					var tip: = OmniLight3D.new()
					tip.light_color = Color("7fd8ff")
					tip.light_energy = 0.4 + 0.2 * level
					tip.omni_range = 3.0
					tip.shadow_enabled = false
					tip.position = mast.position + Vector3(0, (1.0 + level) / 2, 0)
					tip.name = "Tip"
					n.add_child(tip)
				n.set_meta("count", 1 if level > 0 else 0)
			"fuel":
				var drums: Array = []
				for k in level:
					drums.append([Vector3(1.8 + (k % 3) * 0.75, 0, -1.0 + (k / 3) * 0.75), 0.4 * k])
				if not drums.is_empty():
					EnvDressing.scatter(n, "survival/barrel", drums, 0.9, EnvAssets.box(Vector3(0.6, 0.9, 0.6), Color("8a2a20")), "Drums", Color(0.75, 0.35, 0.3))
				n.set_meta("count", level)
	return root

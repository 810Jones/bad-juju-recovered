class_name AnimDriver
extends Node






var main: Node
var jump_seq: = 0
var emote_seq: = 0
var emote_id: = -1
var wheel: EmoteWheel
var _remote: = {}
var touch_sprint: = false

var ping_seq: = 0
var ping_req: Array = [0.0, 0.0, 0]


func _ready() -> void :
	var layer: = CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	wheel = EmoteWheel.new()
	wheel.picked.connect(_on_emote)
	layer.add_child(wheel)




func _touch_buttons(layer: CanvasLayer) -> void :
	var box: = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	box.position = Vector2(-110, -120)
	layer.add_child(box)
	for spec in [["Crouch", func(): main.player.motion.toggle_crouch()], ["Jump", jump], 
			["Sprint", func(): touch_sprint = not touch_sprint], ["Emote", func(): wheel.set_open( not wheel.visible)], 
			["Ping", func(): Ping.local_ping(main, self)]]:
		var b: = Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(96, 56)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(spec[1])
		box.add_child(b)


func _chat_open() -> bool:
	return main != null and main.has_method("is_chat_open") and main.is_chat_open()


func sprint_held() -> bool:
	return touch_sprint or ( not _chat_open() and Input.is_key_pressed(KEY_SHIFT))


func revive_held() -> bool:
	if _chat_open():
		return false
	if Input.is_key_pressed(KEY_E):
		return true

	var ui = main.get("ui") if main else null
	var b = ui.get("interact_btn") if ui else null
	return b is BaseButton and b.visible and b.is_pressed()


func _input(event: InputEvent) -> void :
	if not (event is InputEventKey) or main == null or main.player == null or main.mode != "play" or _chat_open():
		return
	var k: = event as InputEventKey
	if k.keycode == KEY_H:
		wheel.set_open(k.pressed)
		get_viewport().set_input_as_handled()
		return
	if not k.pressed or k.echo:
		return
	if wheel.visible and k.keycode >= KEY_1 and k.keycode <= KEY_8:
		_on_emote(k.keycode - KEY_1)
		get_viewport().set_input_as_handled()
		return
	match k.keycode:
		KEY_C:
			main.player.motion.toggle_crouch()
		KEY_Z:
			jump()
		KEY_G:
			Ping.local_ping(main, self)


func jump() -> void :
	if main.player.motion.request_jump():
		jump_seq += 1


func _on_emote(id: int) -> void :
	wheel.set_open(false)
	if main.player.motion.start_emote(id):
		emote_id = id
		emote_seq += 1
		main.player.avatar._event("emote", id)


func _process(delta: float) -> void :
	if main == null:
		return
	if main.player:
		main.player.set_meta("revive_held", revive_held())
	if main.coop == null or main.coop.role != CoopSession.Role.CLIENT:
		return
	for p in _remote.keys():
		if not is_instance_valid(p):
			_remote.erase(p)
			continue
		var r: Dictionary = _remote[p]
		r.t = minf(1.0, float(r.t) + delta / 0.1)
		p.position = (r.from as Vector3).lerp(r.to, r.t)
		var w: Dictionary = r.w
		var spd: float = w.speed
		var lv: = Vector2(sin(w.dir), cos(w.dir)) * spd
		var m: Locomotion = p.motion
		var st: = int(w.state)
		m.crouch = st == Locomotion.State.CROUCH
		m.downed = st == Locomotion.State.DOWNED
		m.emote = int(w.emote) if st == Locomotion.State.EMOTE else -1
		m.injured = bool(w.get("injured", false))
		m.carrying = bool(w.get("carrying", false))
		m.dragging = bool(w.get("dragging", false))
		m.emote_t = 1.0
		var depth: = Locomotion.SWIM_DEPTH if st in [Locomotion.State.SWIM, Locomotion.State.TREAD, Locomotion.State.DROWN] else 0.0
		m.tick(delta, spd > 0.1, depth)
		if st == Locomotion.State.DROWN:
			m.breath = 0.0
		p.avatar.drive(m, lv)



func set_remote(p: Player, w: Dictionary) -> void :
	var to: = p.position
	var from: Vector3 = to
	if _remote.has(p):
		var r: Dictionary = _remote[p]
		from = (r.from as Vector3).lerp(r.to, r.t)
		if from.distance_to(to) > 4.0:
			from = to
	_remote[p] = {"w": w, "from": from, "to": to, "t": 0.0}
	p.position = from

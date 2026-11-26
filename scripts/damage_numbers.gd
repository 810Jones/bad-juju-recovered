class_name DamageNumbers



const RISE: = 1.0
const LIFE: = 0.7


static func spawn(parent: Node, amount: int, pos: Vector3) -> Label3D:
	var label: = Label3D.new()
	label.text = str(amount)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	label.pixel_size = 0.005
	label.font_size = 104
	label.outline_size = 24
	label.outline_modulate = Color(0, 0, 0, 0.85)
	label.position = pos
	parent.add_child(label)
	var t: = label.create_tween()
	t.set_parallel()
	t.tween_property(label, "position:y", pos.y + RISE, LIFE).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(label, "modulate:a", 0.0, LIFE * 0.6).set_delay(LIFE * 0.4)
	t.chain().tween_callback(label.queue_free)
	return label



static func spawn_hits(parent: Node, amount: int, hits: int, pos: Vector3) -> Array[Label3D]:
	var out: Array[Label3D] = []
	for i in hits:
		var jitter: = Vector3.ZERO if hits == 1 else Vector3(randf_range(-0.4, 0.4), randf_range(-0.2, 0.3), randf_range(-0.4, 0.4))
		out.append(spawn(parent, amount, pos + jitter))
	return out

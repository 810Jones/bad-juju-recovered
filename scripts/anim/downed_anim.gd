class_name DownedAnim
extends RefCounted







const SIGNALS: = ["player_downed", "player_revived", "player_downed_expired"]



static func connect_to(main: Object) -> bool:
	for s in SIGNALS:
		if not main.has_signal(s):
			return false
	if main.has_meta("downed_anim_connected"):
		return true
	main.set_meta("downed_anim_connected", true)
	main.connect("player_downed", func(who, _cause): on_downed(who))
	main.connect("player_revived", func(who, _by): on_revived(who))
	main.connect("player_downed_expired", func(who, _cause): on_expired(who))
	return true


static func on_downed(who: Variant) -> void :
	var p: = who as Player
	if p == null or not is_instance_valid(p):
		return
	if p.motion.downed:
		return
	p.motion.downed = true
	p.motion.crouch = false
	p.motion.emote = -1
	p.avatar._event("down")
	play(p, "down")


static func on_revived(who: Variant) -> void :
	var p: = who as Player
	if p == null or not is_instance_valid(p):
		return
	p.motion.downed = false
	p.avatar._event("revive")
	play(p, "up")



static func on_expired(who: Variant) -> void :
	var p: = who as Player
	if p == null or not is_instance_valid(p):
		return
	p.motion.downed = false


static func play(p: Player, which: String) -> void :
	var c: = p.avatar
	if c == null or c.anim_ctl == null:
		return
	if which == "down":
		c.anim_ctl.full("downed_fall")
		c.anim_ctl.set_state("downed")
	else:
		c.anim_ctl.set_state("stand")
		c.anim_ctl.full("revive_getup")

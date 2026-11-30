class_name GameUI
extends CanvasLayer
# Builds the HUD and menus in code, and emits a signal for each button.
const _PortraitFit = preload("res://scripts/portrait_fit.gd")

signal start_pressed
signal look_step(field: String, dir: int)
signal name_changed(text: String)
signal new_run_pressed
signal weapon_pressed(weapon: String)
signal reload_pressed
signal fire_pressed
signal defense_pressed
signal radio_pressed
signal eat_pressed
signal medicine_pressed
signal new_game_pressed
signal load_game_pressed
signal confirm_new_pressed
signal back_to_menu_pressed
signal difficulty_chosen
signal setting_changed(key: String, value: Variant)
signal screenrec_setting_changed(key: String, on: bool)
signal google_pressed
signal settings_pressed
signal resume_pressed
signal quit_to_menu_pressed
signal restore_backup_pressed
signal input_mode_chosen(mode: String)
signal throw_pressed(kind: String)
signal interact_pressed
signal chat_pressed
signal craft_pressed
signal ping_pressed
signal jump_pressed
signal crouch_pressed
signal emote_pressed
signal emote_chosen(id: int)
signal sprint_pressed
signal loot_take(index: int)
signal loot_take_all
signal loot_close
signal bag_pressed
signal host_loopback_pressed
signal host_lan_pressed
signal join_coop_pressed(ip: String)
signal quick_join_pressed
signal private_create_pressed
signal private_join_pressed(code: String)
signal private_play_pressed
signal kick_player(player_id: String)
signal ban_player(player_id: String)
signal vote_kick_player(player_id: String)
signal vote_cast(yes: bool)
signal session_request(msg: Dictionary)
signal add_friend_by_code_pressed(code: String)
signal add_friend_from_list_pressed(public_id: String)
signal favorite_requested(public_id: String, favored: bool)

const PRIVACY_TEXT: = "Last updated September 27, 2026\n\nThis policy explains what Bad Juju stores and shares.\n\nOn your device\nYour survivor name, cash, owned looks, settings and your current run are saved on your device so you can pick up where you left off.\n\nGoogle Play Games\nIf you connect to Google, your saved progress, best night, leaderboard score and achievements are stored with Google Play Games under your Google account. Google's privacy policy covers that data.\n\nAds\nThe game only shows an ad when you choose to watch one for cash. Ads are provided by Google AdMob, which may collect device identifiers and usage data to show and measure ads. You can reset or limit ad tracking in your device settings.\n\nNothing else\nThe game does not collect any other personal data and does not sell data.\n\nChildren\nThe game is not directed at children under 13.\n\nContact\nUse the developer contact details on the game's Play Store listing."





















const TERMS_TEXT: = "Last updated September 27, 2026\n\nBy playing Bad Juju you agree to these terms.\n\nThe game\nThe game is provided as is. Features, balance and content may change in updates.\n\nCash and looks\nCash is earned in the game by finishing missions, scavenging and watching optional ads. Cash and looks have no real-world value, cannot be exchanged for money, and may be lost if you reset progress or uninstall without a cloud save.\n\nFair play\nDon't cheat, modify the game, or exploit bugs to gain cash or leaderboard positions. Leaderboard entries that look tampered with may be removed.\n\nThird-party services\nGoogle Play Games and Google AdMob are provided by Google and have their own terms.\n\nLiability\nTo the extent the law allows, the developer is not liable for lost progress or other losses from using the game.\n\nContact\nUse the developer contact details on the game's Play Store listing."





















const Progression = preload("res://scripts/progression.gd")
const FieldDefenses = preload("res://scripts/field_defenses.gd")
const SessionBrowser = preload("res://scripts/session_browser.gd")
const GEAR_ICON: = preload("res://assets/ui/gear.png")


const SITE_LOADING: = {
	"hospital": [Color("8fd3d0"), "Lobby, emergency bays, pharmacy, surgery, the lab, a ward and the morgue.", "Medicine and bandages turn up in the pharmacy and the wards."], 
	"factory": [Color("e0b050"), "Loading dock, assembly hall, machine shop, the office and the boiler room.", "Scrap and tools sit along the racks and in the machine shop."], 
	"mall": [Color("c8b6ec"), "Concourse, clothing, electronics, toys, pharmacy, food court and the grocery.", "The grocery and the food court are the best bet for food."], 
	"police": [Color("8fb0ff"), "Lobby, bullpen, locker room, armory, evidence cage and the holding cells.", "The armory and the evidence cage hold the best gear."], 
	"bowling": [Color("f08ac0"), "Eight lanes, the front counter, the arcade, the bar and the back office.", "Check behind the bar and in the back office."], 
	"aquarium": [Color("7cc8f0"), "Shark tunnel, reef hall, jellyfish room, gift shop and the cafe.", "The tanks are solid glass. Go around them."], 
}
const LOADING_TIPS: = [
	"Search homes for supplies. Stay inside the green line.", 
	"Eat before dark. An empty stomach costs health.", 
	"Red rings on the ground warn of a heavy swing. Step out of them.", 
	"Night gas closes in after dark. Stay at camp or the spawn grove.", 
	"Spitters attack from range. Close the distance or break line of sight.", 
	"Every kill pays cash. Spend it on guns and ammo.", 
]
const LOADING_TIP_SECONDS: = 4.0

const MENU_TITLE_SECONDS: = 1.4
const MENU_TITLE_FADE: = 0.35
# TODO: replace this invite if the server moves. An empty string hides the button.
const DISCORD_URL: = "https://discord.gg/nprsw6rMVY"

const TITLE_FONT_PATH: = "res://assets/fonts/Creepster-Regular.ttf"
const C_PANEL: = Color(0.035, 0.065, 0.075, 0.96)
const C_LINE: = Color("435859")
const C_TEXT: = Color("f1eadc")
const C_MUTED: = Color("b1c0bc")
const C_ACCENT: = Color("e6ad62")
const C_BTN: = Color("203438")
const C_ACTIVE: = Color("42534b")

var root: Control
var loot_panel: PanelContainer
var loot_title: Label
var loot_rows: VBoxContainer
var loot_weight: Label
var loot_all_btn: Button
var loot_leave_btn: Button
var audio: GameAudio
var hud: PanelContainer
var watch_hud: WatchHud
var hud_title: Label
var bars: = {}
var weapon_bar: HBoxContainer
var pistol_btn: Button
var grenade_btn: Button
var molotov_btn: Button
var smoke_btn: Button
var melee_btn: Button
var reload_btn: Button
var create_panel: PanelContainer
var name_edit: LineEdit
var look_rows: = {}
var banner_label: Label
var joystick: Joystick
var fire_btn: Button
var more_btn: Button
var more_open: bool = false
var level_up_screen: LevelUpScreen
var fire_icon: TextureRect
var minimap: Minimap

var interact_btn: Button
var chat_btn: Button
var craft_btn: Button
var ping_btn: Button
var stakes_btn: Button
var jump_btn: Button
var crouch_btn: Button
var emote_btn: Button
var sprint_btn: Button
var fund_label: Label
var outlook_panel: Control
var outlook_label: Label
var settings_tabs: Control
var layout_preview: Control
var on_screen_pad: OnScreenPad
var emote_wheel: Control
var touch_layout: = {}
var weapon_wrap: Control
var money_label: Label
var goal_card: PanelContainer
var goal_detail: Label
var hint_label: Label
var field_tray: VBoxContainer
var radio_button: Button
var reduced_flash: = false
var health_edge: Panel
var _reduced_hurt_at: = -1000

signal chat_submitted(text: String)
var chat_root: Control
var chat_labels: Array[Label] = []
var chat_edit: LineEdit
var chat_box_open: = false
var _chat_fade_at: = 0.0
const CHAT_HOLD_SEC: = 6.0
const CHAT_FADE_SEC: = 1.0
var option_buttons: = {}
var screenrec_buttons: = {}
const MENU_BLURB: = "Survive the night."
const DIFFICULTIES: = {
	"normal": ["Normal", "Die and you wake at camp. Your gear waits where you fell."], 
	"hard": ["Hard", "Zombies take more hits. Your dropped gear rots after five minutes and you lose a quarter of your cash."], 
	"nightmare": ["Nightmare", "Zombies take twice the hits and hit harder. One life. Better loot and double mission pay."], 
}
var difficulty: = "normal"
var difficulty_btns: = {}
var difficulty_note: Label
var difficulty_note_wrap: Control
var difficulty_panel: Control
var difficulty_safe: MarginContainer
var difficulty_card: PanelContainer
var difficulty_box: VBoxContainer
var difficulty_title: Label
var difficulty_next_btn: Button
var difficulty_back_btn: Button
var difficulty_row: GridContainer
var difficulty_actions: HBoxContainer
var game_over_safe: MarginContainer
var game_over_card: PanelContainer
var game_over_title: Label
var game_over_btn: Button
var confirm_safe: MarginContainer
var confirm_panel: PanelContainer
var confirm_title: Label
var confirm_btn: Button
var confirm_keep_btn: Button
var best_label: Label
var eat_btn: Button
var bag_btn: Button
var medicine_btn: Button
var _banner_tween: Tween
var game_over: Control
var game_over_text: Label
var toast_label: Label
var hurt_rect: ColorRect
var rad_rect: ColorRect
var _toast_tween: Tween
var menu_panel: Control
var play_btn: Button
var town_bar: ProgressBar
var opt_sliders: Dictionary = {}
var opt_checks: Dictionary = {}
var opt_readouts: Dictionary = {}
var difficulty_setting_btns: Dictionary = {}
var settings_show_tab: Callable = Callable()
var tips_on: = true
var subtitles_on: = true
var fps_label: Label
var subtitle_label: Label
const TIP_FONT: = 22
var resume_btn: Button
var leaderboard_btn: Button
var leaderboard_box: VBoxContainer
var leaderboard_status: Label
var leaderboard_rows: VBoxContainer
var leaderboard_empty: Label
var leaderboard_tabs: Dictionary = {}
var _lb_tab: = "normal"
var menu_backdrop: Control
var _best_day: = 0
var _best_nightmare: = 0
var over_btn: Button
var host_btn: Button
var host_lan_btn: Button
var join_btn: Button
var join_ip: LineEdit
var join_password: LineEdit
var single_btn: Button
var multiplayer_btn: Button
var quit_btn: Button
var discord_btn: Button
var quick_join_btn: Button



var online_confirm: Control
var online_confirm_label: Label
var online_confirm_yes: Button
var online_confirm_no: Button
var online_confirm_delay_ms: = 600
var _online_pending: Callable = Callable()
var _online_opened_ms: = 0
var private_btn: Button
var multiplayer_back_btn: Button
var private_create_btn: Button
var private_join_btn: Button
var private_back_btn: Button
var private_create_back_btn: Button
var private_play_btn: Button
var private_join_back_btn: Button
var private_join_confirm_btn: Button
var room_code_label: Label
var room_code_edit: LineEdit
var room_error_label: Label
var main_box: VBoxContainer
var multiplayer_box: VBoxContainer
var private_box: VBoxContainer
var private_create_box: VBoxContainer
var private_join_box: VBoxContainer
var dev_box: VBoxContainer
var menu_screen: = "menu"
var dev_menu: = false
var coop_status: Label
var join_retry_btn: Button
var roster_panel: PanelContainer
var roster_list: VBoxContainer
var vote_panel: PanelContainer
var vote_label: Label
var _mod_sig: = ""
var session_browser: Control
var friends_panel: VBoxContainer
var friend_code_input: LineEdit
var add_friend_btn: Button
var friends_list_host: Control
var friend_roster_box: VBoxContainer
var settings_btn: Button
var restore_backup_btn: Button
var restore_backup_status: Label
var input_mode_btns: = {}
var touch_controls: = false
var look_sens_slider: HSlider
var fov_slider: HSlider
var smooth_slider: HSlider
var cam_dist_slider: HSlider
var cam_height_slider: HSlider
var input_choice_panel: Control
var input_choice_safe: MarginContainer
var input_choice_box: VBoxContainer
var input_choice_title: Label
var input_touch_btn: Button
var input_kbm_btn: Button
var input_auto_btn: Button
var _menu_layout_size: = Vector2(1280, 720)
var _menu_layout_safe: = Rect2()
var menu_hint: Label
var _has_save: = false
var menu_title: Label
var menu_splash: CenterContainer
var menu_heading: Label
var menu_splash_bg: ColorRect
var loading_box: VBoxContainer
var multiplayer_heading: Label
var menu_blurb: Label
var join_ws_url: String = ""
var join_host_override: String = ""
var _title_splash_running: = false
var vignette: TextureRect
var sky: MenuSky
var loading_panel: Control
var boot_splash: TextureRect
var loading_bar: ProgressBar
var loading_tip: Label



const LOADER_SHEET: = "res://assets/ui/loader_zombie_sheet.png"
const LOADER_COLS: = 8
const LOADER_FRAMES: = 40
const LOADER_FPS: = 8.0
var loading_layer: CanvasLayer
var loading_zombie_rect: TextureRect
var _loader_atlas: AtlasTexture
var _loader_t0: = 0
var loading_hold: = false
var loading_place_box: VBoxContainer
var loading_place: Label
var loading_place_sub: Label
var loading_place_inside: Label
var loading_site: = ""
var _tip_index: = 0



class MenuSky extends Control:
	func _draw() -> void :
		var s: = size
		var horizon: = s.y * 0.42
		var steps: = 24
		for i in steps:
			var y0: = horizon * i / steps
			var y1: = horizon * (i + 1) / steps
			var k: = float(i) / steps
			draw_rect(Rect2(0, y0, s.x, y1 - y0 + 1), Color(0.05, 0.06, 0.12, lerpf(0.9, 0.0, k)))
		var moon: = Vector2(s.x * 0.8, s.y * 0.14)
		for r in [70.0, 48.0, 32.0]:
			draw_circle(moon, r, Color(0.8, 0.85, 1.0, 0.05))
		draw_circle(moon, 19, Color(0.93, 0.94, 0.98, 1.0))
		draw_circle(moon + Vector2(-6, -4), 4, Color(0.7, 0.72, 0.8, 0.6))
		draw_circle(moon + Vector2(5, 6), 3, Color(0.7, 0.72, 0.8, 0.5))

	func _notification(what: int) -> void :
		if what == NOTIFICATION_RESIZED:
			queue_redraw()
var _menu_shown: = false
var current: = "menu"
var settings_from: = "menu"
var quit_run_btn: Button
var settings_back: Button
var confirm_card: Control
var confirm_text: Label
var settings_panel: PanelContainer
var sfx_slider: HSlider
var music_slider: HSlider
var quality_btns: = {}
var damage_btns: = {}
var google_btn: Button
var legal_panel: PanelContainer
var legal_title: Label
var legal_text: Label


func _ready() -> void :

	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	add_child(root)

	hurt_rect = ColorRect.new()
	hurt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	hurt_rect.color = Color(0.7, 0.05, 0.02, 0)
	hurt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hurt_rect)
	health_edge = Panel.new()
	health_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	health_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge: = StyleBoxFlat.new()
	edge.bg_color = Color.TRANSPARENT
	edge.border_color = Color("b94836")
	edge.set_border_width_all(5)
	health_edge.add_theme_stylebox_override("panel", edge)
	health_edge.visible = false
	root.add_child(health_edge)
	rad_rect = ColorRect.new()
	rad_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var rad_mat: = ShaderMaterial.new()
	rad_mat.shader = load("res://assets/weather/rad_vignette.gdshader")
	rad_rect.material = rad_mat
	rad_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rad_rect)

	_build_hud()
	_build_moderation()
	_build_weapon_bar()
	_build_touch_controls()
	TouchHud.attach(self)
	emote_pressed.connect(toggle_emote_wheel)
	_build_create_panel()
	_build_difficulty_panel()
	_build_menu()
	_build_loading()
	_build_settings()
	_build_legal()
	_bind_typable_fields()
	var go: = _build_card("You died", "New run", func(): new_run_pressed.emit())
	game_over = go[0];game_over_title = go[1];game_over_text = go[2]
	game_over_btn = go[3];game_over_card = go[4];game_over_safe = go[5]
	var cc: = _build_card("Start over?", "Start over", func(): confirm_new_pressed.emit())
	confirm_card = cc[0];confirm_title = cc[1];confirm_text = cc[2]
	confirm_btn = cc[3];confirm_panel = cc[4];confirm_safe = cc[5]
	var keep: = _button("Keep playing")
	(keep.get_meta("title") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keep.pressed.connect( func(): show_screen("menu"))
	confirm_keep_btn = keep
	confirm_text.get_parent().add_child(keep)

	banner_label = Label.new()
	banner_label.set_anchors_preset(Control.PRESET_CENTER)
	banner_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.add_theme_font_size_override("font_size", 44)
	banner_label.add_theme_constant_override("outline_size", 10)
	banner_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_label.modulate.a = 0
	root.add_child(banner_label)

	_build_loot_panel()

	toast_label = Label.new()
	toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_label.anchor_top = 0.62
	toast_label.anchor_bottom = 0.62
	toast_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 22)
	toast_label.add_theme_constant_override("outline_size", 8)
	toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label.modulate.a = 0
	root.add_child(toast_label)

	watch_hud = WatchHud.new()
	root.add_child(watch_hud)
	watch_hud.setup(self, get_parent())
	show_screen("none")






static func button_metrics(sz: Vector2) -> Dictionary:

	var phone: = sz.y > sz.x or sz.x < 500.0 or sz.y < 500.0
	if phone:

		return {"h": 64.0, "attack_h": 72.0, "fs": 20, "menu_h": 50.0, "menu_fs": 18, "heading": 100, "text": 16, "sub": 14}
	return {"h": 56.0, "attack_h": 64.0, "fs": 18, "menu_h": 50.0, "menu_fs": 22, "heading": 96, "text": 14, "sub": 12}


func set_join_endpoint(ws_url: String = "", host: String = "") -> void :
	join_ws_url = ws_url
	join_host_override = host
	_refresh_join_copy()


func host_from_ws_url(url: String) -> String:
	var u: = url.strip_edges()
	for prefix in ["wss://", "ws://"]:
		if u.begins_with(prefix):
			var rest: = u.substr(prefix.length())
			var cut: = rest.split("/")[0]
			if cut.find("@") >= 0:
				cut = cut.get_slice("@", 1)
			return cut.split(":")[0].strip_edges()
	return ""


func join_target_host() -> String:


	var from_url: = host_from_ws_url(join_ws_url)
	if from_url != "":
		return from_url
	if join_host_override.strip_edges() != "":
		return join_host_override.strip_edges()
	var info: Dictionary = CoopSession.quick_join_target(OS.has_feature("web"), join_ws_url, join_host_override, 0)
	from_url = host_from_ws_url(str(info.get("url", "")))
	if from_url != "":
		return from_url
	var host: = str(info.get("host", "")).strip_edges()
	if host != "":
		return host
	from_url = host_from_ws_url(_page_ws_url())
	return from_url


func _page_ws_url() -> String:
	if not OS.has_feature("web"):
		return ""
	var host: = str(JavaScriptBridge.eval("window.location.hostname", true)).strip_edges()
	if host == "" or host == "localhost" or host.begins_with("127.") or host == "0.0.0.0":
		return ""
	var proto: = str(JavaScriptBridge.eval("window.location.protocol", true)).strip_edges()
	var scheme: = "ws" if proto.begins_with("http:") else "wss"
	return "%s://%s/ws" % [scheme, host]


func _refresh_join_copy() -> void :
	var host: = join_target_host()
	if quick_join_btn == null:
		return
	if quick_join_btn.has_meta("sub"):
		_sub(quick_join_btn).text = "Play on %s" % host
		_sub(quick_join_btn).visible = true
	for c in quick_join_btn.pressed.get_connections():
		quick_join_btn.pressed.disconnect(c.callable)
	quick_join_btn.pressed.connect( func(): request_online("Join %s?" % host, func(): quick_join_pressed.emit()))


func show_screen(which: String) -> void :
	current = which
	if online_confirm and which != "menu":
		online_confirm.visible = false
		_online_pending = Callable()
	health_edge.visible = false
	hud.visible = which in ["play", "dead"]
	_sync_goal_card()
	field_tray.visible = which == "play"
	var touch: = touch_controls
	joystick.visible = which == "play" and touch
	fire_btn.visible = which == "play" and touch
	minimap.visible = which == "play"
	if watch_hud and which != "play":
		watch_hud.visible = false
	weapon_bar.visible = which == "play"
	_sync_touch_visibility(which, touch)
	create_panel.visible = which == "create"
	difficulty_panel.visible = which == "difficulty"
	game_over.visible = which == "dead"
	confirm_card.visible = which == "confirm_new"
	menu_panel.visible = which in ["menu", "confirm_new"]
	if which == "menu":
		_apply_menu_boxes()
		_focus_menu_default()
	loading_panel.visible = which == "loading" or loading_hold
	_sync_popup_gear()
	if roster_panel:
		roster_panel.visible = which == "play" and roster_list.get_child_count() > 0
	if vote_panel and which != "play":
		vote_panel.visible = false

	place_top_right(which)
	vignette.visible = which in ["menu", "confirm_new", "difficulty", "settings", "legal"]
	sky.visible = false
	if menu_backdrop:
		menu_backdrop.visible = which in ["menu", "confirm_new", "difficulty", "settings", "legal"]
	if menu_splash:
		menu_splash.visible = which == "menu" and _title_splash_running
	if which == "menu" and not _menu_shown:
		_menu_shown = true
		_fade_in_menu()
	settings_panel.visible = which == "settings"
	if discord_btn:
		discord_btn.visible = DISCORD_URL != "" and which in ["menu", "confirm_new", "difficulty"]
	if which == "settings" and settings_from != "play":
		quit_run_btn.visible = false
		(settings_back.get_meta("title") as Label).text = "Back"
	legal_panel.visible = which == "legal"


	if which == "play":
		layout_play()
	elif which == "create":
		_layout_create_for(_create_view_size())
	else:
		var shown: = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2.ZERO
		if shown.x > 1.0:
			_PortraitFit.apply(self, shown)




func place_top_right(which: String = "") -> void :
	if which == "":
		which = current
	var sz: = _menu_layout_size
	if sz.x <= 1.0:
		sz = root.size if root else Vector2(1280, 720)
	var portrait: = sz.y > sz.x or sz.x < 500.0
	if settings_btn:
		var x: = -14.0


		if which == "play" and minimap and not portrait:
			var mw: = maxf(minimap.custom_minimum_size.x, minimap.size.x)
			x = minimap.offset_right - mw - 8.0
			settings_btn.offset_left = x
			settings_btn.offset_right = x
		elif not portrait:
			settings_btn.offset_left = x
			settings_btn.offset_right = x
	if roster_panel and minimap:
		var mh: = maxf(minimap.custom_minimum_size.y, minimap.size.y)
		var roster_w: = 156.0 if portrait else 268.0
		roster_panel.offset_right = minimap.offset_right
		roster_panel.offset_left = minimap.offset_right - roster_w
		roster_panel.offset_top = minimap.offset_top + mh + 8.0
		roster_panel.offset_bottom = roster_panel.offset_top


func _build_online_confirm() -> void :
	online_confirm = Control.new()
	online_confirm.name = "OnlineConfirm"
	online_confirm.visible = false
	online_confirm.mouse_filter = Control.MOUSE_FILTER_STOP
	online_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: = ColorRect.new()
	dim.name = "OnlineConfirmDim"
	dim.color = Color(0, 0, 0, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	online_confirm.add_child(dim)
	var card: = PanelContainer.new()
	card.name = "OnlineConfirmCard"
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(420, 0)
	card.add_theme_stylebox_override("panel", _box(C_PANEL, C_ACCENT, 10, 16))
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	online_confirm_label = _label("Go online?", 18)
	online_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(online_confirm_label)
	v.add_child(_label("You will play with other people. Your mic starts off.", 14, C_MUTED))
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	online_confirm_no = _button("Cancel", "Stay here")
	online_confirm_no.pressed.connect(cancel_online)
	online_confirm_yes = _button("Join", "Go online")
	online_confirm_yes.focus_mode = Control.FOCUS_NONE
	online_confirm_yes.pressed.connect( func(): confirm_online())
	row.add_child(online_confirm_no)
	row.add_child(online_confirm_yes)
	v.add_child(row)
	card.add_child(v)
	online_confirm.add_child(card)
	root.add_child(online_confirm)



func request_online(text: String, action: Callable) -> void :
	if online_confirm == null:
		_build_online_confirm()
	_online_pending = action
	_online_opened_ms = Time.get_ticks_msec()
	online_confirm_label.text = text
	online_confirm.visible = true
	online_confirm.move_to_front()
	_sync_popup_gear()
	_layout_online_confirm(_menu_layout_size if _menu_layout_size.x > 1.0 else Vector2(1280, 720), _menu_layout_safe)
	if online_confirm_no.is_inside_tree():
		online_confirm_no.grab_focus()



func confirm_online(force: bool = false) -> void :
	if online_confirm == null or not online_confirm.visible or not _online_pending.is_valid():
		return
	if not force and Time.get_ticks_msec() - _online_opened_ms < online_confirm_delay_ms:
		return
	var action: = _online_pending
	_online_pending = Callable()
	online_confirm.visible = false
	_sync_popup_gear()
	action.call()


func cancel_online() -> void :
	_online_pending = Callable()
	if online_confirm:
		online_confirm.visible = false
	_sync_popup_gear()
	_focus_menu_default()


func online_join_pending() -> bool:
	return online_confirm != null and online_confirm.visible and _online_pending.is_valid()


func render_menu(saved_day: int, best_day: int, best_nightmare: int = 0) -> void :
	_has_save = saved_day > 0
	_best_day = best_day
	_best_nightmare = best_nightmare
	best_label.text = "Best so far: night %d" % best_day
	best_label.visible = best_day > 0
	(play_btn.get_meta("title") as Label).text = "Campaign"
	_sub(play_btn).text = ""
	_sub(play_btn).visible = false
	if resume_btn:
		(resume_btn.get_meta("title") as Label).text = "Resume"
		_sub(resume_btn).text = "Day %d" % saved_day if _has_save else ""
		_sub(resume_btn).visible = _has_save
		resume_btn.visible = _has_save and (main_box == null or main_box.visible)

	over_btn.visible = false
	confirm_text.text = "This ends your day %d run. The save is deleted." % saved_day
	_refresh_leaderboard()
	if host_lan_btn:
		var lan: = CoopSession.lan_ipv4()
		_sub(host_lan_btn).text = lan if lan != "" else "No LAN IPv4 found"
		_sub(host_lan_btn).visible = dev_menu


func render_settings(s: Dictionary, google_sub: String) -> void :
	sfx_slider.set_value_no_signal(s.sfx)
	music_slider.set_value_no_signal(s.music)
	if look_sens_slider:
		look_sens_slider.set_value_no_signal(float(s.get("look_sensitivity", 1.0)))
	if fov_slider:
		fov_slider.set_value_no_signal(float(s.get("fov", 50.0)))
	if smooth_slider:
		smooth_slider.set_value_no_signal(float(s.get("look_smoothing", 0.5)))
	if cam_dist_slider:
		cam_dist_slider.set_value_no_signal(float(s.get("cam_distance", Platform.CAM_DIST_DEFAULT)))
	if cam_height_slider:
		cam_height_slider.set_value_no_signal(float(s.get("cam_height", Platform.CAM_HEIGHT_DEFAULT)))
	for mode_key in input_mode_btns:
		input_mode_btns[mode_key].button_pressed = str(s.get("input_mode", "auto")) == mode_key
	for q in quality_btns:
		quality_btns[q].button_pressed = s.quality == q
	for on in damage_btns:
		damage_btns[on].button_pressed = s.damage_numbers == on
	for key in option_buttons:
		option_buttons[key].set_pressed_no_signal(bool(s.get(key, false)))
	if opt_sliders:
		for key in opt_sliders:
			opt_sliders[key].set_value_no_signal(float(s.get(key, opt_sliders[key].value)))
	if opt_checks:
		for key in opt_checks:
			opt_checks[key].set_pressed_no_signal(bool(s.get(key, opt_checks[key].button_pressed)))
	if opt_readouts:
		for key in opt_readouts:
			var shown: Variant = s.get(key, opt_sliders[key].value if opt_sliders.has(key) else 0)
			opt_readouts[key].text = SettingsTabs.format_value(key, shown)
	for key in difficulty_setting_btns:
		difficulty_setting_btns[key].set_pressed_no_signal(str(s.get("difficulty", difficulty)) == key)
	_sub(google_btn).text = google_sub
	if menu_hint:
		menu_hint.text = _menu_hint_text(_menu_layout_size)


func update_hud(d: Dictionary) -> void :
	if watch_hud:
		watch_hud.set_data(d)
	health_edge.visible = current == "play" and d.hp / maxf(1.0, d.get("max_hp", 100.0)) < 0.3
	hud_title.text = d.title
	goal_detail.text = "%s · %s" % [d.get("stage", ""), d.get("clock", "")]
	hint_label.text = d.get("hint", "") if tips_on else ""
	hint_label.visible = tips_on
	hint_label.modulate = Color("ff967d") if d.hp < 30 else Color.WHITE
	radio_button.visible = d.get("radio_found", false) and d.get("jobs_open", true)
	(fire_btn.get_meta("title") as Label).text = "Swing" if d.weapon == "melee" else "Fire"
	money_label.text = """Cash: %d · Level %d (%d/%d xp)
Weight %d/%d%s""" %[d.money, d.get("level", 1), d.get("xp", 0), d.get("xp_next", 50), 
		d.get("weight", 0), d.get("weight_limit", 30), " · overloaded" if d.get("weight", 0) > d.get("weight_limit", 30) else ""]
	money_label.self_modulate = Color("ff6b5a") if d.get("weight", 0) > d.get("weight_limit", 30) else Color.WHITE
	if fund_label:
		fund_label.text = str(d.get("goal_text", Progression.goal_text(int(d.get("money", 0)))))
	set_attack_icon(str(d.get("weapon", "pistol")), str(d.get("gun_name", "")))
	_sub(eat_btn).text = "%d left" % d.food
	_sub(medicine_btn).text = "%d left" % d.medicine
	_enable(eat_btn, d.food > 0)
	_enable(medicine_btn, d.medicine > 0)
	var armor: = roundi(d.get("armor", 0.0))
	_set_bar("hp", d.hp, d.get("max_hp", 100.0), str(maxi(0, roundi(d.hp))) + (" · armor %d" % armor if armor > 0 else ""))
	_set_bar("hunger", d.hunger, 100, str(roundi(d.hunger)))
	_sub(pistol_btn).text = d.ammo_text
	_sub(melee_btn).text = d.melee_name
	pistol_btn.visible = d.pistol_owned
	(pistol_btn.get_meta("title") as Label).text = d.get("gun_name", "Pistol")
	_sub(grenade_btn).text = "%d · Q" % d.get("grenades", 0)
	_sub(molotov_btn).text = "%d · X" % d.get("molotovs", 0)
	grenade_btn.visible = ShopStock.LETHALS_ENABLED and d.get("grenades", 0) > 0
	molotov_btn.visible = ShopStock.LETHALS_ENABLED and d.get("molotovs", 0) > 0
	_sub(smoke_btn).text = "%d · V" % d.get("smoke_bombs", 0)
	smoke_btn.visible = ShopStock.LETHALS_ENABLED and d.get("smoke_bombs", 0) > 0
	reload_btn.visible = d.pistol_owned
	pistol_btn.button_pressed = d.weapon == "pistol"
	melee_btn.button_pressed = d.weapon == "melee"
	_sync_goal_card()


func render_create(profile: Profile) -> void :
	if name_edit.text != profile.player_name:
		name_edit.text = profile.player_name
	for field in look_rows:
		var row: Dictionary = look_rows[field]
		row.value.text = Wardrobe.value_text(profile.look, field)
		var sw = Wardrobe.swatch(profile.look, field)
		row.swatch.visible = sw != null
		if sw != null:
			row.swatch.color = sw



func flash_banner(text: String) -> void :
	banner_label.text = text
	if _banner_tween:
		_banner_tween.kill()
	_banner_tween = create_tween()
	banner_label.modulate.a = 1
	_banner_tween.tween_interval(2.5)
	_banner_tween.tween_property(banner_label, "modulate:a", 0.0, 0.6)


func show_level_up(data: Dictionary) -> void :
	if data.is_empty() or bool(data.get("_mock", false)):
		return
	if level_up_screen == null:
		level_up_screen = LevelUpScreen.new()
		add_child(level_up_screen)
	level_up_screen.present(data)


func show_game_over(text: String) -> void :
	game_over_text.text = text


func set_fps(fps: float) -> void:
	if fps_label == null and root:
		fps_label = _label("", 14, C_ACCENT)
		fps_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
		fps_label.offset_left = 16
		fps_label.offset_top = 8
		fps_label.z_index = 40
		root.add_child(fps_label)
	if fps_label == null:
		return
	fps_label.visible = fps >= 0.0
	if fps >= 0.0:
		fps_label.text = "%d FPS" % int(fps)


func toast(msg: String, color: = Color.WHITE) -> void :
	if subtitle_label == null and root:
		subtitle_label = _label("", 18, C_TEXT)
		subtitle_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		subtitle_label.offset_top = -72
		subtitle_label.offset_bottom = -72
		subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		subtitle_label.z_index = 40
		root.add_child(subtitle_label)
	if subtitle_label:
		subtitle_label.visible = subtitles_on
		subtitle_label.text = msg if subtitles_on else ""
	toast_label.text = msg
	toast_label.self_modulate = color
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	toast_label.modulate.a = 1
	_toast_tween.tween_interval(1.4)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.3)



func _build_loot_panel() -> void :
	loot_panel = PanelContainer.new()
	loot_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	loot_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	loot_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	loot_panel.position.x -= 24
	loot_panel.custom_minimum_size = Vector2(300, 0)
	loot_panel.add_theme_stylebox_override("panel", _box(C_PANEL, C_LINE, 10, 12))
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	loot_title = _label("", 18)
	v.add_child(loot_title)
	loot_rows = VBoxContainer.new()
	loot_rows.add_theme_constant_override("separation", 6)
	v.add_child(loot_rows)
	loot_weight = _label("", 12, C_MUTED)
	v.add_child(loot_weight)
	var h: = HBoxContainer.new()
	loot_all_btn = _button("Take all")
	loot_all_btn.pressed.connect( func(): loot_take_all.emit())
	h.add_child(loot_all_btn)
	loot_leave_btn = _button("Leave")
	loot_leave_btn.pressed.connect( func(): loot_close.emit())
	h.add_child(loot_leave_btn)
	v.add_child(h)
	loot_panel.add_child(v)
	loot_panel.visible = false
	root.add_child(loot_panel)




func show_loot(title: String, rows: Array, weight_text: String, over: bool, bag: = false) -> void :
	loot_title.text = title
	loot_all_btn.visible = not bag
	(loot_leave_btn.get_meta("title") as Label).text = "Close" if bag else "Leave"
	for c in loot_rows.get_children():
		c.queue_free()
	for i in rows.size():
		var r: Dictionary = rows[i]
		var b: = _button(r.text, r.sub)
		(b.get_meta("title") as Label).add_theme_color_override("font_color", r.color)
		b.pressed.connect( func(): loot_take.emit(i))
		loot_rows.add_child(b)
	loot_weight.text = weight_text
	loot_weight.add_theme_color_override("font_color", Color("ff6b5a") if over else C_MUTED)

	loot_panel.move_to_front()
	loot_panel.visible = true


func hide_loot() -> void :
	loot_panel.visible = false


func set_radiation_tint(a: float) -> void :
	(rad_rect.material as ShaderMaterial).set_shader_parameter("amount", a)
	rad_rect.visible = a > 0.001


func hurt_flash() -> void :
	if audio:
		audio.play_throttled("player_hurt", 0.6, -4)
	if reduced_flash:
		var now: = Time.get_ticks_msec()
		if now - _reduced_hurt_at < 750:
			return
		_reduced_hurt_at = now
		hurt_rect.color.a = 0.08
		create_tween().tween_property(hurt_rect, "color:a", 0.0, 0.18)
		return
	hurt_rect.color.a = 0.35
	create_tween().tween_property(hurt_rect, "color:a", 0.0, 0.25)





func _build_moderation() -> void :
	roster_panel = PanelContainer.new()
	roster_panel.visible = false
	roster_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	roster_panel.anchor_left = 1.0
	roster_panel.anchor_right = 1.0
	roster_panel.offset_left = -280
	roster_panel.offset_right = -12
	roster_panel.offset_top = 12
	roster_panel.offset_bottom = 12
	var rv: = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	rv.add_child(_label("Players", 14))
	roster_list = VBoxContainer.new()
	roster_list.add_theme_constant_override("separation", 4)
	rv.add_child(roster_list)
	roster_panel.add_child(rv)
	root.add_child(roster_panel)

	vote_panel = PanelContainer.new()
	vote_panel.visible = false
	vote_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	vote_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vote_panel.offset_top = 86
	var vv: = VBoxContainer.new()
	vv.add_theme_constant_override("separation", 8)
	vote_label = _label("Vote kick?", 16)
	vote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vv.add_child(vote_label)
	var btns: = HBoxContainer.new()
	btns.add_theme_constant_override("separation", 8)
	var yes: = _button("Yes", "Kick")
	yes.pressed.connect( func(): vote_cast.emit(true))
	var no: = _button("No", "Stay")
	no.pressed.connect( func(): vote_cast.emit(false))
	for b in [yes, no]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btns.add_child(b)
	vv.add_child(btns)
	vote_panel.add_child(vv)
	root.add_child(vote_panel)


func update_moderation(d: Dictionary) -> void :
	if roster_panel == null:
		return
	var sig: = str(d)
	if sig == _mod_sig:
		return
	_mod_sig = sig
	for child in roster_list.get_children():
		child.queue_free()
	var rows: Variant = d.get("players", [])
	var is_owner: = bool(d.get("owner", false))
	var self_id: = str(d.get("self_id", ""))
	var in_play: = current == "play"
	var shown: = 0
	if typeof(rows) == TYPE_ARRAY:
		for row in rows:
			if typeof(row) != TYPE_DICTIONARY:
				continue
			var pid: = str(row.get("public_id", row.get("player_id", "")))
			var pname: = str(row.get("name", "Player"))
			var mine: = pid == self_id and pid != ""
			var box: = HBoxContainer.new()
			box.add_theme_constant_override("separation", 6)
			var lab: = _label(pname, 13)
			lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			box.add_child(lab)
			if is_owner and not mine and pid != "":
				var kick_btn: = _button("Kick", "")
				kick_btn.custom_minimum_size = Vector2(56, 32)
				kick_btn.pressed.connect( func(p = pid): kick_player.emit(p))
				var ban_btn: = _button("Ban", "")
				ban_btn.custom_minimum_size = Vector2(56, 32)
				ban_btn.pressed.connect( func(p = pid): ban_player.emit(p))
				box.add_child(kick_btn)
				box.add_child(ban_btn)
			elif not mine and pid != "" and not bool(row.get("is_owner", false)):
				var vote_btn: = _button("Vote", "Kick")
				vote_btn.custom_minimum_size = Vector2(72, 32)
				vote_btn.pressed.connect( func(p = pid): vote_kick_player.emit(p))
				box.add_child(vote_btn)
			roster_list.add_child(box)
			shown += 1
	roster_panel.visible = in_play and shown > 0
	var vote: Variant = d.get("vote", {})
	if typeof(vote) == TYPE_DICTIONARY and str(vote.get("target", "")) != "":
		var tname: = str(vote.get("name", vote.get("target", "player")))
		vote_label.text = "Vote to kick %s?" % tname
		vote_panel.visible = in_play
	else:
		vote_panel.visible = false


func _make_theme() -> Theme:
	var t: = Theme.new()
	t.default_font_size = 14
	t.set_color("font_color", "Label", C_TEXT)
	var panel: = _box(C_PANEL, C_LINE, 8, 14)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("normal", "Button", _box(C_BTN, C_LINE, 6, 8))
	t.set_stylebox("hover", "Button", _box(C_BTN, C_ACCENT, 6, 8))
	t.set_stylebox("pressed", "Button", _box(C_ACTIVE, C_ACCENT, 6, 8))
	t.set_stylebox("hover_pressed", "Button", _box(C_ACTIVE, C_ACCENT, 6, 8))
	t.set_stylebox("disabled", "Button", _box(C_BTN, C_LINE, 6, 8))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", C_TEXT)
	t.set_stylebox("normal", "LineEdit", _box(Color("1c1813"), C_LINE, 6, 8))
	t.set_stylebox("focus", "LineEdit", _box(Color("1c1813"), C_ACCENT, 6, 8))
	t.set_color("font_color", "LineEdit", C_TEXT)
	t.set_color("font_placeholder_color", "LineEdit", C_MUTED)
	return t


func _box(bg: Color, border: Color, radius: int, pad: int) -> StyleBoxFlat:
	var s: = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


func _label(text: String, size: = 14, color: = C_TEXT) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", maxi(14, size))
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(title: String, sub: = "") -> Button:
	var b: = Button.new()
	b.pressed.connect( func(): if audio: audio.play("ui_click", null, -8, 0.05))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 58 if sub != "" else 46)
	b.clip_contents = true
	var margin: = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8 if side in ["left", "right"] else 6)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tl: = _label(title, 16)
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(tl)
	var sl: = _label(sub, 14, C_MUTED)
	sl.visible = sub != ""
	v.add_child(sl)
	margin.add_child(v)
	b.add_child(margin)
	b.set_meta("title", tl)
	b.set_meta("sub", sl)
	return b


func _sub(b: Button) -> Label:
	return b.get_meta("sub")


func _enable(b: Button, on: bool) -> void :
	b.disabled = not on
	b.modulate.a = 1.0 if on else 0.4


func _set_primary(b: Button, on: bool) -> void :
	var names: = ["normal", "hover", "pressed", "hover_pressed"]
	for n in names:
		if on:
			b.add_theme_stylebox_override(n, _box(C_ACCENT, C_ACCENT, 6, 8))
		else:
			b.remove_theme_stylebox_override(n)
	var dark: = Color("1a1209")
	(b.get_meta("title") as Label).add_theme_color_override("font_color", dark if on else C_TEXT)
	(b.get_meta("sub") as Label).add_theme_color_override("font_color", dark if on else C_MUTED)


func _primary(title: String) -> Button:
	var b: = _button(title)
	(b.get_meta("title") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_primary(b, true)
	return b


func _grid() -> GridContainer:
	var g: = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	return g


func _header(text: String) -> Label:
	var l: = _label(text, 13, C_MUTED)
	l.custom_minimum_size.y = 26
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l


func _side_panel() -> Array:
	var p: = PanelContainer.new()
	p.anchor_left = 1;p.anchor_right = 1;p.anchor_top = 0;p.anchor_bottom = 1
	p.offset_left = -352;p.offset_right = -12;p.offset_top = 12;p.offset_bottom = -12
	var scroll: = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	scroll.add_child(v)
	p.add_child(scroll)
	root.add_child(p)
	return [p, v]


func _build_hud() -> void :
	hud = PanelContainer.new()
	hud.position = Vector2(12, 12)
	hud.custom_minimum_size = Vector2(292, 0)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	hud_title = _label("Day 1", 16)
	v.add_child(hud_title)
	money_label = _label("Cash: 0", 13, C_MUTED)
	v.add_child(money_label)
	for spec in [["hp", "Health", Color("c64a3a")], ["hunger", "Hunger", Color("c9a227")]]:
		var row: = HBoxContainer.new()
		var name_l: = _label(spec[1], 13)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_l)
		var val: = _label("", 13)
		row.add_child(val)
		v.add_child(row)
		var bar: = ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 7)
		var bg: = StyleBoxFlat.new()
		bg.bg_color = Color("2a241e")
		bg.set_corner_radius_all(4)
		var fill: = StyleBoxFlat.new()
		fill.bg_color = spec[2]
		fill.set_corner_radius_all(4)
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fill)
		v.add_child(bar)
		bars[spec[0]] = {"bar": bar, "label": val}
	var tray: = HBoxContainer.new()
	tray.add_theme_constant_override("separation", 6)
	eat_btn = _button("Eat", "0")
	eat_btn.pressed.connect( func(): eat_pressed.emit())
	medicine_btn = _button("Heal", "0")
	medicine_btn.pressed.connect( func(): medicine_pressed.emit())
	bag_btn = _button("Bag", "Items")
	bag_btn.pressed.connect( func(): bag_pressed.emit())
	for b in [eat_btn, medicine_btn, bag_btn]:
		b.custom_minimum_size = Vector2(0, 58)
		tray.add_child(b)
	v.add_child(tray)
	hud.add_child(v)
	root.add_child(hud)
	goal_card = PanelContainer.new()
	goal_card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	goal_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	goal_card.offset_left = -190
	goal_card.offset_right = 190
	goal_card.offset_top = 12
	goal_card.add_theme_stylebox_override("panel", _box(C_PANEL, C_ACCENT, 8, 12))
	var goal_rows: = VBoxContainer.new()
	goal_rows.add_theme_constant_override("separation", 7)
	goal_detail = _label("", 14, C_MUTED)
	goal_rows.add_child(goal_detail)
	hint_label = _label("", 14, C_TEXT)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.custom_minimum_size.x = 356
	goal_rows.add_child(hint_label)
	goal_card.add_child(goal_rows)
	root.add_child(goal_card)
	field_tray = VBoxContainer.new()
	field_tray.position = Vector2(12, 250)
	field_tray.custom_minimum_size.x = 292
	var build: = _button("Build stakes", "2 wood + 1 scrap · B")
	build.visible = FieldDefenses.ENABLED
	build.pressed.connect( func(): defense_pressed.emit())
	field_tray.add_child(build)
	radio_button = _button("Radio jobs", "New offers at dawn · J")
	radio_button.pressed.connect( func(): radio_pressed.emit())
	field_tray.add_child(radio_button)
	root.add_child(field_tray)
	_build_chat()


func _build_chat() -> void :
	chat_root = Control.new()
	chat_root.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chat_root.offset_left = 12
	chat_root.offset_right = 440
	chat_root.offset_top = -320
	chat_root.offset_bottom = -150
	chat_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 2)
	for i in 6:
		var lab: = _label("", 15, C_TEXT)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.visible = false
		box.add_child(lab)
		chat_labels.append(lab)
	chat_edit = LineEdit.new()
	chat_edit.visible = false
	chat_edit.max_length = 200
	chat_edit.placeholder_text = "Message"
	chat_edit.virtual_keyboard_enabled = true
	chat_edit.text_submitted.connect( func(t): chat_submitted.emit(t))
	box.add_child(chat_edit)
	chat_root.add_child(box)
	root.add_child(chat_root)


func open_chat() -> void :
	chat_box_open = true
	if chat_edit:
		chat_edit.visible = true
		chat_edit.grab_focus()
	tick_chat(0.0)


func close_chat() -> void :
	chat_box_open = false
	if chat_edit:
		chat_edit.text = ""
		chat_edit.visible = false
		chat_edit.release_focus()
	_chat_fade_at = Time.get_ticks_msec() / 1000.0 + CHAT_HOLD_SEC
	tick_chat(0.0)


func refresh_chat(history: Array) -> void :
	_chat_fade_at = Time.get_ticks_msec() / 1000.0 + CHAT_HOLD_SEC
	var n: = chat_labels.size()
	for i in n:
		var idx: = history.size() - n + i
		if idx >= 0 and idx < history.size() and typeof(history[idx]) == TYPE_DICTIONARY:
			var rec: Dictionary = history[idx]
			chat_labels[i].text = "%s: %s" % [str(rec.get("name", "")), str(rec.get("text", ""))]
			chat_labels[i].visible = chat_labels[i].text != ""
		else:
			chat_labels[i].text = ""
			chat_labels[i].visible = false
	tick_chat(0.0)


func tick_chat(_delta: float) -> void :
	if chat_labels.is_empty():
		return
	var now: = Time.get_ticks_msec() / 1000.0
	var alpha: = 1.0
	if not chat_box_open:
		if now >= _chat_fade_at + CHAT_FADE_SEC:
			alpha = 0.0
		elif now >= _chat_fade_at:
			alpha = clampf(1.0 - (now - _chat_fade_at) / CHAT_FADE_SEC, 0.0, 1.0)
	for lab in chat_labels:
		lab.modulate = Color(1, 1, 1, alpha)


func _set_bar(key: String, value: float, max_value: float, text: String) -> void :
	bars[key].bar.max_value = max_value
	bars[key].bar.value = maxf(0, value)
	bars[key].label.text = text


func _build_weapon_bar() -> void :
	weapon_bar = HBoxContainer.new()
	weapon_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	weapon_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	weapon_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	weapon_bar.offset_left = -12
	weapon_bar.offset_right = -12
	weapon_bar.offset_top = -12
	weapon_bar.offset_bottom = -12
	weapon_bar.add_theme_constant_override("separation", 8)
	pistol_btn = _button("Pistol", "12/12 · 36")
	melee_btn = _button("Melee", "Bat")
	reload_btn = _button("Reload", "R")
	grenade_btn = _button("Grenade", "0 · Q")
	molotov_btn = _button("Molotov", "0 · X")
	grenade_btn.pressed.connect( func(): throw_pressed.emit("grenade"))
	molotov_btn.pressed.connect( func(): throw_pressed.emit("molotov"))
	smoke_btn = _button("Smoke", "0 · V")
	smoke_btn.pressed.connect( func(): throw_pressed.emit("smoke_bomb"))
	for b in [grenade_btn, molotov_btn, smoke_btn, pistol_btn, melee_btn, reload_btn]:
		b.custom_minimum_size = Vector2(112, 64)
		weapon_bar.add_child(b)
	melee_btn.custom_minimum_size = Vector2(120, 72)
	pistol_btn.toggle_mode = true
	melee_btn.toggle_mode = true
	pistol_btn.pressed.connect( func(): weapon_pressed.emit("pistol"))
	melee_btn.pressed.connect( func(): weapon_pressed.emit("melee"))
	reload_btn.pressed.connect( func(): reload_pressed.emit())
	root.add_child(weapon_bar)


func _build_touch_controls() -> void :
	joystick = Joystick.new()
	joystick.anchor_left = 0
	joystick.anchor_right = 0.45
	joystick.anchor_top = 0.25
	joystick.anchor_bottom = 1
	root.add_child(joystick)

	root.move_child(joystick, 0)
	fire_btn = _button("Attack", "Space / hold" if DisplayServer.is_touchscreen_available() == false else "Hold to attack")
	fire_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fire_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	fire_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fire_btn.offset_left = -12
	fire_btn.offset_right = -12
	fire_btn.offset_top = -92
	fire_btn.offset_bottom = -92
	fire_btn.custom_minimum_size = Vector2(160, 72)
	fire_btn.add_theme_stylebox_override("normal", _box(C_ACTIVE, C_ACCENT, 22, 12))
	(fire_btn.get_meta("title") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub(fire_btn).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fire_btn.button_down.connect( func(): fire_pressed.emit())
	root.add_child(fire_btn)
	minimap = Minimap.new()
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	minimap.offset_left = -12
	minimap.offset_right = -12
	minimap.offset_top = 12
	root.add_child(minimap)
	minimap.visible = false


func _build_create_panel() -> void :
	var pv: = _side_panel()
	create_panel = pv[0]
	var v: VBoxContainer = pv[1]
	v.add_child(_label("Your survivor", 24))
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Name"
	name_edit.max_length = 16
	name_edit.virtual_keyboard_enabled = true
	name_edit.text_changed.connect( func(t): name_changed.emit(t))
	v.add_child(name_edit)
	for spec in Wardrobe.FIELDS:
		v.add_child(_look_row(spec[0], spec[1]))
	var start: = _primary("Begin")
	start.custom_minimum_size.y = 48
	start.pressed.connect( func(): start_pressed.emit())
	v.add_child(start)
	var back: = _button("Back to menu")
	back.pressed.connect( func(): back_to_menu_pressed.emit())
	v.add_child(back)





func _create_view_size() -> Vector2:
	var vp: = get_viewport()
	return vp.get_visible_rect().size if vp else Vector2(1280, 720)


func _layout_create_for(sz: Vector2) -> void :
	if create_panel == null:
		return
	var portrait: = sz.y > sz.x or sz.x < 500.0
	if portrait:
		create_panel.anchor_left = 0;create_panel.anchor_right = 1;create_panel.anchor_top = 1;create_panel.anchor_bottom = 1
		create_panel.offset_left = 12;create_panel.offset_right = -12;create_panel.offset_bottom = -12
		create_panel.offset_top = -12.0 - minf(sz.y * 0.58, 500.0)
	else:
		create_panel.anchor_left = 1;create_panel.anchor_right = 1;create_panel.anchor_top = 0;create_panel.anchor_bottom = 1
		create_panel.offset_left = -352;create_panel.offset_right = -12;create_panel.offset_top = 12;create_panel.offset_bottom = -12
	for b in _create_buttons(create_panel):
		if not b.has_meta("land_min"):
			b.set_meta("land_min", b.custom_minimum_size)
		var land: Vector2 = b.get_meta("land_min")

		b.custom_minimum_size = Vector2(maxf(land.x, 60.0), maxf(land.y, 60.0)) if portrait else land
	var rows: = _first_vbox(create_panel)
	if rows:
		rows.add_theme_constant_override("separation", 3 if portrait else 6)


func _first_vbox(n: Node) -> VBoxContainer:
	for c in n.get_children():
		if c is VBoxContainer:
			return c
		var d: = _first_vbox(c)
		if d:
			return d
	return null


func _create_buttons(n: Node) -> Array:
	var out: = []
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out.append_array(_create_buttons(c))
	return out




func _build_difficulty_panel() -> void :
	difficulty_panel = Control.new()
	difficulty_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	difficulty_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	difficulty_safe = MarginContainer.new()
	difficulty_safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	difficulty_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	difficulty_panel.add_child(difficulty_safe)
	var center: = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	difficulty_safe.add_child(center)
	difficulty_card = PanelContainer.new()
	difficulty_card.custom_minimum_size = Vector2(440, 0)
	difficulty_box = VBoxContainer.new()
	difficulty_box.add_theme_constant_override("separation", 4)
	difficulty_title = _label("How hard?", 24)
	difficulty_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	difficulty_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	difficulty_box.add_child(difficulty_title)
	difficulty_row = GridContainer.new()
	difficulty_row.columns = 3
	difficulty_row.add_theme_constant_override("h_separation", 6)
	difficulty_row.add_theme_constant_override("v_separation", 4)
	for d in DIFFICULTIES:
		var b: = _button(DIFFICULTIES[d][0])
		b.toggle_mode = true
		(b.get_meta("title") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(_set_difficulty.bind(d))
		_tint_difficulty(b, DIFFICULTY_COLORS[d])
		difficulty_btns[d] = b
		difficulty_row.add_child(b)
	difficulty_box.add_child(difficulty_row)
	difficulty_note = _label("", 14, C_MUTED)
	difficulty_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	difficulty_note.set_anchors_preset(Control.PRESET_FULL_RECT)
	difficulty_note_wrap = Control.new()
	difficulty_note_wrap.clip_contents = true
	difficulty_note_wrap.custom_minimum_size = Vector2(400, 60)
	difficulty_note_wrap.add_child(difficulty_note)
	difficulty_box.add_child(difficulty_note_wrap)
	_set_difficulty(difficulty)
	difficulty_actions = HBoxContainer.new()
	difficulty_actions.add_theme_constant_override("separation", 6)
	difficulty_next_btn = _primary("Next")
	difficulty_next_btn.custom_minimum_size.y = 48
	difficulty_next_btn.pressed.connect( func(): difficulty_chosen.emit())
	difficulty_actions.add_child(difficulty_next_btn)
	difficulty_back_btn = _button("Back")
	difficulty_back_btn.pressed.connect( func(): back_to_menu_pressed.emit())
	difficulty_actions.add_child(difficulty_back_btn)
	difficulty_box.add_child(difficulty_actions)
	difficulty_card.add_child(difficulty_box)
	center.add_child(difficulty_card)
	root.add_child(difficulty_panel)



func _look_row(field: String, title: String) -> Control:
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var l: = _label(title, 13, C_MUTED)
	l.custom_minimum_size.x = 92
	row.add_child(l)
	var left: = _button("<")
	left.custom_minimum_size = Vector2(40, 36)
	(left.get_meta("title") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.pressed.connect( func(): look_step.emit(field, -1))
	row.add_child(left)
	var mid: = HBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 6)
	var swatch: = ColorRect.new()
	swatch.custom_minimum_size = Vector2(22, 22)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.add_child(swatch)
	var value: = _label("", 13)
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.add_child(value)
	row.add_child(mid)
	var right: = _button(">")
	right.custom_minimum_size = Vector2(40, 36)
	(right.get_meta("title") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.pressed.connect( func(): look_step.emit(field, 1))
	row.add_child(right)
	look_rows[field] = {"value": value, "swatch": swatch}
	return row



func set_loading(_step: String, frac: float) -> void :
	if loading_bar:
		loading_bar.value = frac
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if (window.bjSetProgress) { window.bjSetProgress(%s); }" % snapped(frac, 0.01), true)




func _ensure_boot_splash() -> void :
	if boot_splash != null or loading_panel == null:
		return
	boot_splash = TextureRect.new()
	boot_splash.name = "BootSplash"
	boot_splash.set_anchors_preset(Control.PRESET_FULL_RECT)
	boot_splash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	boot_splash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	boot_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/ui/splash.png"):
		boot_splash.texture = load("res://assets/ui/splash.png")
	loading_panel.add_child(boot_splash)
	loading_panel.move_child(boot_splash, 1)


func show_boot_title() -> void :
	# On web the HTML #bj-title card holds the 5s Bad Juju beat.
	if OS.has_feature("web"):
		if loading_panel:
			loading_panel.visible = false
		return
	if loading_panel == null:
		return
	_ensure_boot_splash()
	loading_panel.visible = true
	if loading_zombie_rect:
		loading_zombie_rect.visible = false
	if loading_tip:
		loading_tip.visible = false
	if loading_bar:
		loading_bar.visible = false
	if loading_place_box:
		loading_place_box.visible = false
	if boot_splash:
		boot_splash.visible = true


func show_boot_bar() -> void :
	# After the 5s Bad Juju title: walker + tips + bar. No second title, no extra splash.
	if OS.has_feature("web"):
		if loading_panel:
			loading_panel.visible = false
		JavaScriptBridge.eval("if (window.bjShowBar) { window.bjShowBar(); }", true)
		return
	if loading_panel == null:
		return
	loading_panel.visible = true
	if boot_splash:
		boot_splash.visible = false
	if loading_zombie_rect:
		loading_zombie_rect.visible = true
	if loading_tip:
		loading_tip.visible = true
	if loading_bar:
		loading_bar.visible = true
	if loading_place_box:
		loading_place_box.visible = false


func hide_boot() -> void :
	if boot_splash:
		boot_splash.visible = false
	if loading_panel:
		loading_panel.visible = false
	if loading_zombie_rect:
		loading_zombie_rect.visible = true
	if loading_tip:
		loading_tip.visible = true
	if loading_bar:
		loading_bar.visible = true


func place_loading_under(_feet: Vector2) -> void :


	pass



func hide_menu_for_push() -> void :
	if menu_panel:
		menu_panel.visible = false
	if menu_splash:
		menu_splash.visible = false


func _next_tip() -> void :
	_tip_index = (_tip_index + 1) % LOADING_TIPS.size()
	loading_tip.text = LOADING_TIPS[_tip_index]


func _build_loading() -> void :
	loading_panel = Control.new()
	loading_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var black: = ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loading_panel.add_child(black)
	var box: = VBoxContainer.new()
	loading_box = box
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.custom_minimum_size.x = 260
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)

	loading_zombie_rect = TextureRect.new()
	loading_zombie_rect.name = "LoaderZombie"
	loading_zombie_rect.custom_minimum_size = Vector2(168, 204)
	loading_zombie_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	loading_zombie_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	loading_zombie_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	loading_zombie_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	loading_zombie_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(LOADER_SHEET):
		var sheet: Texture2D = load(LOADER_SHEET)
		_loader_atlas = AtlasTexture.new()
		_loader_atlas.atlas = sheet
		_loader_atlas.region = Rect2(0, 0, sheet.get_width() / LOADER_COLS, sheet.get_height() / ceili(LOADER_FRAMES / float(LOADER_COLS)))
		loading_zombie_rect.texture = _loader_atlas
	box.add_child(loading_zombie_rect)
	var anim: = Timer.new()
	anim.wait_time = 1.0 / LOADER_FPS
	anim.autostart = true
	anim.timeout.connect(_step_loader_zombie)
	loading_panel.add_child(anim)
	loading_bar = ProgressBar.new()
	loading_bar.show_percentage = false
	loading_bar.max_value = 1.0
	loading_bar.custom_minimum_size = Vector2(260, 5)
	var bg: = StyleBoxFlat.new()
	bg.bg_color = Color("2a241e")
	bg.set_corner_radius_all(3)
	var fill: = StyleBoxFlat.new()
	fill.bg_color = C_ACCENT
	fill.set_corner_radius_all(3)
	loading_bar.add_theme_stylebox_override("background", bg)
	loading_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(loading_bar)
	loading_tip = _label(LOADING_TIPS[_tip_index], TIP_FONT, C_TEXT)
	loading_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	loading_tip.custom_minimum_size.x = 320
	box.add_child(loading_tip)
	var tip_timer: = Timer.new()
	tip_timer.wait_time = LOADING_TIP_SECONDS
	tip_timer.autostart = true
	tip_timer.timeout.connect(_next_tip)
	loading_panel.add_child(tip_timer)
	loading_panel.add_child(box)
	loading_place_box = VBoxContainer.new()
	loading_place_box.name = "SiteLoading"
	loading_place_box.visible = false
	loading_place_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	loading_place_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	loading_place_box.offset_top = 48
	loading_place_box.custom_minimum_size.x = 560
	loading_place_box.add_theme_constant_override("separation", 6)
	loading_place = _label("", 34, C_TEXT)
	loading_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_place.add_theme_constant_override("outline_size", 8)
	loading_place.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	loading_place_sub = _label("", 16, C_MUTED)
	loading_place_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_place_inside = _label("", 15, C_TEXT)
	loading_place_inside.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_place_inside.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l in [loading_place, loading_place_sub, loading_place_inside]:
		loading_place_box.add_child(l)
	loading_panel.add_child(loading_place_box)
	loading_layer = CanvasLayer.new()
	loading_layer.name = "LoadingLayer"
	loading_layer.layer = 120
	add_child(loading_layer)
	loading_layer.add_child(loading_panel)



func _process(_delta: float) -> void:
	if loading_panel and loading_panel.visible:
		_step_loader_zombie()


func _step_loader_zombie() -> void :
	if _loader_atlas == null or not loading_panel.visible:
		return
	if _loader_t0 == 0:
		_loader_t0 = Time.get_ticks_msec()
	var f: = int(float(Time.get_ticks_msec() - _loader_t0) / 1000.0 * LOADER_FPS) % LOADER_FRAMES
	var w: = _loader_atlas.region.size.x
	var h: = _loader_atlas.region.size.y
	_loader_atlas.region = Rect2((f % LOADER_COLS) * w, (f / LOADER_COLS) * h, w, h)




func hold_loading(on: bool) -> void :
	loading_hold = on
	if loading_panel:
		loading_panel.visible = on or current == "loading"



func set_loading_place(site: String, leaving: = false) -> void :
	if loading_place_box == null or not EnvLayout.SITES.has(site):
		clear_loading_place()
		return
	loading_site = site
	var rec: Dictionary = EnvLayout.SITES[site]
	var spec: Array = SITE_LOADING.get(site, [C_ACCENT, "", ""])
	var region: = str(Expansions.TITLES.get(str(rec.get("region", "")), ""))
	loading_place.text = ("Leaving " if leaving else "") + str(rec.title)
	loading_place.add_theme_color_override("font_color", spec[0])
	loading_place_sub.text = ("Back out to " + region) if leaving else region
	loading_place_inside.text = "" if leaving else str(spec[1])
	loading_place_inside.visible = not leaving
	if not leaving and str(spec[2]) != "":
		loading_tip.text = str(spec[2])
	loading_place_box.visible = true


func clear_loading_place() -> void :
	loading_site = ""
	if loading_place_box:
		loading_place_box.visible = false


func _build_menu() -> void :
	sky = MenuSky.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(sky)

	vignette = TextureRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	var gt: = GradientTexture2D.new()
	gt.width = 256
	gt.height = 256
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var grad: = Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0))
	grad.set_color(1, Color(0, 0, 0, 0.85))
	grad.add_point(0.55, Color(0, 0, 0, 0.1))
	gt.gradient = grad
	vignette.texture = gt
	root.add_child(vignette)

	menu_backdrop = (load("res://scripts/menu_backdrop.gd") as GDScript).new()
	menu_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(menu_backdrop)


	root.move_child(menu_backdrop, difficulty_panel.get_index())
	root.move_child(vignette, menu_backdrop.get_index() + 1)

	var v: = VBoxContainer.new()
	menu_panel = v
	v.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	v.grow_vertical = Control.GROW_DIRECTION_BOTH

	v.offset_left = 160
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	v.custom_minimum_size.x = 420
	menu_title = _label("Bad\nJuju", 112, C_ACCENT)
	menu_title.add_theme_constant_override("line_spacing", -36)
	menu_title.add_theme_constant_override("outline_size", 16)
	menu_title.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 1))
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	menu_splash = CenterContainer.new()
	menu_splash.name = "MenuTitleSplash"
	menu_splash.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_splash.visible = false

	menu_splash_bg = ColorRect.new()
	menu_splash_bg.name = "MenuTitleBlack"
	menu_splash_bg.color = Color.BLACK
	menu_splash_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_splash_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_splash_bg.visible = false
	menu_splash.visibility_changed.connect( func(): menu_splash_bg.visible = menu_splash.visible)
	menu_splash.add_child(menu_title)
	menu_heading = _label("Bad Juju", 76, C_ACCENT)
	menu_heading.name = "MenuHeading"
	menu_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	menu_heading.add_theme_constant_override("outline_size", 10)
	menu_heading.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 1))
	v.add_child(menu_heading)
	_title_font(menu_title)
	_title_font(menu_heading)
	var sub: = _label(MENU_BLURB, 18, C_TEXT)
	menu_blurb = sub
	sub.add_theme_constant_override("outline_size", 6)
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	v.add_child(sub)
	best_label = _label("", 15, C_MUTED)
	best_label.add_theme_constant_override("outline_size", 5)
	best_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	best_label.visible = false
	v.add_child(best_label)
	var touch: = Platform.wants_touch()

	menu_hint = _label("", 15, C_MUTED)
	menu_hint.visible = false
	var hint: = menu_hint
	hint.add_theme_constant_override("outline_size", 5)
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	v.add_child(hint)
	var gap: = Control.new()
	gap.name = "MenuGap"
	gap.custom_minimum_size.y = 26
	v.add_child(gap)
	play_btn = _menu_button("Campaign", "")
	single_btn = play_btn
	play_btn.custom_minimum_size = Vector2(260, 50)
	play_btn.add_theme_stylebox_override("normal", _box(C_ACCENT, C_ACCENT, 6, 10))
	play_btn.add_theme_stylebox_override("hover", _box(Color("e8923a"), C_ACCENT, 6, 10))
	play_btn.add_theme_stylebox_override("pressed", _box(Color("b8691f"), C_ACCENT, 6, 10))
	play_btn.add_theme_stylebox_override("hover_pressed", _box(Color("b8691f"), C_ACCENT, 6, 10))
	(play_btn.get_meta("title") as Label).add_theme_color_override("font_color", Color("1a1209"))
	(play_btn.get_meta("title") as Label).add_theme_constant_override("outline_size", 0)
	(play_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 22)
	(play_btn.get_meta("title") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	(play_btn.get_meta("sub") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	(play_btn.get_meta("sub") as Label).add_theme_color_override("font_color", Color("3a2a14"))
	(play_btn.get_meta("sub") as Label).add_theme_constant_override("outline_size", 0)
	play_btn.pressed.connect(_on_play_pressed)
	resume_btn = _menu_button("Resume", "")
	resume_btn.custom_minimum_size = Vector2(260, 50)
	resume_btn.add_theme_stylebox_override("normal", _box(C_ACCENT, C_ACCENT, 6, 10))
	resume_btn.add_theme_stylebox_override("hover", _box(Color("e8923a"), C_ACCENT, 6, 10))
	resume_btn.add_theme_stylebox_override("pressed", _box(Color("b8691f"), C_ACCENT, 6, 10))
	resume_btn.add_theme_stylebox_override("hover_pressed", _box(Color("b8691f"), C_ACCENT, 6, 10))
	(resume_btn.get_meta("title") as Label).add_theme_color_override("font_color", Color("1a1209"))
	(resume_btn.get_meta("title") as Label).add_theme_constant_override("outline_size", 0)
	(resume_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 22)
	(resume_btn.get_meta("title") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	(resume_btn.get_meta("sub") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	(resume_btn.get_meta("sub") as Label).add_theme_color_override("font_color", Color("3a2a14"))
	(resume_btn.get_meta("sub") as Label).add_theme_constant_override("outline_size", 0)
	resume_btn.pressed.connect(_on_resume_pressed)
	resume_btn.visible = false
	over_btn = _menu_button("Start over", "")
	over_btn.custom_minimum_size = Vector2(0, 72)
	(over_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 24)
	over_btn.pressed.connect( func(): new_game_pressed.emit())
	over_btn.visible = false
	multiplayer_btn = _menu_button("Multiplayer", "")
	multiplayer_btn.visible = false
	multiplayer_btn.disabled = true
	# In-world coming soon lives on the camp notice board, not a grayed-out button.
	quit_btn = _menu_button("Quit", "")
	quit_btn.pressed.connect( func(): get_tree().quit())
	quit_btn.visible = false
	_style_menu_filled(quit_btn, false)
	main_box = VBoxContainer.new()
	main_box.add_theme_constant_override("separation", 8)
	main_box.add_child(resume_btn)
	main_box.add_child(play_btn)
	main_box.add_child(over_btn)
	main_box.add_child(quit_btn)
	v.add_child(main_box)
	town_bar = ProgressBar.new()
	town_bar.name = "TownLoad"
	town_bar.custom_minimum_size = Vector2(260, 8)
	town_bar.max_value = 1.0
	town_bar.value = 0.0
	town_bar.show_percentage = false
	town_bar.visible = false
	v.add_child(town_bar)
	quick_join_btn = _menu_button("Quick Join", "Play on the live server")
	quick_join_btn.custom_minimum_size = Vector2(0, 72)
	(quick_join_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 24)
	quick_join_btn.pressed.connect( func(): request_online("Join the live server?", func(): quick_join_pressed.emit()))
	private_btn = _menu_button("Private", "Play with friends")
	private_btn.custom_minimum_size = Vector2(0, 72)
	(private_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 24)
	private_btn.pressed.connect( func(): show_menu_screen("private"))
	leaderboard_btn = _menu_button("Leaderboard", "Nights survived")
	leaderboard_btn.custom_minimum_size = Vector2(0, 72)
	(leaderboard_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 24)
	leaderboard_btn.pressed.connect( func(): show_menu_screen("leaderboard"))
	_style_menu_filled(leaderboard_btn, false)
	main_box.add_child(leaderboard_btn)
	multiplayer_back_btn = _menu_button("Back", "")
	multiplayer_back_btn.custom_minimum_size = Vector2(0, 72)
	(multiplayer_back_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 24)
	multiplayer_back_btn.pressed.connect( func(): menu_back())
	multiplayer_box = VBoxContainer.new()
	multiplayer_box.add_theme_constant_override("separation", 8)
	multiplayer_box.visible = false
	multiplayer_heading = _label("Bad Juju", 42, C_ACCENT)
	multiplayer_heading.name = "MultiplayerHeading"
	multiplayer_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	multiplayer_heading.add_theme_constant_override("outline_size", 10)
	multiplayer_heading.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 1))
	_title_font(multiplayer_heading)
	multiplayer_box.add_child(multiplayer_heading)
	multiplayer_box.add_child(quick_join_btn)
	multiplayer_box.add_child(private_btn)
	multiplayer_box.add_child(multiplayer_back_btn)
	v.add_child(multiplayer_box)
	leaderboard_box = VBoxContainer.new()
	leaderboard_box.add_theme_constant_override("separation", 8)
	leaderboard_box.visible = false
	var lb_title: = _label("Leaderboard", 28, C_ACCENT)
	lb_title.add_theme_constant_override("outline_size", 8)
	leaderboard_box.add_child(lb_title)
	var tabs: = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	leaderboard_box.add_child(tabs)
	for diff in NightBoard.DIFFICULTIES:
		var tab: = Button.new()
		tab.text = str(NightBoard.LABELS[diff])
		tab.focus_mode = Control.FOCUS_NONE
		tab.toggle_mode = true
		tab.custom_minimum_size = Vector2(0, 36)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pick: String = diff
		tab.pressed.connect(func():
			_lb_tab = pick
			_refresh_leaderboard()
		)
		tabs.add_child(tab)
		leaderboard_tabs[diff] = tab
	var scroll: = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 220)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	leaderboard_rows = VBoxContainer.new()
	leaderboard_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leaderboard_rows.add_theme_constant_override("separation", 4)
	scroll.add_child(leaderboard_rows)
	leaderboard_box.add_child(scroll)
	leaderboard_empty = _label("No runs yet", 18, C_TEXT)
	leaderboard_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	leaderboard_empty.visible = false
	leaderboard_box.add_child(leaderboard_empty)
	leaderboard_status = _label("", 14, C_MUTED)
	leaderboard_status.visible = false
	leaderboard_box.add_child(leaderboard_status)
	var lb_back: = _menu_button("Back", "")
	lb_back.custom_minimum_size = Vector2(0, 72)
	(lb_back.get_meta("title") as Label).add_theme_font_size_override("font_size", 24)
	lb_back.pressed.connect( func(): show_menu_screen("menu"))
	leaderboard_box.add_child(lb_back)
	v.add_child(leaderboard_box)
	private_create_btn = _menu_button("Create Room", "Get a short room code")
	private_create_btn.custom_minimum_size = Vector2(0, 50)
	(private_create_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 18)
	private_create_btn.pressed.connect( func(): request_online("Create a room on the live server?", func(): private_create_pressed.emit()))
	private_join_btn = _menu_button("Join Room", "Enter a room code")
	private_join_btn.custom_minimum_size = Vector2(0, 50)
	(private_join_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 18)
	private_join_btn.pressed.connect( func(): show_menu_screen("private_join"))
	private_back_btn = _menu_button("Back", "")
	private_back_btn.custom_minimum_size = Vector2(0, 50)
	(private_back_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 18)
	private_back_btn.pressed.connect( func(): menu_back())
	private_box = VBoxContainer.new()
	private_box.add_theme_constant_override("separation", 4)
	private_box.visible = false
	private_box.add_child(private_create_btn)
	private_box.add_child(private_join_btn)
	private_box.add_child(private_back_btn)
	v.add_child(private_box)
	room_code_label = _label("-----", 40, C_ACCENT)
	room_code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	room_code_label.add_theme_constant_override("outline_size", 8)
	room_code_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	var code_hint: = _label("Share this code with friends", 15, C_MUTED)
	code_hint.add_theme_constant_override("outline_size", 5)
	code_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	private_play_btn = _menu_button("Play", "Enter the game")
	private_play_btn.custom_minimum_size = Vector2(0, 50)
	(private_play_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 18)
	private_play_btn.pressed.connect( func(): private_play_pressed.emit())
	private_create_back_btn = _menu_button("Back", "")
	private_create_back_btn.custom_minimum_size = Vector2(0, 50)
	(private_create_back_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 18)
	private_create_back_btn.pressed.connect( func(): menu_back())
	private_create_box = VBoxContainer.new()
	private_create_box.add_theme_constant_override("separation", 8)
	private_create_box.visible = false
	private_create_box.add_child(_label("Your room code", 18, C_TEXT))
	private_create_box.add_child(room_code_label)
	private_create_box.add_child(code_hint)
	private_create_box.add_child(private_play_btn)
	private_create_box.add_child(private_create_back_btn)
	v.add_child(private_create_box)
	room_code_edit = LineEdit.new()
	room_code_edit.placeholder_text = "Room code"
	room_code_edit.max_length = 8
	room_code_edit.virtual_keyboard_enabled = true
	room_code_edit.custom_minimum_size = Vector2(0, 44)
	room_code_edit.add_theme_color_override("font_color", C_TEXT)
	private_join_confirm_btn = _menu_button("Join", "")
	private_join_confirm_btn.custom_minimum_size = Vector2(0, 50)
	(private_join_confirm_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 18)
	private_join_confirm_btn.pressed.connect( func():
		var code: = room_code_edit.text.strip_edges()
		request_online("Join room %s on the live server?" % code, func(): private_join_pressed.emit(code))
	)
	room_error_label = _label("", 15, Color("ff8a80"))
	room_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_error_label.add_theme_constant_override("outline_size", 5)
	room_error_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	private_join_back_btn = _menu_button("Back", "")
	private_join_back_btn.custom_minimum_size = Vector2(0, 50)
	(private_join_back_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 18)
	private_join_back_btn.pressed.connect( func(): menu_back())
	private_join_box = VBoxContainer.new()
	private_join_box.add_theme_constant_override("separation", 4)
	private_join_box.visible = false
	private_join_box.add_child(room_code_edit)
	private_join_box.add_child(private_join_confirm_btn)
	private_join_box.add_child(room_error_label)
	private_join_box.add_child(private_join_back_btn)
	v.add_child(private_join_box)
	host_btn = _menu_button("Host co-op", "This PC  127.0.0.1")
	host_btn.custom_minimum_size = Vector2(0, 50)
	(host_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 18)
	host_btn.pressed.connect( func(): host_loopback_pressed.emit())
	host_lan_btn = _menu_button("Host co-op on LAN", "Your LAN address only")
	host_lan_btn.custom_minimum_size = Vector2(0, 50)
	(host_lan_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 18)
	host_lan_btn.pressed.connect( func(): host_lan_pressed.emit())
	join_ip = LineEdit.new()
	join_ip.text = "127.0.0.1"
	join_ip.placeholder_text = "Join IP or ws:// URL"
	join_ip.custom_minimum_size = Vector2(0, 44)
	join_ip.add_theme_color_override("font_color", C_TEXT)
	join_password = LineEdit.new()
	join_password.secret = true
	join_password.placeholder_text = "Join password"
	join_password.custom_minimum_size = Vector2(0, 44)
	join_password.add_theme_color_override("font_color", C_TEXT)
	join_btn = _menu_button("Join co-op", "Connect by IP")
	join_btn.custom_minimum_size = Vector2(0, 50)
	(join_btn.get_meta("title") as Label).add_theme_font_size_override("font_size", 18)
	join_btn.pressed.connect( func():
		var ip: = join_ip.text
		request_online("Join co-op at %s?" % ip, func(): join_coop_pressed.emit(ip))
	)
	session_browser = SessionBrowser.new()
	session_browser.request.connect( func(m): session_request.emit(m))
	dev_box = VBoxContainer.new()
	dev_box.add_theme_constant_override("separation", 4)
	dev_box.visible = false
	dev_box.add_child(host_btn)
	dev_box.add_child(host_lan_btn)
	dev_box.add_child(join_ip)
	dev_box.add_child(join_password)
	dev_box.add_child(join_btn)
	dev_box.add_child(session_browser)
	v.add_child(dev_box)
	coop_status = _label("", 15, C_MUTED)
	coop_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coop_status.custom_minimum_size.x = 280
	coop_status.add_theme_constant_override("outline_size", 5)
	coop_status.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	multiplayer_box.add_child(coop_status)
	join_retry_btn = _menu_button("Retry", "Try the game server again")
	join_retry_btn.visible = false
	join_retry_btn.pressed.connect(func():
		join_retry_btn.visible = false
		quick_join_pressed.emit()
	)
	multiplayer_box.add_child(join_retry_btn)
	var vp: = get_viewport()
	if vp and not vp.size_changed.is_connected(_layout_menu):
		vp.size_changed.connect(_layout_menu)
	_layout_menu()
	settings_btn = Button.new()
	settings_btn.flat = true
	settings_btn.icon = GEAR_ICON
	settings_btn.expand_icon = true
	settings_btn.custom_minimum_size = Vector2(64, 64)
	settings_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	settings_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	settings_btn.offset_left = -14
	settings_btn.offset_right = -14
	settings_btn.offset_top = 14
	settings_btn.modulate = Color(1, 1, 1, 0.85)
	settings_btn.pressed.connect(_on_settings_btn)
	root.add_child(settings_btn)
	_build_discord()
	root.add_child(menu_panel)
	root.add_child(menu_splash_bg)
	root.add_child(menu_splash)



func _menu_button(title: String, sub: String) -> Button:
	var b: = _button(title, sub)
	b.custom_minimum_size = Vector2(0, 50)
	b.add_theme_stylebox_override("normal", _menu_box(false))
	b.add_theme_stylebox_override("hover", _menu_box(true))
	b.add_theme_stylebox_override("pressed", _menu_box(true))
	b.add_theme_stylebox_override("hover_pressed", _menu_box(true))
	b.add_theme_stylebox_override("disabled", _menu_box(false))
	var tl: Label = b.get_meta("title")

	if tl.get_parent() is BoxContainer:
		(tl.get_parent() as BoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	tl.add_theme_font_size_override("font_size", 22)
	tl.add_theme_constant_override("outline_size", 6)
	tl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	var sl: Label = b.get_meta("sub")
	sl.add_theme_font_size_override("font_size", 16)
	sl.add_theme_constant_override("outline_size", 4)
	sl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	return b


func _style_menu_filled(b: Button, primary: bool) -> void :
	if b == null:
		return
	var fill: = C_ACCENT if primary else C_BTN
	var hover: = Color("e8923a") if primary else C_ACTIVE
	var press: = Color("b8691f") if primary else Color(0.09, 0.14, 0.15, 1)
	b.add_theme_stylebox_override("normal", _box(fill, C_ACCENT, 6, 10))
	b.add_theme_stylebox_override("hover", _box(hover, C_ACCENT, 6, 10))
	b.add_theme_stylebox_override("pressed", _box(press, C_ACCENT, 6, 10))
	b.add_theme_stylebox_override("hover_pressed", _box(press, C_ACCENT, 6, 10))
	b.add_theme_stylebox_override("disabled", _box(fill, C_LINE, 6, 10))
	var title_c: = Color("1a1209") if primary else C_TEXT
	var sub_c: = Color("3a2a14") if primary else C_MUTED
	if b.has_meta("title"):
		var tl: Label = b.get_meta("title")
		tl.add_theme_color_override("font_color", title_c)
		tl.add_theme_constant_override("outline_size", 0 if primary else 4)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if b.has_meta("sub"):
		var sl: Label = b.get_meta("sub")
		sl.add_theme_color_override("font_color", sub_c)
		sl.add_theme_constant_override("outline_size", 0 if primary else 4)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _menu_box(lit: bool) -> StyleBoxFlat:
	var s: = StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0.25 if lit else 0.0)
	s.border_color = C_ACCENT if lit else Color(C_ACCENT, 0.35)
	s.border_width_left = 5
	s.set_content_margin_all(6)
	s.content_margin_left = 18
	return s


func _fade_in_menu() -> void :
	var vp: = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720)
	# Boot already held Bad Juju for 5s. Do not play a second title splash.
	_end_title_splash()
	if vp.y > vp.x or vp.x < 520.0:
		for c in menu_panel.get_children():
			if c is CanvasItem:
				(c as CanvasItem).modulate.a = 1.0
		return
	var items: = menu_panel.get_children()
	var delay: = MENU_TITLE_SECONDS * 0.75
	for c in items:
		if c is Control:
			c.modulate.a = 0
			var tw: = create_tween()
			tw.tween_interval(delay)
			tw.tween_property(c, "modulate:a", 1.0, 0.55)
			delay += 0.08
	menu_panel.position.x -= 40
	var slide: = create_tween()
	slide.tween_interval(MENU_TITLE_SECONDS * 0.75)
	slide.tween_property(menu_panel, "position:x", menu_panel.position.x + 40, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)



func _play_title_splash() -> void :
	if menu_splash == null or menu_title == null:
		return
	_title_splash_running = true
	menu_splash.visible = current == "menu"
	menu_title.modulate.a = 0.0
	if menu_splash_bg:
		menu_splash_bg.modulate.a = 1.0
	var tw: = create_tween()
	tw.tween_property(menu_title, "modulate:a", 1.0, 0.2)
	tw.tween_interval(maxf(0.0, MENU_TITLE_SECONDS - 0.2))
	tw.tween_property(menu_title, "modulate:a", 0.0, MENU_TITLE_FADE)
	if menu_splash_bg:
		tw.parallel().tween_property(menu_splash_bg, "modulate:a", 0.0, MENU_TITLE_FADE)
	tw.tween_callback(_end_title_splash)


func _end_title_splash() -> void :
	_title_splash_running = false
	if menu_splash:
		menu_splash.visible = false


func title_splash_active() -> bool:
	return _title_splash_running and menu_splash != null and menu_splash.visible


func _slider(on_change: Callable) -> HSlider:
	return _slider_range(0, 1, 0.05, on_change)


func _slider_range(min_value: float, max_value: float, step: float, on_change: Callable) -> HSlider:
	var s: = HSlider.new()
	s.min_value = min_value
	s.max_value = max_value
	s.step = step
	s.custom_minimum_size.y = 28
	s.value_changed.connect(on_change)
	return s


func _build_settings() -> void :
	var pv: = _side_panel()
	settings_panel = pv[0]

	var scroll: = settings_panel.get_child(0) as ScrollContainer
	settings_panel.remove_child(scroll)
	var layout: = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	settings_panel.add_child(layout)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	var footer: = VBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	layout.add_child(footer)
	var v: VBoxContainer = pv[1]
	v.add_child(_label("Settings", 24))
	v.add_child(_header("Effects volume"))
	sfx_slider = _slider( func(x): setting_changed.emit("sfx", x))
	v.add_child(sfx_slider)
	v.add_child(_header("Music volume"))
	music_slider = _slider( func(x): setting_changed.emit("music", x))
	v.add_child(music_slider)
	v.add_child(_header("Controls"))
	var mode_row: = VBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	for spec in [["auto", "Auto"], ["touch", "Touch"], ["kbm", "Keyboard & mouse"]]:
		var b: = _button(spec[1])
		b.toggle_mode = true
		var mode_key: String = spec[0]
		b.pressed.connect( func(): setting_changed.emit("input_mode", mode_key))
		input_mode_btns[mode_key] = b
		mode_row.add_child(b)
	v.add_child(mode_row)
	v.add_child(_header("Look sensitivity"))
	look_sens_slider = _slider_range(0.25, 2.0, 0.05, func(x): setting_changed.emit("look_sensitivity", x))
	v.add_child(look_sens_slider)
	v.add_child(_header("Field of view"))
	fov_slider = _slider_range(40, 80, 1, func(x): setting_changed.emit("fov", x))
	v.add_child(fov_slider)
	v.add_child(_header("Camera smoothing"))
	smooth_slider = _slider_range(0, 1, 0.05, func(x): setting_changed.emit("look_smoothing", x))
	v.add_child(smooth_slider)
	v.add_child(_header("Camera distance"))
	cam_dist_slider = _slider_range(Platform.CAM_DIST_MIN, Platform.CAM_DIST_MAX, 0.1, func(x): setting_changed.emit("cam_distance", x))
	v.add_child(cam_dist_slider)
	v.add_child(_header("Camera height"))
	cam_height_slider = _slider_range(Platform.CAM_HEIGHT_MIN, Platform.CAM_HEIGHT_MAX, 0.1, func(x): setting_changed.emit("cam_height", x))
	v.add_child(cam_height_slider)
	v.add_child(_header("Graphics quality"))
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for spec in [["low", "Low"], ["medium", "Medium"], ["high", "High"]]:
		var b: = _button(spec[1])
		b.toggle_mode = true
		var q: String = spec[0]
		b.pressed.connect( func(): setting_changed.emit("quality", q))
		quality_btns[q] = b
		row.add_child(b)
	v.add_child(row)
	v.add_child(_header("Damage numbers"))
	var drow: = HBoxContainer.new()
	drow.add_theme_constant_override("separation", 8)
	for spec in [[false, "Off"], [true, "On"]]:
		var b: = _button(spec[1])
		b.toggle_mode = true
		var on: bool = spec[0]
		b.pressed.connect( func(): setting_changed.emit("damage_numbers", on))
		damage_btns[on] = b
		drow.add_child(b)
	v.add_child(drow)
	for spec in [["invert_y", "Invert look Y"], ["reduced_flash", "Reduce flashes"], ["left_handed", "Fire with left hand"]]:
		var option: = CheckButton.new()
		option.text = spec[1]
		option.custom_minimum_size.y = 46
		var key: String = spec[0]
		option.toggled.connect( func(on): setting_changed.emit(key, on))
		option_buttons[key] = option
		v.add_child(option)

	v.add_child(_header("Clip recording"))
	for spec in [["enabled", "Allow clip recording (F9)"], ["mic", "Include my mic in clips"]]:
		var rec_option: = CheckButton.new()
		rec_option.text = spec[1]
		rec_option.custom_minimum_size.y = 46
		var rec_key: String = spec[0]
		rec_option.toggled.connect( func(on): screenrec_setting_changed.emit(rec_key, on))
		screenrec_buttons[rec_key] = rec_option
		v.add_child(rec_option)
	v.add_child(_header("Account"))
	google_btn = _button("Connect to Google", "")
	(google_btn.get_meta("sub") as Label).visible = true
	google_btn.custom_minimum_size.y = 54
	google_btn.pressed.connect( func(): google_pressed.emit())
	v.add_child(google_btn)
	v.add_child(_header("Friends"))
	friends_panel = VBoxContainer.new()
	friends_panel.name = "FriendsPanel"
	friends_panel.add_theme_constant_override("separation", 8)
	friends_list_host = VBoxContainer.new()
	friends_list_host.name = "FriendsListHost"
	friends_panel.add_child(friends_list_host)
	friend_code_input = LineEdit.new()
	friend_code_input.name = "FriendCodeInput"
	friend_code_input.placeholder_text = "Friend code"
	friend_code_input.virtual_keyboard_enabled = true
	friend_code_input.custom_minimum_size = Vector2(0, 44)
	friend_code_input.add_theme_color_override("font_color", C_TEXT)
	friends_panel.add_child(friend_code_input)
	add_friend_btn = _button("Add friend")
	add_friend_btn.name = "AddFriendButton"
	add_friend_btn.pressed.connect(_on_add_friend_btn)
	friends_panel.add_child(add_friend_btn)
	friend_roster_box = VBoxContainer.new()
	friend_roster_box.name = "FriendRoster"
	friends_panel.add_child(friend_roster_box)
	v.add_child(friends_panel)
	v.add_child(_header("Progress"))
	restore_backup_btn = _button("Restore last backup")
	restore_backup_btn.name = "RestoreLastBackupButton"
	restore_backup_btn.pressed.connect( func(): restore_backup_pressed.emit())
	v.add_child(restore_backup_btn)
	restore_backup_status = _label("", 14)
	restore_backup_status.name = "RestoreLastBackupStatus"
	v.add_child(restore_backup_status)
	v.add_child(_header("Credits"))
	v.add_child(_credits_list())
	v.add_child(_header("Legal"))
	var g: = _grid()
	var privacy: = _button("Privacy policy")
	privacy.pressed.connect( func(): _open_legal("Privacy policy", PRIVACY_TEXT))
	g.add_child(privacy)
	var terms: = _button("Terms of service")
	terms.pressed.connect( func(): _open_legal("Terms of service", TERMS_TEXT))
	g.add_child(terms)
	v.add_child(g)
	var gap: = Control.new()
	gap.custom_minimum_size.y = 8
	v.add_child(gap)
	quit_run_btn = _button("Save and quit to menu")
	quit_run_btn.pressed.connect( func(): quit_to_menu_pressed.emit())
	quit_run_btn.visible = false
	footer.add_child(quit_run_btn)
	settings_back = _primary("Back")
	settings_back.pressed.connect(_on_settings_back)
	footer.add_child(settings_back)
	SettingsTabs.split(self, v)





# The loading screen covers the menu until the town is ready, so these buttons stay usable.
func set_town_load(_frac: float, _ready: bool) -> void:
	if town_bar:
		town_bar.visible = false


func _on_play_pressed() -> void :
	new_game_pressed.emit()


func _on_resume_pressed() -> void :
	if _has_save:
		load_game_pressed.emit()


func _refresh_leaderboard() -> void :
	if leaderboard_rows == null:
		return
	for diff in leaderboard_tabs:
		var tab: Button = leaderboard_tabs[diff]
		var on: bool = str(diff) == _lb_tab
		tab.set_pressed_no_signal(on)
		_style_lb_tab(tab, on)
	for c in leaderboard_rows.get_children():
		c.queue_free()
	var sample: = OS.get_environment("BJ_LB_SAMPLE") == "1"
	var ranked: Array = NightBoard.rows_for(_lb_tab, sample)
	leaderboard_empty.visible = ranked.is_empty()
	if ranked.is_empty():
		return
	leaderboard_rows.add_child(_lb_row("Rank", "Player", "Nights", "Date", true, false))
	for row in ranked:
		leaderboard_rows.add_child(_lb_row(str(row.get("rank", "")), str(row.get("name", "")), str(row.get("nights", 0)), str(row.get("date", "")), false, bool(row.get("local", false))))


func _style_lb_tab(tab: Button, on: bool) -> void:
	var s: = StyleBoxFlat.new()
	s.bg_color = Color(C_ACCENT.r, C_ACCENT.g, C_ACCENT.b, 0.85) if on else Color(C_BTN.r, C_BTN.g, C_BTN.b, 0.55)
	s.border_color = C_ACCENT
	s.set_border_width_all(1)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(4)
	tab.add_theme_stylebox_override("normal", s)
	tab.add_theme_stylebox_override("hover", s)
	tab.add_theme_stylebox_override("pressed", s)
	tab.add_theme_color_override("font_color", Color("1a1209") if on else C_TEXT)


func _lb_row(rank: String, who: String, nights: String, date: String, header: bool, mine: bool) -> Control:
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var plate: = StyleBoxFlat.new()
	if header:
		plate.bg_color = Color(0, 0, 0, 0)
	elif mine:
		plate.bg_color = Color(C_ACCENT.r, C_ACCENT.g, C_ACCENT.b, 0.45)
	else:
		plate.bg_color = Color(C_BTN.r, C_BTN.g, C_BTN.b, 0.55)
	plate.set_content_margin_all(6)
	plate.set_corner_radius_all(6)
	var panel: = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", plate)
	var inner: = HBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	panel.add_child(inner)
	row.add_child(panel)
	var specs: Array = [[rank, 36], [who, 0], [nights, 52], [date, 86]]
	for spec in specs:
		var lab: = Label.new()
		lab.text = str(spec[0])
		lab.add_theme_font_size_override("font_size", 13 if header else 15)
		lab.add_theme_color_override("font_color", C_MUTED if header else (Color("1a1209") if mine else C_TEXT))
		lab.clip_text = true
		lab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if int(spec[1]) == 0:
			lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			lab.custom_minimum_size.x = float(spec[1])
		inner.add_child(lab)
	return row


func _on_settings_btn() -> void :
	if audio:
		audio.play("ui_click", null, -8, 0.05)
	settings_pressed.emit()


func _on_settings_back() -> void :
	if settings_from == "play":
		resume_pressed.emit()
	else:
		show_screen("menu")



func set_restore_backup_status(text: String) -> void :
	if restore_backup_status:
		restore_backup_status.text = text


func open_settings(from: String) -> void :
	settings_from = from
	quit_run_btn.visible = from == "play"
	(settings_back.get_meta("title") as Label).text = "Resume" if from == "play" else "Back"
	show_screen("settings")


func apply_options(settings: Dictionary) -> void :
	reduced_flash = bool(settings.get("reduced_flash", false))
	tips_on = bool(settings.get("tips", true))
	subtitles_on = bool(settings.get("subtitles", true))
	if subtitle_label:
		subtitle_label.visible = subtitles_on
	var touch_scale: = float(settings.get("touch_scale", 1.0))
	var touch_opacity: = float(settings.get("touch_opacity", 1.0))
	var touch: = Platform.wants_touch(settings)
	touch_controls = touch
	if joystick:
		joystick.deadzone = clampf(float(settings.get("stick_deadzone", 0.12)), 0.0, 0.45)
		joystick.modulate.a = touch_opacity
	if current == "play":
		if joystick:
			joystick.visible = touch
		if fire_btn:
			fire_btn.visible = touch
	_sync_touch_visibility(current, touch)
	if settings.has("touch_layout") and typeof(settings.touch_layout) == TYPE_DICTIONARY:
		touch_layout = settings.touch_layout
	layout_play()
	for key in ["chat_btn", "craft_btn", "ping_btn", "stakes_btn", "jump_btn", "crouch_btn", "emote_btn", "sprint_btn", "fire_btn", "interact_btn"]:
		var pad = get(key)
		if pad is Control:
			(pad as Control).modulate.a = touch_opacity
			(pad as Control).scale = Vector2(touch_scale, touch_scale)
	if menu_hint:
		menu_hint.text = _menu_hint_text(_menu_layout_size)
	var left: = bool(settings.get("left_handed", false))
	joystick.anchor_left = 0.55 if left else 0.0
	joystick.anchor_right = 1.0 if left else 0.45
	joystick.right_side = left
	joystick.queue_redraw()
	for control in [fire_btn, weapon_bar]:
		control.anchor_left = 0.0 if left else 1.0
		control.anchor_right = control.anchor_left
		control.grow_horizontal = Control.GROW_DIRECTION_END if left else Control.GROW_DIRECTION_BEGIN
		control.offset_left = 12 if left else -12
		control.offset_right = control.offset_left


func show_input_choice() -> void :
	if input_choice_panel == null:
		_build_input_choice()
	if input_choice_panel:
		input_choice_panel.visible = true
	_layout_input_choice(_menu_layout_size, _menu_layout_safe)
	_sync_popup_gear()


func hide_input_choice() -> void :
	if input_choice_panel:
		input_choice_panel.visible = false
	_sync_popup_gear()


func _build_input_choice() -> void :
	input_choice_panel = ColorRect.new()
	input_choice_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	input_choice_panel.color = Color(0, 0, 0, 0.82)
	input_choice_panel.visible = false
	input_choice_panel.z_index = 20
	root.add_child(input_choice_panel)
	input_choice_safe = MarginContainer.new()
	input_choice_safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	input_choice_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	input_choice_panel.add_child(input_choice_safe)
	var center: = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	input_choice_safe.add_child(center)
	input_choice_box = VBoxContainer.new()
	input_choice_box.add_theme_constant_override("separation", 4)
	center.add_child(input_choice_box)
	input_choice_title = _label("How do you want to play?", 22)
	input_choice_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	input_choice_box.add_child(input_choice_title)
	input_touch_btn = _primary("Touch")
	input_touch_btn.pressed.connect( func(): input_mode_chosen.emit("touch"))
	input_choice_box.add_child(input_touch_btn)
	input_kbm_btn = _primary("Keyboard & mouse")
	input_kbm_btn.pressed.connect( func(): input_mode_chosen.emit("kbm"))
	input_choice_box.add_child(input_kbm_btn)
	input_auto_btn = _button("Auto")
	(input_auto_btn.get_meta("title") as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	input_auto_btn.pressed.connect( func(): input_mode_chosen.emit("auto"))
	input_choice_box.add_child(input_auto_btn)
	_layout_input_choice(_menu_layout_size, _menu_layout_safe)


func _layout_input_choice(sz: Vector2, safe: Rect2 = Rect2()) -> void :
	if input_choice_panel == null:
		return
	if sz.x <= 1.0 or sz.y <= 1.0:
		sz = Vector2(1280, 720)
	if safe.size.x <= 1.0 or safe.size.y <= 1.0:
		safe = Rect2(Vector2.ZERO, sz)
	var portrait: = sz.y > sz.x
	var small: = sz.x < 700 or sz.y < 520



	var pad: = 48.0 if portrait else (24.0 if small else 48.0)
	var pad_x: = 16.0 if (portrait and sz.x < 500.0) else pad
	var metrics: = button_metrics(sz)
	var btn_h: float = metrics.h
	var other_fs: int = int(metrics.fs)
	var text_fs: = 44 if portrait else (18 if small else 22)
	var m: Dictionary = SafeAreaLayout.margins(sz, safe)
	if input_choice_safe:
		input_choice_safe.add_theme_constant_override("margin_left", int(round(float(m.left) + pad_x)))
		input_choice_safe.add_theme_constant_override("margin_top", int(round(float(m.top) + pad)))
		input_choice_safe.add_theme_constant_override("margin_right", int(round(float(m.right) + pad_x)))
		input_choice_safe.add_theme_constant_override("margin_bottom", int(round(float(m.bottom) + pad)))
	if input_choice_box:
		input_choice_box.add_theme_constant_override("separation", 4)
		var avail_w: = sz.x - float(m.left) - float(m.right) - 2.0 * pad_x
		var want_w: = avail_w if portrait else minf(540.0, maxf(260.0, avail_w))
		input_choice_box.custom_minimum_size.x = want_w
	if input_choice_title:
		input_choice_title.add_theme_font_size_override("font_size", text_fs)
		if input_choice_box:
			input_choice_title.custom_minimum_size.x = input_choice_box.custom_minimum_size.x
	for b in [input_touch_btn, input_kbm_btn, input_auto_btn]:
		_style_popup_button(b, btn_h, other_fs)
	_layout_modal_popups(sz, safe)


func _build_legal() -> void :
	var pv: = _side_panel()
	legal_panel = pv[0]
	var v: VBoxContainer = pv[1]
	legal_title = _label("", 24)
	v.add_child(legal_title)
	legal_text = _label("", 13, C_TEXT)
	legal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legal_text.custom_minimum_size.x = 290
	v.add_child(legal_text)
	var back: = _primary("Back")
	back.pressed.connect( func(): show_screen("settings"))
	v.add_child(back)


func _open_legal(title: String, text: String) -> void :
	legal_title.text = title
	legal_text.text = text
	show_screen("legal")


func _popup_open() -> bool:
	return (input_choice_panel != null and input_choice_panel.visible)\
	or (difficulty_panel != null and difficulty_panel.visible)\
	or (confirm_card != null and confirm_card.visible)\
	or (game_over != null and game_over.visible)\
	or (online_confirm != null and online_confirm.visible)


func _layout_online_confirm(sz: Vector2, safe: Rect2 = Rect2()) -> void :
	if online_confirm == null or online_confirm_yes == null:
		return
	var metrics: = button_metrics(sz)
	var card: Control = online_confirm.get_node_or_null("OnlineConfirmCard")
	var want: = minf(sz.x - 32.0, 420.0 if sz.x >= 700.0 else maxf(260.0, sz.x - 32.0))
	if card:
		card.custom_minimum_size.x = want
	_style_popup_button(online_confirm_yes, metrics.attack_h, int(metrics.fs))
	_style_popup_button(online_confirm_no, metrics.attack_h, int(metrics.fs))
	if online_confirm_label:
		online_confirm_label.add_theme_font_size_override("font_size", int(metrics.text) + 2)
		online_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART



func _shrink_named_buttons(node: Node, names: Array, width: float) -> void :
	if node is Button:
		var title: = ""
		if node.has_meta("title") and node.get_meta("title") is Label:
			title = str((node.get_meta("title") as Label).text)
		if title in names or str(node.name) in names:
			(node as Button).custom_minimum_size.x = width
	for c in node.get_children():
		_shrink_named_buttons(c, names, width)



func _goal_has_content() -> bool:
	var detail: = ""
	if goal_detail:
		detail = goal_detail.text.replace("·", " ").strip_edges()
	var hint: = hint_label.text.strip_edges() if hint_label else ""
	return detail != "" or hint != ""


func _sync_goal_card() -> void :
	if goal_card == null:
		return
	goal_card.visible = current == "play" and _goal_has_content()


func _menu_hint_text(sz: Vector2 = Vector2.ZERO) -> String:
	var portrait: = sz.y > sz.x or (sz.x > 1.0 and sz.x < 500.0)

	return ""


func _layout_joystick(sz: Vector2, safe: Rect2) -> void :
	if joystick == null:
		return
	var portrait: = sz.y > sz.x or sz.x < 500.0
	var m: Dictionary = SafeAreaLayout.margins(sz, safe)
	var pad: = Joystick.EDGE_MARGIN
	var left: = maxf(pad, float(m.left))
	var right: = maxf(pad, float(m.right))
	var bottom: = maxf(pad, float(m.bottom))


	if portrait:
		joystick.anchor_left = 0.0
		joystick.anchor_right = 0.42
		joystick.anchor_top = 0.83
		joystick.anchor_bottom = 1.0
		joystick.right_side = false
	else:
		if not joystick.right_side:
			joystick.anchor_left = 0.0
			joystick.anchor_right = 0.45
		joystick.anchor_top = 0.25
		joystick.anchor_bottom = 1.0
	joystick.offset_left = left
	joystick.offset_right = - right if joystick.right_side else 0.0
	joystick.offset_top = 0.0
	joystick.offset_bottom = - bottom
	joystick.queue_redraw()


func _layout_hud_chrome(sz: Vector2, safe: Rect2) -> void :
	var metrics: = button_metrics(sz)
	var portrait: = sz.y > sz.x or sz.x < 500.0
	var title_fs: = 14 if portrait else 16
	var body_fs: = 12 if portrait else 13
	if hud_title:
		hud_title.add_theme_font_size_override("font_size", title_fs)
	if money_label:
		money_label.add_theme_font_size_override("font_size", body_fs)
	if goal_detail:
		goal_detail.add_theme_font_size_override("font_size", body_fs)
	if hint_label:
		hint_label.add_theme_font_size_override("font_size", body_fs)
	for b in [eat_btn, medicine_btn]:
		if b:
			_style_popup_button(b, 44.0 if portrait else metrics.h, 12 if portrait else int(metrics.fs))
	if more_btn:
		_style_popup_button(more_btn, metrics.h, int(metrics.fs))
		more_btn.custom_minimum_size.x = maxf(more_btn.custom_minimum_size.x, 88.0)
	if fire_btn:
		_style_popup_button(fire_btn, metrics.attack_h, int(metrics.fs))
		fire_btn.custom_minimum_size.x = 168.0 if portrait else 148.0
	if melee_btn:
		_style_popup_button(melee_btn, metrics.attack_h, int(metrics.fs))
		if not portrait and sz.x >= 700.0:
			melee_btn.custom_minimum_size.x = 120.0
	for key in ["chat_btn", "craft_btn", "ping_btn", "stakes_btn", "sprint_btn", "interact_btn"]:
		var pad = get(key)
		if pad:
			_style_popup_button(pad, metrics.h, int(metrics.fs))

	for key in ["jump_btn", "crouch_btn", "emote_btn"]:
		var icon_pad = get(key)
		if icon_pad:
			icon_pad.custom_minimum_size.y = metrics.h if portrait else maxf(metrics.h, 72.0)
	if portrait:
		var inset: Dictionary = SafeAreaLayout.margins(sz, safe)
		var left: = float(inset.left) + 12.0
		var top: = float(inset.top) + 12.0
		var right: = float(inset.right) + 12.0

		var map_w: = 112.0
		var gear_w: = 60.0
		if minimap:
			minimap.fit_for(sz)
			minimap.custom_minimum_size = Vector2(map_w, map_w)
			minimap.size = Vector2(map_w, map_w)
			minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			minimap.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			minimap.offset_left = - right
			minimap.offset_right = - right
			minimap.offset_top = top
		if settings_btn and current == "play":
			settings_btn.custom_minimum_size = Vector2(gear_w, gear_w)
			settings_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			settings_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN

			var gear_right: = right + map_w + 8.0
			settings_btn.offset_right = - gear_right
			settings_btn.offset_left = - gear_right
			settings_btn.offset_top = top
			settings_btn.offset_bottom = top
		var map_left: = sz.x - right - map_w
		var gear_left: = map_left
		if settings_btn and current == "play" and settings_btn.visible:
			gear_left = map_left - 8.0 - gear_w
		var col_w: = maxf(120.0, gear_left - left - 8.0)
		if hud:
			hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
			hud.anchor_left = 0
			hud.anchor_right = 0
			hud.anchor_top = 0
			hud.anchor_bottom = 0
			hud.grow_horizontal = Control.GROW_DIRECTION_END
			hud.grow_vertical = Control.GROW_DIRECTION_END
			hud.custom_minimum_size.x = minf(292.0, col_w)

			hud.clip_contents = false
			hud.position = Vector2(left, top)
			hud.offset_left = left
			hud.offset_top = top
			hud.offset_right = left + hud.custom_minimum_size.x
			hud.offset_bottom = top


			var bw: = maxf(48.0, (hud.custom_minimum_size.x - 44.0) / 3.0)
			for b in [eat_btn, medicine_btn]:
				if b:
					b.custom_minimum_size.x = bw
			if hud.get_child_count() > 0:
				_shrink_named_buttons(hud, ["Bag", "Eat", "Heal"], bw)


			if eat_btn and eat_btn.get_parent():
				eat_btn.get_parent().visible = bool(more_open)
			if fund_label:
				fund_label.visible = bool(more_open)
			hud.add_theme_stylebox_override("panel", _box(C_PANEL, C_LINE, 8, 8))
			hud.reset_size()
			hud.size.x = hud.custom_minimum_size.x




		_portrait_stack_args = [sz, safe, left, top, col_w]
		if hud and not hud.resized.is_connected(_on_portrait_stack_changed):
			hud.resized.connect(_on_portrait_stack_changed)
		if goal_card and not goal_card.resized.is_connected(_on_portrait_stack_changed):
			goal_card.resized.connect(_on_portrait_stack_changed)
			goal_card.visibility_changed.connect(_on_portrait_stack_changed)
		_place_portrait_stack()
		_size_shop_prompt(metrics.h)
		if field_tray:

			var tray_w: = map_w
			var tray_x: = map_left
			var tray_top: = top + 220.0
			if minimap:
				tray_top = float(minimap.offset_top) + map_w + 8.0
			if roster_panel and roster_panel.visible:
				tray_top = maxf(tray_top, roster_panel.offset_top + 80.0)
			field_tray.custom_minimum_size.x = tray_w
			field_tray.size.x = tray_w
			field_tray.position = Vector2(tray_x, tray_top)
			_shrink_named_buttons(field_tray, ["Build stakes", "Radio jobs"], tray_w)
			field_tray.reset_size()
		TouchHud.place_weapon_bar(self, sz, safe)
		TouchHud.apply_layout(self, touch_layout if touch_layout != null else {}, sz, safe)
		if joystick and current == "play":
			_layout_joystick(sz, safe)
		TouchHud.apply_portrait_extras(self, sz, safe)
		place_top_right()
	else:
		if hud:
			hud.custom_minimum_size.x = 292.0
			hud.clip_contents = false
			hud.remove_theme_stylebox_override("panel")
			for b in [eat_btn, medicine_btn, bag_btn]:
				if b:
					b.custom_minimum_size.x = 0
					b.visible = true
			if eat_btn and eat_btn.get_parent():
				eat_btn.get_parent().visible = true
			if fund_label:
				fund_label.visible = true
		if goal_card:
			goal_card.set_anchors_preset(Control.PRESET_CENTER_TOP)
			goal_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
			goal_card.offset_left = -190
			goal_card.offset_right = 190
			goal_card.offset_top = 12
			goal_card.offset_bottom = 12
			if hint_label:
				hint_label.custom_minimum_size.x = 356.0
				hint_label.max_lines_visible = -1
				hint_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		if field_tray:
			field_tray.custom_minimum_size.x = 292.0
			field_tray.reset_size()
		if minimap:
			minimap.fit_for(sz)
		if more_btn:
			more_btn.visible = false
		more_open = false
		if joystick:
			_layout_joystick(sz, safe)
		TouchHud.place_weapon_bar(self, sz, safe)
		place_top_right()
		_layout_trackers(sz, safe, 96.0)
		_portrait_stack_args = []
		_portrait_stack_below = 0.0
		_size_shop_prompt(54.0)
	preload("res://scripts/landscape_layout.gd").fit_hud(self, sz, safe)



var _portrait_stack_args: Array = []
var _portrait_stack_below: = 0.0
var _portrait_stack_placing: = false
var _portrait_stack_queued: = false


func _on_portrait_stack_changed() -> void :
	if _portrait_stack_placing or _portrait_stack_queued or _portrait_stack_args.is_empty():
		return
	_portrait_stack_queued = true
	call_deferred("_place_portrait_stack")




func _stats_card_bottom(top: float) -> float:
	if hud == null or not hud.visible:
		return top
	var h: = maxf(hud.get_combined_minimum_size().y, hud.size.y)
	return top + h


func _place_portrait_stack() -> void :
	_portrait_stack_queued = false
	if _portrait_stack_args.is_empty():
		return
	_portrait_stack_placing = true
	var sz: Vector2 = _portrait_stack_args[0]
	var safe: Rect2 = _portrait_stack_args[1]
	var left: float = _portrait_stack_args[2]
	var top: float = _portrait_stack_args[3]
	var col_w: float = _portrait_stack_args[4]
	var hud_bottom: = _stats_card_bottom(top)
	if goal_card:
		goal_card.set_anchors_preset(Control.PRESET_TOP_LEFT)
		goal_card.anchor_left = 0
		goal_card.anchor_right = 0
		goal_card.anchor_top = 0
		goal_card.anchor_bottom = 0
		goal_card.grow_horizontal = Control.GROW_DIRECTION_END
		goal_card.grow_vertical = Control.GROW_DIRECTION_END
		var mid: = sz.y * 0.25
		var goal_top: = hud_bottom + 6.0
		goal_card.add_theme_stylebox_override("panel", _box(C_PANEL, C_ACCENT, 6, 6))
		if goal_card.get_child_count() > 0 and goal_card.get_child(0) is BoxContainer:
			(goal_card.get_child(0) as BoxContainer).add_theme_constant_override("separation", 2)
		if hint_label:
			hint_label.custom_minimum_size.x = maxf(140.0, col_w - 16.0)
			hint_label.max_lines_visible = 2
			hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		goal_card.offset_left = left
		goal_card.offset_top = goal_top
		goal_card.offset_right = left + col_w
		goal_card.size.x = col_w
		goal_card.offset_bottom = goal_top
		goal_card.reset_size()


		var gh: = maxf(goal_card.get_combined_minimum_size().y, goal_card.size.y)
		if goal_top + gh > mid - 2.0 and hint_label:
			hint_label.max_lines_visible = 1
			goal_card.reset_size()
			gh = maxf(goal_card.get_combined_minimum_size().y, goal_card.size.y)
		goal_card.offset_top = goal_top
		goal_card.offset_bottom = goal_top
		if goal_card.visible:
			hud_bottom = goal_top + gh
	_portrait_stack_below = hud_bottom + 6.0
	_layout_trackers(sz, safe, _portrait_stack_below)
	_portrait_stack_placing = false




func portrait_stack_below() -> float:
	return _portrait_stack_below if _portrait_stack_below > 0.0 else 96.0


func _size_shop_prompt(h: float) -> void :
	if root == null:
		return
	for c in root.get_children():
		if c.has_method("set_prompt") and c.get("prompt") is Button:
			var b: Button = c.get("prompt")
			b.custom_minimum_size = Vector2(200.0, h)


func _layout_trackers(sz: Vector2, safe: Rect2, below: float) -> void :
	var host: = get_parent()
	var sd = host.get_node_or_null("StoryDirector") if host else null
	if sd and sd.has_method("layout_tracker"):
		sd.layout_tracker(sz, safe, below)
	if root:
		for c in root.get_children():
			if c is MissionUI and c.has_method("layout_tracker"):
				c.layout_tracker(sz, safe, below)


func _sync_popup_gear() -> void :
	if settings_btn == null:
		return
	var on_base: = current in ["menu", "play", "intro"]
	settings_btn.visible = on_base and not _popup_open()


func _style_popup_button(b: Button, btn_h: float, other_fs: int, max_w: float = 0.0, allow_grow: bool = true) -> void :
	if b == null:
		return
	b.custom_minimum_size.y = btn_h
	if max_w > 1.0:
		b.custom_minimum_size.x = max_w
	b.clip_contents = false
	if not b.has_meta("title"):
		return
	var tl: Label = b.get_meta("title")
	var fs: = other_fs
	var inner_w: = (max_w - 16.0) if max_w > 1.0 else 0.0
	var single: = tl.text.find(" ") < 0
	if single:
		tl.autowrap_mode = TextServer.AUTOWRAP_OFF

		if inner_w > 1.0:
			while fs > 18 and float(fs) * 0.5 * float(tl.text.length()) > inner_w:
				fs -= 2
	else:
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.add_theme_font_size_override("font_size", fs)
	tl.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for c in b.get_children():
		if c is MarginContainer:
			c.add_theme_constant_override("margin_top", 4)
			c.add_theme_constant_override("margin_bottom", 4)
			c.add_theme_constant_override("margin_left", 4)
			c.add_theme_constant_override("margin_right", 4)
			c.set_anchors_preset(Control.PRESET_FULL_RECT)
			for v in c.get_children():
				if v is BoxContainer:
					(v as BoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
					v.size_flags_vertical = Control.SIZE_EXPAND_FILL
					v.size_flags_horizontal = Control.SIZE_EXPAND_FILL


	if not allow_grow:
		return
	var text_w: = float(fs) * 0.62 * float(tl.text.length())
	var lines: = 1.0
	if not single:
		if inner_w > 1.0 and text_w > inner_w:
			lines = 2.0
		elif inner_w <= 1.0 and fs >= 40 and tl.text.find(" ") >= 0:
			lines = 2.0
	var need: = 16.0 + 8.0 + float(fs) * 1.3 * lines

	var cap: = 72.0 if fs >= 20 else 64.0
	if allow_grow and b.custom_minimum_size.y < need:
		b.custom_minimum_size.y = minf(need, cap)


func _apply_safe_margins(box: MarginContainer, sz: Vector2, safe: Rect2, pad: float, pad_x: float) -> void :
	if box == null:
		return
	var m: Dictionary = SafeAreaLayout.margins(sz, safe)
	box.add_theme_constant_override("margin_left", int(round(float(m.left) + pad_x)))
	box.add_theme_constant_override("margin_top", int(round(float(m.top) + pad)))
	box.add_theme_constant_override("margin_right", int(round(float(m.right) + pad_x)))
	box.add_theme_constant_override("margin_bottom", int(round(float(m.bottom) + pad)))


func _layout_modal_popups(sz: Vector2, safe: Rect2) -> void :
	if sz.x <= 1.0 or sz.y <= 1.0:
		sz = Vector2(1280, 720)
	if safe.size.x <= 1.0 or safe.size.y <= 1.0:
		safe = Rect2(Vector2.ZERO, sz)
	var portrait: = sz.y > sz.x
	var small: = sz.x < 700 or sz.y < 520
	var pad: = 48.0 if portrait else (24.0 if small else 48.0)

	var pad_y: = 24.0 if portrait else pad
	var pad_x: = 16.0 if (portrait and sz.x < 500.0) else pad
	var metrics: = button_metrics(sz)
	var btn_h: float = metrics.h
	var other_fs: int = int(metrics.fs)
	var text_fs: = 44 if portrait else (18 if small else 22)
	var m: Dictionary = SafeAreaLayout.margins(sz, safe)
	var avail_w: = sz.x - float(m.left) - float(m.right) - 2.0 * pad_x
	var avail_h: = sz.y - float(m.top) - float(m.bottom) - 2.0 * pad_y
	var want_w: = avail_w if portrait else minf(700.0, maxf(260.0, avail_w))

	var note_h: = 88.0 if portrait else 64.0
	var chrome: = 58.0 + note_h + 16.0 + 32.0
	var fit_h: = (avail_h - chrome) / 4.0
	var hard_h: = btn_h if fit_h >= btn_h else minf(btn_h, maxf(56.0, fit_h))
	_apply_safe_margins(difficulty_safe, sz, safe, pad_y, pad_x)
	_apply_safe_margins(confirm_safe, sz, safe, pad_y, pad_x)
	_apply_safe_margins(game_over_safe, sz, safe, pad_y, pad_x)
	if difficulty_card:
		difficulty_card.custom_minimum_size.x = want_w
	if difficulty_box:
		difficulty_box.add_theme_constant_override("separation", 4)
	if difficulty_title:
		difficulty_title.add_theme_font_size_override("font_size", text_fs)
		difficulty_title.custom_minimum_size.x = want_w - 24.0
	if difficulty_note:
		var note_fs: = 18 if portrait else maxi(14, text_fs - 16)
		difficulty_note.add_theme_font_size_override("font_size", note_fs)
		difficulty_note.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if difficulty_note_wrap:
		difficulty_note_wrap.custom_minimum_size = Vector2(maxf(120.0, want_w - 24.0), note_h)
	if difficulty_row:
		difficulty_row.columns = 1 if portrait else 3

	var inner_card: = maxf(80.0, want_w - 32.0)
	var diff_w: = inner_card if portrait else maxf(80.0, (inner_card - 12.0) / 3.0)
	for k in difficulty_btns:
		_style_popup_button(difficulty_btns[k], hard_h, other_fs, diff_w, false)
	var action_w: = maxf(80.0, (inner_card - 6.0) / 2.0)
	_style_popup_button(difficulty_next_btn, hard_h, other_fs, action_w, false)
	_style_popup_button(difficulty_back_btn, hard_h, other_fs, action_w, false)
	if difficulty_card and difficulty_card.get_combined_minimum_size().y > avail_h:
		var over: = difficulty_card.get_combined_minimum_size().y - avail_h
		hard_h = maxf(120.0, hard_h - over / 4.0)
		for k in difficulty_btns:
			_style_popup_button(difficulty_btns[k], hard_h, other_fs, diff_w, false)
		_style_popup_button(difficulty_next_btn, hard_h, other_fs, action_w, false)
		_style_popup_button(difficulty_back_btn, hard_h, other_fs, action_w, false)
	if confirm_panel:
		confirm_panel.custom_minimum_size.x = want_w
	if confirm_title:
		confirm_title.add_theme_font_size_override("font_size", text_fs)
		confirm_title.custom_minimum_size.x = want_w - 24.0
	if confirm_text:
		confirm_text.add_theme_font_size_override("font_size", maxi(14, text_fs - 16))
		confirm_text.custom_minimum_size.x = maxf(120.0, want_w - 24.0)
	_style_popup_button(confirm_btn, btn_h, other_fs)
	_style_popup_button(confirm_keep_btn, btn_h, other_fs)
	if game_over_card:
		game_over_card.custom_minimum_size.x = want_w
	if game_over_title:
		game_over_title.add_theme_font_size_override("font_size", text_fs)
		game_over_title.custom_minimum_size.x = want_w - 24.0
	if game_over_text:
		game_over_text.add_theme_font_size_override("font_size", maxi(14, text_fs - 16))
		game_over_text.custom_minimum_size.x = maxf(120.0, want_w - 24.0)
	_style_popup_button(game_over_btn, btn_h, other_fs)


func _build_card(title: String, button_text: String, on_press: Callable) -> Array:
	var dim: = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.016, 0.012, 0.85)
	var safe: = MarginContainer.new()
	safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(safe)
	var center: = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.add_child(center)
	var card: = PanelContainer.new()
	card.custom_minimum_size = Vector2(380, 0)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var t: = _label(title, 26)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var body: = _label("", 14, C_MUTED)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 340
	v.add_child(body)
	var b: = _primary(button_text)
	b.pressed.connect(on_press)
	v.add_child(b)
	card.add_child(v)
	center.add_child(card)
	root.add_child(dim)
	return [dim, t, body, b, card, safe]



const DIFFICULTY_COLORS: = {"normal": Color("f08a24"), "hard": Color("e0302a"), "nightmare": Color("9b3fe0")}


func _tint_difficulty(b: Button, c: Color) -> void :
	var dark: = Color(c.r * 0.22, c.g * 0.22, c.b * 0.22, 0.96)
	var idle: = _box(C_BTN, c.darkened(0.25), 6, 10)
	idle.set_border_width_all(2)
	var hov: = _box(dark.lightened(0.08), c, 6, 10)
	hov.set_border_width_all(3)
	var on: = _box(c.darkened(0.35), c.lightened(0.15), 6, 10)
	on.set_border_width_all(4)
	b.add_theme_stylebox_override("normal", idle)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("focus", hov)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	var tl: Label = b.get_meta("title")
	tl.add_theme_color_override("font_color", c.lightened(0.35))


func _set_difficulty(d: String) -> void :
	difficulty = d
	for k in difficulty_btns:
		difficulty_btns[k].button_pressed = k == d
	difficulty_note.text = DIFFICULTIES[d][1]


func set_coop_status(text: String) -> void :
	if coop_status:
		var shown: = text
		if text.begins_with("Joining "):
			shown = "Joining the game server..."
		coop_status.text = shown
	if join_retry_btn:
		var failed: = text.begins_with("Could not") or text.begins_with("No host") or text.begins_with("The game server")
		join_retry_btn.visible = failed



func apply_session_reply(reply: Dictionary) -> void :
	if session_browser:
		session_browser.apply_reply(reply)

func _on_add_friend_btn() -> void :
	submit_add_friend_code()


func submit_add_friend_code() -> void :
	var code: = ""
	if friend_code_input:
		code = friend_code_input.text
	add_friend_by_code_pressed.emit(code)


func submit_add_friend_from_list(public_id: String) -> void :
	add_friend_from_list_pressed.emit(public_id)


func refresh_friends_list(owner_id: String, social: Object, roster: Array = []) -> void :
	if friends_list_host == null:
		return
	for child in friends_list_host.get_children():
		friends_list_host.remove_child(child)
		child.queue_free()
	if social != null and social.has_method("build_friends_list_ui"):
		var list: Control = social.call("build_friends_list_ui", owner_id)
		if list:
			friends_list_host.add_child(list)
		if social.has_signal("favorite_requested") and not social.favorite_requested.is_connected(_on_social_favorite_requested):
			social.favorite_requested.connect(_on_social_favorite_requested)
	if friend_roster_box == null:
		return
	for child in friend_roster_box.get_children():
		friend_roster_box.remove_child(child)
		child.queue_free()
	for entry in roster:
		var pub: = ""
		var nam: = ""
		if entry is Dictionary:
			pub = str(entry.get("public_id", ""))
			nam = str(entry.get("display_name", entry.get("name", "")))
		else:
			pub = str(entry)
		if pub == "" or pub == owner_id:
			continue

		var label_text: = nam if nam != "" else pub
		if label_text.length() == 36 and label_text.find("-") >= 0:
			label_text = "Player"
		var row: = HBoxContainer.new()
		var lab: = _label(label_text, 14)
		row.add_child(lab)
		var add_btn: = _button("Add")
		var add_id: = pub
		add_btn.pressed.connect( func():
			submit_add_friend_from_list(add_id)
		)
		row.add_child(add_btn)
		friend_roster_box.add_child(row)

func _on_social_favorite_requested(public_id: String, favored: bool) -> void :
	favorite_requested.emit(public_id, favored)


func submit_favorite(public_id: String, favored: bool) -> void :
	favorite_requested.emit(public_id, favored)



func show_menu_screen(which: String) -> void :
	if which in ["multiplayer", "private", "private_create", "private_join"]:
		which = "menu"
	menu_screen = which

	show_screen("menu")


func _apply_menu_boxes() -> void :
	var which: = menu_screen if current in ["menu", "confirm_new"] else ""
	if main_box:
		main_box.visible = which == "menu"


	if menu_heading:
		menu_heading.visible = which == "menu"
	if menu_blurb:
		menu_blurb.visible = which == "menu"
	if menu_hint:
		menu_hint.visible = false
	if multiplayer_box:
		multiplayer_box.visible = false
	if leaderboard_box:
		leaderboard_box.visible = which == "leaderboard"
	if which == "leaderboard":
		_refresh_leaderboard()
	if private_box:
		private_box.visible = false
	if private_create_box:
		private_create_box.visible = false
	if private_join_box:
		private_join_box.visible = false
	if dev_box:
		dev_box.visible = dev_menu and which == "menu"
	if host_btn:
		host_btn.visible = false
	if host_lan_btn:
		host_lan_btn.visible = false
	if join_ip:
		join_ip.visible = false
	if join_password:
		join_password.visible = false
	if join_btn:
		join_btn.visible = false
	if session_browser:
		session_browser.visible = false
	if over_btn:
		over_btn.visible = false
	if resume_btn:
		resume_btn.visible = _has_save and which == "menu"
	if quit_btn:
		quit_btn.visible = false
	if discord_btn:
		discord_btn.visible = DISCORD_URL != "" and which in ["menu", "confirm_new", "difficulty"]


func _hide_play_chrome() -> void:
	if minimap:
		minimap.visible = false
	if watch_hud:
		watch_hud.visible = false
	if weapon_bar and current != "play":
		weapon_bar.visible = false
	if fire_btn and current != "play":
		fire_btn.visible = false
	if joystick and current != "play":
		joystick.visible = false
	if hud and current != "play":
		hud.visible = false
	if field_tray and current != "play":
		field_tray.visible = false


func _quit_on_menu(_which: String) -> bool:
	return false


func _open_discord() -> void:
	if DISCORD_URL == "":
		return
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.open('%s', '_blank', 'noopener')" % DISCORD_URL)
		return
	OS.shell_open(DISCORD_URL)


func _build_discord() -> void:
	discord_btn = Button.new()
	discord_btn.name = "DiscordButton"
	discord_btn.text = "Discord"
	discord_btn.focus_mode = Control.FOCUS_NONE
	discord_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	discord_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	discord_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	discord_btn.custom_minimum_size = Vector2(112, 36)
	discord_btn.offset_left = -128
	discord_btn.offset_top = -52
	discord_btn.offset_right = -16
	discord_btn.offset_bottom = -16
	var plate: = StyleBoxFlat.new()
	plate.bg_color = Color("5865F2")
	plate.set_corner_radius_all(8)
	plate.set_content_margin_all(6)
	discord_btn.add_theme_stylebox_override("normal", plate)
	discord_btn.add_theme_stylebox_override("hover", plate)
	discord_btn.add_theme_stylebox_override("pressed", plate)
	discord_btn.add_theme_color_override("font_color", Color.WHITE)
	discord_btn.add_theme_font_size_override("font_size", 15)
	discord_btn.pressed.connect(_open_discord)
	discord_btn.visible = DISCORD_URL != ""
	root.add_child(discord_btn)


func _credits_list() -> Control:
	var box: = VBoxContainer.new()
	box.name = "CreditsList"
	box.add_theme_constant_override("separation", 10)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://credits.json"))
	if typeof(parsed) != TYPE_ARRAY:
		box.add_child(_label("Credits file missing.", 14))
		return box
	for entry in parsed:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var asset: = _label(str(entry.get("asset", "")), 16, C_TEXT)
		asset.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(asset)
		var meta: = _label("%s · %s" % [str(entry.get("author", "")), str(entry.get("license", ""))], 14, C_MUTED)
		meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(meta)
		var link: = str(entry.get("link", ""))
		if link != "":
			var link_lab: = _label(link, 13, C_ACCENT)
			link_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(link_lab)
	return box


func default_focus() -> Control:
	if online_confirm and online_confirm.visible:
		return online_confirm_no
	match menu_screen:

		"multiplayer":
			return multiplayer_back_btn
		"leaderboard":
			return leaderboard_box.get_child(leaderboard_box.get_child_count() - 1) if leaderboard_box else play_btn
		"private":
			return private_back_btn
		"private_create":
			return private_play_btn if private_play_btn else private_create_back_btn
		"private_join":
			return room_code_edit
		_:
			if resume_btn and resume_btn.visible:
				return resume_btn
			return play_btn


func _focus_menu_default() -> void :
	var n: = default_focus()
	if n != null and is_instance_valid(n) and n.visible and n.focus_mode != Control.FOCUS_NONE:
		n.grab_focus()


func menu_back() -> void :
	match menu_screen:
		"multiplayer":
			show_menu_screen("menu")
		"leaderboard":
			show_menu_screen("multiplayer")
		"private":
			show_menu_screen("multiplayer")
		"private_create", "private_join":
			show_menu_screen("private")
		_:
			pass


func show_room_code(code: String) -> void :
	if room_code_label:
		room_code_label.text = code if code != "" else "-----"


func show_room_error(text: String) -> void :
	if room_error_label:
		room_error_label.text = text
	if current != "menu" or menu_screen != "private_join":
		show_menu_screen("private_join")


func _content_safe(sz: Vector2) -> Rect2:
	var win: = Vector2(DisplayServer.window_get_size())
	var area: = DisplayServer.get_display_safe_area()
	if win.x < 2.0 or area.size.x < 2.0:
		return Rect2(Vector2.ZERO, sz)
	if absf(area.size.x - sz.x) < 4.0 and absf(area.size.y - sz.y) < 4.0:
		return area
	var sx: = sz.x / win.x
	var sy: = sz.y / win.y
	return Rect2(area.position.x * sx, area.position.y * sy, area.size.x * sx, area.size.y * sy)


func _fit_loading(sz: Vector2, safe: Rect2) -> void:
	if loading_tip:
		loading_tip.add_theme_font_size_override("font_size", TIP_FONT)
		loading_tip.custom_minimum_size.x = minf(420.0, maxf(180.0, sz.x - safe.position.x - (sz.x - safe.end.x) - 48.0))
	if loading_box:
		loading_box.offset_left = -loading_tip.custom_minimum_size.x * 0.5 if loading_tip else -160.0


func _fit_settings_panel(sz: Vector2, safe: Rect2) -> void:
	if settings_panel == null:
		return
	var right: = maxf(12.0, sz.x - safe.end.x + 8.0)
	var top: = maxf(8.0, safe.position.y + 8.0)
	var bottom: = maxf(8.0, sz.y - safe.end.y + 8.0)
	var w: = minf(360.0, maxf(220.0, sz.x - safe.position.x - right - 24.0))
	settings_panel.offset_right = -right
	settings_panel.offset_left = -right - w
	settings_panel.offset_top = top
	settings_panel.offset_bottom = -bottom


func _fit_shop_mission(sz: Vector2, safe: Rect2) -> void:
	var host: = get_parent()
	if host == null:
		return
	var shop = host.get("shop_ui")
	if shop and shop.has_method("fit_safe"):
		shop.fit_safe(sz, safe)
	var mission = host.get("mission_ui")
	if mission and mission.has_method("fit_safe"):
		mission.fit_safe(sz, safe)


func _layout_menu() -> void :
	var sz: = Vector2(1280, 720)
	var vp: = get_viewport()
	if vp:
		sz = vp.get_visible_rect().size
	layout_menu_for(sz)





func layout_menu_for(sz: Vector2) -> void :
	if menu_panel == null:
		return
	_hide_play_chrome()
	var portrait: = sz.y > sz.x
	var small: = sz.x < 700 or sz.y < 520 or sz.x > sz.y * 1.85
	var safe: = _content_safe(sz)
	var margin: = maxf(safe.position.x + 16.0, 36.0 if portrait or small else 72.0)
	menu_panel.offset_left = margin
	_fit_loading(sz, safe)
	_fit_settings_panel(sz, safe)
	var want_w: = (sz.x - 2.0 * margin) if portrait else 400.0
	menu_panel.custom_minimum_size.x = minf(want_w, maxf(260.0, sz.x - 48.0))
	if menu_title and not portrait:
		menu_title.add_theme_font_size_override("font_size", 96 if small else 190)
		menu_title.add_theme_constant_override("line_spacing", -20 if small else -46)
	elif menu_title:
		menu_title.add_theme_constant_override("line_spacing", 0)
	var metrics: = button_metrics(sz)
	var btn_h: float = float(metrics.get("menu_h", metrics.h))
	var other_fs: int = int(metrics.get("menu_fs", metrics.fs))
	var popup_h: float = metrics.h
	var popup_fs: int = int(metrics.fs)
	var sub_fs: int = int(metrics.sub)
	var text_fs: int = int(metrics.text)
	var heading_fs: int = int(metrics.heading)
	if menu_heading:
		menu_heading.add_theme_font_size_override("font_size", heading_fs)
		menu_heading.visible = menu_screen == "menu" or current == "confirm_new"
	if multiplayer_heading:
		multiplayer_heading.add_theme_font_size_override("font_size", heading_fs)
		multiplayer_heading.visible = true
	if menu_blurb:
		menu_blurb.add_theme_font_size_override("font_size", text_fs)
	for l in [menu_hint, best_label]:
		if l:
			l.add_theme_font_size_override("font_size", maxi(12, text_fs - 2))
	if menu_hint:
		menu_hint.text = _menu_hint_text(sz)
	var menu_btns: Array = [play_btn, resume_btn, multiplayer_btn, quit_btn, quick_join_btn, private_btn, leaderboard_btn, multiplayer_back_btn]
	var others: Array = [over_btn]
	for box in [private_box, private_create_box, private_join_box, leaderboard_box]:
		if box:
			for c in box.get_children():
				if c is Button and c.has_meta("title") and not menu_btns.has(c) and not others.has(c):
					others.append(c)
	for b in menu_btns:
		if b and is_instance_valid(b):
			_style_popup_button(b, btn_h, other_fs)
			var sl = b.get_meta("sub") if b.has_meta("sub") else null
			if sl:
				(sl as Label).add_theme_font_size_override("font_size", sub_fs)
	for b in others:
		if b and is_instance_valid(b):
			_style_popup_button(b, popup_h, popup_fs)
			var sl2 = b.get_meta("sub") if b.has_meta("sub") else null
			if sl2:
				(sl2 as Label).add_theme_font_size_override("font_size", sub_fs)
	if play_btn:
		_style_menu_filled(play_btn, true)
	if resume_btn:
		_style_menu_filled(resume_btn, true)
	if multiplayer_btn:
		_style_menu_filled(multiplayer_btn, false)
	if quit_btn:
		_style_menu_filled(quit_btn, false)
	if settings_btn:
		var g: = 60.0 if portrait else 52.0
		settings_btn.custom_minimum_size = Vector2(g, g)
	_refresh_join_copy()
	_layout_online_confirm(sz, _menu_layout_safe if _menu_layout_safe.size.x > 1.0 else Rect2(Vector2.ZERO, sz))
	_menu_layout_size = sz
	var use_safe: = _menu_layout_safe
	if use_safe.size.x <= 1.0 or use_safe.end.x > sz.x + 1.0 or use_safe.end.y > sz.y + 1.0:
		use_safe = Rect2(Vector2.ZERO, sz)
	_layout_input_choice(sz, use_safe)
	_layout_create_for(sz)
	preload("res://scripts/landscape_layout.gd").fit_menu(self, sz)
	if quit_btn:
		quit_btn.visible = false
	if leaderboard_btn:
		_style_menu_filled(leaderboard_btn, false)
	_PortraitFit.apply(self, sz)


func _unhandled_input(event: InputEvent) -> void :
	if current != "menu" and current != "confirm_new":
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if menu_screen != "menu":
			menu_back()
			get_viewport().set_input_as_handled()



func layout_play() -> void :
	var vp: = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720)
	if vp.x <= 0.0:
		vp = Vector2(1280, 720)
	var safe: = _content_safe(vp)
	TouchHud.apply_safe_area(self, vp, safe)
	_fit_loading(vp, safe)
	_fit_settings_panel(vp, safe)
	_fit_shop_mission(vp, safe)
	place_top_right()
	_layout_hud_chrome(vp, safe)
	_PortraitFit.apply(self, vp)
	if current != "play":
		_hide_play_chrome()


func layout_for_test(view_size: Vector2, safe: Rect2) -> void :
	if root:
		root.custom_minimum_size = view_size
		root.size = view_size
	_menu_layout_size = view_size
	_menu_layout_safe = safe
	TouchHud.apply_safe_area(self, view_size, safe)
	place_top_right()
	_layout_hud_chrome(view_size, safe)
	_layout_input_choice(view_size, safe)
	_layout_online_confirm(view_size, safe)


func set_interact_prompt(text: String) -> void :
	TouchHud.set_interact(self, text)


func set_attack_icon(weapon: String, gun_name: String = "") -> void :
	TouchHud.set_weapon_icon(self, weapon, gun_name)


func set_outlook(data: Dictionary) -> void :
	if outlook_panel == null:
		return
	var show: = bool(data.get("visible", false))
	outlook_panel.visible = show and current == "play"
	if outlook_label and show:
		var lines: Array = []
		if str(data.get("forecast", "")) != "":
			lines.append("Tonight: %s" % data.forecast)
		if str(data.get("fuel_text", "")) != "":
			lines.append(str(data.fuel_text))
		if str(data.get("refuel_hint", "")) != "":
			lines.append(str(data.refuel_hint))
		outlook_label.text = "\n".join(lines)


func _sync_touch_visibility(which: String, touch: bool) -> void :
	var on: = which == "play" and touch
	for key in ["chat_btn", "craft_btn", "ping_btn", "stakes_btn", "jump_btn", "crouch_btn", "emote_btn", "sprint_btn"]:
		var b = get(key)
		if b:
			b.visible = on
	if interact_btn and not on:
		interact_btn.visible = false
	if emote_wheel and not on:
		emote_wheel.visible = false
	if more_btn and not on:
		more_btn.visible = false
	var sz: = _menu_layout_size
	var safe: = _menu_layout_safe
	if sz.x > 1.0:
		if safe.size.x <= 1.0:
			safe = Rect2(Vector2.ZERO, sz)
		TouchHud.apply_portrait_extras(self, sz, safe)


func toggle_emote_wheel() -> void :
	if emote_wheel == null:
		return
	emote_wheel.visible = not emote_wheel.visible
	if emote_wheel.visible:
		emote_wheel.move_to_front()


func _bind_typable_fields() -> void :
	if on_screen_pad == null:
		return
	for e in TouchHud.typable_fields(self):
		on_screen_pad.attach(e)
		e.virtual_keyboard_enabled = true



func _title_font(l: Label) -> void :
	if l == null or not ResourceLoader.exists(TITLE_FONT_PATH):
		return
	var f: = load(TITLE_FONT_PATH) as Font
	if f:
		l.add_theme_font_override("font", f)

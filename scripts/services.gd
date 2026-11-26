class_name Services
extends Node



signal status_changed


const REWARDED_AD_UNIT: = "ca-app-pub-3940256099942544/5224354917"

const LEADERBOARD_NIGHTS: = ""

const LEADERBOARD_NIGHTMARE: = ""
const ACHIEVEMENTS: = {
	"first_night": "", "nights_5": "", "nights_10": "", "nights_25": "", "nights_50": "", 
	"kills_100": "", "kills_1000": "", "first_boss": "", "sledgehammer": "", "fog_night": "", "trader": "", 
	"nightmare_8": "", "nightmare_32": "", 
}
const CLOUD_FILE: = "the-last-stand-save"

var is_android: = OS.get_name() == "Android"
var signed_in: = false

var _profile: Profile
var _run_path: = ""
var _games_ready: = false
var _sign_in
var _leaderboards
var _achievements
var _snapshots
var _rewarded: RewardedAd
var _ad_loading: = false


func setup(profile: Profile, run_path: String) -> void :
	_profile = profile
	_run_path = run_path
	if not is_android:
		return
	var gps: = get_node_or_null("/root/GodotPlayGameServices")
	if gps and gps.initialize() == gps.PlayGamesPluginError.OK:
		_games_ready = true
		_sign_in = load("res://addons/GodotPlayGameServices/scripts/sign_in/sign_in_client.gd").new()
		_leaderboards = load("res://addons/GodotPlayGameServices/scripts/leaderboards/leaderboards_client.gd").new()
		_achievements = load("res://addons/GodotPlayGameServices/scripts/achievements/achievements_client.gd").new()
		_snapshots = load("res://addons/GodotPlayGameServices/scripts/snapshots/snapshots_client.gd").new()
		for c in [_sign_in, _leaderboards, _achievements, _snapshots]:
			add_child(c)
		_sign_in.user_authenticated.connect(_on_authenticated)
		_snapshots.game_loaded.connect(_on_cloud_loaded)
		_sign_in.is_authenticated()
	_request_consent()


func status_text() -> String:
	if not is_android:
		return "Available on Android"
	if not _games_ready:
		return "Google Play Games isn't available"
	return "Signed in" if signed_in else "Tap to sign in"


func sign_in() -> void :
	if _games_ready and not signed_in:
		_sign_in.sign_in()




func achieve(key: String) -> void :
	if not _profile.earned.has(key):
		_profile.earned.append(key)
		_profile.save()
	_unlock_remote(key)


func submit_nights(nights: int) -> void :
	if signed_in and LEADERBOARD_NIGHTS != "" and nights > 0 and not _profile.tampered:
		_leaderboards.submit_score(LEADERBOARD_NIGHTS, nights)



func survived_night(run: Dictionary, nights: int) -> void :
	if run.get("difficulty", "") != "nightmare":
		return
	for key in Difficulty.milestones(run, nights):
		achieve(key)
	if nights > _profile.best_nightmare_nights:
		_profile.best_nightmare_nights = nights
		_profile.save()
	submit_nightmare(nights)


func submit_nightmare(nights: int) -> void :
	if signed_in and LEADERBOARD_NIGHTMARE != "" and nights > 0 and not _profile.tampered:
		_leaderboards.submit_score(LEADERBOARD_NIGHTMARE, nights)


func _unlock_remote(key: String) -> void :
	var id: String = ACHIEVEMENTS.get(key, "")
	if signed_in and id != "" and not _profile.tampered:
		_achievements.unlock_achievement(id)


func _on_authenticated(ok: bool) -> void :
	signed_in = ok
	if ok:

		for key in _profile.earned:
			_unlock_remote(key)
		submit_nights(_profile.best_day - 1)
		submit_nightmare(_profile.best_nightmare_nights)
		_snapshots.load_game(CLOUD_FILE, false)
	status_changed.emit()




func upload() -> void :

	if not signed_in or _profile.save_locked:
		return
	var run_text: = ""
	if FileAccess.file_exists(_run_path):
		run_text = FileAccess.get_file_as_string(_run_path)
	var data: = {"profile": _profile.to_dict(), "run": run_text}
	_snapshots.save_game(CLOUD_FILE, "Bad Juju progress", JSON.stringify(data).to_utf8_buffer(), 0, _profile.best_day)



func _on_cloud_loaded(snapshot) -> void :
	if snapshot == null or snapshot.content.is_empty():
		upload()
		return
	var d = JSON.parse_string(snapshot.content.get_string_from_utf8())
	if typeof(d) != TYPE_DICTIONARY:
		push_error("Cloud save is unreadable; keeping local progress")
		return
	if typeof(d.get("profile")) == TYPE_DICTIONARY:
		_profile.merge_cloud(d.profile)
	var run_text: String = d.get("run", "")
	if run_text != "" and not FileAccess.file_exists(_run_path):
		var parsed = JSON.parse_string(Profile.body_of(run_text))
		if typeof(parsed) == TYPE_DICTIONARY and Profile.is_tampered(run_text, parsed):
			_profile.tampered = true
			_profile.save()
		Profile.write_atomic(_run_path, run_text)
	upload()
	status_changed.emit()





func show_rewarded(on_reward: Callable) -> bool:
	if _rewarded == null:
		_load_rewarded()
		return false
	var listener: = OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = func(_item: RewardedItem) -> void : on_reward.call()
	_rewarded.show(listener)
	return true


func _request_consent() -> void :
	UserMessagingPlatform.consent_information.update(ConsentRequestParameters.new(), _on_consent_info, _on_consent_error)


func _on_consent_info() -> void :
	var info: = UserMessagingPlatform.consent_information
	if info.get_is_consent_form_available() and info.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
		UserMessagingPlatform.load_consent_form(_on_consent_form_loaded, _on_consent_error)
	else:
		_init_ads()


func _on_consent_form_loaded(form: ConsentForm) -> void :
	form.show(_on_consent_error)



func _on_consent_error(_error: FormError) -> void :
	_init_ads()


var _ads_initialized: = false



func _init_ads() -> void :
	var listener: = OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_status: InitializationStatus) -> void :
		_ads_initialized = true
		_load_rewarded()
	MobileAds.initialize(listener)


func _load_rewarded() -> void :
	if not is_android or not _ads_initialized or _ad_loading or _rewarded != null:
		return
	_ad_loading = true
	var cb: = RewardedAdLoadCallback.new()
	cb.on_ad_loaded = _on_ad_loaded
	cb.on_ad_failed_to_load = _on_ad_failed
	RewardedAdLoader.new().load(REWARDED_AD_UNIT, AdRequest.new(), cb)


func _on_ad_loaded(ad: RewardedAd) -> void :
	_ad_loading = false
	_rewarded = ad
	var fsc: = FullScreenContentCallback.new()
	fsc.on_ad_dismissed_full_screen_content = _on_ad_closed
	fsc.on_ad_failed_to_show_full_screen_content = func(_e: AdError) -> void : _on_ad_closed()
	ad.full_screen_content_callback = fsc


func _on_ad_failed(error: LoadAdError) -> void :
	_ad_loading = false
	push_warning("Rewarded ad failed to load: %s" % error.message)
	get_tree().create_timer(30.0).timeout.connect(_load_rewarded)


func _on_ad_closed() -> void :
	if _rewarded:
		_rewarded.destroy()
		_rewarded = null
	_load_rewarded()

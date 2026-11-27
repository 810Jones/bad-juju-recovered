class_name CoopSession
extends Node
# Co-op session. A join that never connects fails with a short message instead of staying on "Joining".






signal status_changed(text: String)
signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)
signal snapshot_received(state: Dictionary)
signal welcome_received(info: Dictionary)
signal friends_view_received(view: Dictionary)
signal join_failed(reason: String)
signal chat_received(sender_name: String, text: String)

signal voice_frame_received(slot: int, public_id: String, frame: PackedByteArray)

signal mute_list_received(list: Array)
signal session_reply(reply: Dictionary)
signal session_world_closed(session_id: String)
signal session_member_left(session_id: String, slot: int)
signal scope_changed(slot: int, in_home: bool)

const DEFAULT_PORT: = 28713
const DEFAULT_WS_PORT: = 28714

const DEFAULT_WS_BACKEND_PORT: = 28715
const LIVE_HOST: = "badjuju.nsgnetwork.org"
const LIVE_WSS_URL: = "wss://badjuju.nsgnetwork.org/ws"
const WS_ID_BASE: = 10000
const MAX_PEERS: = 8
const MAX_PEERS_LIMIT: = 64
const AUTH_DEADLINE_SEC: = 5.0
const AUTH_DEADLINE_WS_SEC: = 20.0
const MAX_AUTH_FAILS: = 3
const AUTH_LOCKOUT_SEC: = 15.0
const AUTH_FAIL_RESET_SEC: = 15.0
const AUTH_DENY_FLUSH_SEC: = 0.25
const MAX_PENDING_PER_IP: = 2


const PENDING_GLOBAL_FACTOR: = 4


const WS_HANDSHAKE_TIMEOUT_SEC: = 15.0
const MAX_VERIFIER_ENTRIES: = 256
const MAX_NEW_IDENTITIES_PER_IP_PER_MIN: = 32
const SNAPSHOT_INTERVAL: = 0.1
const PROTOCOL: = 2
const MAX_NAME_LEN: = 20
const MAX_MESSAGE_BYTES: = 4096
const MAX_SNAPSHOT_BYTES: = 131072
const MAX_MOVE_PACKETS_PER_SEC: = 30
const MAX_ACTION_PACKETS_PER_SEC: = 20
const CHAT_MAX_CHARS: = 200
const CHAT_RAW_MAX: = 512
const CHAT_HISTORY_LEN: = 6
const CHAT_BURST: = 3
const CHAT_RATE_PER_SEC: = 1.0
const MAX_LEAVE_PACKETS_PER_SEC: = 1
const MAX_MOD_PACKETS_PER_SEC: = 8
const MAX_NEW_IDENTITIES_GLOBAL_PER_MIN: = 64
const CHANNEL_RELIABLE: = 0
const CHANNEL_MOVE: = 1
const CHANNEL_VOICE: = 2
const CHANNEL_COUNT: = 3
const VOICE_RELAY: = preload("res://scripts/voice_relay.gd")
const REJOIN_TOKEN_PATH: = "user://coop_rejoin.token"
const MOVE_SEND_INTERVAL: = 1.0 / 30.0
const SHOP_DOOR_RANGE: = 5.0
const DEPART_GRACE_SEC: = 60.0
const JOIN_TIMEOUT_SEC: = 10.0
const JOIN_TIMEOUT_WS_SEC: = 12.0
const SESSIONS_REGISTRY: = preload("res://scripts/coop_sessions.gd")
const SESSION_WORLDS: = preload("res://scripts/session_worlds.gd")
const SESSION_ACTIONS: = ["fire", "build", "shop", "throw", "eat", "medicine", "interact", "swap"]

enum Role{SOLO, HOST, CLIENT, DEDICATED}

var role: Role = Role.SOLO
var port: int = DEFAULT_PORT
var bind_ip: String = "127.0.0.1"
var peer: ENetMultiplayerPeer

var ws_peer: WebSocketMultiplayerPeer

var ws_port: int = 0
var ws_url: String = ""

var ws_bind: String = ""
var _ws_native_to_logical: Dictionary = {}
var _enet_native_to_logical: Dictionary = {}
var _logical_to_native: Dictionary = {}
var _route_kind: Dictionary = {}
var _next_ws_logical: int = WS_ID_BASE
var local_id: int = 0
var token: String = ""
var players: Dictionary = {}
var tick: int = 0
var _snap_timer: float = 0.0
var _pending_input: Dictionary = {}
var _join_sent: bool = false
var last_snapshot: Dictionary = {}

var enet_to_slot: Dictionary = {}
var _rate: Dictionary = {}
var join_password: = ""
var password_required: = false
var player_name: = ""
var player_id: = ""
var moderation: Object = null

var install_secret: = ""
var public_id: = ""

var _secret_verifiers: Dictionary = {}
var _server_salt: PackedByteArray = PackedByteArray()
var identity_store_ok: = true
var identity_store_error: = ""
var _new_identity_binds: Dictionary = {}
const SERVER_SALT_PATH: = "user://coop_server_salt"
const VERIFIER_PATH: = "user://coop_secret_verifiers.json"
const PUBLIC_ID_CHARS: = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
var social: Social
var last_friends_view: Dictionary = {}
var friends_views_received: Array = []
var depart_grace: float = DEPART_GRACE_SEC
var packets_dropped: int = 0
var outbound_bytes: int = 0
var outbound_packets: int = 0
var snapshots_oversize_logged: int = 0
var join_timeout: float = JOIN_TIMEOUT_SEC

var _join_timeout_before_ws: float = -1.0
var _join_started_msec: int = 0
var _saw_connected: bool = false
var _host_gone_emitted: bool = false
var pack_state: Callable = Callable()
var apply_remote_input: Callable = Callable()
var apply_remote_action: Callable = Callable()
var _challenges: Dictionary = {}
var _pending_auth: Dictionary = {}
var _auth_fails: Dictionary = {}
var _awaiting_challenge: bool = false
var _move_send_acc: float = 0.0
var _pending_actions: Array = []
var _action_rate: Dictionary = {}
var _leave_rate: Dictionary = {}
var _mod_rate: Dictionary = {}
var _new_identity_global: Array = []
var _last_challenge_nonce: = ""
var _pending_disconnects: Dictionary = {}
var _peer_ips: Dictionary = {}
var _peer_socket_override: Dictionary = {}
var _peer_xff_override: Dictionary = {}
var auth_lockout_sec: = AUTH_LOCKOUT_SEC
var auth_fail_reset_sec: = AUTH_FAIL_RESET_SEC
var auth_deny_flush_sec: = AUTH_DENY_FLUSH_SEC
var max_pending_per_ip: = MAX_PENDING_PER_IP


var max_peers: int = MAX_PEERS


var session_id: = ""
var voice_relayed: = 0
var voice_dropped: = 0
var voice_now_override: = -1.0
var _voice_rate: Dictionary = {}

var my_muted: Array = []


var auth_now_override: = -1.0

var chat_history: Array = []
var _chat_open: = false
var _chat_bucket: Dictionary = {}


var idle_tick: = false
var idle_tick_hz: = 2
var idle_tick_delay_sec: = 2.0
var _idle_empty_since: = -1.0

var sessions = null
var session_identity: Callable = Callable()
var session_friends_check: Callable = Callable()
var session_core_writer: Callable = Callable()
var session_worlds = null
var pack_state_for_session: Callable = Callable()
var apply_session_input: Callable = Callable()
var apply_session_action: Callable = Callable()
var _home_flags: Dictionary = {}



static func bind_error(ip: String) -> String:
	var s: = ip.strip_edges()
	if s == "":
		return "Refused bind: address is empty"
	if s == "0.0.0.0" or s == "::" or s == "[::]":
		return "Refused bind to all interfaces: %s" % s
	if not is_valid_ipv4(s):
		return "Refused bind: not a valid IPv4 address: %s" % s
	return ""


static func is_valid_ipv4(ip: String) -> bool:
	var s: = ip.strip_edges()
	if s == "" or ":" in s:
		return false
	var parts: = s.split(".")
	if parts.size() != 4:
		return false
	for part in parts:
		if part == "" or not part.is_valid_int():
			return false
		if part.length() > 1 and part.begins_with("0"):
			return false
		var n: = int(part)
		if n < 0 or n > 255:
			return false
	return true


static func is_valid_peer_ip(ip: String) -> bool:
	var s: = _canonical_ip(ip)
	if s == "":
		return false
	if is_valid_ipv4(s):
		return true

	return ":" in s and s.is_valid_ip_address()


static func _canonical_ip(ip: String) -> String:
	var s: = ip.strip_edges()
	if s.begins_with("[") and s.ends_with("]") and s.length() >= 2:
		s = s.substr(1, s.length() - 2)
	return s.strip_edges()


static func _strip_optional_port(ip: String) -> String:
	var s: = ip.strip_edges()
	if s.begins_with("[") and "]" in s:
		var close: = s.find("]")
		var inside: = s.substr(1, close - 1)
		return inside
	if is_valid_ipv4(s):
		return s
	if s.count(":") == 1 and is_valid_ipv4(s.get_slice(":", 0)):
		return s.get_slice(":", 0)
	return s


static func is_trusted_proxy_socket(ip: String) -> bool:
	var s: = _canonical_ip(ip).to_lower()
	if s == "127.0.0.1":
		return true
	if s == "::1" or s == "0:0:0:0:0:0:0:1":
		return true
	if s == "::ffff:127.0.0.1" or s == "0:0:0:0:0:ffff:127.0.0.1":
		return true
	return false


static func last_xff_hop(header: String) -> String:
	var raw: = header.strip_edges()
	if raw == "":
		return ""
	var parts: = raw.split(",")
	var last: = parts[parts.size() - 1].strip_edges()
	if last.begins_with("\"") and last.ends_with("\"") and last.length() >= 2:
		last = last.substr(1, last.length() - 2).strip_edges()
	last = _strip_optional_port(last)
	var canon: = _canonical_ip(last)
	if is_valid_peer_ip(canon):
		return canon
	return ""


static func _first_url_token(rest: String) -> String:
	var cut: = rest
	var end: = rest.length()
	for sep in ["/", "?", "#"]:
		var p: = rest.find(sep)
		if p >= 0 and p < end:
			end = p
	if end < rest.length():
		cut = rest.substr(0, end)
	return cut


static func xff_from_requested_url(url: String) -> String:
	var u: = url.strip_edges()
	if u == "":
		return ""
	var marker: = "/xff/"
	var idx: = u.find(marker)
	if idx >= 0:
		var token: = _first_url_token(u.substr(idx + marker.length())).uri_decode().strip_edges()
		var canon: = _canonical_ip(_strip_optional_port(token))
		if is_valid_peer_ip(canon):
			return canon
	var q: = u.find("?")
	if q >= 0:
		var query: = u.substr(q + 1)
		var hash_at: = query.find("#")
		if hash_at >= 0:
			query = query.substr(0, hash_at)
		for part in query.split("&"):
			if part.begins_with("xff="):
				var token: = part.substr(4).uri_decode().strip_edges()
				var canon: = _canonical_ip(_strip_optional_port(token))
				if is_valid_peer_ip(canon):
					return canon
	return ""


static func effective_peer_ip(socket_ip: String, xff_header: String) -> String:
	var socket: = _canonical_ip(socket_ip)
	if is_trusted_proxy_socket(socket):
		var hop: = last_xff_hop(xff_header)
		if hop != "":
			return hop
	return socket


static func resolve_ws_peer_ip(socket_ip: String, xff_header: String, requested_url: String = "") -> String:
	var header: = xff_header
	if header.strip_edges() == "" and requested_url.strip_edges() != "":
		var from_url: = xff_from_requested_url(requested_url)
		if from_url != "":
			header = from_url
	return effective_peer_ip(socket_ip, header)


static func ws_bind_from_args(args: PackedStringArray) -> String:
	var found: = ""
	for a in args:
		if a.begins_with("--ws-bind="):
			found = a.substr("--ws-bind=".length()).strip_edges()
	return found


func ws_listen_ip() -> String:
	var s: = ws_bind.strip_edges()
	if s == "":
		return bind_ip
	return s


func debug_set_peer_endpoint(logical_id: int, socket_ip: String, xff_header: String = "") -> void :
	_peer_ips.erase(logical_id)
	_peer_socket_override[logical_id] = socket_ip
	_peer_xff_override[logical_id] = xff_header


func debug_insert_pending_auth(logical_id: int, started_at: float, kind: String = "enet") -> void :

	if not OS.is_debug_build():
		return
	_pending_auth[logical_id] = started_at
	if kind != "":
		_route_kind[logical_id] = kind


func auth_deadline_sec_for(enet_id: int) -> float:
	if _is_ws_id(enet_id):
		return AUTH_DEADLINE_WS_SEC
	return AUTH_DEADLINE_SEC




static func quick_join_target(platform_web: bool, ws_url_override: String = "", host_override: String = "", port_override: int = 0) -> Dictionary:
	if platform_web:
		var url: = ws_url_override.strip_edges() if ws_url_override.strip_edges() != "" else LIVE_WSS_URL
		return {"kind": "ws", "url": url}
	if ws_url_override.strip_edges() != "" and host_override.strip_edges() == "" and port_override <= 0:
		return {"kind": "ws", "url": ws_url_override.strip_edges()}
	var host: = host_override.strip_edges() if host_override.strip_edges() != "" else LIVE_HOST
	var port: = port_override if port_override > 0 else DEFAULT_PORT
	return {"kind": "enet", "host": host, "port": port}


static func lan_ipv4() -> String:
	for address in IP.get_local_addresses():
		if not address.is_valid_ip_address():
			continue
		if ":" in address:
			continue
		if address.begins_with("127.") or address.begins_with("169.254."):
			continue
		return address
	return ""


func is_authority() -> bool:
	return role == Role.HOST or role == Role.DEDICATED


func is_networked() -> bool:
	return role != Role.SOLO


func is_solo() -> bool:
	return role == Role.SOLO


func start_host(p_port: int = DEFAULT_PORT, p_bind: String = "127.0.0.1") -> Error:
	return _listen(Role.HOST, p_port, p_bind)


func start_dedicated(p_port: int = DEFAULT_PORT, p_bind: String = "127.0.0.1") -> Error:
	return _listen(Role.DEDICATED, p_port, p_bind)


func set_max_peers(n: int) -> void :
	max_peers = clampi(n, 1, MAX_PEERS_LIMIT)


func _apply_max_peers_arg() -> void :
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--max-peers="):
			set_max_peers(int(a.substr("--max-peers=".length())))
			print("COOP max_peers=%d" % max_peers)
			return


func require_join_password() -> Error:


	if not OS.has_environment("BADJUJU_JOIN_PASSWORD_FILE"):
		password_required = false
		join_password = ""
		return OK
	var path: = OS.get_environment("BADJUJU_JOIN_PASSWORD_FILE")
	var msg: = "Dedicated server password file is missing, unreadable, or empty"
	if path.strip_edges() == "":
		status_changed.emit(msg)
		printerr(msg)
		print(msg)
		return ERR_UNCONFIGURED
	var err: = load_join_password_file(path)
	if err != OK or join_password == "":
		status_changed.emit(msg)
		printerr(msg)
		print(msg)
		return err if err != OK else ERR_INVALID_DATA
	return OK


func _listen(p_role: Role, p_port: int, p_bind: String) -> Error:
	var refused: = bind_error(p_bind)
	if refused != "":
		status_changed.emit(refused)
		printerr(refused)
		print(refused)
		return ERR_INVALID_PARAMETER
	_close()

	SaveBackups.snapshot_server_files()
	if p_role == Role.DEDICATED:
		var required: = require_join_password()
		if required != OK:
			return required
	else:
		password_required = false
		load_join_password_from_env()
	_secret_verifiers.clear()
	_server_salt = PackedByteArray()
	_new_identity_binds.clear()
	_new_identity_global.clear()
	identity_store_ok = true
	identity_store_error = ""
	if not _load_identity_store():
		var store_msg: = identity_store_error if identity_store_error != "" else "Identity store unreadable"
		status_changed.emit(store_msg)
		printerr(store_msg)
		return ERR_FILE_CORRUPT
	peer = ENetMultiplayerPeer.new()
	peer.set_bind_ip(p_bind)
	_apply_max_peers_arg()
	var err: = peer.create_server(p_port, max_peers, CHANNEL_COUNT)
	if err != OK:
		status_changed.emit("Could not host on %s:%d (%s)" % [p_bind, p_port, error_string(err)])
		peer = null
		return err
	peer.peer_connected.connect(_on_enet_connected)
	peer.peer_disconnected.connect(_on_enet_disconnected)
	role = p_role
	port = p_port
	bind_ip = p_bind
	local_id = 1
	token = _new_token()
	session_id = ""
	tick = 0
	players.clear()
	enet_to_slot.clear()
	_rate.clear()
	_action_rate.clear()
	_leave_rate.clear()
	_mod_rate.clear()
	_challenges.clear()
	if p_role == Role.HOST:
		_ensure_local_identity(true)
		var host_pub: = _bind_identity(player_id, _secret_verifier_hex(install_secret))
		public_id = host_pub
		players[1] = _blank_player(1, token, player_name, player_id, host_pub, false)
	_ensure_moderation()
	_ensure_social()
	if (moderation != null and not bool(moderation.store_ok)) or (social != null and bool(social.get("_store_locked"))):
		var store_msg: = "Social or moderation store unreadable"
		if moderation != null and str(moderation.store_error) != "":
			store_msg = str(moderation.store_error)
		status_changed.emit(store_msg)
		printerr(store_msg)
		_close()
		return ERR_FILE_CORRUPT
	if p_role == Role.HOST:
		_social_on_join(1)
	_sessions_start()
	if p_role == Role.DEDICATED:
		var ws_err: = _listen_ws()
		if ws_err != OK:
			return ws_err
	if p_role == Role.DEDICATED and not password_required:
		print("OPEN SERVER: no join password")
		status_changed.emit("OPEN SERVER: no join password")
	if p_role == Role.DEDICATED and ws_port > 0:
		status_changed.emit("Hosting on %s:%d (ws %d)" % [bind_ip, port, ws_port])
	else:
		status_changed.emit("Hosting on %s:%d" % [bind_ip, port])
	return OK


func join(ip: String, p_port: int = DEFAULT_PORT, p_token: String = "", p_password: String = "") -> Error:
	var target: = ip.strip_edges()
	if target == "" or target == "0.0.0.0":
		join_failed.emit("Invalid join address")
		return ERR_INVALID_PARAMETER



	var kept: = p_token if p_token != "" else token
	_close()
	peer = ENetMultiplayerPeer.new()
	var err: = peer.create_client(target, p_port, CHANNEL_COUNT)
	if err != OK:
		status_changed.emit("Could not join %s:%d (%s)" % [target, p_port, error_string(err)])
		peer = null
		return err
	role = Role.CLIENT
	port = p_port
	bind_ip = target
	token = kept
	if p_password != "":
		join_password = p_password
	local_id = 0
	_join_sent = false
	_awaiting_challenge = not join_password.is_empty()
	_join_started_msec = Time.get_ticks_msec()

	if _join_timeout_before_ws >= 0.0:
		join_timeout = _join_timeout_before_ws
		_join_timeout_before_ws = -1.0
	_saw_connected = false
	_host_gone_emitted = false
	_pending_actions.clear()
	_move_send_acc = MOVE_SEND_INTERVAL
	players.clear()
	status_changed.emit("Joining %s:%d" % [target, port])
	return OK


func _has_transport() -> bool:
	return peer != null or ws_peer != null


func _client_mp() -> MultiplayerPeer:
	if ws_peer != null:
		return ws_peer
	return peer


func _client_connected() -> bool:
	var mp: = _client_mp()
	return mp != null and mp.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _is_ws_id(logical_id: int) -> bool:
	return str(_route_kind.get(logical_id, "")) == "ws"


func _native_id(logical_id: int) -> int:
	if role == Role.CLIENT:
		return logical_id
	if _logical_to_native.has(logical_id):
		return int(_logical_to_native[logical_id])
	return logical_id


func _mp_for(logical_id: int) -> MultiplayerPeer:
	if role == Role.CLIENT:
		return _client_mp()
	if str(_route_kind.get(logical_id, "")) == "ws":
		return ws_peer
	return peer


func _alloc_logical(preferred: int = 0) -> int:
	if preferred > 1 and not _logical_to_native.has(preferred):
		return preferred
	var n: = _next_ws_logical
	while n <= 1 or _logical_to_native.has(n):
		n += 1
	_next_ws_logical = n + 1
	return n


func _register_route(kind: String, native_id: int, preferred: int = 0) -> int:
	var logical: = _alloc_logical(preferred)
	_route_kind[logical] = kind
	_logical_to_native[logical] = native_id
	if kind == "ws":
		_ws_native_to_logical[native_id] = logical
	else:
		_enet_native_to_logical[native_id] = logical
	return logical


func _unregister_route(logical_id: int) -> void :
	var native: = int(_logical_to_native.get(logical_id, 0))
	var kind: = str(_route_kind.get(logical_id, ""))
	_logical_to_native.erase(logical_id)
	_route_kind.erase(logical_id)
	if kind == "ws":
		_ws_native_to_logical.erase(native)
	elif kind == "enet":
		_enet_native_to_logical.erase(native)


func _listen_ws() -> Error:
	_close_ws()
	if ws_port <= 0:
		return OK
	if ws_port > 65535:
		var bad: = "Invalid --ws-port"
		status_changed.emit(bad)
		printerr(bad)
		_close()
		return ERR_INVALID_PARAMETER
	var addr: = ws_listen_ip()
	var refused: = bind_error(addr)
	if refused != "":
		status_changed.emit(refused)
		printerr(refused)
		print(refused)
		_close()
		return ERR_INVALID_PARAMETER
	ws_peer = WebSocketMultiplayerPeer.new()
	var err: = ws_peer.create_server(ws_port, addr)
	if err != OK:
		var msg: = "Could not listen for WebSocket on %s:%d (%s)" % [addr, ws_port, error_string(err)]
		status_changed.emit(msg)
		printerr(msg)
		print(msg)
		_close()
		return err
	ws_peer.peer_connected.connect(_on_ws_connected)
	ws_peer.peer_disconnected.connect(_on_ws_disconnected)
	print("WS SERVER: %s:%d" % [addr, ws_port])
	status_changed.emit("WS SERVER: %s:%d" % [addr, ws_port])
	return OK


func _close_ws() -> void :
	if ws_peer:
		if ws_peer.peer_connected.is_connected(_on_ws_connected):
			ws_peer.peer_connected.disconnect(_on_ws_connected)
		if ws_peer.peer_disconnected.is_connected(_on_ws_disconnected):
			ws_peer.peer_disconnected.disconnect(_on_ws_disconnected)
		ws_peer.close()
	ws_peer = null
	_ws_native_to_logical.clear()
	_next_ws_logical = WS_ID_BASE
	_peer_socket_override.clear()
	_peer_xff_override.clear()


func _on_ws_connected(native_id: int) -> void :
	var logical: = _register_route("ws", native_id)
	_on_connected(logical)


func _on_ws_disconnected(native_id: int) -> void :
	var logical: = int(_ws_native_to_logical.get(native_id, 0))
	if logical != 0:
		_on_disconnected(logical)


func _on_enet_connected(native_id: int) -> void :
	var logical: = _register_route("enet", native_id, native_id)
	_on_connected(logical)


func _on_enet_disconnected(native_id: int) -> void :
	var logical: = int(_enet_native_to_logical.get(native_id, 0))
	if logical != 0:
		_on_disconnected(logical)



func join_websocket(url: String, p_token: String = "", p_password: String = "") -> Error:
	var target: = url.strip_edges()
	if not target.begins_with("ws://") and not target.begins_with("wss://"):
		join_failed.emit("Invalid WebSocket URL")
		return ERR_INVALID_PARAMETER
	var kept: = p_token if p_token != "" else token
	_close()
	ws_peer = WebSocketMultiplayerPeer.new()
	ws_peer.handshake_timeout = WS_HANDSHAKE_TIMEOUT_SEC
	var err: = ws_peer.create_client(target)
	if err != OK:
		status_changed.emit("Could not join %s (%s)" % [target, error_string(err)])
		ws_peer = null
		return err
	role = Role.CLIENT
	ws_url = target
	port = _port_from_ws_url(target)
	bind_ip = target
	token = kept
	if p_password != "":
		join_password = p_password
	local_id = 0
	_join_sent = false
	_awaiting_challenge = not join_password.is_empty()
	_join_started_msec = Time.get_ticks_msec()
	if _join_timeout_before_ws < 0.0:
		_join_timeout_before_ws = join_timeout
	join_timeout = JOIN_TIMEOUT_WS_SEC
	_saw_connected = false
	_host_gone_emitted = false
	_pending_actions.clear()
	_move_send_acc = MOVE_SEND_INTERVAL
	players.clear()
	status_changed.emit("Joining %s" % target)
	return OK



func _join_target_label() -> String:


	if not ws_url.is_empty():
		return ws_url
	if bind_ip.begins_with("ws://") or bind_ip.begins_with("wss://"):
		return bind_ip
	return "%s:%d" % [bind_ip, port]


func _port_from_ws_url(url: String) -> int:
	var rest: = url
	if rest.begins_with("ws://"):
		rest = rest.substr(5)
	elif rest.begins_with("wss://"):
		rest = rest.substr(6)
	var hostport: = rest.split("/")[0]
	if hostport.begins_with("["):
		var rb: = hostport.find("]")
		if rb >= 0 and rb + 2 < hostport.length() and hostport[rb + 1] == ":":
			var n: = int(hostport.substr(rb + 2))
			return n if n > 0 else DEFAULT_WS_PORT
		return DEFAULT_WS_PORT
	var colon: = hostport.rfind(":")
	if colon >= 0:
		var n2: = int(hostport.substr(colon + 1))
		return n2 if n2 > 0 else DEFAULT_WS_PORT
	return DEFAULT_WS_PORT



func load_join_password_file(path: String) -> Error:
	password_required = true
	join_password = ""
	if path.strip_edges() == "":
		return ERR_INVALID_PARAMETER
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ERR_CANT_OPEN
	var line: = ""
	while not f.eof_reached():
		line = f.get_line().strip_edges()
		if line != "" and not line.begins_with("#"):
			break
	f.close()
	if line == "":
		return ERR_INVALID_DATA
	join_password = line
	return OK


func load_join_password_from_env() -> Error:
	var path: = OS.get_environment("BADJUJU_JOIN_PASSWORD_FILE")
	if path.strip_edges() == "":
		return OK
	return load_join_password_file(path)


func stop() -> void :
	if is_authority() and social != null:
		for id in players.keys():
			if players[id].get("connected", false):
				_social_on_leave(int(id))
	_close()
	role = Role.SOLO
	status_changed.emit("")


func set_local_input(move: Vector2, fire: bool = false, extra: Dictionary = {}) -> void :
	var payload: = extra.duplicate()
	payload["move"] = move.limit_length(1.0)
	payload["fire"] = fire
	_pending_input = payload




func send_action(act: String, extra: Dictionary = {}) -> void :
	if role != Role.CLIENT or not _has_transport() or act == "":
		return
	var msg: = extra.duplicate()
	msg["t"] = "action"
	msg["act"] = act
	_pending_actions.append(msg)
	_flush_actions()


func _flush_actions() -> void :
	if role != Role.CLIENT or not _has_transport():
		return
	if not _client_connected():
		return
	if local_id == 0:
		return
	while not _pending_actions.is_empty():
		_send_to(1, _pending_actions.pop_front(), true)


func pop_inputs() -> Dictionary:
	var out: = {}
	for id in players:
		var p: Dictionary = players[id]
		if p.get("connected", false):
			out[id] = p.get("input", {"move": Vector2.ZERO, "fire": false})
	return out


func receive_network(delta: float = 0.016) -> void :
	if role == Role.SOLO or not _has_transport():
		return
	if peer:
		peer.poll()
	if ws_peer:
		ws_peer.poll()
	if is_authority():
		_flush_pending_disconnects()
		_tick_auth_deadlines()
		_recv_host()
		_update_idle_tick()
		if role == Role.HOST and not _pending_input.is_empty():
			if players.has(1):
				players[1]["input"] = _pending_input
		if sessions_isolating():
			_route_session_inputs()
		elif apply_remote_input.is_valid():
			for id in players:
				if id == 1 and role == Role.HOST:
					continue
				var p: Dictionary = players[id]
				if p.get("connected", false):
					apply_remote_input.call(id, p.get("input", {}))
	else:
		_tick_client(delta)


func _tick_client(delta: float = 0.016) -> void :
	var mp: = _client_mp()
	if mp == null:
		_fail_if_join_waited()
		return
	var st: = mp.get_connection_status()
	if st == MultiplayerPeer.CONNECTION_CONNECTED:
		if not _saw_connected and peer != null:
			_steady_throttle(peer.get_peer(1))
		_saw_connected = true
		_recv_client(false)
		if _client_connected() and local_id != 0:
			_move_send_acc += maxf(delta, 0.0)
			if _move_send_acc >= MOVE_SEND_INTERVAL:
				_move_send_acc = 0.0
				_send_to(1, {"t": "input", "input": _pending_input}, false)
			_flush_actions()
		return


	_recv_client(true)
	if _host_gone_emitted or role == Role.SOLO:
		return
	if _saw_connected or local_id != 0:

		if local_id == 0 and not join_password.is_empty():
			_notify_host_gone("Join refused")
		else:
			_notify_host_gone("The host left the game")
		return
	var waited: = (Time.get_ticks_msec() - _join_started_msec) / 1000.0
	if _join_started_msec > 0 and waited >= join_timeout:
		_notify_host_gone("Could not reach the game server. Retry.")


func _fail_if_join_waited() -> void:
	if _host_gone_emitted or role == Role.SOLO or _join_started_msec <= 0:
		return
	var waited: = (Time.get_ticks_msec() - _join_started_msec) / 1000.0
	if waited >= join_timeout:
		_notify_host_gone("Could not reach the game server. Retry.")


func _notify_host_gone(msg: String) -> void :
	if _host_gone_emitted:
		return
	_host_gone_emitted = true
	print("coop: %s" % msg)
	join_failed.emit(msg)
	status_changed.emit(msg)
	_close()
	role = Role.SOLO


func send_snapshots(delta: float) -> void :
	if not is_authority() or not _has_transport():
		return
	_snap_timer += delta
	if _snap_timer >= SNAPSHOT_INTERVAL:
		_snap_timer = 0.0
		_broadcast_snapshot()


func tick_network(delta: float) -> void :
	receive_network(delta)
	tick_session_worlds(delta)
	if is_authority():
		if moderation != null and moderation.has_method("tick"):
			moderation.tick(delta)
		cleanup_departed()
		send_snapshots(delta)


func _close() -> void :
	if peer:
		if peer.peer_connected.is_connected(_on_enet_connected):
			peer.peer_connected.disconnect(_on_enet_connected)
		if peer.peer_disconnected.is_connected(_on_enet_disconnected):
			peer.peer_disconnected.disconnect(_on_enet_disconnected)
		peer.close()
	peer = null
	_close_ws()
	_enet_native_to_logical.clear()
	_logical_to_native.clear()
	_route_kind.clear()
	ws_url = ""
	local_id = 0
	tick = 0
	_snap_timer = 0.0
	_pending_input = {}
	_join_sent = false
	last_snapshot = {}
	enet_to_slot.clear()
	_rate.clear()
	_action_rate.clear()
	_leave_rate.clear()
	_mod_rate.clear()
	_challenges.clear()
	_pending_auth.clear()
	_auth_fails.clear()
	_pending_disconnects.clear()
	_peer_ips.clear()
	_pending_actions.clear()
	_chat_bucket.clear()
	chat_history.clear()
	_chat_open = false
	password_required = false
	_awaiting_challenge = false
	_set_idle_tick(false)
	_idle_empty_since = -1.0
	_last_challenge_nonce = ""
	_move_send_acc = 0.0
	session_id = ""
	_voice_rate.clear()
	my_muted = []
	sessions = null
	session_worlds = null
	_home_flags.clear()


func slot_for_enet(enet_id: int) -> int:
	return int(enet_to_slot.get(enet_id, 0))


func _bind_enet(enet_id: int, slot: int) -> void :
	var stale: Array[int] = []
	for e in enet_to_slot:
		if int(e) == enet_id or int(enet_to_slot[e]) == slot:
			stale.append(int(e))
	for e in stale:
		enet_to_slot.erase(e)
	enet_to_slot[enet_id] = slot


static func tokens_equal(a: String, b: String) -> bool:
	if a.length() != b.length() or a.is_empty():
		return false
	var acc: = 0
	for i in a.length():
		acc |= a.unicode_at(i) ^ b.unicode_at(i)
	return acc == 0


static func at_shop_door(pos: Vector3, shop: Vector3, radius: float = SHOP_DOOR_RANGE) -> bool:
	return pos.distance_to(shop) < radius


func _on_connected(id: int) -> void :
	print("peer connected id=%d" % id)
	if peer and not _is_ws_id(id):
		var pkt: = peer.get_peer(id)
		if pkt:
			_steady_throttle(pkt)
	status_changed.emit("Peer %d connecting" % id)
	var ip: = _peer_ip(id)
	if ip != "":
		_peer_ips[id] = ip


	if _pending_from_ip(ip) >= max_pending_per_ip:


		var oldest: = _oldest_pending_from_ip(ip)
		if oldest != 0:
			_deny_and_disconnect(oldest, "too many connections")
	_enforce_pending_global_cap()
	_pending_auth[id] = _auth_now()


	if password_required:
		_send_challenge(id)
	else:
		_send_to(id, {"t": "join_open", "protocol": PROTOCOL, "auth": false}, true)
	_update_idle_tick()


func _on_disconnected(id: int) -> void :
	print("peer disconnected id=%d" % id)
	_unregister_route(id)
	var slot: = slot_for_enet(id)
	if slot == 0 and players.has(id):
		slot = id
	enet_to_slot.erase(id)
	_challenges.erase(id)
	_pending_auth.erase(id)
	_peer_ips.erase(id)
	_peer_socket_override.erase(id)
	_peer_xff_override.erase(id)
	_pending_disconnects.erase(id)
	_rate.erase(id)
	_action_rate.erase(id)
	_voice_rate.erase(id)
	_leave_rate.erase(id)
	_mod_rate.erase(id)
	if slot != 0 and players.has(slot):
		_sessions_on_depart(slot)
		players[slot]["connected"] = false
		players[slot]["online"] = false
		players[slot]["input"] = {"move": Vector2.ZERO, "fire": false}
		players[slot]["disconnected_at"] = Time.get_ticks_msec() / 1000.0
		var departed: = str(players[slot].get("player_id", ""))
		if moderation != null and moderation.has_method("on_departed"):
			moderation.on_departed(departed)
		peer_left.emit(slot)
		_social_on_leave(slot)
		status_changed.emit("Peer %d left" % slot)
	else:
		status_changed.emit("Peer %d left" % id)
	_update_idle_tick()


func _recv_host() -> void :
	if peer:
		while peer.get_available_packet_count() > 0:
			var native: = peer.get_packet_peer()
			var logical: = int(_enet_native_to_logical.get(native, native))
			_handle_host_packet(logical, peer.get_packet_channel(), peer.get_packet())
	if ws_peer:
		while ws_peer.get_available_packet_count() > 0:
			var native: = ws_peer.get_packet_peer()
			var logical: = int(_ws_native_to_logical.get(native, 0))
			if logical == 0:
				ws_peer.get_packet()
				continue
			_handle_host_packet(logical, ws_peer.get_packet_channel(), ws_peer.get_packet())


func _handle_host_packet(id: int, channel: int, packet: PackedByteArray) -> void :
	if channel == CHANNEL_VOICE:
		_relay_voice(id, packet)
		return
	if packet.size() > MAX_MESSAGE_BYTES:
		packets_dropped += 1
		return
	var value: Variant = bytes_to_var(packet)
	if typeof(value) != TYPE_DICTIONARY:
		return
	var msg: Dictionary = value
	var kind: = str(msg.get("t", ""))
	if kind == "join":
		if not _rate_ok(id, _rate, MAX_MOVE_PACKETS_PER_SEC):
			packets_dropped += 1
			return
		_handle_join(id, msg)
	elif kind == "input":
		if not _rate_ok(id, _rate, MAX_MOVE_PACKETS_PER_SEC):
			packets_dropped += 1
			return
		var slot: = slot_for_enet(id)
		if slot != 0 and players.has(slot) and players[slot].get("connected", false):
			var incoming: Variant = msg.get("input", {})
			if typeof(incoming) == TYPE_DICTIONARY:
				players[slot]["input"] = _sanitize_input(incoming)
	elif kind == "action":
		_handle_action(id, msg)
	elif kind == "mod":
		_handle_mod(id, msg)
	elif kind == "mute":
		if not _rate_ok(id, _action_rate, MAX_ACTION_PACKETS_PER_SEC):
			packets_dropped += 1
			return
		_handle_mute(id, msg)
	elif kind == "leave":
		if not _rate_ok(id, _leave_rate, MAX_LEAVE_PACKETS_PER_SEC):
			packets_dropped += 1
			return
		_on_disconnected(id)
		_disconnect_peer_now(id)
	elif kind == "chat":
		if not _rate_ok(id, _action_rate, MAX_ACTION_PACKETS_PER_SEC):
			packets_dropped += 1
			return
		_handle_chat(id, msg)
	elif kind.begins_with("sess_"):
		if not _rate_ok(id, _action_rate, MAX_ACTION_PACKETS_PER_SEC):
			packets_dropped += 1
			return
		_sessions_handle(id, msg)


func _handle_action(enet_id: int, msg: Dictionary) -> void :
	if not _rate_ok(enet_id, _action_rate, MAX_ACTION_PACKETS_PER_SEC):
		packets_dropped += 1
		return
	var slot: = slot_for_enet(enet_id)
	if slot == 0 or not players.has(slot) or not players[slot].get("connected", false):
		return
	var act: = str(msg.get("act", ""))
	if act in ["add_friend_code", "add_friend_list", "accept_friend", "decline_friend", "unfriend", "block_player", "favorite", "unfavorite"]:
		_handle_social_action(slot, act, msg)
		return
	if _route_session_action(slot, msg):
		return
	if not apply_remote_action.is_valid():
		return
	if act not in ["fire", "build", "shop", "throw", "eat", "medicine", "interact", "swap"]:
		return
	apply_remote_action.call(slot, act, msg)



func is_chat_open() -> bool:
	return _chat_open


func set_chat_open(open: bool) -> void :
	_chat_open = open




func send_chat(text: String) -> void :
	if role == Role.CLIENT:
		if not _has_transport() or local_id == 0:
			return
		_send_to(1, {"t": "chat", "text": text}, true)
		return
	if role == Role.HOST:
		_accept_chat(1, text)


func _handle_chat(enet_id: int, msg: Dictionary) -> void :
	var slot: = slot_for_enet(enet_id)
	if slot == 0 or not players.has(slot) or not players[slot].get("connected", false):
		return

	if typeof(msg.get("text", null)) != TYPE_STRING:
		return
	_accept_chat(slot, str(msg.get("text")))


func _accept_chat(slot: int, raw: String) -> void :
	if not is_authority():
		return
	if slot == 0 or not players.has(slot) or not players[slot].get("connected", false):
		return

	if raw.length() > CHAT_RAW_MAX:
		return
	if not _chat_rate_ok(slot):
		return
	var text: = sanitize_chat_text(raw)
	if text == "":
		return

	_deliver_chat(_stamp_sender(slot), text, slot)


func sanitize_chat_text(raw: String) -> String:
	var out: = ""
	for i in raw.length():
		var code: = raw.unicode_at(i)
		if _is_stripped_name_char(code):
			continue
		if _is_space_char(code):
			if out.ends_with(" ") or out == "":
				continue
			out += " "
			continue
		out += String.chr(code)
	out = out.strip_edges()
	if out.length() > CHAT_MAX_CHARS:
		out = out.substr(0, CHAT_MAX_CHARS)
	return out


func _chat_rate_ok(slot: int) -> bool:
	var now: = Time.get_ticks_msec() / 1000.0
	var rec: Dictionary = _chat_bucket.get(slot, {"tokens": float(CHAT_BURST), "at": now})
	var tokens: = minf(float(CHAT_BURST), float(rec.get("tokens", 0.0)) + (now - float(rec.get("at", now))) * CHAT_RATE_PER_SEC)
	if tokens < 1.0:
		rec["tokens"] = tokens
		rec["at"] = now
		_chat_bucket[slot] = rec
		return false
	rec["tokens"] = tokens - 1.0
	rec["at"] = now
	_chat_bucket[slot] = rec
	return true


func _stamp_sender(slot: int) -> String:
	var rec: Dictionary = players[slot]
	var pub: = str(rec.get("public_id", ""))
	var n: = str(rec.get("name", "player"))
	if n == "":
		n = "player"

	var owner: = bool(rec.get("is_owner", false)) or (role == Role.HOST and slot == 1)
	if owner:
		return "%s %s (host)" % [pub, n]
	return "%s %s" % [pub, n]





func is_voice_muted(recipient_player_id: String, sender_player_id: String) -> bool:
	if recipient_player_id == "" or sender_player_id == "":
		return false
	for key in players:
		if VOICE_RELAY.private_id_of(players, int(key)) != recipient_player_id:
			continue
		return sender_player_id in VOICE_RELAY.muted_of(players, int(key))
	return false




func is_blocked_by(recipient_player_id: String, sender_player_id: String) -> bool:
	if social != null and social.has_method("is_blocked_by"):
		if bool(social.is_blocked_by(recipient_player_id, sender_player_id)):
			return true
	var rec_id: = recipient_player_id.strip_edges().to_lower()
	var send_id: = sender_player_id.strip_edges().to_lower()
	if rec_id == "" or send_id == "" or rec_id == send_id:
		return false
	for id in players:
		var rec: Dictionary = players[id]
		if str(rec.get("player_id", "")).to_lower() != rec_id:
			continue
		var blocked: Variant = rec.get("blocked", [])
		if typeof(blocked) != TYPE_ARRAY:
			return false
		for entry in blocked:
			if str(entry).strip_edges().to_lower() == send_id:
				return true
		return false
	return false


func _deliver_chat(sender: String, text: String, sender_slot: int = 0) -> void :
	var msg: = {"t": "chat", "name": sender, "text": text}
	var sender_pid: = ""
	if sender_slot != 0 and players.has(sender_slot):
		sender_pid = str(players[sender_slot].get("player_id", ""))


	var has_host_player: = role == Role.HOST and players.has(1)
	var host_pid: = str(players[1].get("player_id", "")) if has_host_player else ""
	if not has_host_player:
		_record_chat(sender, text)
	elif sender_slot == 1 or _seat_session_id(1) == ("" if sender_slot == 0 else _seat_session_id(sender_slot)):
		if not is_blocked_by(host_pid, sender_pid) and not is_voice_muted(host_pid, sender_pid):
			_record_chat(sender, text)
	if not _has_transport():
		return


	var sender_sess: = _seat_session_id(sender_slot) if sender_slot != 0 else ""
	for enet_id in enet_to_slot:
		var slot: = int(enet_to_slot[enet_id])
		if slot == 0 or not players.has(slot) or not players[slot].get("connected", false):
			continue
		if _seat_session_id(slot) != sender_sess:
			continue
		var rec_pid: = str(players[slot].get("player_id", ""))
		if is_blocked_by(rec_pid, sender_pid):
			continue

		if is_voice_muted(rec_pid, sender_pid):
			continue
		_send_to(int(enet_id), msg, true)


func _apply_chat_broadcast(msg: Dictionary) -> void :

	var sender: = str(msg.get("name", ""))
	var text: = str(msg.get("text", ""))
	if sender == "" or text == "":
		return
	_record_chat(sender, text)


func _record_chat(sender: String, text: String) -> void :
	chat_history.append({"name": sender, "text": text})
	while chat_history.size() > CHAT_HISTORY_LEN:
		chat_history.pop_front()
	chat_received.emit(sender, text)

func _handle_join(enet_id: int, msg: Dictionary) -> void :




	var seated: = slot_for_enet(enet_id)
	if seated != 0 and players.has(seated) and players[seated].get("connected", false):
		return


	if _pending_disconnects.has(enet_id):
		return
	if not _pending_auth.has(enet_id):
		_deny_and_disconnect(enet_id, "join refused")
		return
	var offered_early: = str(msg.get("token", ""))
	var rejoin_slot: = _departed_slot_for_token(offered_early)
	if int(msg.get("protocol", -1)) != PROTOCOL:
		_deny_and_disconnect(enet_id, "unsupported protocol")
		return



	if _ip_locked(_auth_key(enet_id)) and rejoin_slot == 0:
		_deny_and_disconnect(enet_id, "too many attempts")
		return
	if not _join_auth_ok(enet_id, msg):
		_note_auth_fail(enet_id)
		_deny_and_disconnect(enet_id, "wrong password")
		return
	var offered: = str(msg.get("token", ""))
	var reused: = 0
	if offered != "":
		for existing in players:
			if tokens_equal(str(players[existing].get("token", "")), offered):
				reused = int(existing)
				break
	var pid: = str(msg.get("player_id", "")).strip_edges().to_lower()


	if not Profile.is_player_id(pid):
		_deny_and_disconnect(enet_id, "invalid player_id")
		return

	var secret_hex: = str(msg.get("install_secret", "")).strip_edges().to_lower()
	if not Profile.is_install_secret_hex(secret_hex):
		_note_auth_fail(enet_id)
		_deny_and_disconnect(enet_id, "update required")
		return
	var offered_v: = _secret_verifier_hex(secret_hex)
	if _secret_verifiers.has(pid):
		var bound: Dictionary = _secret_verifiers[pid]
		if not tokens_equal(str(bound.get("v", "")), offered_v):
			_note_auth_fail(enet_id)
			_deny_and_disconnect(enet_id, "join refused")
			return

	if reused != 0:
		var seated_pid: = str(players[reused].get("player_id", "")).strip_edges().to_lower()
		if seated_pid != "" and seated_pid != pid:
			_deny_and_disconnect(enet_id, "join refused")
			return
	if _is_banned(pid, _peer_ip(enet_id)):
		_deny_and_disconnect(enet_id, "banned")
		return

	if reused != 0 and players[reused].get("connected", false):
		_deny_and_disconnect(enet_id)
		return


	for existing in players:
		if str(players[existing].get("player_id", "")).to_lower() != pid:
			continue
		if int(existing) == reused:
			continue
		if players[existing].get("connected", false):
			_deny_and_disconnect(enet_id, "player_id already seated")
			return
		reused = int(existing)

	if reused == 0:
		if _connected_count() >= max_peers:
			_deny_and_disconnect(enet_id)
			return
		if not _secret_verifiers.has(pid) and not _can_bind_new_identity(enet_id):
			_deny_and_disconnect(enet_id, "join refused")
			return
	var assigned: = 0
	var assigned_token: = ""
	var assigned_public: = _bind_identity(pid, offered_v)
	if reused != 0:
		assigned = reused

		assigned_token = _new_token()
		var rec: Dictionary = players[reused]
		rec["token"] = assigned_token
		rec["connected"] = true
		rec["enet_id"] = enet_id
		rec["input"] = {"move": Vector2.ZERO, "fire": false}
		rec["disconnected_at"] = 0.0
		rec["name"] = _sanitize_name(str(msg.get("name", rec.get("name", ""))), reused)

		if str(rec.get("player_id", "")).strip_edges() == "":
			rec["player_id"] = pid
		rec["public_id"] = assigned_public
		if is_server_admin(assigned_public):
			rec["is_owner"] = true
		rec["online"] = true
		rec["session_id"] = session_id
		players[reused] = rec
	else:
		assigned = enet_id

		assigned_token = _new_token()
		players[assigned] = _blank_player(assigned, assigned_token, str(msg.get("name", "")), pid, assigned_public)
		players[assigned]["enet_id"] = enet_id
	_challenges.erase(enet_id)
	_pending_auth.erase(enet_id)
	_clear_auth_fails_for(enet_id)
	_bind_enet(enet_id, assigned)
	_send_to(enet_id, {
		"t": "welcome", 
		"id": assigned, 
		"token": assigned_token, 
		"tick": tick, 
		"bind": bind_ip, 
		"port": port, 
		"protocol": PROTOCOL, 
		"public_id": assigned_public, 
	}, true)
	_sessions_on_seat(assigned)
	peer_joined.emit(assigned)
	_social_on_join(assigned)
	status_changed.emit("Peer %d in session" % assigned)
	print("Peer %d in session" % assigned)
	_broadcast_snapshot()


func _recv_client(after_disconnect: bool = false) -> void :
	var mp: = _client_mp()
	if mp == null:
		return
	if not after_disconnect and mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if not after_disconnect and not _join_sent and not _awaiting_challenge:
		_send_join_response()
		_join_sent = true
	while mp and mp.get_available_packet_count() > 0:
		var from: = mp.get_packet_peer()
		var channel: = mp.get_packet_channel()
		var packet: = mp.get_packet()
		if from != 1:
			continue
		if channel == CHANNEL_VOICE:
			_client_voice(packet)
			continue
		if packet.size() > MAX_SNAPSHOT_BYTES:
			snapshots_oversize_logged += 1
			print("coop: dropped oversized snapshot bytes=%d cap=%d" % [packet.size(), MAX_SNAPSHOT_BYTES])
			continue
		var value: Variant = bytes_to_var(packet)
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var msg: Dictionary = value
		var kind: = str(msg.get("t", ""))
		if kind == "join_challenge":
			var proto: = int(msg.get("protocol", PROTOCOL))
			if proto != PROTOCOL:
				_protocol_mismatch()
				return
			_last_nonce_from_host(str(msg.get("nonce", "")))
			if not _join_sent:
				_send_join_response()
				_join_sent = true
		elif kind == "join_open":
			var open_proto: = int(msg.get("protocol", -1))
			if open_proto != PROTOCOL:
				_protocol_mismatch()
				return
			_awaiting_challenge = false

			if not _join_sent:
				_send_join_response()
				_join_sent = true
		elif kind == "welcome":
			if int(msg.get("protocol", -1)) != PROTOCOL:
				_protocol_mismatch()
				return
			local_id = int(msg.get("id", 0))
			token = str(msg.get("token", token))
			public_id = str(msg.get("public_id", public_id))
			persist_rejoin_token()
			welcome_received.emit(msg)
			status_changed.emit("Joined as player %d" % local_id)
		elif kind == "join_denied":
			var reason: = str(msg.get("reason", "Join refused"))
			_fail_join_reason(reason)
			return
		elif kind == "friends_view":
			_on_friends_view(msg)
		elif kind == "snap":
			if msg.has("protocol") and int(msg.get("protocol", PROTOCOL)) != PROTOCOL:
				continue
			tick = int(msg.get("tick", tick))
			last_snapshot = msg
			snapshot_received.emit(msg)
		elif kind == "chat":
			_apply_chat_broadcast(msg)
		elif kind == "mute_list":
			my_muted = _clean_id_list(msg.get("list", []))
			mute_list_received.emit(my_muted.duplicate())
		elif kind.begins_with("sess_"):
			session_reply.emit(msg)


func _send_to(id: int, msg: Dictionary, reliable: bool = true) -> void :
	if not _has_transport():
		return
	var out: = msg
	if is_authority():

		out = msg.duplicate(true)
		_strip_private_identity(out)
	var packed: = var_to_bytes(out)
	var channel: = CHANNEL_RELIABLE if reliable else CHANNEL_MOVE
	_put_bytes(id, packed, reliable, channel)
	var copies: = 1
	if id == 0:
		copies = enet_to_slot.size() + _pending_auth.size()
	if copies > 0:
		outbound_packets += copies
		outbound_bytes += packed.size() * copies


func _put_bytes(logical_id: int, bytes: PackedByteArray, reliable: bool, channel: int) -> void :
	var mode: = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	if logical_id == 0:
		if peer:
			peer.transfer_mode = mode
			peer.transfer_channel = channel
			peer.set_target_peer(0)
			peer.put_packet(bytes)
		if ws_peer:
			ws_peer.transfer_mode = mode
			ws_peer.transfer_channel = channel
			ws_peer.set_target_peer(0)
			ws_peer.put_packet(bytes)
		return
	var mp: = _mp_for(logical_id)
	if mp == null:
		return
	mp.transfer_mode = mode
	mp.transfer_channel = channel
	mp.set_target_peer(_native_id(logical_id))
	mp.put_packet(bytes)


func _broadcast_snapshot() -> void :
	if not is_authority():
		return
	tick += 1
	if sessions_isolating():
		_broadcast_scoped_snapshots()
		return
	var state: = {}
	if pack_state.is_valid():
		var packed: Variant = pack_state.call()
		if typeof(packed) == TYPE_DICTIONARY:
			state = packed
	state["t"] = "snap"
	state["tick"] = tick
	var roster: = {}
	for id in players:

		roster[id] = {
			"connected": players[id].get("connected", false), 
			"name": players[id].get("name", ""), 
			"public_id": players[id].get("public_id", ""), 
		}
	state["roster"] = roster
	if moderation != null and moderation.has_method("vote_snapshot"):
		state["vote"] = moderation.vote_snapshot()
	state["protocol"] = PROTOCOL
	_strip_private_identity(state)
	var packed: = var_to_bytes(state)
	if packed.size() > MAX_SNAPSHOT_BYTES:
		snapshots_oversize_logged += 1
		print("coop: snapshot over cap bytes=%d cap=%d; trimming zombies" % [packed.size(), MAX_SNAPSHOT_BYTES])
		if typeof(state.get("zombies", null)) == TYPE_DICTIONARY:
			var zs: Dictionary = state["zombies"]
			var keys: Array = zs.keys()
			while packed.size() > MAX_SNAPSHOT_BYTES and not keys.is_empty():
				zs.erase(keys.pop_back())
				state["zombies"] = zs
				packed = var_to_bytes(state)
		if packed.size() > MAX_SNAPSHOT_BYTES:
			print("coop: snapshot still over cap after trim bytes=%d cap=%d; not sending" % [packed.size(), MAX_SNAPSHOT_BYTES])
			return
	last_snapshot = state

	if _has_transport():
		for enet_id in enet_to_slot:
			var slot: = int(enet_to_slot[enet_id])
			if slot != 0 and players.has(slot) and players[slot].get("connected", false):
				_send_to(int(enet_id), state, true)





const ADMINS_PATH: = "user://server_admins.json"
var _admin_ids: Variant = null


func admin_public_ids() -> PackedStringArray:
	if _admin_ids != null:
		return _admin_ids
	var out: = PackedStringArray()
	for raw in OS.get_environment("BADJUJU_ADMIN_PUBLIC_IDS").split(",", false):
		var s: = str(raw).strip_edges()
		if s != "" and not out.has(s):
			out.append(s)
	if FileAccess.file_exists(ADMINS_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ADMINS_PATH))
		if typeof(parsed) == TYPE_DICTIONARY and typeof(parsed.get("public_ids", null)) == TYPE_ARRAY:
			for raw in parsed.public_ids:
				var s: = str(raw).strip_edges()
				if s != "" and not out.has(s):
					out.append(s)
	_admin_ids = out
	return out


func is_server_admin(p_public_id: String) -> bool:
	var pub: = p_public_id.strip_edges()
	return pub != "" and is_authority() and admin_public_ids().has(pub)


func _blank_player(id: int, p_token: String, p_name: String, p_player_id: String = "", p_public_id: String = "", reserve_defaults: bool = true) -> Dictionary:
	return {
		"id": id, 
		"is_owner": is_server_admin(p_public_id), 
		"token": p_token, 
		"name": _sanitize_name(p_name, id, reserve_defaults), 
		"player_id": p_player_id, 
		"public_id": p_public_id, 
		"connected": true, 
		"online": true, 
		"session_id": session_id, 
		"enet_id": id, 
		"input": {"move": Vector2.ZERO, "fire": false}, 
		"pos": Vector3.ZERO, 
		"hp": 100.0, 
		"disconnected_at": 0.0, 
		"combat": default_combat(), 
		"dead": false, 
	}


func _sanitize_name(p_name: String, except_slot: int = 0, reserve_defaults: bool = true) -> String:
	var raw: = ""
	var last_space: = false
	for i in p_name.length():
		var c: = p_name.unicode_at(i)
		if _is_stripped_name_char(c):
			continue
		if _is_space_char(c):
			if last_space or raw == "":
				continue
			raw += " "
			last_space = true
			continue
		last_space = false
		raw += String.chr(c)
	raw = raw.strip_edges()
	if raw.length() > MAX_NAME_LEN:
		raw = raw.substr(0, MAX_NAME_LEN).strip_edges()

	if raw == "" or _is_reserved_host_name(raw) or (reserve_defaults and _is_client_player_pattern(raw)):
		raw = Profile.new_default_display_name()
	return _dedupe_name(raw, except_slot)




func _ensure_local_identity(strict_id: bool = false) -> void :
	if player_id.strip_edges() == "" or (strict_id and not Profile.is_player_id(player_id)):
		player_id = Profile.new_player_id()
	if player_name.strip_edges() == "":
		player_name = Profile.new_default_display_name()
	if not Profile.is_install_secret_hex(install_secret):
		install_secret = Profile.new_install_secret().hex_encode()



func _ensure_social() -> void :
	if not is_authority():
		return
	if social == null or not is_instance_valid(social):
		social = Social.new()
		social.store_path = "user://players.json"
		social.is_authority = true
		add_child(social)
		social.load_store()
		if social.has_method("mark_all_offline"):
			social.mark_all_offline()


	if not session_core_writer.is_valid():
		session_core_writer = Callable(social, "merge_core_fields")
	if not session_friends_check.is_valid():
		session_friends_check = Callable(self, "is_mutual_friend")


func _social_on_join(slot: int) -> void :
	if not is_authority():
		return
	_ensure_social()
	if social == null or not players.has(slot):
		return
	var rec: Dictionary = players[slot]
	var pid: = str(rec.get("player_id", "")).strip_edges()
	if pid == "":
		return
	var registered: Dictionary = social.register_from_seat(rec)
	if not bool(registered.get("ok", false)):
		return
	var now: = int(Time.get_unix_time_from_system())

	var fields: = {
		"online": true, 
		"last_seen": now, 
	}
	var pub: = str(rec.get("public_id", "")).strip_edges()
	if pub != "":
		fields["public_id"] = pub
	var existing: Dictionary = social.get_record(pid)
	if not existing.has("first_seen"):
		fields["first_seen"] = now
	social.merge_core_fields(pid, fields)
	_social_send_view_to_player(pid)
	_social_notify_friends_of(pid)


func _social_on_leave(slot: int) -> void :
	if not is_authority() or social == null or not players.has(slot):
		return
	var pid: = str(players[slot].get("player_id", "")).strip_edges()
	if pid == "":
		return
	var now: = int(Time.get_unix_time_from_system())


	social.merge_core_fields(pid, {
		"online": false, 
		"last_seen": now, 
		"session_id": null, 
	})
	_social_notify_friends_of(pid)


func request_add_friend_by_code(code: String) -> Dictionary:
	if is_authority():
		_ensure_social()
		if social == null:
			return {"ok": false, "error": "no social"}
		var result: Dictionary = social.request_add_friend_by_code(player_id, code)
		if bool(result.get("ok", false)):
			_social_push_after_add(player_id, str(result.get("friend_id", "")))
		return result
	send_action("add_friend_code", {"code": code})
	return {"ok": true, "error": ""}


func request_add_friend_from_list(public_id: String) -> Dictionary:
	if is_authority():
		_ensure_social()
		if social == null:
			return {"ok": false, "error": "no social"}
		var result: Dictionary = social.request_add_friend_from_list(player_id, public_id)
		if bool(result.get("ok", false)):
			_social_push_after_add(player_id, str(result.get("friend_id", "")))
		return result
	send_action("add_friend_list", {"public_id": public_id})
	return {"ok": true, "error": ""}


func accept_friend_request(target_id: String) -> Dictionary:
	return _social_self_action("accept_friend", target_id)


func decline_friend_request(target_id: String) -> Dictionary:
	return _social_self_action("decline_friend", target_id)


func unfriend(target_id: String) -> Dictionary:
	return _social_self_action("unfriend", target_id)


func block_player(target_id: String) -> Dictionary:
	return _social_self_action("block_player", target_id)


func set_favorite(target_id: String, favored: bool) -> Dictionary:
	return _social_self_action("favorite" if favored else "unfavorite", target_id)


func is_blocked(a: String, b: String) -> bool:
	if social != null and social.has_method("is_blocked"):
		return bool(social.is_blocked(a, b))
	return false


func is_mutual_friend(a: String, b: String) -> bool:
	if social != null and social.has_method("is_mutual_friend"):
		return bool(social.is_mutual_friend(a, b))
	return false


func get_blocked_ids(player_ref: String) -> Array:
	if social != null and social.has_method("get_blocked_ids"):
		return social.get_blocked_ids(player_ref)
	return []


func _social_self_action(act: String, target_id: String) -> Dictionary:
	if is_authority():
		_ensure_social()
		if social == null:
			return {"ok": false, "error": "no social"}
		var result: = {}
		if act == "accept_friend":
			result = social.accept_friend_request(player_id, target_id)
		elif act == "decline_friend":
			result = social.decline_friend_request(player_id, target_id)
		elif act == "unfriend":
			result = social.unfriend(player_id, target_id)
		elif act == "block_player":
			result = social.block_player(player_id, target_id)
		elif act == "favorite":
			result = social.set_favorite(player_id, target_id, true)
		elif act == "unfavorite":
			result = social.set_favorite(player_id, target_id, false)
		if result is Dictionary and bool(result.get("ok", false)):
			_social_push_after_add(player_id, str(result.get("friend_id", target_id)))
		return result
	send_action(act, {"public_id": target_id})
	return {"ok": true, "error": ""}


func _handle_social_action(slot: int, act: String, msg: Dictionary) -> void :
	if social == null or not players.has(slot):
		return
	var pid: = str(players[slot].get("player_id", "")).strip_edges()
	if pid == "":
		return
	var result: = {}

	var target: = str(msg.get("public_id", "")).strip_edges()
	if act == "add_friend_code":
		result = social.request_add_friend_by_code(pid, str(msg.get("code", "")))
	elif act == "add_friend_list":
		result = social.request_add_friend_from_list(pid, target)
	elif act == "accept_friend":
		result = social.accept_friend_request(pid, target)
	elif act == "decline_friend":
		result = social.decline_friend_request(pid, target)
	elif act == "unfriend":
		result = social.unfriend(pid, target)
	elif act == "block_player":
		result = social.block_player(pid, target)
	elif act == "favorite":
		result = social.set_favorite(pid, target, true)
	elif act == "unfavorite":
		result = social.set_favorite(pid, target, false)
	if result is Dictionary and bool(result.get("ok", false)):
		_social_push_after_add(pid, str(result.get("friend_id", target)))


func _ensure_client_social() -> void :
	if is_authority():
		return
	if social != null and is_instance_valid(social):
		return
	social = Social.new()
	social.is_authority = false
	social.store_path = "user://players_client_cache.json"
	add_child(social)


func _on_friends_view(msg: Dictionary) -> void :
	_ensure_client_social()
	var copy: Dictionary = msg.duplicate(true)
	last_friends_view = copy
	friends_views_received.append(copy)
	if social:
		social.apply_friends_view(copy)
	friends_view_received.emit(copy)


func _slot_for_player_id(pid: String) -> int:
	var want: = pid.strip_edges()
	if want == "":
		return 0
	for id in players:
		if str(players[id].get("player_id", "")).strip_edges() == want:
			return int(id)
		if str(players[id].get("public_id", "")).strip_edges() == want:
			return int(id)
		var ident: = session_identity_for(int(id))
		if str(ident.get("player_id", "")) == want or str(ident.get("public_id", "")) == want:
			return int(id)
	return 0


func _social_send_view_to_player(pid: String) -> void :
	if not is_authority() or social == null:
		return
	var slot: = _slot_for_player_id(pid)
	if slot == 0 or not players.has(slot):
		return
	if not bool(players[slot].get("connected", false)):
		return

	if role == Role.HOST and slot == local_id:
		return
	var enet_id: = int(players[slot].get("enet_id", 0))
	if enet_id == 0:
		return
	var payload: Dictionary = social.pack_friends_view(pid)
	payload["t"] = "friends_view"
	_send_to(enet_id, payload, true)


func _social_notify_friends_of(pid: String) -> void :
	if social == null or not social.has_method("owners_friended_with"):
		return
	var owners: Array = social.call("owners_friended_with", pid)
	for owner_raw in owners:
		var owner: = str(owner_raw)
		if owner != pid:
			_social_send_view_to_player(owner)


func _social_push_after_add(owner_id: String, friend_id: String) -> void :
	_social_send_view_to_player(owner_id)
	if friend_id != "" and friend_id != owner_id:
		_social_send_view_to_player(friend_id)






const INPUT_BOOL_KEYS: = ["cr", "sp", "rv"]
const INPUT_SEQ_KEYS: = ["jq", "em", "pq"]
const INPUT_SEQ_MAX: = 1 << 30


static func _finite_number(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and is_finite(float(v)))


static func _sanitize_input(incoming: Dictionary) -> Dictionary:
	var clean: = {"move": Vector2.ZERO, "fire": false}
	var move: Variant = incoming.get("move", Vector2.ZERO)
	if typeof(move) == TYPE_VECTOR2 and (move as Vector2).is_finite():
		var m: Vector2 = (move as Vector2).limit_length(1.0)
		clean["move"] = m if m.is_finite() else Vector2.ZERO
	if typeof(incoming.get("fire", false)) == TYPE_BOOL:
		clean["fire"] = incoming.get("fire", false)
	for k in INPUT_BOOL_KEYS:
		if typeof(incoming.get(k, null)) == TYPE_BOOL:
			clean[k] = incoming[k]
	for k in INPUT_SEQ_KEYS:
		var s: Variant = incoming.get(k, null)
		if _finite_number(s) and absf(float(s)) < INPUT_SEQ_MAX:
			clean[k] = int(s)

	var pp: Variant = incoming.get("pp", null)
	if typeof(pp) == TYPE_ARRAY and (pp as Array).size() >= 3 and _finite_number(pp[0]) and _finite_number(pp[1])\
	and _finite_number(pp[2]) and absf(float(pp[2])) < INPUT_SEQ_MAX:
		clean["pp"] = [float(pp[0]), float(pp[1]), int(pp[2])]
	else:
		clean["pp"] = null
	return clean


func _rate_ok(enet_id: int, table: Dictionary, cap: int) -> bool:
	var now: = Time.get_ticks_msec() / 1000.0
	var rec: Dictionary = table.get(enet_id, {"t": now, "n": 0})
	if now - float(rec.get("t", now)) >= 1.0:
		rec = {"t": now, "n": 0}
	rec["n"] = int(rec.get("n", 0)) + 1
	table[enet_id] = rec
	return int(rec["n"]) <= cap


func cleanup_departed(grace: float = -1.0) -> PackedInt32Array:
	var g: = depart_grace if grace < 0.0 else grace
	var now: = Time.get_ticks_msec() / 1000.0
	var gone: PackedInt32Array = PackedInt32Array()
	for id in players.keys():
		if int(id) == 1:
			continue
		if players[id].get("connected", false):
			continue
		var left_at: = float(players[id].get("disconnected_at", 0.0))
		if left_at <= 0.0:
			continue
		if now - left_at >= g:
			gone.append(int(id))
	for id in gone:
		var enet_id: = int(players[id].get("enet_id", 0))
		enet_to_slot.erase(enet_id)
		_rate.erase(enet_id)
		players.erase(id)
	return gone




static func prune_zombie_list(zombies: Array, seen: Dictionary) -> void :
	for i in range(zombies.size() - 1, -1, -1):
		var z: Variant = zombies[i]
		var zid: = -1
		if z is Object and z.has_method("has_meta") and z.has_meta("coop_id"):
			zid = int(z.get_meta("coop_id"))
		elif typeof(z) == TYPE_DICTIONARY and z.has("coop_id"):
			zid = int(z["coop_id"])
		if zid < 0 or not seen.has(zid):
			if z is Node:
				z.queue_free()
			zombies.remove_at(i)


func _new_token() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()

func default_combat() -> Dictionary:
	return {
		"fire_cd": 0.0, 
		"reloading": 0.0, 
		"gun": "pistol", 
		"weapon": "melee", 
		"melee": "bat", 
		"melee_owned": ["bat"], 
		"pistol_owned": false, 
		"guns": [], 
		"ammo_clip": 0, 
		"ammo_reserve": 0, 
		"clips": {}, 
		"ammo": {}, 
		"lvl": {}, 
		"upgrades": {}, 
		"dead": false, 
	}


func ensure_combat(slot: int) -> Dictionary:
	if not players.has(slot):
		return default_combat()
	var rec: Dictionary = players[slot]
	if typeof(rec.get("combat", null)) != TYPE_DICTIONARY:
		rec["combat"] = default_combat()
		players[slot] = rec
	return rec["combat"]


func tick_combat(delta: float) -> void :
	for id in players:
		var c: Dictionary = ensure_combat(int(id))
		c["fire_cd"] = float(c.get("fire_cd", 0.0)) - delta
		if float(c.get("reloading", 0.0)) > 0.0:
			c["reloading"] = float(c.get("reloading", 0.0)) - delta



func _update_idle_tick() -> void :
	if role != Role.DEDICATED or not _has_transport():
		_set_idle_tick(false)
		_idle_empty_since = -1.0
		return
	var empty: = connected_count() == 0 and unauthenticated_count() == 0
	if not empty:
		_idle_empty_since = -1.0
		_set_idle_tick(false)
		return
	if _idle_empty_since < 0.0:
		_idle_empty_since = _auth_now()
		return
	if _auth_now() - _idle_empty_since >= idle_tick_delay_sec:
		_set_idle_tick(true)


func _set_idle_tick(on: bool) -> void :
	if idle_tick == on:
		return
	idle_tick = on
	if on:
		print("IDLE TICK on")
		status_changed.emit("IDLE TICK on")
	else:
		print("IDLE TICK off")
		status_changed.emit("IDLE TICK off")


func unauthenticated_count() -> int:
	return _pending_auth.size()


func connected_count() -> int:
	return _connected_count()


func _connected_count() -> int:
	var n: = 0
	for id in players:
		if players[id].get("connected", false):
			n += 1
	return n


func _tick_auth_deadlines() -> void :
	if not _has_transport() or not is_authority():
		return
	var now: = _auth_now()
	var expired: Array[int] = []
	for enet_id in _pending_auth:
		if now - float(_pending_auth[enet_id]) >= auth_deadline_sec_for(int(enet_id)):
			expired.append(int(enet_id))
	for enet_id in expired:
		print("peer %d auth deadline" % enet_id)

		if slot_for_enet(enet_id) == 0:
			_deny_and_disconnect(enet_id, "auth timeout")
		else:
			_pending_auth.erase(enet_id)
			_challenges.erase(enet_id)


func _send_challenge(enet_id: int) -> void :
	var nonce: = Crypto.new().generate_random_bytes(16).hex_encode()
	_challenges[enet_id] = nonce
	_send_to(enet_id, {"t": "join_challenge", "nonce": nonce, "protocol": PROTOCOL, "auth": true}, true)


func _last_nonce_from_host(nonce: String) -> void :
	_last_challenge_nonce = nonce
	_awaiting_challenge = false


func _send_join_response() -> void :
	_ensure_local_identity()
	var msg: = {"t": "join", "token": token, "name": player_name, "player_id": player_id, "install_secret": install_secret, "protocol": PROTOCOL}
	if not join_password.is_empty() and _last_challenge_nonce != "":
		msg["hmac"] = hmac_sha256_hex(join_password, _last_challenge_nonce)

	_send_to(1, msg, true)


func _handshake_xff(native_id: int) -> String:
	if ws_peer == null:
		return ""
	var p = ws_peer.get_peer(native_id)
	if p == null:
		return ""
	if p.has_method("get_handshake_headers"):
		var headers = p.get_handshake_headers()
		for h in headers:
			var line: = str(h).strip_edges()
			var colon: = line.find(":")
			if colon <= 0:
				continue
			var name: = line.substr(0, colon).strip_edges().to_lower()
			if name == "x-forwarded-for":
				return line.substr(colon + 1).strip_edges()
	return ""


func _handshake_requested_url(native_id: int) -> String:
	if ws_peer == null:
		return ""
	var p = ws_peer.get_peer(native_id)
	if p == null:
		return ""
	if p.has_method("get_requested_url"):
		return str(p.get_requested_url())
	return ""


func _peer_ip(enet_id: int) -> String:
	if _peer_ips.has(enet_id):
		return str(_peer_ips[enet_id])
	var socket: = ""
	var xff: = ""
	var req: = ""
	if _peer_socket_override.has(enet_id):
		socket = str(_peer_socket_override[enet_id])
		xff = str(_peer_xff_override.get(enet_id, ""))
	elif _is_ws_id(enet_id) and ws_peer != null:
		var native: = _native_id(enet_id)
		socket = str(ws_peer.get_peer_address(native))
		xff = _handshake_xff(native)
		req = _handshake_requested_url(native)
	elif peer != null:
		var pkt: = peer.get_peer(enet_id)
		if pkt != null:
			socket = str(pkt.get_remote_address())
	var ip: = socket
	if _peer_socket_override.has(enet_id) or _is_ws_id(enet_id):
		ip = resolve_ws_peer_ip(socket, xff, req)
	if ip != "":
		_peer_ips[enet_id] = ip
	return ip


func _auth_key(enet_id: int) -> String:
	var ip: = _peer_ip(enet_id)
	if ip != "":
		return ip
	return "enet:%d" % enet_id


func _departed_slot_for_token(offered: String) -> int:
	if offered == "":
		return 0
	for existing in players:
		if not tokens_equal(str(players[existing].get("token", "")), offered):
			continue
		if players[existing].get("connected", false):
			continue
		return int(existing)
	return 0



func _auth_now() -> float:
	if auth_now_override >= 0.0:
		return auth_now_override
	return Time.get_ticks_msec() / 1000.0


func _ip_locked(ip: String) -> bool:
	if ip == "" or not _auth_fails.has(ip):
		return false
	return float(_auth_fails[ip].get("lock_until", 0.0)) > _auth_now()


func _pending_from_ip(ip: String) -> int:
	var n: = 0
	for enet_id in _pending_auth:
		if _peer_ip(int(enet_id)) == ip:
			n += 1
	return n


func max_pending_global() -> int:
	return maxi(1, PENDING_GLOBAL_FACTOR * max_peers)




func _enforce_pending_global_cap() -> void :
	var cap: = max_pending_global()
	while _pending_auth.size() >= cap:
		var oldest: = 0
		var oldest_at: = 0.0
		var found: = false
		for enet_id in _pending_auth:
			var at: = float(_pending_auth[enet_id])
			if not found or at < oldest_at:
				found = true
				oldest = int(enet_id)
				oldest_at = at
		if not found:
			return
		print("pending cap: dropped oldest unauthenticated peer id=%d (pending=%d cap=%d)" % [oldest, _pending_auth.size(), cap])
		_deny_and_disconnect(oldest, "server busy")


func _oldest_pending_from_ip(ip: String) -> int:
	var oldest: = 0
	var oldest_at: = 0.0
	var found: = false
	for enet_id in _pending_auth:
		if _peer_ip(int(enet_id)) != ip:
			continue
		var at: = float(_pending_auth[enet_id])
		if not found or at < oldest_at:
			found = true
			oldest = int(enet_id)
			oldest_at = at
	return oldest


func _clear_auth_fails_for(enet_id: int) -> void :
	_auth_fails.erase(_auth_key(enet_id))
	var ip: = _peer_ip(enet_id)
	if ip != "":
		_auth_fails.erase(ip)


func _note_auth_fail(enet_id: int) -> void :
	var ip: = _auth_key(enet_id)
	var now: = _auth_now()
	var rec: Dictionary = _auth_fails.get(ip, {"count": 0, "lock_until": 0.0, "last_fail": 0.0})
	if now - float(rec.get("last_fail", 0.0)) >= auth_fail_reset_sec:
		rec["count"] = 0
		rec["lock_until"] = 0.0
	rec["count"] = int(rec.get("count", 0)) + 1
	rec["last_fail"] = now
	if int(rec["count"]) >= MAX_AUTH_FAILS:
		rec["lock_until"] = now + auth_lockout_sec
	_auth_fails[ip] = rec


func _join_auth_ok(enet_id: int, msg: Dictionary) -> bool:

	if not password_required:
		return true
	if not _challenges.has(enet_id):
		return false
	var nonce: = str(_challenges[enet_id])
	var offered: = str(msg.get("hmac", ""))
	var expected: = hmac_sha256_hex(join_password, nonce)

	_challenges.erase(enet_id)
	return tokens_equal(offered, expected)



func _ensure_moderation() -> void :
	if not is_authority():
		return
	if moderation == null:
		if not ResourceLoader.exists("res://scripts/moderation.gd"):
			return
		moderation = load("res://scripts/moderation.gd").new()
	if moderation.has_method("setup"):
		moderation.setup(self)


func _is_banned(player_id: String, ip: String) -> bool:
	if moderation == null or not moderation.has_method("is_banned"):
		return false
	return bool(moderation.call("is_banned", player_id, ip))


func public_id_for_player_id(player_id: String) -> String:
	var pid: = player_id.strip_edges().to_lower()
	if pid == "":
		return ""
	for id in players:
		if str(players[id].get("player_id", "")).to_lower() == pid:
			return str(players[id].get("public_id", ""))
	return ""


func player_id_for_public_id(public_id: String) -> String:
	var pub: = public_id.strip_edges()
	if pub == "":
		return ""
	for id in players:
		if str(players[id].get("public_id", "")) == pub:
			return str(players[id].get("player_id", ""))
	return ""


func is_player_seated(player_id: String) -> bool:
	var pid: = player_id.strip_edges().to_lower()
	if pid == "":
		return false
	for id in players:
		if players[id].get("connected", false) and str(players[id].get("player_id", "")).to_lower() == pid:
			return true
	return false


func is_session_owner(player_id: String) -> bool:
	var pid: = player_id.strip_edges().to_lower()
	if pid == "":
		return false
	for id in players:
		if not players[id].get("connected", false):
			continue
		if bool(players[id].get("is_owner", false)) and str(players[id].get("player_id", "")).to_lower() == pid:
			return true
	if role == Role.HOST and players.has(1):
		return str(players[1].get("player_id", "")).to_lower() == pid
	return false


func seated_connected_count() -> int:
	var n: = 0
	for id in players:
		if players[id].get("connected", false):
			n += 1
	return n


func session_scope_for_player(player_id: String) -> String:
	var slot: = _slot_for_player_id(player_id)
	if slot == 0:
		return ""
	return session_scope_of(slot)


func same_session_scope(a_pid: String, b_pid: String) -> bool:
	if not is_player_seated(a_pid) or not is_player_seated(b_pid):
		return false
	return session_scope_for_player(a_pid) == session_scope_for_player(b_pid)


func seated_connected_count_in_scope(player_id: String) -> int:
	var scope: = session_scope_for_player(player_id)
	var n: = 0
	for id in players:
		if not players[id].get("connected", false):
			continue
		if session_scope_of(int(id)) == scope:
			n += 1
	return n


func ip_for_player(player_id: String) -> String:
	var pid: = player_id.strip_edges().to_lower()
	for id in players:
		if str(players[id].get("player_id", "")).to_lower() != pid:
			continue
		var enet: = int(players[id].get("enet_id", 0))
		if enet != 0:
			return _peer_ip(enet)
	return ""


func drop_player(player_id: String, reason: String = "kicked") -> bool:
	var pid: = player_id.strip_edges().to_lower()
	for id in players:
		if not players[id].get("connected", false):
			continue
		if str(players[id].get("player_id", "")).to_lower() != pid:
			continue
		var enet: = int(players[id].get("enet_id", 0))
		players[id]["connected"] = false
		players[id]["input"] = {"move": Vector2.ZERO, "fire": false}
		players[id]["disconnected_at"] = Time.get_ticks_msec() / 1000.0
		if enet != 0:
			_deny_and_disconnect(enet, reason)
		if moderation != null and moderation.has_method("on_departed"):
			moderation.on_departed(pid)
		peer_left.emit(int(id))
		status_changed.emit("Peer %d %s" % [int(id), reason])
		return true
	return false


func send_mod(op: String, extra: Dictionary = {}) -> void :
	if role != Role.CLIENT or not _has_transport() or op == "":
		return
	if not _client_connected():
		return
	var msg: = extra.duplicate()
	msg["t"] = "mod"
	msg["op"] = op
	_send_to(1, msg, true)


func _handle_mod(enet_id: int, msg: Dictionary) -> void :
	if not is_authority() or moderation == null:
		return
	var slot: = slot_for_enet(enet_id)

	if slot == 0 or not players.has(slot) or not players[slot].get("connected", false):
		return
	if not _rate_ok(enet_id, _mod_rate, MAX_MOD_PACKETS_PER_SEC):
		return
	var seated_pid: = str(players[slot].get("player_id", "")).strip_edges().to_lower()
	if seated_pid == "":
		return
	var op: = str(msg.get("op", ""))
	if op == "kick" or op == "ban":
		if not is_session_owner(seated_pid):
			return

		var target: = player_id_for_public_id(str(msg.get("public_id", "")))
		if target == "":
			return
		if op == "kick":
			moderation.kick(target)
		else:
			moderation.ban(target, str(msg.get("reason", "")))
	elif op == "start_vote":


		var target: = player_id_for_public_id(str(msg.get("target", "")))
		if target == "":
			return
		moderation.start_vote(target, seated_pid)
	elif op == "vote":
		moderation.cast_vote(seated_pid, bool(msg.get("yes", false)))


func _deny_and_disconnect(enet_id: int, reason: String = "join refused") -> void :



	_send_to(enet_id, {"t": "join_denied", "reason": reason}, true)
	status_changed.emit("Peer %d %s" % [enet_id, reason])
	_challenges.erase(enet_id)
	_pending_auth.erase(enet_id)
	if not _pending_disconnects.has(enet_id):
		_pending_disconnects[enet_id] = _auth_now()


func _flush_pending_disconnects() -> void :
	if not _has_transport():
		_pending_disconnects.clear()
		return
	var now: = _auth_now()
	var done: Array[int] = []
	for enet_id in _pending_disconnects:
		if now - float(_pending_disconnects[enet_id]) >= auth_deny_flush_sec:
			done.append(int(enet_id))
	for enet_id in done:
		_pending_disconnects.erase(enet_id)
		_disconnect_peer_now(enet_id)


func _disconnect_peer_now(enet_id: int) -> void :
	if _is_ws_id(enet_id) and ws_peer:
		ws_peer.disconnect_peer(_native_id(enet_id), false)
	elif peer:
		peer.disconnect_peer(enet_id, false)


func _fail_join_reason(reason: String) -> void :


	_host_gone_emitted = true
	join_failed.emit(reason)
	status_changed.emit(reason)
	print("coop: %s" % reason)
	_close()
	role = Role.SOLO


func _protocol_mismatch() -> void :
	_fail_join_reason("Join refused")


static func hmac_sha256_hex(secret: String, nonce: String) -> String:
	var crypto: = Crypto.new()
	var raw: PackedByteArray = crypto.hmac_digest(
		HashingContext.HASH_SHA256, 
		secret.to_utf8_buffer(), 
		nonce.to_utf8_buffer()
	)
	return raw.hex_encode()


func persist_rejoin_token() -> void :
	if token.length() != 32 or not token.is_valid_hex_number(false):
		return
	var f: = FileAccess.open(REJOIN_TOKEN_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(token)
	f.close()


func load_rejoin_token() -> String:
	if not FileAccess.file_exists(REJOIN_TOKEN_PATH):
		return ""
	var f: = FileAccess.open(REJOIN_TOKEN_PATH, FileAccess.READ)
	if f == null:
		return ""
	var s: = f.get_as_text().strip_edges()
	f.close()
	if s.length() == 32 and s.is_valid_hex_number(false):
		return s
	return ""

func has_secret_verifier(pid: String) -> bool:
	return _secret_verifiers.has(pid.strip_edges().to_lower())


func _is_stripped_name_char(c: int) -> bool:

	if c <= 31 or c == 127 or (c >= 128 and c <= 159):
		return true
	if c == 91 or c == 93 or c == 173 or c == 1564:
		return true
	if c == 6158 or c == 8288 or c == 65279:
		return true
	if (c >= 8203 and c <= 8207) or (c >= 8234 and c <= 8238):
		return true
	if (c >= 8294 and c <= 8297) or (c >= 8298 and c <= 8303):
		return true
	if c == 8232 or c == 8233:
		return true
	if c >= 65529 and c <= 65531:
		return true
	if c == 12644 or c == 4447 or c == 4448 or c == 10240:
		return true
	if (c >= 65024 and c <= 65039) or (c >= 917760 and c <= 917999):
		return true
	if c >= 917504 and c <= 917631:
		return true
	if _is_combining_mark(c):
		return true
	return false


func _is_combining_mark(c: int) -> bool:
	if c >= 768 and c <= 879:
		return true
	if c >= 1155 and c <= 1161:
		return true
	if c >= 6832 and c <= 6862:
		return true
	if c >= 7616 and c <= 7679:
		return true
	if c >= 8400 and c <= 8432:
		return true
	if c >= 65056 and c <= 65071:
		return true
	return false


func _is_space_char(c: int) -> bool:
	if c == 32 or c == 160 or c == 5760 or c == 8239 or c == 8287 or c == 12288:
		return true
	if c >= 8192 and c <= 8202:
		return true
	return false


func _map_lookalike(c: int) -> String:


	if c >= 65313 and c <= 65338:
		return String.chr(c - 65313 + 65)
	if c >= 65345 and c <= 65370:
		return String.chr(c - 65345 + 97)
	if c >= 65296 and c <= 65305:
		return String.chr(c - 65296 + 48)
	if (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or (c >= 48 and c <= 57):
		return String.chr(c)
	if c == 8462:
		return "h"
	if c == 1051:
		return "L"
	if c == 1083:
		return "l"
	var math: = _fold_math_alnum(c)
	if math != "":
		return math
	var upper: = {
		913: "A", 1040: "A", 
		914: "B", 1042: "B", 
		1057: "C", 1017: "C", 
		917: "E", 1045: "E", 
		919: "H", 1053: "H", 1210: "H", 668: "H", 
		921: "I", 1030: "I", 
		1032: "J", 
		922: "K", 1050: "K", 
		924: "M", 1052: "M", 
		925: "N", 
		927: "O", 1054: "O", 
		929: "P", 1056: "P", 
		1029: "S", 
		932: "T", 1058: "T", 
		935: "X", 1061: "X", 
		933: "Y", 1198: "Y", 
	}
	var lower: = {
		945: "a", 1072: "a", 
		951: "h", 1085: "h", 1211: "h", 
		949: "e", 1077: "e", 
		953: "i", 1110: "i", 
		1082: "k", 
		1084: "m", 
		959: "o", 1086: "o", 
		1088: "p", 
		1089: "c", 
		1109: "s", 
		964: "t", 1090: "t", 
		1093: "x", 
	}
	if upper.has(c):
		return str(upper[c])
	if lower.has(c):
		return str(lower[c])
	return String.chr(c)


func _fold_math_alnum(c: int) -> String:

	if c >= 120782 and c <= 120831:
		return String.chr(48 + ((c - 120782) % 10))
	if c >= 119808 and c <= 120483:
		var idx: = (c - 119808) % 52
		if idx < 26:
			return String.chr(65 + idx)
		return String.chr(97 + (idx - 26))
	return ""


func _is_client_player_pattern(s: String) -> bool:
	var r: = RegEx.new()
	r.compile("^Player-[A-Z0-9]{4}$")
	return r.search(s) != null


func _folded_key(s: String) -> String:
	var out: = ""
	for i in s.length():
		var ch: = _map_lookalike(s.unicode_at(i))
		if ch == " ":
			continue
		if ch == "0":
			ch = "o"
		out += ch
	return out.to_lower()


func _is_reserved_host_name(s: String) -> bool:
	return _folded_key(s) == "host"


func _dedupe_name(name: String, except_slot: int) -> String:
	if not _name_taken(name, except_slot):
		return name
	var n: = 2
	while n < 100:
		var suffix: = " (%d)" % n
		var keep: = MAX_NAME_LEN - suffix.length()
		if keep < 1:
			keep = 1
		var cand: = name
		if cand.length() > keep:
			cand = cand.substr(0, keep).strip_edges()
		cand = cand + suffix
		if cand.length() > MAX_NAME_LEN:
			cand = cand.substr(0, MAX_NAME_LEN)
		if not _name_taken(cand, except_slot):
			return cand
		n += 1
	return Profile.new_default_display_name()


func _name_taken(name: String, except_slot: int) -> bool:
	var key: = _folded_key(name)
	if key == "":
		return false
	for id in players:
		if int(id) == except_slot:
			continue
		if not players.has(id):
			continue

		if int(id) != 1 and not players[id].get("connected", false):
			continue
		if _folded_key(str(players[id].get("name", ""))) == key:
			return true
	return false


func _strip_private_identity(v: Variant) -> void :
	if typeof(v) == TYPE_DICTIONARY:
		var d: Dictionary = v
		for k in d.keys():
			var ks: = str(k)
			if ks == "player_id" or ks == "install_secret" or ks == "player_secret" or ks == "secret_verifier" or ks == "server_salt" or ks == "id_auth" or ks == "id_proof":
				d.erase(k)
				continue
			_strip_private_identity(d[k])
	elif typeof(v) == TYPE_ARRAY:
		for item in v:
			_strip_private_identity(item)


func _secret_verifier_hex(secret_hex: String) -> String:
	_ensure_server_salt()
	var ctx: = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(_server_salt)
	ctx.update(Profile.hex_to_bytes(secret_hex))
	return ctx.finish().hex_encode()


func _new_public_id() -> String:
	for _try in 64:
		var raw: = Crypto.new().generate_random_bytes(8)
		var s: = ""
		for i in 8:
			s += PUBLIC_ID_CHARS[int(raw[i]) % PUBLIC_ID_CHARS.length()]
		if not _public_id_taken(s):
			return s
	return PUBLIC_ID_CHARS[0] + str(Time.get_ticks_msec() % 10000000).pad_zeros(7)


func _public_id_taken(pub: String) -> bool:
	if pub == "":
		return true
	for pid in _secret_verifiers:
		if str(_secret_verifiers[pid].get("public_id", "")) == pub:
			return true
	for id in players:
		if str(players[id].get("public_id", "")) == pub:
			return true
	return false


func _bind_identity(pid: String, verifier: String) -> String:
	var key: = pid.strip_edges().to_lower()
	if _secret_verifiers.has(key):
		_touch_identity_seen(key)
		return str(_secret_verifiers[key].get("public_id", ""))
	var pub: = _new_public_id()
	_secret_verifiers[key] = {"v": verifier, "public_id": pub, "seen": int(Time.get_unix_time_from_system())}
	_save_verifiers()
	return pub


func _touch_identity_seen(pid: String) -> void :
	var key: = pid.strip_edges().to_lower()
	if not _secret_verifiers.has(key):
		return
	_secret_verifiers[key]["seen"] = int(Time.get_unix_time_from_system())


func _identity_last_seen(pid: String) -> int:
	if social == null or not is_instance_valid(social) or not social.has_method("get_record"):
		return 0
	var rec: Dictionary = social.get_record(pid)
	return int(rec.get("last_seen", 0))


func _identity_is_loner(pid: String) -> bool:
	if social == null or not is_instance_valid(social) or not social.has_method("get_record"):
		return true
	var rec: Dictionary = social.get_record(pid)
	if rec.is_empty():
		return true
	var friends: Variant = rec.get("friends", [])
	var blocked: Variant = rec.get("blocked", [])
	var friend_n: int = 0
	var block_n: int = 0
	if typeof(friends) == TYPE_ARRAY:
		friend_n = (friends as Array).size()
	if typeof(blocked) == TYPE_ARRAY:
		block_n = (blocked as Array).size()
	return friend_n == 0 and block_n == 0


func _identity_in_rejoin_window(pid: String) -> bool:
	var key: = pid.strip_edges().to_lower()
	var now: = Time.get_ticks_msec() / 1000.0
	for id in players:
		if str(players[id].get("player_id", "")).to_lower() != key:
			continue
		if players[id].get("connected", false):
			continue
		var left_at: = float(players[id].get("disconnected_at", 0.0))
		if left_at > 0.0 and (now - left_at) < DEPART_GRACE_SEC:
			return true
	return false


func _evict_oldest_inactive_identity() -> bool:



	var best_pid: = ""
	var best_last: = 1 << 62
	var best_loner: = false
	for pid in _secret_verifiers:
		var key: = str(pid)
		if is_player_seated(key):
			continue
		if _is_banned(key, ""):
			continue
		if _identity_in_rejoin_window(key):
			continue
		var last_seen: = _identity_last_seen(key)
		var loner: = _identity_is_loner(key)
		var take: = false
		if best_pid == "":
			take = true
		elif loner and not best_loner:
			take = true
		elif loner == best_loner and (last_seen < best_last or (last_seen == best_last and key < best_pid)):
			take = true
		if take:
			best_pid = key
			best_last = last_seen
			best_loner = loner
	if best_pid == "":
		return false
	_secret_verifiers.erase(best_pid)
	print("COOP evicted inactive identity store_size=%d" % _secret_verifiers.size())
	_save_verifiers()
	return true


func _ensure_server_salt() -> void :
	if _server_salt.size() == 32:
		return


	if not _load_server_salt():
		return


func _load_server_salt() -> bool:
	if _server_salt.size() == 32:
		return true
	var data: = Profile.read_bytes(SERVER_SALT_PATH)
	if data.size() == 32:
		_server_salt = data
		return true
	data = Profile.read_bytes(SERVER_SALT_PATH + ".bak")
	if data.size() == 32:
		_server_salt = data
		return true
	if Profile.file_or_backup_exists(SERVER_SALT_PATH):
		identity_store_ok = false
		identity_store_error = "Identity salt unreadable"
		return false
	_server_salt = Crypto.new().generate_random_bytes(32)
	if not Profile.write_atomic_bytes(SERVER_SALT_PATH, _server_salt):
		identity_store_ok = false
		identity_store_error = "Identity salt unwritable"
		_server_salt = PackedByteArray()
		return false
	return true


func _parse_verifier_dict(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var text: = FileAccess.get_file_as_string(path)
	if text.strip_edges() == "":
		return null
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	return parsed


func _load_identity_store() -> bool:
	if not _load_server_salt():
		return false
	if not Profile.file_or_backup_exists(VERIFIER_PATH):
		return true
	var parsed: Variant = _parse_verifier_dict(VERIFIER_PATH)
	if typeof(parsed) != TYPE_DICTIONARY and FileAccess.file_exists(VERIFIER_PATH + ".bak"):
		push_warning("Identity store unreadable; falling back to .bak")
		parsed = _parse_verifier_dict(VERIFIER_PATH + ".bak")
		if typeof(parsed) == TYPE_DICTIONARY:


			DirAccess.copy_absolute(ProjectSettings.globalize_path(VERIFIER_PATH + ".bak"), ProjectSettings.globalize_path(VERIFIER_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		identity_store_ok = false
		identity_store_error = "Identity store unreadable"
		return false
	var src: Dictionary = parsed
	for k in src.keys():
		var rec: Variant = src[k]
		if typeof(rec) != TYPE_DICTIONARY:
			continue
		var pid: = str(k).strip_edges().to_lower()
		var v: = str(rec.get("v", "")).strip_edges().to_lower()
		var pub: = str(rec.get("public_id", ""))
		if Profile.is_player_id(pid) and v.length() == 64 and pub.length() == 8:
			var row: = {"v": v, "public_id": pub}
			if rec.has("seen"):
				row["seen"] = int(rec.get("seen", 0))
			_secret_verifiers[pid] = row
	return true


func _save_verifiers() -> void :

	var out: = {}
	for pid in _secret_verifiers:
		var rec: Dictionary = _secret_verifiers[pid]
		var row: = {"v": str(rec.get("v", "")), "public_id": str(rec.get("public_id", ""))}
		if rec.has("seen"):
			row["seen"] = int(rec.get("seen", 0))
		out[pid] = row
	if not Profile.write_atomic(VERIFIER_PATH, JSON.stringify(out), false):
		push_error("Could not write identity verifiers")


func _can_bind_new_identity(enet_id: int) -> bool:

	var ip: = _auth_key(enet_id)
	var now: = _auth_now()
	var kept: Array = []
	for t in _new_identity_binds.get(ip, []):
		if now - float(t) < 60.0:
			kept.append(t)
	if kept.size() >= MAX_NEW_IDENTITIES_PER_IP_PER_MIN:
		_new_identity_binds[ip] = kept
		return false
	var global_kept: Array = []
	for t in _new_identity_global:
		if now - float(t) < 60.0:
			global_kept.append(t)
	if global_kept.size() >= MAX_NEW_IDENTITIES_GLOBAL_PER_MIN:
		_new_identity_global = global_kept
		return false
	if _secret_verifiers.size() >= MAX_VERIFIER_ENTRIES:
		if not _evict_oldest_inactive_identity():
			return false
	if _secret_verifiers.size() >= MAX_VERIFIER_ENTRIES - 16:
		print("COOP identity store near cap size=%d cap=%d" % [_secret_verifiers.size(), MAX_VERIFIER_ENTRIES])
	kept.append(now)
	_new_identity_binds[ip] = kept
	global_kept.append(now)
	_new_identity_global = global_kept
	return true





func _handle_mute(enet_id: int, msg: Dictionary) -> void :
	var slot: = slot_for_enet(enet_id)
	if slot == 0:
		return
	VOICE_RELAY.apply_mute(players, slot, msg)
	_send_to(enet_id, {"t": "mute_list", "list": VOICE_RELAY.muted_public_ids(players, slot)})



func send_mute(target_public_id: String, on: bool) -> void :
	if not _has_transport():
		return
	var msg: = {"t": "mute", "target": target_public_id, "on": on}
	if is_authority():
		if role == Role.HOST and players.has(1):
			VOICE_RELAY.apply_mute(players, 1, msg)
			my_muted = VOICE_RELAY.muted_public_ids(players, 1)
			mute_list_received.emit(my_muted.duplicate())
		return
	if local_id == 0:
		return
	_send_to(1, msg)



func send_voice(frame: PackedByteArray) -> void :
	if not _has_transport() or not VOICE_RELAY.frame_ok(frame):
		return
	if is_authority():
		if role == Role.HOST:
			_relay_from(1, frame)
		return
	if local_id == 0:
		return
	_put_bytes(1, frame, false, CHANNEL_VOICE)


func _voice_now() -> float:
	return voice_now_override if voice_now_override >= 0.0 else Time.get_ticks_msec() / 1000.0


func _relay_voice(enet_id: int, packet: PackedByteArray) -> void :
	var slot: = slot_for_enet(enet_id)
	if slot == 0 or not VOICE_RELAY.frame_ok(packet) or not VOICE_RELAY.rate_take(_voice_rate, enet_id, _voice_now()):
		voice_dropped += 1
		return
	_relay_from(slot, packet)


func _relay_from(slot: int, packet: PackedByteArray) -> void :
	if not VOICE_RELAY.can_speak(players, slot):
		voice_dropped += 1
		return
	var pub: = VOICE_RELAY.public_id_of(players, slot)
	var stamped: = VOICE_RELAY.stamp(slot, pub, packet)
	var sender_pid: = str(players[slot].get("player_id", "")).strip_edges()
	for to in VOICE_RELAY.recipients(players, slot):

		var dest_pid: = str(players[to].get("player_id", "")).strip_edges()
		if sender_pid != "" and dest_pid != "" and is_blocked(sender_pid, dest_pid):
			continue
		if to == 1 and role == Role.HOST:
			voice_frame_received.emit(slot, pub, packet)
			continue
		_put_voice(int(players[to].get("enet_id", to)), stamped)
	voice_relayed += 1






static func _steady_throttle(pp: ENetPacketPeer) -> void :
	if pp != null:
		pp.throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)


func _put_voice(enet_id: int, bytes: PackedByteArray) -> void :
	_put_bytes(enet_id, bytes, false, CHANNEL_VOICE)


func _client_voice(packet: PackedByteArray) -> void :
	var r: Dictionary = VOICE_RELAY.unstamp(packet)
	if r.get("ok", false):
		voice_frame_received.emit(int(r["slot"]), str(r["public_id"]), r["frame"])


static func _clean_id_list(v: Variant) -> Array:
	var out: = []
	if typeof(v) != TYPE_ARRAY:
		return out
	for x in v:
		if typeof(x) == TYPE_STRING and str(x) != "" and str(x).length() <= VOICE_RELAY.MAX_PUBLIC_ID_LEN and out.size() < VOICE_RELAY.MAX_MUTED:
			out.append(str(x))
	return out





func session_identity_for(slot: int) -> Dictionary:

	if session_identity.is_valid():
		var v: Variant = session_identity.call(slot)
		if typeof(v) == TYPE_DICTIONARY and str(v.get("player_id", "")) != "" and str(v.get("public_id", "")) != "":
			return {"player_id": str(v.get("player_id", "")), "public_id": str(v.get("public_id", ""))}
		return {"player_id": "", "public_id": ""}
	var rec: Dictionary = players.get(slot, {})
	var pid: = str(rec.get("player_id", ""))
	var pub: = str(rec.get("public_id", ""))
	if pid != "" and pub != "":
		return {"player_id": pid, "public_id": pub}
	return {"player_id": "", "public_id": ""}


func send_session_request(msg: Dictionary) -> void :
	var kind: = str(msg.get("t", ""))
	if not kind.begins_with("sess_"):
		session_reply.emit({"t": kind, "ok": false, "error": "bad_request"})
		return
	if role == Role.HOST and sessions != null:
		var host_pid: = str(session_identity_for(1).player_id)
		if host_pid == "":
			session_reply.emit({"t": kind, "ok": false, "error": "no_identity"})
			return
		session_reply.emit(sessions.handle_request(host_pid, msg))
		_refresh_scopes()
		return
	if role == Role.CLIENT and _has_transport() and local_id != 0:
		_send_to(1, msg, true)
		return
	session_reply.emit({"t": kind, "ok": false, "error": "not_connected"})


func _sessions_start() -> void :
	sessions = SESSIONS_REGISTRY.new()


	if session_id == "":
		session_id = _new_token()
	session_worlds = SESSION_WORLDS.new()
	sessions.on_member_left = Callable(self, "_on_registry_member_left")
	sessions.on_session_closed = Callable(self, "_on_registry_session_closed")
	sessions.join_gate = Callable(self, "_session_join_gate")
	sessions.port = port
	sessions.host = bind_ip
	if session_friends_check.is_valid():
		sessions.friends_check = session_friends_check
	if session_core_writer.is_valid():
		sessions.core_writer = session_core_writer
	if players.has(1):
		_sessions_on_seat(1)


func _sessions_on_seat(slot: int) -> void :
	if sessions == null:
		return
	var ident: = session_identity_for(slot)
	if str(ident.player_id) == "" or str(ident.public_id) == "":
		return
	sessions.register_player(str(ident.player_id), str(ident.public_id))
	sessions.connect_player(str(ident.player_id))
	_refresh_scopes()


func _sessions_on_depart(slot: int) -> void :
	if sessions == null:
		return
	var pid: = str(session_identity_for(slot).player_id)
	if pid != "":
		sessions.disconnect_player(pid)
	_home_flags.erase(slot)
	_refresh_scopes()


func _session_join_gate(player_id: String, session_id: String) -> String:
	if moderation != null and moderation.has_method("is_vote_rejoin_blocked"):
		if bool(moderation.is_vote_rejoin_blocked(player_id, session_id)):
			return "vote_kicked"
	return ""


func _sessions_handle(enet_id: int, msg: Dictionary) -> void :
	var slot: = slot_for_enet(enet_id)
	if sessions == null or slot == 0 or not players.has(slot) or not players[slot].get("connected", false):
		return
	var pid: = str(session_identity_for(slot).player_id)
	if pid == "":
		return
	_send_to(enet_id, sessions.handle_request(pid, msg), true)
	_refresh_scopes()









func sessions_isolating() -> bool:
	return sessions != null and not sessions.sessions.is_empty()


func session_scope_of(slot: int) -> String:
	if sessions == null or not players.has(slot):
		return ""
	var sid: Variant = sessions.get_record(str(session_identity_for(slot).player_id)).get("session_id", null)
	return "" if sid == null else str(sid)


func home_scope() -> String:
	return session_scope_of(1) if role == Role.HOST else ""


func in_home_scope(slot: int) -> bool:
	return session_scope_of(slot) == home_scope()


func _on_registry_member_left(pid: String, sid: String) -> void :
	var slot: = _slot_for_player_id(pid)
	if session_worlds != null and slot != 0:
		session_worlds.remove_player(sid, slot)
	session_member_left.emit(sid, slot)


func _on_registry_session_closed(sid: String) -> void :
	if session_worlds != null:
		session_worlds.drop(sid)
	session_world_closed.emit(sid)




func _seat_session_id(slot: int) -> String:
	if not players.has(slot):
		return ""
	var sc: = session_scope_of(slot)
	return sc if sc != "" else session_id


func _refresh_scopes() -> void :
	for id in players:
		if typeof(players[id]) == TYPE_DICTIONARY:
			players[id]["session_id"] = _seat_session_id(id)
		var home_now: = ( not sessions_isolating()) or in_home_scope(id)
		if bool(_home_flags.get(id, true)) != home_now:
			_home_flags[id] = home_now
			scope_changed.emit(id, home_now)


func _route_session_inputs() -> void :
	var home: = home_scope()
	for id in players:
		if id == 1 and role == Role.HOST:
			continue
		var p: Dictionary = players[id]
		if not p.get("connected", false):
			continue
		var inp: Dictionary = p.get("input", {})
		var sc: = session_scope_of(id)
		if sc == home:
			if apply_remote_input.is_valid():
				apply_remote_input.call(id, inp)
		elif sc != "":
			if apply_session_input.is_valid():
				apply_session_input.call(sc, id, inp)
			elif session_worlds != null:
				session_worlds.apply_input(sc, id, inp)



func _route_session_action(slot: int, msg: Dictionary) -> bool:
	if not sessions_isolating():
		return false
	var sc: = session_scope_of(slot)
	if sc == home_scope():
		return false
	var act: = str(msg.get("act", ""))
	if sc == "" or act not in SESSION_ACTIONS:
		return true
	if apply_session_action.is_valid():
		apply_session_action.call(sc, slot, act, msg)
	elif session_worlds != null:
		session_worlds.apply_action(sc, slot, act, msg)
	return true


func _broadcast_scoped_snapshots() -> void :
	var groups: = {}
	for id in players:
		if not players[id].get("connected", false):
			continue
		var sc: = session_scope_of(id)
		if not groups.has(sc):
			groups[sc] = []
		groups[sc].append(id)
	var home: = home_scope()
	for sc in groups:
		var members: Array = groups[sc]
		var state: = {}
		var packed: Variant = null
		if sc == home:
			if pack_state.is_valid():
				packed = pack_state.call()
		elif sc == "":
			packed = {"lobby": true}
		elif pack_state_for_session.is_valid():
			packed = pack_state_for_session.call(sc)
		elif session_worlds != null:
			packed = session_worlds.pack(sc)
		if typeof(packed) == TYPE_DICTIONARY:
			state = packed
		if typeof(state.get("players", null)) == TYPE_DICTIONARY:
			var keep: = {}
			for k in state["players"]:
				if members.has(int(k)):
					keep[k] = state["players"][k]
			state["players"] = keep
		var roster: = {}
		for id in members:
			roster[id] = {"connected": true, "name": players[id].get("name", ""), "public_id": players[id].get("public_id", "")}
		state["t"] = "snap"
		state["tick"] = tick
		state["roster"] = roster
		state["session_id"] = sc if sc != "" else null
		state["protocol"] = PROTOCOL
		if not _fit_snapshot(state):
			continue
		if sc == home:
			last_snapshot = state
		for id in members:
			if role == Role.HOST and id == 1:
				continue
			_send_to(int(players[id].get("enet_id", id)), state, true)


func _fit_snapshot(state: Dictionary) -> bool:
	var size: = var_to_bytes(state).size()
	if size <= MAX_SNAPSHOT_BYTES:
		return true
	snapshots_oversize_logged += 1
	if typeof(state.get("zombies", null)) == TYPE_DICTIONARY:
		var zs: Dictionary = state["zombies"]
		var keys: Array = zs.keys()
		while size > MAX_SNAPSHOT_BYTES and not keys.is_empty():
			zs.erase(keys.pop_back())
			size = var_to_bytes(state).size()
	return size <= MAX_SNAPSHOT_BYTES





func tick_session_worlds(delta: float) -> void :
	_tick_session_worlds(delta)


func _tick_session_worlds(delta: float) -> void :
	if not is_authority() or session_worlds == null or not sessions_isolating() or pack_state_for_session.is_valid():
		return
	var members: = {}
	for id in players:
		if not players[id].get("connected", false):
			continue
		var sc: = session_scope_of(id)
		if sc == "":
			continue
		if not members.has(sc):
			members[sc] = []
		members[sc].append(id)
	var home: = home_scope()
	for sid in sessions.sessions:
		if sid == home:
			continue
		session_worlds.tick(sid, delta, members.get(sid, []))

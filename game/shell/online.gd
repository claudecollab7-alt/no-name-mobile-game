extends Node
## Connection to the online server (autoload "Online"). Keeps one WebSocket open while
## online play is in use, reconnects by itself, and remembers the player's token so a
## dropped game can be rejoined within a minute. A small "ping" every few seconds shows
## the line is alive: a phone that loses its network is often not told, so a line that
## stays silent counts as dropped. Leaving a game with no connection is remembered and
## said with the next "hello", so the server doesn't put you back into it.

signal status_changed(status: String)  ## "offline", "connecting", "online", "unreachable"
signal message(msg: Dictionary)

const PROTOCOL := 1
const DEFAULT_PORT := 9080
const RETRY_MS := 3000
const FIRST_RETRY_MS := 1000
const PING_EVERY := 4.0  ## Seconds between pings.
const SILENT_LIMIT := 12.0  ## Seconds without a word from the server before the line counts as dropped.
const CONNECT_LIMIT := 8.0  ## Seconds an attempt to connect may take.

var status := "offline"
var my_name := ""
var use_saved_token := true  ## Tests turn this off to act as separate players.
var token := ""
var url_override := ""  ## Tests set this; the app uses Settings or the page address.

var _ws: WebSocketPeer
var _wanted := false
var _retry_at := 0
var _fails := 0
var _silent := 0.0  ## Seconds since the server was last heard, or since this attempt began.
var _ping_in := PING_EVERY
var _owed_leave := false  ## A game was left while there was no connection.


func server_url() -> String:
	if url_override != "":
		return url_override
	var saved := str(Store.data["online"].get("server", "")).strip_edges()
	if saved != "":
		return saved if saved.begins_with("ws") else "ws://%s" % (saved if saved.contains(":") else "%s:%d" % [saved, DEFAULT_PORT])
	if OS.has_feature("web"):
		var host: Variant = JavaScriptBridge.eval("window.location.hostname", true)
		if host is String and host != "":
			return "ws://%s:%d" % [host, DEFAULT_PORT]
	return ""


## Starts (or keeps) a connection. Safe to call repeatedly.
func go_online() -> void:
	_wanted = true
	if status in ["online", "connecting"]:
		return
	_fails = 0
	_open()


func go_offline() -> void:
	_wanted = false
	if _ws != null:
		_ws.close()
	_ws = null
	_set_status("offline")


func send(msg: Dictionary) -> void:
	if _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(msg))
	elif msg.get("t") in ["leave", "cancel"]:
		_owed_leave = true


func _open() -> void:
	var url := server_url()
	if url == "":
		_set_status("unreachable")
		return
	_ws = WebSocketPeer.new()
	_silent = 0.0
	if _ws.connect_to_url(url) != OK:
		_fail()
		return
	_set_status("connecting" if _fails < 2 else "unreachable")  # Still trying, but say so.


func _process(delta: float) -> void:
	if _ws == null:
		if _wanted and Time.get_ticks_msec() >= _retry_at:
			_open()
		return
	_ws.poll()
	_silent += minf(delta, 0.5)  # A phone waking up has one very long frame: not the server's silence.
	match _ws.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			if _silent > CONNECT_LIMIT:
				_fail()
		WebSocketPeer.STATE_OPEN:
			if status != "online":
				_fails = 0
				_silent = 0.0
				_ping_in = PING_EVERY
				if use_saved_token:
					token = str(Store.data["online"].get("token", ""))
				var hello := {"t": "hello", "v": PROTOCOL, "name": Store.player_name(), "avatar": Store.avatar(),
					"colour": Store.avatar_colour(), "token": token}
				if _owed_leave:
					hello["leave"] = true
					_owed_leave = false
				send(hello)
				_set_status("online")
			while _ws != null and _ws.get_available_packet_count() > 0:
				var msg: Variant = JSON.parse_string(_ws.get_packet().get_string_from_utf8())
				_silent = 0.0
				if msg is Dictionary:
					_receive(msg)
			_ping_in -= delta
			if _ws != null and _ping_in <= 0.0:
				_ping_in = PING_EVERY
				send({"t": "ping"})
			if _ws != null and _silent > SILENT_LIMIT:
				_ws.close()
				_fail()
		WebSocketPeer.STATE_CLOSED:
			_fail()


func _receive(msg: Dictionary) -> void:
	if msg.get("t") == "pong":
		return
	if msg.get("t") == "welcome":
		token = str(msg.get("token", ""))
		my_name = str(msg.get("name", ""))
		if use_saved_token:
			Store.data["online"]["token"] = token
			Store.save_data()
	message.emit(msg)


func _fail() -> void:
	_ws = null
	_fails += 1
	_retry_at = Time.get_ticks_msec() + (FIRST_RETRY_MS if _fails == 1 else RETRY_MS)
	_set_status("unreachable" if _fails >= 2 else "connecting")


func _set_status(s: String) -> void:
	if s != status:
		status = s
		status_changed.emit(s)

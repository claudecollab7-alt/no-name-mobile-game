class_name OnlineLink
extends Control
## Tells you about your own connection during an online game. Attached to a play screen:
## a strip over the title says the connection is lost, with the time left to come back,
## and then that you're back; the board takes no taps in between. If the server has
## nothing left of the game (it was restarted), a card says so. A game that ended while
## you were away ends as usual on the play screen: the server sends the result it kept.

const HOLD := 60.0  ## Seconds the server keeps your seat (OnlineLobby.RECONNECT_MS).
const BACK_SHOWN := 2.5  ## Seconds "You're back" stays.

var host: Control  ## The play screen: has `app`, `board` and `_finished`.
var lost := false
var _left := 0.0
var _hide_in := 0.0
var _strip: PanelContainer
var _icon: TextureRect
var _title: Label
var _note: Label


static func attach(screen: Control) -> OnlineLink:
	var l := OnlineLink.new()
	l.host = screen
	screen.add_child(l)
	return l


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 50
	# Over the title, between the back and help buttons, which still work.
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_left = 166
	offset_right = -166
	offset_top = 58
	offset_bottom = 166
	_strip = PanelContainer.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_strip)
	var row := Ui.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_strip.add_child(row)
	_icon = Ui.icon("wifi-off", 48, Ui.ACCENT)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_icon)
	var words := Ui.vbox(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	_title = Ui.label("", 30, Ui.INK, "bold")
	words.add_child(_title)
	_note = Ui.label("", 24, Ui.MUTED)
	words.add_child(_note)
	visible = false
	Online.status_changed.connect(_on_status)
	Online.message.connect(_on_message)


func _over() -> bool:
	return bool(host.get("_finished"))


func _on_status(s: String) -> void:
	if s in ["connecting", "unreachable"] and not lost and not _over():
		lost = true
		_left = HOLD
		_hide_in = 0.0
		_show("wifi-off", "Connection lost", Ui.ACCENT)


func _on_message(msg: Dictionary) -> void:
	if not lost:
		return
	match str(msg.get("t", "")):
		"welcome":
			if not bool(msg.get("resumed", true)) and not _over():
				_gone()
		"start":
			lost = false
			_hide_in = BACK_SHOWN
			_show("check", "You're back", Ui.LINE)
		"end", "out":
			lost = false
			visible = false


func _process(delta: float) -> void:
	if lost:
		if _over():  # Left the game, or it ended.
			lost = false
			visible = false
			return
		_left -= delta
		var secs := ceili(_left)
		_note.text = (tr("Trying again. %d s left to come back.") % secs) if secs > 0 else tr("Still trying. The game may be over by now.")
		host.get("board").set("interactive", false)  # A move made now would be lost.
	elif _hide_in > 0.0:
		_hide_in -= delta
		visible = _hide_in > 0.0


func _show(icon: String, title: String, edge: Color) -> void:
	_strip.add_theme_stylebox_override("panel", Ui.box(Ui.CARD, edge, 30, 4, 12))
	_icon.texture = Ui.icon_texture(icon, 48, Ui.ACCENT)
	_title.text = title
	_note.visible = lost
	visible = true


## The server knows nothing of this game any more.
func _gone() -> void:
	lost = false
	visible = false
	host.set("_finished", true)
	host.get("board").set("interactive", false)
	var app: Node = host.get("app")
	Modal.show(app, "The game is gone", [Modal.text("You're connected again, but the server no longer has this game, so it can't go on. It doesn't count for either side.")],
		[["OK", func() -> void: app.pop(), true]])

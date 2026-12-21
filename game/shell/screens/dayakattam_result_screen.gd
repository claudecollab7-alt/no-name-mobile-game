extends "res://shell/screens/result_popup.gd"
## End of a Dayakattam game: who won, every player's place, a few numbers, and what next.
## Play again keeps the same seats and level; the first player is drawn again. Online,
## Rematch asks the server, which starts once every person still in the room asks.

const D := preload("res://games/dayakattam/dayakattam_rules.gd")
const LudoBoard := preload("res://games/ludo/board/ludo_board_view.gd")
const LudoPlay := preload("res://shell/screens/ludo_play_screen.gd")

const PLACES := ["1st", "2nd", "3rd", "4th"]
const MEDALS := [Color("#F2C14E"), Color("#C9D0D6"), Color("#D08B4E"), Color("#B9A58A")]

var final_state: D.State
var seats: Array = []
var level := "medium"
var online := false
var names: Array = []
var reason := ""
var _note: Label
var _rematch_button: Button
var _moving_on := false


static func create(s: D.State, p_seats: Array, p_level: String) -> AppScreen:
	var r: AppScreen = load("res://shell/screens/dayakattam_result_screen.gd").new()
	r.final_state = s
	r.seats = p_seats.duplicate()
	r.level = p_level
	return r


static func create_online(s: D.State, p_seats: Array, p_names: Array, p_reason: String) -> AppScreen:
	var r: AppScreen = create(s, p_seats, "medium")
	r.online = true
	r.names = p_names.duplicate()
	r.reason = p_reason
	return r


func _ready() -> void:
	var mode: String = "online" if online else LudoPlay.mode_of(seats)
	if not online:
		names = LudoPlay.names_of(seats)
	var me := seats.find("you")
	var place := final_state.places.find(me) if me >= 0 else -1
	var col := _popup()

	var context := tr("DAYAKATTAM  ·  PASS AND PLAY") if mode == "pass" else tr("DAYAKATTAM  ·  %s") % tr(level.capitalize()).to_upper()
	if online:
		context = tr("DAYAKATTAM  ·  ONLINE")
	var top := Ui.label(context, 24, Ui.MUTED, "bold")
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(top)

	var badge := Ui.icon("trophy", 96, Ui.ACCENT)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(badge)
	var winner := D.winner(final_state)
	var headline: String
	if mode == "computer" or mode == "online":
		headline = "You win!" if place == 0 else tr("You came %s") % tr(PLACES[clampi(place, 0, 3)])
	elif seats[winner] == "you":
		headline = "You win!"
	else:
		headline = tr("%s wins!") % tr(D.COLOUR_NAMES[winner])
	var h := Ui.heading(headline, 70)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(h)
	if online and reason in ["left", "away", "timeout", "resign"] and final_state.places.size() >= 2:
		var gone: int = final_state.places[final_state.places.size() - 1]
		var why := {"left": "%s left the game.", "away": "%s lost connection and didn't come back.", "timeout": "%s ran out of time.", "resign": "%s gave up."}
		var sub := Ui.muted(tr(why[reason]) % names[gone], 30)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(sub)

	var list := Ui.vbox(10)
	for i in final_state.places.size():
		var c: int = final_state.places[i]
		list.add_child(_place_row(i, c, names[c]))
	col.add_child(list)

	var happy := mode == "pass" or place == 0
	if place == 0:
		Sfx.vibrate(40)
	_play_sound.call_deferred("win" if happy else "lose")
	if happy:
		_confetti()

	var pairs: Array
	if online:
		pairs = [["Throws", final_state.rolls.size()], ["Twelves", _twelves()], ["Online wins", Store.stat("online_wins")]]
	elif mode == "pass":
		pairs = [["Throws", final_state.rolls.size()], ["Twelves", _twelves()], ["Games", Store.game_stat("dayakattam", "pass_games")]]
	else:
		pairs = [["Wins", Store.game_stat("dayakattam", "wins")], ["Games", Store.game_stat("dayakattam", "played")], ["Win streak", Store.stat("streak")]]
	col.add_child(number_cards(pairs))

	if online:
		_note = Ui.muted("", 28)
		_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(_note)
		var orow := Ui.hbox(18)
		orow.add_child(Ui.button("Home", func() -> void: app.home()))
		orow.add_child(Ui.button("Rules", func() -> void: Games.how_to_play(app, "dayakattam")))
		col.add_child(orow)
		_rematch_button = Ui.button("Rematch", _ask_rematch, true, 124)
		_rematch_button.disabled = reason in ["left", "away"]
		col.add_child(_rematch_button)
		Online.message.connect(_on_online)
		return

	var row := Ui.hbox(18)
	row.add_child(Ui.button("Home", func() -> void: app.home()))
	row.add_child(Ui.button("Rules", func() -> void: Games.how_to_play(app, "dayakattam")))
	col.add_child(row)
	col.add_child(Ui.button("Play again", _again, true, 124))


func _twelves() -> int:
	var n := 0
	for r: Array in final_state.rolls:
		if int(r[1]) == 12:
			n += 1
	return n


func _place_row(place: int, colour: int, who: String) -> Control:
	var row := Ui.hbox(18)
	var medal := PanelContainer.new()
	medal.custom_minimum_size = Vector2(92, 56)
	medal.add_theme_stylebox_override("panel", Ui.box(MEDALS[mini(place, 3)], Color(0, 0, 0, 0), 28, 0, 0))
	var ml := Ui.label(PLACES[mini(place, 3)], 26, Ui.INK, "bold")
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	medal.add_child(ml)
	row.add_child(medal)
	var disc := PanelContainer.new()
	disc.custom_minimum_size = Vector2(48, 48)
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	disc.add_theme_stylebox_override("panel", Ui.box(LudoBoard.TONES[colour][0], LudoBoard.TONES[colour][1], 24, 3, 0))
	row.add_child(disc)
	var text := Ui.label(tr("%s  ·  %s") % [who, tr(D.COLOUR_NAMES[colour])], 32, Ui.INK, "bold" if seats[colour] == "you" else "body")
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	return row


func _again() -> void:
	var play: Script = load("res://shell/screens/dayakattam_play_screen.gd")
	app.pop()
	app.replace(play.create(seats, level))


func _ask_rematch() -> void:
	Online.send({"t": "rematch"})
	_rematch_button.disabled = true
	_rematch_button.text = "Waiting…"
	_note.text = "Waiting for everyone to say yes. The first player is drawn again."


func _on_online(msg: Dictionary) -> void:
	if not is_inside_tree():
		return
	var c := int(msg.get("colour", -1))
	var who: String = names[c] if c >= 0 and c < names.size() else tr("A player")
	match str(msg.get("t", "")):
		"rematch_offer":
			_note.text = tr("%s wants a rematch!") % who
		"opponent_left":
			_note.text = tr("%s has left.") % who
		"start":
			if str(msg.get("game", "")) != "dayakattam":
				return
			_moving_on = true
			var play: Script = load("res://shell/screens/dayakattam_play_screen.gd")
			app.pop()
			app.replace(play.create_online(msg))


func _exit_tree() -> void:
	if online and not _moving_on:
		Online.send({"t": "leave"})

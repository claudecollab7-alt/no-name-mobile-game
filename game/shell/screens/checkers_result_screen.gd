extends "res://shell/screens/result_popup.gd"
## End of a Checkers game: who won (or a draw) and how, a few numbers, and what next.
## Against the computer: play again moving first or second as before, or switch.
## Online games offer a rematch, in which the other player moves first.

const C := preload("res://games/checkers/checkers_rules.gd")

var final_state: C.State
var game_id := "checkers"
var mode := "computer"
var level := "medium"
var me := 0  ## Your player number: 0 moved first (Black), 1 second (Red).
var tossed := false
var opponent := {}  ## Online only
var winner := ""  ## Online only: "first", "second" or "draw" from the server
var reason := ""  ## Online only: taken, blocked, repeated, quiet, resign, timeout, left
var _rematch_button: Button
var _note: Label
var _moving_on := false


static func create(s: C.State, id: String, p_mode: String, p_level: String, p_me := 0, p_tossed := false) -> AppScreen:
	var r: AppScreen = load("res://shell/screens/checkers_result_screen.gd").new()
	r.final_state = s
	r.game_id = id
	r.mode = p_mode
	r.level = p_level
	r.me = p_me
	r.tossed = p_tossed
	return r


func _ready() -> void:
	var col := _popup()
	var pass_play := mode == "pass"
	var my_side := "first" if me == 0 else "second"
	var them := str(opponent.get("name", "Player"))
	var res := C.result(final_state)
	var is_draw := res == C.DRAW
	var human_won := (res == C.WIN_0) == (me == 0) and not is_draw
	if mode == "online":
		is_draw = winner == "draw"
		human_won = winner == my_side

	var title := tr("Checkers").to_upper()
	var rules := tr(str(Games.info(game_id)["rules_name"])).to_upper()
	var context: String
	if pass_play:
		context = tr("%s  ·  %s  ·  PASS AND PLAY") % [title, rules]
	elif mode == "online":
		context = tr("%s  ·  %s  ·  ONLINE") % [title, rules]
	else:
		context = tr("%s  ·  %s  ·  %s  ·  YOU MOVED %s") % [title, rules, tr(level.capitalize()).to_upper(), tr(my_side).to_upper()]
	var top := Ui.label(context, 24, Ui.MUTED, "bold")
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(top)

	var badge := Ui.icon("thumb-up" if is_draw else "trophy", 96, Ui.ACCENT)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(badge)

	var headline: String
	if is_draw:
		headline = "It's a draw"
	elif pass_play:
		headline = tr("Player %d wins!") % (1 if res == C.WIN_0 else 2)
	elif mode == "online":
		headline = "You win!" if human_won else tr("%s wins") % them
	else:
		headline = "You win!" if human_won else "The computer wins"
	var h := Ui.heading(headline, 70)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(h)
	var why: String = load("res://shell/screens/checkers_play_screen.gd").end_line(final_state)
	if mode == "online":
		var whose := "You" if not human_won else them
		match reason:
			"resign": why = tr("%s resigned.") % whose
			"timeout": why = tr("%s ran out of time twice.") % whose
			"left": why = tr("%s left the game.") % whose
			"away": why = tr("%s lost connection and didn't come back.") % whose
	var w := Ui.muted(why, 30)
	w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(w)

	var happy := pass_play or human_won
	if not pass_play and human_won:
		Sfx.vibrate(40)
	_play_sound.call_deferred("win" if happy or is_draw else "lose")
	if happy and not is_draw:
		_confetti()

	var pairs: Array
	if pass_play:
		pairs = [["Black left", C.count(final_state, 0)], ["Red left", C.count(final_state, 1)], ["Games", Store.game_stat(game_id, "pass_games")]]
	elif mode == "online":
		pairs = [["Pieces left", C.count(final_state, me)], ["Online wins", Store.stat("online_wins")], ["Draws", Store.game_stat(game_id, "draws")]]
	else:
		pairs = [["Pieces left", C.count(final_state, me)], ["Wins", Store.game_stat(game_id, "wins")], ["Win streak", Store.stat("streak")]]
	col.add_child(number_cards(pairs))

	if mode == "online":
		_note = Ui.muted("", 28)
		_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(_note)
		var orow := Ui.hbox(18)
		orow.add_child(Ui.button("Home", func() -> void: app.home()))
		_rematch_button = Ui.button("Rematch", _ask_rematch, true)
		orow.add_child(_rematch_button)
		col.add_child(orow)
		if reason in ["left", "away"]:
			_rematch_button.disabled = true
		Online.message.connect(_on_online)
		return

	var row := Ui.hbox(18)
	row.add_child(Ui.button("Home", func() -> void: app.home()))
	row.add_child(Ui.button("Rules", func() -> void: Games.how_to_play(app, game_id)))
	if mode == "computer":
		row.add_child(Ui.button("Move second" if me == 0 else "Move first", func() -> void: _again(me != 0)))
	col.add_child(row)
	col.add_child(Ui.button("Play again", func() -> void: _again(me == 0), true, 124))


## A new game on the same level and rules; `first` says whether you move first in it.
func _again(first: bool) -> void:
	var play: Script = load("res://shell/screens/checkers_play_screen.gd")
	if mode == "computer":
		Store.set_last("seat", "first" if first else "second")
	app.pop()  # This popup...
	app.replace(play.create(game_id, mode, level, first))  # ...then the finished game beneath it.


func _ask_rematch() -> void:
	Online.send({"t": "rematch"})
	_rematch_button.disabled = true
	_rematch_button.text = "Waiting…"
	_note.text = tr("Waiting for %s to say yes. The other player moves first next.") % str(opponent.get("name", "Player"))


func _on_online(msg: Dictionary) -> void:
	if not is_inside_tree():
		return
	var them := str(opponent.get("name", "Player"))
	match str(msg.get("t", "")):
		"rematch_offer":
			_note.text = tr("%s wants a rematch!") % them
		"opponent_left":
			_note.text = tr("%s has left.") % them
			_rematch_button.disabled = true
			_rematch_button.text = "Rematch"
		"start":
			_moving_on = true
			var play: Script = load("res://shell/screens/checkers_play_screen.gd")
			app.pop()
			app.replace(play.create_online(msg))


func _exit_tree() -> void:
	if mode == "online" and not _moving_on:
		Online.send({"t": "leave"})

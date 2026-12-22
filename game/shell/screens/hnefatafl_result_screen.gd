extends "res://shell/screens/result_popup.gd"
## End of a Hnefatafl game: who won (or a draw), why in one line (the king escaped, built a
## fort, was captured or ringed in, a side had no move, a third repeat, 50 moves each with
## nothing taken), and what next. Against the computer: play again on the same side, or
## switch sides. Online games offer a rematch, in which the two players swap sides.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")

var final_state: H.State
var game_id := "hnefatafl7"
var mode := "computer"
var level := "medium"
var me := 0  ## Your player number: 0 attacked, 1 played the king's side.
var tossed := false
var opponent := {}  ## Online only
var winner := ""  ## Online only: "first" (the attackers), "second" or "draw" from the server
var reason := ""  ## Online only: the rules' reason, or resign, timeout, left, away
var _rematch_button: Button
var _note: Label
var _moving_on := false


static func create(s: H.State, id: String, p_mode: String, p_level: String, p_me := 0, p_tossed := false) -> AppScreen:
	var r: AppScreen = load("res://shell/screens/hnefatafl_result_screen.gd").new()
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
	var res := H.result(final_state)
	var is_draw := res == H.DRAW
	var human_won := (res == H.WIN_0) == (me == H.ATTACKERS) and not is_draw
	var them := str(opponent.get("name", "Player"))
	if mode == "online":
		is_draw = winner == "draw"
		human_won = winner == ("first" if me == H.ATTACKERS else "second")

	var title := "%s %s" % [tr(Games.title(game_id)).to_upper(), str(Games.info(game_id)["rules_name"])]
	var context: String
	if pass_play:
		context = tr("%s  ·  PASS AND PLAY") % title
	elif mode == "online":
		context = tr("%s  ·  ONLINE") % title
	else:
		context = tr("%s  ·  %s  ·  %s") % [title, tr(level.capitalize()).to_upper(),
			tr("YOU ATTACKED" if me == H.ATTACKERS else "YOU PLAYED THE KING'S SIDE")]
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
		headline = tr("Player %d wins!") % (1 if res == H.WIN_0 else 2)
	elif mode == "online":
		headline = "You win!" if human_won else tr("%s wins") % them
	else:
		headline = "You win!" if human_won else "The computer wins"
	var h := Ui.heading(headline, 70)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(h)
	var names: Array = []
	for p in 2:
		if pass_play:
			names.append(tr("Player %d") % (p + 1))
		elif p == me:
			names.append("You")
		else:
			names.append(them if mode == "online" else "The computer")
	var why := end_line(final_state, names) if res != H.ONGOING else ""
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
		pairs = [["Attackers", H.count(final_state, H.ATTACKER)], ["Defenders", H.count(final_state, H.DEFENDER)], ["Games", Store.game_stat(game_id, "pass_games")]]
	elif mode == "online":
		pairs = [["Your pieces", _pieces(me)], ["Online wins", Store.stat("online_wins")], ["Draws", Store.game_stat(game_id, "draws")]]
	else:
		var key := "attack_wins" if me == H.ATTACKERS else "defend_wins"
		pairs = [["Your pieces", _pieces(me)], [("Wins attacking" if me == H.ATTACKERS else "Wins as the king"), Store.game_stat(game_id, key)], ["Win streak", Store.stat("streak")]]
	col.add_child(number_cards(pairs))

	if mode == "online":
		_note = Ui.muted("", 28)
		_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
		row.add_child(Ui.button("Play the king" if me == H.ATTACKERS else "Attack", func() -> void: _again(me != H.ATTACKERS)))
	col.add_child(row)
	col.add_child(Ui.button("Play again", func() -> void: _again(me == H.ATTACKERS), true, 124))


func _pieces(p: int) -> int:
	if p == H.ATTACKERS:
		return H.count(final_state, H.ATTACKER)
	return H.count(final_state, H.DEFENDER) + H.count(final_state, H.KING)


## Why the game ended, in one line. `names` holds each player (0 the attackers, 1 the
## king's side) as the subject of a sentence; "You" reads as you ("You have no move").
static func end_line(s: H.State, names: Array) -> String:
	var t := func(text: String) -> String: return TranslationServer.translate(text)
	match s.reason:
		H.ESCAPED:
			return t.call("The king reached a corner and escaped.")
		H.FORT:
			return t.call("The king built a fort on the edge that no attacker can break.")
		H.KING_TAKEN:
			return t.call("The king was captured.")
		H.RING:
			return t.call("The attackers closed a ring round the king and all his defenders.")
		H.REPEAT:
			return t.call("The same position came up a third time, so the king's side loses.")
		H.QUIET:
			return t.call("50 moves each with nothing captured: a draw.")
		H.BLOCKED:
			var loser := 1 if H.result(s) == H.WIN_0 else 0
			var who := str(names[loser])
			return t.call("You have no move.") if who == "You" else t.call("%s has no move.") % t.call(who)
	return ""


## A new game at the same level; `attacking` says which side you take in it.
func _again(attacking: bool) -> void:
	var play: Script = load("res://shell/screens/hnefatafl_play_screen.gd")
	if mode == "computer":
		Store.set_last("tafl_side", "attackers" if attacking else "kings")
	app.pop()  # This popup...
	app.replace(play.create(game_id, mode, level, attacking))  # ...then the finished game beneath it.


func _ask_rematch() -> void:
	Online.send({"t": "rematch"})
	_rematch_button.disabled = true
	_rematch_button.text = "Waiting…"
	_note.text = tr("Waiting for %s to say yes. You swap sides in the next game.") % str(opponent.get("name", "Player"))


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
			var play: Script = load("res://shell/screens/hnefatafl_play_screen.gd")
			app.pop()
			app.replace(play.create_online(msg))


func _exit_tree() -> void:
	if mode == "online" and not _moving_on:
		Online.send({"t": "leave"})

extends "res://shell/screens/result_popup.gd"
## End of a Hnefatafl game: who won (or a draw), why in one line (the king escaped, built a
## fort, was captured or ringed in, a side had no move, a third repeat, 50 moves each with
## nothing taken), and what next. Against the computer: play again on the same side, or
## switch sides.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")

var final_state: H.State
var game_id := "hnefatafl7"
var mode := "computer"
var level := "medium"
var me := 0  ## Your player number: 0 attacked, 1 played the king's side.
var tossed := false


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

	var title := "%s %s" % [tr(Games.title(game_id)).to_upper(), str(Games.info(game_id)["rules_name"])]
	var context: String
	if pass_play:
		context = tr("%s  ·  PASS AND PLAY") % title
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
	else:
		headline = "You win!" if human_won else "The computer wins"
	var h := Ui.heading(headline, 70)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(h)
	var names: Array = []
	for p in 2:
		if pass_play:
			names.append(tr("Player %d") % (p + 1))
		else:
			names.append("You" if p == me else "The computer")
	var w := Ui.muted(end_line(final_state, names), 30)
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
	else:
		var key := "attack_wins" if me == H.ATTACKERS else "defend_wins"
		pairs = [["Your pieces", _pieces(me)], [("Wins attacking" if me == H.ATTACKERS else "Wins as the king"), Store.game_stat(game_id, key)], ["Win streak", Store.stat("streak")]]
	col.add_child(number_cards(pairs))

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

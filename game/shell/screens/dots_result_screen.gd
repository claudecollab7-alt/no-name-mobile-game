extends "res://shell/screens/result_popup.gd"
## End of a Dots and Boxes game: who won, the boxes each side took, and what next. Against
## the computer: play again moving first or second as before, or switch.

const D := preload("res://games/dots/dots_rules.gd")

var final_state: D.State
var game_id := "dots3"
var mode := "computer"
var level := "medium"
var me := 0  ## Your player number: 0 moved first (red), 1 second (blue).
var tossed := false


static func create(s: D.State, id: String, p_mode: String, p_level: String, p_me := 0, p_tossed := false) -> AppScreen:
	var r: AppScreen = load("res://shell/screens/dots_result_screen.gd").new()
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
	var res := D.result(final_state)
	var is_draw := res == D.DRAW
	var human_won := (res == D.WIN_0) == (me == 0) and not is_draw

	var title := "%s  ·  %s" % [tr(Games.title(game_id)).to_upper(), str(Games.info(game_id)["rules_name"])]
	var context: String
	if pass_play:
		context = tr("%s  ·  PASS AND PLAY") % title
	else:
		context = tr("%s  ·  %s  ·  YOU MOVED %s") % [title, tr(level.capitalize()).to_upper(), tr(my_side).to_upper()]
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
		headline = tr("Player %d wins!") % (1 if res == D.WIN_0 else 2)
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
			names.append("The computer")
	var w := Ui.muted(end_line(final_state, names) if res != D.ONGOING else "", 30)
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
		pairs = [["Red", final_state.score[0]], ["Blue", final_state.score[1]], ["Games", Store.game_stat(game_id, "pass_games")]]
	else:
		pairs = [["Your boxes", final_state.score[me]], ["Wins", Store.game_stat(game_id, "wins")], ["Win streak", Store.stat("streak")]]
	col.add_child(number_cards(pairs))

	var row := Ui.hbox(18)
	row.add_child(Ui.button("Home", func() -> void: app.home()))
	row.add_child(Ui.button("Rules", func() -> void: Games.how_to_play(app, game_id)))
	if mode == "computer":
		row.add_child(Ui.button("Move second" if me == 0 else "Move first", func() -> void: _again(me != 0)))
	col.add_child(row)
	col.add_child(Ui.button("Play again", func() -> void: _again(me == 0), true, 124))


## The boxes each side took, in one line: "You took 6 boxes to 3." `names` holds each
## player as the subject of a sentence; "You" reads as you.
static func end_line(s: D.State, names: Array) -> String:
	var res := D.result(s)
	if res == D.DRAW:
		return TranslationServer.translate("%d boxes each: a draw.") % s.score[0]
	var winner := 0 if res == D.WIN_0 else 1
	var words := "%s took %d box to %d." if s.score[winner] == 1 else "%s took %d boxes to %d."
	return TranslationServer.translate(words) % [
		TranslationServer.translate(str(names[winner])), s.score[winner], s.score[1 - winner]]


## A new game on the same board and level; `first` says whether you move first in it.
func _again(first: bool) -> void:
	var play: Script = load("res://shell/screens/dots_play_screen.gd")
	if mode == "computer":
		Store.set_last("seat", "first" if first else "second")
	app.pop()  # This popup...
	app.replace(play.create(game_id, mode, level, first))  # ...then the finished game beneath it.

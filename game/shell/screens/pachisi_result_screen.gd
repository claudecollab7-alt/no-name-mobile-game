extends "res://shell/screens/result_popup.gd"
## End of a Pachisi game: who won (a team in Partners, places alone), each player, a few
## numbers, and what next. Play again keeps the same seats, mode and level; the first
## player is drawn again.

const P := preload("res://games/pachisi/pachisi_rules.gd")
const Board := preload("res://games/pachisi/board/pachisi_board_view.gd")

const PLACES := ["1st", "2nd", "3rd", "4th"]
const MEDALS := [Color("#F2C14E"), Color("#C9D0D6"), Color("#D08B4E"), Color("#B9A58A")]

var final_state: P.State
var seats: Array = []
var partners := true
var level := "medium"
var names: Array = []
var played: Array = []


static func create(s: P.State, p_seats: Array, p_partners: bool, p_level: String) -> AppScreen:
	var r: AppScreen = load("res://shell/screens/pachisi_result_screen.gd").new()
	r.final_state = s
	r.seats = p_seats.duplicate()
	r.partners = p_partners
	r.level = p_level
	return r


func _ready() -> void:
	var play: Script = load("res://shell/screens/pachisi_play_screen.gd")
	played = play.resolve(seats, partners)
	names = play.names_for(seats, partners)
	var mode: String = play.mode_for(played)
	var me := played.find("you")
	var won := me >= 0 and P.has_won(final_state, me)
	var col := _popup()

	var what := tr("PARTNERS") if partners else tr("ALONE")
	var context := tr("PACHISI  ·  %s  ·  PASS AND PLAY") % what if mode == "pass" else tr("PACHISI  ·  %s  ·  %s") % [what, tr(level.capitalize()).to_upper()]
	var top := Ui.label(context, 24, Ui.MUTED, "bold")
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(top)

	var badge := Ui.icon("trophy", 96, Ui.ACCENT)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(badge)
	var headline: String
	if partners:
		var team_name := tr(P.TEAM_NAMES[final_state.team_won])
		if mode == "computer":
			headline = "Your team wins!" if won else "Your team lost"
		else:
			headline = tr("%s win!") % team_name
	else:
		var place := final_state.places.find(me) if me >= 0 else -1
		var winner := P.winner(final_state)
		if mode == "computer":
			headline = "You win!" if place == 0 else tr("You came %s") % tr(PLACES[clampi(place, 0, 3)])
		elif played[winner] == "you":
			headline = "You win!"
		else:
			headline = tr("%s wins!") % tr(P.COLOUR_NAMES[winner])
	var h := Ui.heading(headline, 70)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(h)

	var list := Ui.vbox(22 if partners else 10)
	if partners:
		for team: int in [final_state.team_won, 1 - final_state.team_won]:
			list.add_child(_team_row(team, team == final_state.team_won))
	else:
		for i in final_state.places.size():
			var c: int = final_state.places[i]
			list.add_child(_place_row(PLACES[mini(i, 3)], MEDALS[mini(i, 3)], [c]))
	col.add_child(list)

	var happy := mode == "pass" or won
	if won:
		Sfx.vibrate(40)
	_play_sound.call_deferred("win" if happy else "lose")
	if happy:
		_confetti()

	var pairs: Array
	if mode == "pass":
		pairs = [["Throws", final_state.rolls.size()], ["Twenty-fives", _count(25)], ["Games", Store.game_stat("pachisi", "pass_games")]]
	elif partners:
		pairs = [["Team wins", Store.game_stat("pachisi", "partners_wins")], ["Games", Store.game_stat("pachisi", "played")], ["Win streak", Store.stat("streak")]]
	else:
		pairs = [["Wins", Store.game_stat("pachisi", "wins")], ["Games", Store.game_stat("pachisi", "played")], ["Win streak", Store.stat("streak")]]
	col.add_child(number_cards(pairs))

	var row := Ui.hbox(18)
	row.add_child(Ui.button("Home", func() -> void: app.home()))
	row.add_child(Ui.button("Rules", func() -> void: Games.how_to_play(app, "pachisi")))
	col.add_child(row)
	col.add_child(Ui.button("Play again", _again, true, 124))


func _count(value: int) -> int:
	var n := 0
	for r: Array in final_state.rolls:
		if int(r[1]) == value:
			n += 1
	return n


## A team: "Won" or not, and its two colours with who played them.
func _team_row(team: int, winners: bool) -> Control:
	return _place_row(tr("Won") if winners else tr("Lost"), MEDALS[0] if winners else Ui.LINE, [team, team + 2])


func _place_row(medal_text: String, medal_colour: Color, colours: Array) -> Control:
	var row := Ui.hbox(18)
	var medal := PanelContainer.new()
	medal.custom_minimum_size = Vector2(92, 56)
	medal.add_theme_stylebox_override("panel", Ui.box(medal_colour, Color(0, 0, 0, 0), 28, 0, 0))
	var ml := Ui.label(medal_text, 26, Ui.INK, "bold")
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	medal.add_child(ml)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(medal)
	var people := Ui.vbox(6)
	people.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for c: int in colours:
		var line := Ui.hbox(14)
		var disc := PanelContainer.new()
		disc.custom_minimum_size = Vector2(44, 44)
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		disc.add_theme_stylebox_override("panel", Ui.box(Board.TONES[c][0], Board.TONES[c][1], 22, 3, 0))
		line.add_child(disc)
		var text := Ui.label(tr("%s  ·  %s") % [names[c], tr(P.COLOUR_NAMES[c])], 32, Ui.INK, "bold" if played[c] == "you" else "body")
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(text)
		people.add_child(line)
	row.add_child(people)
	return row


func _again() -> void:
	var play: Script = load("res://shell/screens/pachisi_play_screen.gd")
	app.pop()
	app.replace(play.create(seats, partners, level))

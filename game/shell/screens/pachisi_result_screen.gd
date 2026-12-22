extends "res://shell/screens/result_popup.gd"
## End of a Pachisi game: who won (a team in Partners, places alone), each player, a few
## numbers, and what next. Play again keeps the same seats, mode and level; the first
## player is drawn again. Online, Rematch asks the server, which starts once every person
## still in the room asks.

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
var online := false
var reason := ""
var gone := -1  ## Online Partners: the colour whose player left, losing for their team.
var _note: Label
var _rematch_button: Button
var _moving_on := false


static func create(s: P.State, p_seats: Array, p_partners: bool, p_level: String) -> AppScreen:
	var r: AppScreen = load("res://shell/screens/pachisi_result_screen.gd").new()
	r.final_state = s
	r.seats = p_seats.duplicate()
	r.partners = p_partners
	r.level = p_level
	return r


static func create_online(s: P.State, p_seats: Array, p_partners: bool, p_names: Array, p_reason: String, p_gone := -1) -> AppScreen:
	var r: AppScreen = create(s, p_seats, p_partners, "medium")
	r.online = true
	r.names = p_names.duplicate()
	r.reason = p_reason
	r.gone = p_gone
	return r


func _ready() -> void:
	var play: Script = load("res://shell/screens/pachisi_play_screen.gd")
	played = play.resolve(seats, partners)
	if not online:
		names = play.names_for(seats, partners)
	var mode: String = "online" if online else play.mode_for(played)
	var me := played.find("you")
	var won := me >= 0 and P.has_won(final_state, me)
	var col := _popup()

	var what := tr("PARTNERS") if partners else tr("ALONE")
	var context := tr("PACHISI  ·  %s  ·  PASS AND PLAY") % what if mode == "pass" else tr("PACHISI  ·  %s  ·  %s") % [what, tr(level.capitalize()).to_upper()]
	if online:
		context = tr("PACHISI  ·  %s  ·  ONLINE") % what
	var top := Ui.label(context, 24, Ui.MUTED, "bold")
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(top)

	var badge := Ui.icon("trophy", 96, Ui.ACCENT)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(badge)
	var headline: String
	if partners:
		var team_name := tr(P.TEAM_NAMES[maxi(final_state.team_won, 0)])
		if mode == "computer" or mode == "online":
			headline = "Your team wins!" if won else "Your team lost"
		else:
			headline = tr("%s win!") % team_name
	else:
		var place := final_state.places.find(me) if me >= 0 else -1
		var winner := P.winner(final_state)
		if mode == "computer" or mode == "online":
			headline = "You win!" if place == 0 else tr("You came %s") % tr(PLACES[clampi(place, 0, 3)])
		elif played[winner] == "you":
			headline = "You win!"
		else:
			headline = tr("%s wins!") % tr(P.COLOUR_NAMES[winner])
	var h := Ui.heading(headline, 70)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(h)
	var left := gone
	if left < 0 and not partners and reason in ["left", "away", "timeout", "resign"] and final_state.places.size() >= 2:
		left = final_state.places[final_state.places.size() - 1]
	if online and left >= 0 and left < names.size() and reason in ["left", "away", "timeout", "resign"]:
		var why := {"left": "%s left the game.", "away": "%s lost connection and didn't come back.", "timeout": "%s ran out of time.", "resign": "%s gave up."}
		var sub := Ui.muted(tr(why[reason]) % names[left], 30)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(sub)

	var list := Ui.vbox(22 if partners else 10)
	if partners:
		var top_team := maxi(final_state.team_won, 0)
		for team: int in [top_team, 1 - top_team]:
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
	if online:
		pairs = [["Throws", final_state.rolls.size()], ["Twenty-fives", _count(25)], ["Online wins", Store.stat("online_wins")]]
	elif mode == "pass":
		pairs = [["Throws", final_state.rolls.size()], ["Twenty-fives", _count(25)], ["Games", Store.game_stat("pachisi", "pass_games")]]
	elif partners:
		pairs = [["Team wins", Store.game_stat("pachisi", "partners_wins")], ["Games", Store.game_stat("pachisi", "played")], ["Win streak", Store.stat("streak")]]
	else:
		pairs = [["Wins", Store.game_stat("pachisi", "wins")], ["Games", Store.game_stat("pachisi", "played")], ["Win streak", Store.stat("streak")]]
	col.add_child(number_cards(pairs))

	if online:
		_note = Ui.muted("", 28)
		_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(_note)
		var orow := Ui.hbox(18)
		orow.add_child(Ui.button("Home", func() -> void: app.home()))
		orow.add_child(Ui.button("Rules", func() -> void: Games.how_to_play(app, "pachisi")))
		col.add_child(orow)
		_rematch_button = Ui.button("Rematch", _ask_rematch, true, 124)
		_rematch_button.disabled = reason in ["left", "away"]
		col.add_child(_rematch_button)
		Online.message.connect(_on_online)
		return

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
			if str(msg.get("game", "")) != "pachisi":
				return
			_moving_on = true
			var play: Script = load("res://shell/screens/pachisi_play_screen.gd")
			app.pop()
			app.replace(play.create_online(msg))


func _exit_tree() -> void:
	if online and not _moving_on:
		Online.send({"t": "leave"})

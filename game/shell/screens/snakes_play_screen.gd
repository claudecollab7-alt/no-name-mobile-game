extends AppScreen
## A game of Snakes and Ladders or Paramapadham in progress (DISCUSSION.md section 35): the
## board with a pad for each player, a one-line hint saying what each roll did ("Kindness!
## Green climbed to 27."), and buttons to restart or see the roll history. Seats as in Ludo
## (You, Player, Computer, Empty): You with only computers is a game against the computer,
## any Player seat makes it pass and play. The roll decides every move, so a person only
## taps the die and a computer rolls by itself after a short pause. The first player is
## drawn at random; once only computers are left in the race, their places are played out
## at once.

const S := preload("res://games/snakes/snakes_rules.gd")
const Board := preload("res://games/snakes/board/snakes_board_view.gd")
const LudoPlay := preload("res://shell/screens/ludo_play_screen.gd")
const LudoBoard := preload("res://games/ludo/board/ludo_board_view.gd")
const ResultScreen := preload("res://shell/screens/snakes_result_screen.gd")

const END_PAUSE := 0.8  ## Seconds to look at the final board before the result card.
const COMPUTER_PAUSE := 0.45  ## Before a computer rolls, so turns can be followed.

var seats: Array = ["you", "empty", "computer", "empty"]
var board_id := S.CLASSIC

var board: Board
var dice := RandomNumberGenerator.new()  ## Every roll; tests may seed it.
var _hint: Label
var _finished := false
var _waiting := false  ## A computer's roll is on its way.
var _game_id := 0  ## Bumps on restart so a roll on its way is dropped.
var _note := ""  ## Said before the next hint: what the last roll did.


static func create(p_seats: Array, p_board := S.CLASSIC) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/snakes_play_screen.gd").new()
	s.seats = p_seats.duplicate()
	s.board_id = p_board
	return s


func mode() -> String:
	return LudoPlay.mode_of(seats)


func me() -> int:
	return seats.find("you")


## The records' game id: "snakes" (classic) or "paramapadham".
func game() -> String:
	return "paramapadham" if board_id == S.PARAMAPADHAM else "snakes"


func _ready() -> void:
	dice.randomize()
	var col := page(false, 64, 40)
	col.add_child(top_bar(Games.title(game()), Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, game()))))
	var line := Ui.label("Pass and play" if mode() == "pass" else "Against the computer", 24, Ui.MUTED, "bold")
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(line)

	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.custom_minimum_size.y = 900
	col.add_child(area)
	board = Board.new()
	board.reduce_motion = Store.setting("reduce_motion")
	board.names = LudoPlay.names_of(seats)
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.changed.connect(_on_changed)
	board.played.connect(_on_played)
	board.rolled.connect(_on_rolled)
	board.roll_tapped.connect(func() -> void: board.roll_die(roll()))

	_hint = Ui.label("", 30, Ui.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size.y = 80
	col.add_child(_hint)
	var row := Ui.hbox(18)
	row.add_child(Ui.button("Restart", _new_game))
	row.add_child(Ui.button("Rolls", _show_rolls))
	col.add_child(row)
	_new_game()


## One roll of a fair die.
func roll() -> int:
	return dice.randi_range(1, 6)


func _new_game() -> void:
	_game_id += 1
	_finished = false
	_waiting = false
	_note = ""
	var playing := []
	var players := []
	for c in S.COLOURS:
		playing.append(seats[c] != "empty")
		if seats[c] != "empty":
			players.append(c)
	board.new_game(board_id, playing, players[dice.randi_range(0, players.size() - 1)])


func _is_person(colour: int) -> bool:
	return seats[colour] == "you" or seats[colour] == "player"


## A colour's name for the hints: "You", "Green" or "Green (Computer)".
func _who(colour: int) -> String:
	if seats[colour] == "you":
		return tr("You")
	var colour_name := tr(S.COLOUR_NAMES[colour])
	return colour_name if seats[colour] == "player" else tr("%s (Computer)") % colour_name


func _on_played(kind: String) -> void:
	match kind:
		"roll": Sfx.play("select")
		"step": Sfx.play("move")
		"ladder": Sfx.play("place")
		"snake": Sfx.play("capture")
		"finish": Sfx.play("solved")
		"nope", "wait", "three": Sfx.play("nope")


## Says what the roll just played did.
func _on_rolled(r: Dictionary) -> void:
	var s := board.state
	var last: Array = s.rolls[s.rolls.size() - 1] if not s.rolls.is_empty() else [0, 0]
	var who := _who(int(last[0]))
	var to := int(r.get("to", 0))
	match str(r.get("result", "")):
		"wait":
			_note = tr("%s rolled a %d: a 1 is needed to begin.") % [who, int(last[1])]
		"three":
			_note = tr("Three 6s in a row: %s loses the turn.") % who
		"move":
			var virtue := S.jump_name(board_id, int(r["reached"]))
			if bool(r["finished"]):
				_note = tr("%s reached Vaikuntha!") % who if board_id == S.PARAMAPADHAM else tr("%s reached %d!") % [who, to]
			elif r["jump"] == "ladder":
				_note = (tr("%s! ") % tr(virtue) if virtue != "" else "") + tr("%s climbed to %d.") % [who, to]
			elif r["jump"] == "snake":
				_note = (tr("%s! ") % tr(virtue) if virtue != "" else "") + tr("%s slid down to %d.") % [who, to]
			elif bool(r["bounced"]):
				_note = tr("Too far: %s bounced back to %d.") % [who, to]
			else:
				_note = ""
		_:
			_note = ""


func _on_changed() -> void:
	var s := board.state
	if s == null:
		return
	if S.is_over(s):
		_finish()
		return
	var person := _is_person(s.turn)
	board.interactive = person and not _finished
	_hint.text = _hint_for(s)
	if board.busy or _finished:
		return
	if _only_computers_left():
		_play_out()
	elif not person:
		_computer_step()


func _hint_for(s: S.State) -> String:
	var lead := _note + " " if _note != "" else ""
	if s.rolls.is_empty():
		if seats[s.turn] == "you":
			lead = tr("Drawn at random: you go first. ")
		else:
			lead = tr("Drawn at random: %s goes first. ") % _who(s.turn)
	if not _is_person(s.turn):
		return lead + tr("%s is rolling…") % _who(s.turn)
	var many := seats.filter(func(k: String) -> bool: return k == "you" or k == "player").size() > 1
	var tap := tr("%s: tap the die to roll.") % _who(s.turn) if many else tr("Tap the die to roll.")
	if s.pos[s.turn] == 0 and board_id == S.PARAMAPADHAM:
		tap += " " + tr("A 1 brings you onto the board.")
	return lead + tap


## The race is down to computers: every person has finished.
func _only_computers_left() -> bool:
	var s := board.state
	for c in S.players(s):
		if _is_person(c) and not s.places.has(c):
			return false
	return true


func _computer_step() -> void:
	if _waiting:
		return
	_waiting = true
	var id := _game_id
	await get_tree().create_timer(COMPUTER_PAUSE).timeout
	if id != _game_id:
		return  # Restarted meanwhile.
	_waiting = false
	if not is_inside_tree() or _finished or board.busy:
		return
	var s := board.state
	if _is_person(s.turn) or S.is_over(s):
		_on_changed()
		return
	board.roll_die(roll())


## Plays the rest of the race between the computers at once and shows the end.
func _play_out() -> void:
	var s := board.state.copy()
	var guard := 0
	while not S.is_over(s) and guard < 20000:
		guard += 1
		S.roll(s, roll())
	board.set_state(s)


func _finish() -> void:
	if _finished:
		return
	_finished = true
	board.interactive = false
	var s := board.state
	_hint.text = tr("%s win!") % tr("You") if S.winner(s) == me() and me() >= 0 else tr("%s wins!") % _who(S.winner(s))
	Store.record_race_game(game(), mode(), "", s.places.find(me()) if me() >= 0 else -1)
	var id := _game_id
	await get_tree().create_timer(END_PAUSE).timeout
	if not is_inside_tree() or id != _game_id:
		return
	app.push(ResultScreen.create(s, seats))


## The roll history: how many times each player rolled each number.
func _show_rolls() -> void:
	var s := board.state
	var counts := S.roll_counts(s)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 14)
	grid.add_child(Ui.label("", 26))
	for v in range(1, 7):
		grid.add_child(_cell(str(v), Ui.MUTED, "bold"))
	grid.add_child(_cell("All", Ui.MUTED, "bold"))
	for c in S.players(s):
		var who := Ui.hbox(10)
		var disc := PanelContainer.new()
		disc.custom_minimum_size = Vector2(36, 36)
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		disc.add_theme_stylebox_override("panel", Ui.box(LudoBoard.TONES[c][0], LudoBoard.TONES[c][1], 18, 3, 0))
		who.add_child(disc)
		var n := Ui.label(tr("You") if seats[c] == "you" else tr(S.COLOUR_NAMES[c]), 28, Ui.INK, "bold")
		n.custom_minimum_size.x = 170
		n.clip_text = true
		who.add_child(n)
		grid.add_child(who)
		var total := 0
		for v in 6:
			total += int(counts[c][v])
			grid.add_child(_cell(str(counts[c][v]), Ui.ACCENT if v == 5 else Ui.INK, "bold" if v == 5 else "body"))
		grid.add_child(_cell(str(total), Ui.MUTED))
	var rows: Array = [Modal.text("Every roll is random. Here is how the die has fallen for each player this game."), grid]
	if s.rolls.is_empty():
		rows = [Modal.text("No rolls yet. Every roll is random, and each one is counted here as the game goes.")]
	Modal.show(app, "Roll history", rows, [["Close", func() -> void: pass, true]])


func _cell(text: String, color: Color, kind := "body") -> Label:
	var l := Ui.label(text, 30, color, kind)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 52
	return l

extends AppScreen
## A Dayakattam game in progress (DISCUSSION.md section 36): the board with a pad for each
## player, a one-line hint, and buttons to restart or see the throw history. Seats as in
## Ludo (You, Player, Computer, Empty): You with only computers is a game against the
## computer; any Player seat makes it pass and play. The board turns so your colour starts
## at the bottom. The first player is drawn at random; each throw is two fair four-sided
## sticks (D97). The computer throws and moves by itself; when a throw leaves only one
## choice it is played for you. The hint says when a player's first capture opens the way
## in (D99), and reminds a player who can't go in yet. Once only computers are left in the
## race, their places are played out at once.

const D := preload("res://games/dayakattam/dayakattam_rules.gd")
const Board := preload("res://games/dayakattam/board/dayakattam_board_view.gd")
const LudoBoard := preload("res://games/ludo/board/ludo_board_view.gd")
const LudoPlay := preload("res://shell/screens/ludo_play_screen.gd")
const ResultScreen := preload("res://shell/screens/dayakattam_result_screen.gd")

const LEVEL_NAMES := {"easy": "Easy", "medium": "Medium", "hard": "Hard"}
const END_PAUSE := 0.8
const COMPUTER_PAUSE := 0.4
const AUTO_PAUSE := 0.35

var seats: Array = ["you", "empty", "computer", "empty"]
var level := "medium"

var board: Board
var dice := RandomNumberGenerator.new()  ## Every throw; tests may seed it.
var _ai := DayakattamOpponent.new()
var _hint: Label
var _finished := false
var _waiting := false
var _game_id := 0
var _note := ""  ## Said before the next hint: what happened to the last throw.
var _cut_seen := [false, false, false, false]  ## Whose first capture has been told.


static func create(p_seats: Array, p_level := "medium") -> AppScreen:
	var s: AppScreen = load("res://shell/screens/dayakattam_play_screen.gd").new()
	s.seats = p_seats.duplicate()
	s.level = p_level
	return s


func mode() -> String:
	return LudoPlay.mode_of(seats)


func me() -> int:
	return seats.find("you")


func _ready() -> void:
	dice.randomize()
	var col := page(false, 64, 40)
	var title := "Pass and play" if mode() == "pass" else tr("vs Computer · %s") % tr(LEVEL_NAMES.get(level, "Medium"))
	col.add_child(top_bar(title, Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, "dayakattam"))))
	var line := Ui.label("Dayakattam", 24, Ui.MUTED, "bold")
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(line)

	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.custom_minimum_size.y = 900
	col.add_child(area)
	board = Board.new()
	board.show_hints = Store.setting("hints")
	board.reduce_motion = Store.setting("reduce_motion")
	board.bottom_colour = maxi(me(), 0)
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
	row.add_child(Ui.button("Restart", _restart))
	row.add_child(Ui.button("Throws", _show_rolls))
	col.add_child(row)
	_new_game()


## One throw of the two sticks, each blank / 1 / 2 / 3 with equal chance.
func roll() -> int:
	return D.throw_value(dice.randi_range(0, 3), dice.randi_range(0, 3))


func _new_game() -> void:
	_game_id += 1
	_finished = false
	_waiting = false
	_note = ""
	_cut_seen = [false, false, false, false]
	var playing := []
	var players := []
	for c in D.COLOURS:
		playing.append(seats[c] != "empty")
		if seats[c] != "empty":
			players.append(c)
	board.new_game(playing, players[dice.randi_range(0, players.size() - 1)])


func _restart() -> void:
	_ai = DayakattamOpponent.new()
	_new_game()


func _is_person(colour: int) -> bool:
	return seats[colour] == "you" or seats[colour] == "player"


func _who(colour: int) -> String:
	if seats[colour] == "you":
		return tr("You")
	var colour_name := tr(D.COLOUR_NAMES[colour])
	return colour_name if seats[colour] == "player" else tr("%s (Computer)") % colour_name


func _on_played(kind: String) -> void:
	match kind:
		"roll": Sfx.play("select")
		"out", "step": Sfx.play("move")
		"capture": Sfx.play("capture")
		"home": Sfx.play("solved")
		"nope": Sfx.play("nope")


func _on_rolled(result: String) -> void:
	var s := board.state
	var last: Array = s.rolls[s.rolls.size() - 1] if not s.rolls.is_empty() else [0, 0]
	var who := _who(int(last[0]))
	match result:
		"pass":
			_note = tr("%s threw a %d: no move.") % [who, int(last[1])]
		"again":
			_note = tr("A %d, but no token can move: %s throws again.") % [int(last[1]), who]
		_:
			_note = ""


func _on_changed() -> void:
	var s := board.state
	if s == null:
		return
	for c in D.COLOURS:  # A first capture opens the way in (D99).
		if s.cut[c] and not _cut_seen[c]:
			_cut_seen[c] = true
			if s.moves_played > 0:
				_note = tr("You captured: your tokens can now go in.") if seats[c] == "you" else tr("%s captured, so their tokens can now go in.") % _who(c)
	if D.is_over(s):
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
	elif s.phase == D.MOVE and _single_choice(s):
		_auto_move()


func _hint_for(s: D.State) -> String:
	var lead := _note + " " if _note != "" else ""
	if s.rolls.is_empty():
		if seats[s.turn] == "you":
			lead = tr("Drawn at random: you go first. ")
		elif _is_person(s.turn):
			lead = tr("Drawn at random: %s goes first. ") % _who(s.turn)
		else:
			return tr("Drawn at random: %s goes first.") % _who(s.turn)
	var many := seats.filter(func(k: String) -> bool: return k == "you" or k == "player").size() > 1
	var named := tr("%s: ") % _who(s.turn) if many else ""
	if not _is_person(s.turn):
		if s.phase == D.MOVE:
			return lead + tr("%s threw a %d.") % [_who(s.turn), s.dice]
		return lead + tr("%s is throwing…") % _who(s.turn)
	var remind := ""
	if not s.cut[s.turn] and _near_the_turn(s, s.turn):
		remind = " " + tr("Capture a token first, or you'll go round again.")
	if s.phase == D.MOVE:
		if not many:
			return lead + tr("You threw a %d. Tap a glowing token to move it.") % s.dice + remind
		return lead + tr("%s threw a %d. Tap a glowing token to move it.") % [_who(s.turn), s.dice] + remind
	return lead + named + (tr("tap the sticks to throw.") if many else tr("Tap the sticks to throw.")) + remind


## A token of `colour` close to where it would turn in, if it could.
func _near_the_turn(s: D.State, colour: int) -> bool:
	for t in s.tokens_each:
		var p: int = s.tokens[colour][t]
		if p >= 16 and p < D.OUTER:
			return true
	return false


func _single_choice(s: D.State) -> bool:
	var moves := board.movable()
	if moves.is_empty():
		return false
	for t in moves:
		if s.tokens[s.turn][t] != s.tokens[s.turn][moves[0]]:
			return false
	return true


func _only_computers_left() -> bool:
	var s := board.state
	for c in D.players(s):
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
		return
	_waiting = false
	if not is_inside_tree() or _finished or board.busy:
		return
	var s := board.state
	if _is_person(s.turn) or D.is_over(s):
		_on_changed()
		return
	if s.phase == D.ROLL:
		board.roll_die(roll())
	else:
		board.play_token(_ai.choose_token(s, level))


func _auto_move() -> void:
	if _waiting:
		return
	_waiting = true
	var id := _game_id
	var turn := board.state.turn
	var rolls := board.state.rolls.size()
	await get_tree().create_timer(AUTO_PAUSE).timeout
	if id != _game_id:
		return
	_waiting = false
	if not is_inside_tree() or _finished or board.busy:
		return
	var s := board.state
	if s.phase != D.MOVE or s.turn != turn or s.rolls.size() != rolls:
		return
	var moves := board.movable()
	if not moves.is_empty():
		board.before_move.emit(s)
		board.play_token(moves[0])


func _play_out() -> void:
	var s := board.state.copy()
	var guard := 0
	while not D.is_over(s) and guard < 40000:
		guard += 1
		if s.phase == D.ROLL:
			D.roll(s, roll())
		else:
			D.move(s, _ai.choose_token(s, "easy"))
	board.set_state(s)


func _finish() -> void:
	if _finished:
		return
	_finished = true
	board.interactive = false
	var s := board.state
	_hint.text = tr("%s win!") % tr("You") if D.winner(s) == me() and me() >= 0 else tr("%s wins!") % _who(D.winner(s))
	Store.record_race_game("dayakattam", mode(), level, s.places.find(me()) if me() >= 0 else -1)
	var id := _game_id
	await get_tree().create_timer(END_PAUSE).timeout
	if not is_inside_tree() or id != _game_id:
		return
	app.push(ResultScreen.create(s, seats, level))


## The throw history (D83, D97): how many times each player threw each value.
func _show_rolls() -> void:
	var s := board.state
	var counts := D.roll_counts(s)
	var grid := GridContainer.new()
	grid.columns = 9
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 14)
	grid.add_child(Ui.label("", 26))
	for v: int in D.THROWS:
		grid.add_child(_cell(str(v), Ui.MUTED, "bold"))
	grid.add_child(_cell("All", Ui.MUTED, "bold"))
	for c in D.players(s):
		var who := Ui.hbox(8)
		var disc := PanelContainer.new()
		disc.custom_minimum_size = Vector2(32, 32)
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		disc.add_theme_stylebox_override("panel", Ui.box(LudoBoard.TONES[c][0], LudoBoard.TONES[c][1], 16, 3, 0))
		who.add_child(disc)
		var n := Ui.label(tr("You") if seats[c] == "you" else tr(D.COLOUR_NAMES[c]), 26, Ui.INK, "bold")
		n.custom_minimum_size.x = 120
		n.clip_text = true
		who.add_child(n)
		grid.add_child(who)
		var total := 0
		for k in D.THROWS.size():
			total += int(counts[c][k])
			var rare: bool = D.THROWS[k] in [6, 12]
			grid.add_child(_cell(str(counts[c][k]), Ui.ACCENT if rare else Ui.INK, "bold" if rare else "body"))
		grid.add_child(_cell(str(total), Ui.MUTED))
	var rows: Array = [Modal.text("Every throw is two fair sticks. A 3 comes up most; 6 and 12 (two blanks) about 1 throw in 16. Here is how each player's throws have fallen."), grid]
	if s.rolls.is_empty():
		rows = [Modal.text("No throws yet. Every throw is two fair sticks, and each one is counted here as the game goes.")]
	Modal.show(app, "Throw history", rows, [["Close", func() -> void: pass, true]])


func _cell(text: String, color: Color, kind := "body") -> Label:
	var l := Ui.label(text, 28, color, kind)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 44
	return l

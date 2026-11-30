extends AppScreen
## A Ludo game in progress (DISCUSSION.md section 34): the board with a pad for each
## player, a one-line hint, and buttons to restart or see the roll history (D83).
## `seats` holds each colour's seat: "you", "player", "computer" or "empty" (D84). With
## You and only computers it is a game against the computer; any Player seat makes it
## pass and play. The board turns so your colour sits bottom left. The first player is
## drawn at random; the dice here are truly random, one RandomNumberGenerator roll each.
## The computer rolls and moves by itself; when a roll leaves only one choice, it is
## played for you. Once only computers are left in the race, their places are played out
## at once, without the board.

const L := preload("res://games/ludo/ludo_rules.gd")
const Board := preload("res://games/ludo/board/ludo_board_view.gd")
const AI := preload("res://games/ludo/ai/ludo_opponent.gd")
const ResultScreen := preload("res://shell/screens/ludo_result_screen.gd")

const LEVEL_NAMES := {"easy": "Easy", "medium": "Medium", "hard": "Hard"}
const END_PAUSE := 0.8  ## Seconds to look at the final board before the result card.
const COMPUTER_PAUSE := 0.4  ## Before the computer rolls or moves, so turns can be followed.
const AUTO_PAUSE := 0.35  ## Before a move that was the only choice is played for you.

var seats: Array = ["you", "empty", "computer", "empty"]
var length := "classic"
var level := "medium"

var board: Board
var dice := RandomNumberGenerator.new()  ## Every roll; tests may seed it.
var _ai := AI.new()
var _hint: Label
var _finished := false
var _waiting := false  ## A computer step or an automatic move is on its way.
var _game_id := 0  ## Bumps on restart so a step on its way is dropped.
var _note := ""  ## Said before the next hint: what happened to the last roll.


static func create(p_seats: Array, p_length := "classic", p_level := "medium") -> AppScreen:
	var s: AppScreen = load("res://shell/screens/ludo_play_screen.gd").new()
	s.seats = p_seats.duplicate()
	s.length = p_length
	s.level = p_level
	return s


## "computer" with You against computers only; otherwise "pass" (pass and play).
static func mode_of(p_seats: Array) -> String:
	return "computer" if p_seats.has("you") and not p_seats.has("player") else "pass"


## What each colour is called on its pad and in the hints.
static func names_of(p_seats: Array) -> Array:
	var out := []
	var n := 0
	for c in L.COLOURS:
		match str(p_seats[c]):
			"you":
				out.append(TranslationServer.translate("You"))
			"player":
				n += 1
				out.append(TranslationServer.translate("Player %d") % n)
			"computer":
				out.append(TranslationServer.translate("Computer"))
			_:
				out.append("")
	return out


func mode() -> String:
	return mode_of(seats)


func me() -> int:
	return seats.find("you")


func _ready() -> void:
	dice.randomize()
	var col := page(false, 64, 40)
	var title := "Pass and play" if mode() == "pass" else tr("vs Computer · %s") % tr(LEVEL_NAMES.get(level, "Medium"))
	col.add_child(top_bar(title, Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, "ludo"))))
	var line := Ui.label("Classic · four tokens each" if length != "quick" else "Quick · two tokens each", 24, Ui.MUTED, "bold")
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
	board.names = names_of(seats)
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
	for c in L.COLOURS:
		playing.append(seats[c] != "empty")
	var players := []
	for c in L.COLOURS:
		if playing[c]:
			players.append(c)
	var first: int = players[dice.randi_range(0, players.size() - 1)]
	board.new_game(playing, 2 if length == "quick" else 4, first)


func _restart() -> void:
	_ai = AI.new()
	_new_game()


func _is_person(colour: int) -> bool:
	return seats[colour] == "you" or seats[colour] == "player"


## A colour's name for the hints: "Green" or "Green (Computer)".
func _who(colour: int) -> String:
	var colour_name := tr(L.COLOUR_NAMES[colour])
	if seats[colour] == "you":
		return tr("You")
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
			_note = tr("%s rolled a %d: no move.") % [who, int(last[1])]
		"three":
			_note = tr("Three 6s in a row: %s loses the turn.") % who
		"again":
			_note = tr("A 6, but no token can move: %s rolls again.") % who
		_:
			_note = ""


func _on_changed() -> void:
	var s := board.state
	if s == null:
		return
	if L.is_over(s):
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
	elif s.phase == L.MOVE and _single_choice(s):
		_auto_move()


func _hint_for(s: L.State) -> String:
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
		if s.phase == L.MOVE:
			return lead + tr("%s rolled a %d.") % [_who(s.turn), s.dice]
		return lead + tr("%s is rolling…") % _who(s.turn)
	if s.phase == L.MOVE:
		if not many:
			return lead + tr("You rolled a %d. Tap a glowing token to move it.") % s.dice
		return lead + tr("%s rolled a %d. Tap a glowing token to move it.") % [_who(s.turn), s.dice]
	return lead + named + (tr("tap the die to roll.") if many else tr("Tap the die to roll."))


## Every legal move goes the same way (one token, or tokens on the same square).
func _single_choice(s: L.State) -> bool:
	var moves := board.movable()
	if moves.is_empty():
		return false
	for t in moves:
		if s.tokens[s.turn][t] != s.tokens[s.turn][moves[0]]:
			return false
	return true


## The race is down to computers: every person has finished (and there was one).
func _only_computers_left() -> bool:
	var s := board.state
	for c in L.players(s):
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
		return  # Restarted meanwhile; the new game has its own steps.
	_waiting = false
	if not is_inside_tree() or _finished or board.busy:
		return
	var s := board.state
	if _is_person(s.turn) or L.is_over(s):
		_on_changed()  # The position changed meanwhile: see what it needs now.
		return
	if s.phase == L.ROLL:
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
	if s.phase != L.MOVE or s.turn != turn or s.rolls.size() != rolls:
		return  # Already moved by a tap.
	var moves := board.movable()
	if not moves.is_empty():
		board.before_move.emit(s)
		board.play_token(moves[0])


## Plays the rest of the race between the computers at once and shows the end.
func _play_out() -> void:
	var s := board.state.copy()
	var guard := 0
	while not L.is_over(s) and guard < 20000:
		guard += 1
		if s.phase == L.ROLL:
			L.roll(s, roll())
		else:
			L.move(s, _ai.choose_token(s, level))
	board.set_state(s)


func _finish() -> void:
	if _finished:
		return
	_finished = true
	board.interactive = false
	var s := board.state
	_hint.text = tr("%s win!") % tr("You") if L.winner(s) == me() and me() >= 0 else tr("%s wins!") % _who(L.winner(s))
	Store.record_ludo_game(mode(), level, s.places.find(me()) if me() >= 0 else -1)
	var id := _game_id
	await get_tree().create_timer(END_PAUSE).timeout
	if not is_inside_tree() or id != _game_id:
		return
	app.push(ResultScreen.create(s, seats, length, level))


## The roll history (D83): how many times each player rolled each number.
func _show_rolls() -> void:
	var s := board.state
	var counts := L.roll_counts(s)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 14)
	grid.add_child(Ui.label("", 26))
	for v in range(1, 7):
		grid.add_child(_cell(str(v), Ui.MUTED, "bold"))
	grid.add_child(_cell("All", Ui.MUTED, "bold"))
	for c in L.players(s):
		var who := Ui.hbox(10)
		var disc := PanelContainer.new()
		disc.custom_minimum_size = Vector2(36, 36)
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		disc.add_theme_stylebox_override("panel", Ui.box(Board.TONES[c][0], Board.TONES[c][1], 18, 3, 0))
		who.add_child(disc)
		var n := Ui.label(tr("You") if seats[c] == "you" else tr(L.COLOUR_NAMES[c]), 28, Ui.INK, "bold")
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

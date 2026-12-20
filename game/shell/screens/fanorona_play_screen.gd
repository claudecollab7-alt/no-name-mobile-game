extends AppScreen
## A Fanorona game in progress (DISCUSSION.md section 40): the opponent's panel on top,
## the board, your panel below, each with the stones they have left, and a one-line hint
## that follows the game: you must capture, which row to take, capture again or stop, and
## what the other side took in their turn. Light (player 0) always moves first; against
## the computer you chose whether that is you. Modes: "computer" and "pass" (two people,
## one phone; Player 1 is light). A turn can be several steps: while your stone can
## capture again the turn stays with you, and the Done button ends it. The computer
## chooses its whole turn at once and plays it here a step at a time.

const F := preload("res://games/fanorona/fanorona_rules.gd")
const Board := preload("res://games/fanorona/board/fanorona_board_view.gd")
const AI := preload("res://games/fanorona/ai/fanorona_opponent.gd")
const ResultScreen := preload("res://shell/screens/fanorona_result_screen.gd")

const LEVEL_NAMES := {"easy": "Easy", "medium": "Medium", "hard": "Hard"}
const END_PAUSE := 0.8  ## Seconds to look at the final board before the result card.
const BEAT := 0.35  ## Seconds before each step the computer plays, so it can be followed.

var game_id := "fanorona"
var mode := "computer"
var level := "medium"
var me := 0  ## Your player number: 0 if you move first (light), 1 if second (dark).
var tossed := false  ## Who moves first was decided by a coin toss.

var board: Board
var _ai := AI.new()
var _panels: Array = []  ## Per player number: [panel, pill, count label]
var _hint: Label
var _done: Button  ## Ends your chain of captures.
var _history: Array = []  ## States before each of your steps, for undo.
var _thinking := false
var _finished := false
var _game_id := 0  ## Bumps on restart and undo, so a pending computer move is dropped.
var _threads: Array[Thread] = []
var _steps := PackedInt32Array()  ## The rest of the computer's turn, still to play.
var _turn_of := -1  ## Whose turn it was at the last settled position.
var _stones_at_turn := PackedInt32Array([0, 0])  ## The stones each side had when that turn began.
var _lead := ""  ## What the other side took in their last turn, said when yours begins.


static func create(id: String, p_mode: String, p_level: String, p_first := true, p_tossed := false) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/fanorona_play_screen.gd").new()
	s.game_id = id
	s.mode = p_mode
	s.level = p_level
	s.me = 0 if p_first or p_mode == "pass" else 1
	s.tossed = p_tossed
	return s


func _ready() -> void:
	var col := page(false, 64, 40)
	var help := Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, game_id))
	var title := "Pass and play" if mode == "pass" else tr("vs Computer · %s") % tr(LEVEL_NAMES.get(level, "Medium"))
	col.add_child(top_bar(title, help))
	_panels.resize(2)
	_panels[1 - me] = _player_panel(1 - me)
	col.add_child(_panels[1 - me][0])

	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.custom_minimum_size.y = 700
	col.add_child(area)
	board = Board.new()
	board.bottom = me
	board.show_hints = Store.setting("hints")
	board.reduce_motion = Store.setting("reduce_motion")
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.changed.connect(_on_changed)
	board.played.connect(_on_played)
	board.before_move.connect(func(s: F.State) -> void:
		_done.disabled = true  # Until this step has played out.
		if mode == "computer":
			_history.append(s))

	_panels[me] = _player_panel(me)
	col.add_child(_panels[me][0])

	_hint = Ui.label("", 30, Ui.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size.y = 80
	col.add_child(_hint)

	var row := Ui.hbox(18)
	row.add_child(Ui.button("Restart", _restart))
	if mode == "computer":
		row.add_child(Ui.button("Undo", _undo))
	_done = Ui.button("Done", func() -> void: board.stop(), true)
	_done.disabled = true
	row.add_child(_done)
	col.add_child(row)
	board.new_game()


func _player_name(p: int) -> String:
	if mode == "pass":
		return tr("Player %d") % (p + 1)
	return tr("You") if p == me else tr("Computer")


func _player_panel(p: int) -> Array:
	var panel := Ui.card(Ui.PANEL, Ui.LINE, 22)
	var row := Ui.hbox(22)
	panel.add_child(row)
	if mode == "computer" and p != me:
		var bot := PanelContainer.new()
		bot.custom_minimum_size = Vector2(84, 84)
		bot.add_theme_stylebox_override("panel", Ui.box(Ui.WARM, Ui.ACCENT_LINE, 42, 3, 0))
		var ic := Ui.icon("robot", 52, Ui.ACCENT)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bot.add_child(ic)
		row.add_child(bot)
	elif mode == "pass":
		row.add_child(Ui.avatar("goat" if p == 0 else "tiger", p, 84))
	else:
		row.add_child(Ui.avatar(Store.avatar(), Store.avatar_colour(), 84))
	var text := Ui.vbox(0)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	var name_row := Ui.hbox(14)
	text.add_child(name_row)
	name_row.add_child(Ui.heading(_player_name(p), 40))
	var pill := Ui.pill("Your turn")
	name_row.add_child(pill)
	text.add_child(Ui.label("Light · moves first" if p == 0 else "Dark · moves second", 26, Ui.MUTED))
	var count := Ui.heading(str(F.PIECES), 48)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(count)
	row.add_child(_stone(p))
	return [panel, pill, count]


## A stone in the player's colour, as on the board.
func _stone(p: int) -> Control:
	var tones: Array = Board.STONES[p]
	var d := PanelContainer.new()
	d.custom_minimum_size = Vector2(72, 72)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.add_theme_stylebox_override("panel", Ui.box(tones[0], tones[1], 36, 5, 0))
	return d


func _human_turn() -> bool:
	return mode == "pass" or board.state.turn == me


func _on_played(kind: String) -> void:
	match kind:
		"pick", "choose", "stop": Sfx.play("select")
		"move": Sfx.play("move")
		"capture": Sfx.play("capture")
		"nope": Sfx.play("nope")
	if board.busy or _finished or not board.interactive or F.is_over(board.state):
		return
	if kind == "choose":
		_hint.text = tr("This step can take either row. Tap a stone in the row you want.")
	elif kind == "pick":  # Picked up, or put back.
		_hint.text = _line_now(board.state)


func _pill_text(p: int, res: int) -> String:
	if res != F.ONGOING:
		return "Winner"
	if mode == "pass":
		return "To move"
	return "Your turn" if p == me else "Thinking…"


## "The computer took 3 stones. ", said when your turn comes after it took some.
func _took_line(p: int, n: int) -> String:
	if n <= 0 or (mode != "pass" and p == me):
		return ""
	var who := tr("The computer") if mode == "computer" else _player_name(p)
	return (tr("%s took a stone. ") % who) if n == 1 else (tr("%s took %d stones. ") % [who, n])


## What the player to move does now, by tapping.
func _your_line(s: F.State) -> String:
	var line: String
	if s.chain >= 0:
		line = tr("Capture again, or tap Done to end your turn.")
	elif F.must_capture(s):
		line = tr("You must capture: tap a gold stone, then where it steps.") if board.show_hints else tr("You must capture this turn. Tap a stone, then where it steps.")
	elif board.show_hints:
		line = tr("Nothing to capture. Tap a glowing stone, then the point it moves to.")
	else:
		line = tr("Nothing to capture. Tap one of your stones, then the point it moves to.")
	if mode == "pass":
		line = tr("%s: ") % _player_name(s.turn) + line
	return line


## The hint for a person's turn: the toss at the very start, what was just taken, and
## what to do now.
func _line_now(s: F.State) -> String:
	if s.chain >= 0:
		return _your_line(s)
	if tossed and mode == "computer" and _history.is_empty():
		return tr("Coin toss: you move first. " if me == 0 else "Coin toss: you move second. ") + _your_line(s)
	return _lead + _your_line(s)


func _on_changed() -> void:
	var s := board.state
	var res := F.result(s)
	var over := res != F.ONGOING
	for p in 2:
		var parts: Array = _panels[p]
		var active := (not over and s.turn == p) or (res == F.WIN_0 and p == 0) or (res == F.WIN_1 and p == 1)
		(parts[0] as PanelContainer).add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, Ui.ACCENT if active else Ui.LINE, 36, 4 if active else 3, 22))
		(parts[1] as Label).visible = active
		(parts[1] as Label).text = _pill_text(p, res)
		(parts[2] as Label).text = str(F.count(s, p))
	board.interactive = not over and _human_turn() and not _finished
	_done.disabled = not board.can_stop()
	# What the last turn took, worked out once when the turn changes hands.
	if s.turn != _turn_of or s.moves_played == 0:
		_lead = ""
		if _turn_of >= 0 and s.moves_played > 0:
			_lead = _took_line(_turn_of, _stones_at_turn[s.turn] - F.count(s, s.turn))
		_turn_of = s.turn
		_stones_at_turn = PackedInt32Array([F.count(s, 0), F.count(s, 1)])
	if over:
		_hint.text = ResultScreen.end_line(s, _names())
		_finish(res)
		return
	if not _human_turn():
		if s.moves_played == 0:
			_hint.text = "Coin toss: the computer moves first." if tossed else "The computer moves first."
		elif s.chain >= 0:
			_hint.text = tr("The computer is capturing…")
		else:
			_hint.text = tr("The computer is thinking…")
		_computer_move()
		return
	_hint.text = _line_now(s)


## Names for the end line, per player number, as the subject of a sentence.
func _names() -> Array:
	if mode == "pass":
		return [_player_name(0), _player_name(1)]
	return ["You", "The computer"] if me == 0 else ["The computer", "You"]


## Plays the computer's next step: the rest of a turn already chosen, or a new one.
func _computer_move() -> void:
	if _thinking:
		return
	_thinking = true
	board.interactive = false
	var id := _game_id
	await get_tree().create_timer(BEAT).timeout
	if not is_inside_tree() or _finished or id != _game_id:
		return
	if _steps.is_empty():
		var steps: PackedInt32Array
		if OS.has_feature("web"):
			steps = _ai.choose_turn(board.state, level, 700)  # Single-threaded: keep pauses short.
		else:
			var t := Thread.new()
			_threads.append(t)
			t.start(_ai.choose_turn.bind(board.state, level))
			while t.is_alive():
				await get_tree().process_frame
			steps = t.wait_to_finish()
			_threads.erase(t)
		if not is_inside_tree() or _finished or id != _game_id:
			return
		_steps = steps
	_thinking = false
	if _steps.is_empty():
		return
	var m := _steps[0]
	_steps.remove_at(0)
	board.play_move(m)


## Drops whatever the computer was about to do.
func _cancel() -> void:
	_game_id += 1
	_steps.clear()
	_turn_of = -1


func _restart() -> void:
	_cancel()
	_history.clear()
	_finished = false
	_thinking = false
	_ai = AI.new()  # A search still running from the last game keeps its own copy.
	board.interactive = true
	board.new_game()


## Puts up another position (undo, or one given from outside), forgetting the turn so far.
func show_position(s: F.State) -> void:
	_cancel()
	board.set_state(s)


## Takes back your last step and everything after it.
func _undo() -> void:
	if _thinking or _history.is_empty() or _finished:
		return
	show_position(_history.pop_back())


func _outcome(res: int) -> String:
	if res == F.DRAW:
		return "draw"
	return "win" if (res == F.WIN_0) == (me == 0) else "loss"


func _finish(res: int) -> void:
	if _finished:
		return
	_finished = true
	board.interactive = false
	Store.record_seat_game(game_id, mode, me == 0, level, _outcome(res))
	var id := _game_id
	await get_tree().create_timer(END_PAUSE).timeout  # A look at the final board first.
	if not is_inside_tree() or id != _game_id:
		return
	app.push(ResultScreen.create(board.state, game_id, mode, level, me, tossed))


func _exit_tree() -> void:
	for t in _threads:
		if t.is_started():
			t.wait_to_finish()

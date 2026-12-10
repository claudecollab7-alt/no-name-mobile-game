extends AppScreen
## A Dots and Boxes game in progress (DISCUSSION.md section 39): the opponent's panel on
## top, the board, your panel below, each with the boxes they have closed, and a one-line
## hint that follows the game: draw a line, a box closed so go again, a box ready to
## close, and when every line gives boxes away. Red (player 0) always moves first; against
## the computer you chose whether that is you. Modes: "computer" and "pass" (two people,
## one phone; Player 1 is red). A turn can be several lines: closing a box means drawing
## again, for the computer too.

const D := preload("res://games/dots/dots_rules.gd")
const Board := preload("res://games/dots/board/dots_board_view.gd")
const AI := preload("res://games/dots/ai/dots_opponent.gd")
const ResultScreen := preload("res://shell/screens/dots_result_screen.gd")
const GamePage := preload("res://shell/screens/dots_game_page.gd")

const LEVEL_NAMES := {"easy": "Easy", "medium": "Medium", "hard": "Hard"}
const END_PAUSE := 0.8  ## Seconds to look at the final board before the result card.

var game_id := "dots3"
var mode := "computer"
var level := "medium"
var me := 0  ## Your player number: 0 if you move first (red), 1 if second (blue).
var tossed := false  ## Who moves first was decided by a coin toss.

var board: Board
var _ai := AI.new()
var _panels: Array = []  ## Per player number: [panel, pill, count label]
var _hint: Label
var _history: Array = []  ## States before each of your lines, for undo.
var _thinking := false
var _finished := false
var _game_id := 0  ## Bumps on restart so a pending computer move is dropped.
var _threads: Array[Thread] = []
var _turn_of := -1  ## Whose turn it was at the last settled position.
var _score_at_turn := PackedInt32Array([0, 0])  ## The score when that turn began.


static func create(id: String, p_mode: String, p_level: String, p_first := true, p_tossed := false) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/dots_play_screen.gd").new()
	s.game_id = id
	s.mode = p_mode
	s.level = p_level
	s.me = 0 if p_first or p_mode == "pass" else 1
	s.tossed = p_tossed
	return s


func _size() -> int:
	return GamePage.size_of(game_id)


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
	board.show_hints = Store.setting("hints")
	board.reduce_motion = Store.setting("reduce_motion")
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.changed.connect(_on_changed)
	board.played.connect(_on_played)
	board.before_move.connect(func(s: D.State) -> void:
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
	col.add_child(row)
	board.new_game(_size())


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
	text.add_child(Ui.label("Red · moves first" if p == 0 else "Blue · moves second", 26, Ui.MUTED))
	var count := Ui.heading("0", 48)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(count)
	row.add_child(ink_swatch(p))
	return [panel, pill, count]


## A small closed box in the player's ink, as stamped on the board.
static func ink_swatch(p: int, side := 64) -> Control:
	var ink: Array = Board.INKS[p]
	var d := PanelContainer.new()
	d.custom_minimum_size = Vector2(side, side)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg: Color = ink[1]
	d.add_theme_stylebox_override("panel", Ui.box(Color(bg, 0.35), ink[0], 10, 5, 0))
	return d


func _human_turn() -> bool:
	return mode == "pass" or board.state.turn == me


func _on_played(kind: String) -> void:
	match kind:
		"line": Sfx.play("place")
		"box": Sfx.play("capture")
		"nope": Sfx.play("nope")


func _pill_text(p: int, res: int) -> String:
	if res != D.ONGOING:
		return "Winner"
	if mode == "pass":
		return "To move"
	return "Your turn" if p == me else "Thinking…"


## "The computer closed 3 boxes. ", said when your turn comes back after it took some.
func _took_line(p: int, n: int) -> String:
	if n <= 0 or (mode != "pass" and p == me):
		return ""
	var who := tr("The computer") if mode == "computer" else _player_name(p)
	return (tr("%s closed a box. ") % who) if n == 1 else (tr("%s closed %d boxes. ") % [who, n])


## What the player to move does now.
func _your_line(s: D.State) -> String:
	var line: String
	var moves := D.legal_moves(s)
	var can_close := Array(moves).any(func(l: int) -> bool: return D.closes(s, l) > 0)
	var any_safe := Array(moves).any(func(l: int) -> bool: return D.gives(s, l) == 0)
	if board.show_hints and can_close:
		line = tr("A box has three sides: draw the fourth to close it.")
	elif board.show_hints and not any_safe:
		line = tr("Every line now gives boxes away. Give away as few as you can.")
	else:
		line = tr("Tap between two dots to draw a line.")
	if mode == "pass":
		line = tr("%s: ") % _player_name(s.turn) + line
	return line


func _on_changed() -> void:
	var s := board.state
	var res := D.result(s)
	var over := res != D.ONGOING
	for p in 2:
		var parts: Array = _panels[p]
		var active := (not over and s.turn == p) or (res == D.WIN_0 and p == 0) or (res == D.WIN_1 and p == 1)
		(parts[0] as PanelContainer).add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, Ui.ACCENT if active else Ui.LINE, 36, 4 if active else 3, 22))
		(parts[1] as Label).visible = active
		(parts[1] as Label).text = _pill_text(p, res)
		(parts[2] as Label).text = str(s.score[p])
	board.interactive = not over and _human_turn() and not _finished
	# Whose turn it is now, and what the last turn brought.
	var lead := ""
	var again := false
	if s.turn != _turn_of or s.moves_played == 0:
		if _turn_of >= 0 and s.moves_played > 0:
			lead = _took_line(_turn_of, s.score[_turn_of] - _score_at_turn[_turn_of])
		_turn_of = s.turn
		_score_at_turn = s.score.duplicate()
	else:
		again = s.moves_played > 0 and s.last_move >= 0
	if over:
		_hint.text = ResultScreen.end_line(s, _names())
		_finish(res)
		return
	if not _human_turn():
		if s.moves_played == 0:
			_hint.text = "Coin toss: the computer moves first." if tossed else "The computer moves first."
		elif again:
			_hint.text = tr("The computer closed a box and goes again…")
		else:
			_hint.text = tr("The computer is thinking…")
		_computer_move()
		return
	if again:
		_hint.text = tr("A box! Draw another line.") if mode != "pass" else tr("%s: a box! Draw another line.") % _player_name(s.turn)
	elif s.moves_played <= 1 and tossed and mode == "computer":
		_hint.text = ("Coin toss: you move first. " if me == 0 else "Coin toss: you move second. ") + _your_line(s)
	else:
		_hint.text = lead + _your_line(s)


## Names for the end line, per player number, as the subject of a sentence.
func _names() -> Array:
	var out: Array = []
	for p in 2:
		if mode != "pass" and p == me:
			out.append("You")
		elif mode == "computer":
			out.append("The computer")
		else:
			out.append(_player_name(p))
	return out


func _computer_move() -> void:
	if _thinking:
		return
	_thinking = true
	board.interactive = false
	var id := _game_id
	await get_tree().create_timer(0.35).timeout  # A short beat so each line reads.
	if not is_inside_tree() or _finished or id != _game_id:
		return
	var snapshot := board.state
	var m: int
	if OS.has_feature("web"):
		m = _ai.choose_move(snapshot, level, 700)  # Single-threaded: keep pauses short.
	else:
		var t := Thread.new()
		_threads.append(t)
		t.start(_ai.choose_move.bind(snapshot, level))
		while t.is_alive():
			await get_tree().process_frame
		m = t.wait_to_finish()
		_threads.erase(t)
	if not is_inside_tree() or _finished or id != _game_id:
		return
	_thinking = false
	board.play_move(m)


func _restart() -> void:
	_game_id += 1
	_history.clear()
	_finished = false
	_thinking = false
	_turn_of = -1
	_ai = AI.new()  # A search still running from the last game keeps its own copy.
	board.interactive = true
	board.new_game(_size())


## Takes back your last line and everything after it.
func _undo() -> void:
	if _thinking or _history.is_empty() or _finished:
		return
	_game_id += 1
	_turn_of = -1
	board.set_state(_history.pop_back())


func _outcome(res: int) -> String:
	if res == D.DRAW:
		return "draw"
	return "win" if (res == D.WIN_0) == (me == 0) else "loss"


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

extends AppScreen
## One Checkers puzzle (BUILD_PLAN.md G6.7), for either rule set. You play the side to
## move (the board turns round when that is Red); the computer answers each move with its
## toughest defence. In a "gain" puzzle you've solved it once the computer has replied to
## your last move and you are still the pieces ahead; in a "win" puzzle, once they have no
## pieces or no move. A wrong move is explained and the position resets; each reset counts
## as a try. "Show answer" rings the squares of the right move (a revealed puzzle still
## counts as solved). Solved puzzles are remembered per rule set, and Next puzzle goes to
## the next unsolved one, easiest first.

const C := preload("res://games/checkers/checkers_rules.gd")
const Board := preload("res://games/checkers/board/checkers_board_view.gd")

var puzzle := {}
var game_id := "checkers"
var board: Board
var tries := 1
var revealed := false
var _mover := 0  ## The side you play: 0 Black, 1 Red.
var _moves_left := 1
var _base := 0  ## Your piece lead when the puzzle starts.
var _before: C.State  ## The position just before your latest move.
var _at_start := true
var _busy := false
var _tries_label: Label
var _feedback: Label
var _end_card: PanelContainer
var _end_title: Label
var _end_text: Label
var _end_row: HBoxContainer
var _answer_button: Button
var _round := 0  ## Bumps on reset so a pending reply is dropped.


static func create(p_puzzle: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/checkers_puzzle_screen.gd").new()
	s.puzzle = p_puzzle
	s.game_id = "checkers_intl" if str(p_puzzle.get("variant", "")) == C.INTERNATIONAL else "checkers"
	return s


func _ready() -> void:
	_mover = int(puzzle["turn"])
	var col := page(false, 64, 40)
	_tries_label = Ui.label("", 26, Ui.MUTED, "bold")
	col.add_child(top_bar(tr("%s puzzle %d") % [tr(Games.title(game_id)), int(puzzle["id"])], _tries_label))

	var card := Ui.card(Ui.CARD, Ui.LINE, 26)
	var row := Ui.hbox(20)
	var piece := PanelContainer.new()  # The colour you play.
	piece.custom_minimum_size = Vector2(64, 64)
	piece.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var tones: Array = Board.PIECES[_mover]
	piece.add_theme_stylebox_override("panel", Ui.box(tones[0], tones[1], 32, 5, 0))
	row.add_child(piece)
	var words := Ui.vbox(8)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var goal := Ui.label(CheckersPuzzles.goal_text(puzzle), 32, Ui.INK, "bold")
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(goal)
	words.add_child(Ui.label("You play Black" if _mover == 0 else "You play Red", 24, Ui.MUTED))
	words.add_child(_difficulty(int(puzzle["difficulty"])))
	row.add_child(words)
	card.add_child(row)
	col.add_child(card)

	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.custom_minimum_size.y = 560
	col.add_child(area)
	board = Board.new()
	board.reduce_motion = Store.setting("reduce_motion")
	board.show_hints = Store.setting("hints")
	board.flipped = _mover == 1
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.played.connect(func(kind: String) -> void:
		if kind == "move" or kind == "pick":
			Sfx.play("place")
		elif kind == "capture":
			Sfx.play("capture")
		elif kind == "nope":
			Sfx.play("nope"))
	board.before_move.connect(func(s: C.State) -> void: _before = s)
	board.human_moved.connect(_on_move)

	_feedback = Ui.label("", 30, Ui.MUTED)
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size.y = 84
	col.add_child(_feedback)

	var buttons := Ui.hbox(18)
	buttons.add_child(Ui.button("Start over", _reset))
	_answer_button = Ui.button("Show answer", _reveal)
	buttons.add_child(_answer_button)
	col.add_child(buttons)

	_end_card = Ui.card(Ui.WARM, Ui.ACCENT_LINE, 30)
	var ev := Ui.vbox(14)
	_end_title = Ui.heading("", 48)
	ev.add_child(_end_title)
	_end_text = Ui.muted("", 28)
	ev.add_child(_end_text)
	_end_row = Ui.hbox(16)
	ev.add_child(_end_row)
	_end_card.add_child(ev)
	_end_card.visible = false
	col.add_child(_end_card)
	_reset()


func _difficulty(level: int) -> HBoxContainer:
	var row := Ui.hbox(8)
	for i in 5:
		var d := PanelContainer.new()
		d.custom_minimum_size = Vector2(26, 26)
		d.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT if i < level else Ui.SOFT, Color(0, 0, 0, 0), 13, 0, 0))
		row.add_child(d)
	row.add_child(Ui.label(["", "Gentle", "Easy", "Medium", "Tricky", "Hard"][clampi(level, 1, 5)], 24, Ui.MUTED))
	return row


func _answer() -> PackedInt32Array:
	var out := PackedInt32Array()
	for sq: Variant in puzzle["answer"]:
		out.append(int(sq))
	return out


func _reset() -> void:
	if _end_card.visible:
		return
	_round += 1
	_busy = false
	_at_start = true
	_moves_left = int(puzzle["n"])
	var s := CheckersPuzzles.position(puzzle)
	_base = CheckersPuzzles.lead(s, _mover)
	board.interactive = true
	board.focus_points = PackedInt32Array()
	board.set_state(s)
	if revealed:
		board.focus_points = _answer()
	_tries_label.text = tr("Try %d") % tries
	_feedback.text = "Your move"


func _on_move(path: PackedInt32Array) -> void:
	if _busy or _end_card.visible:
		return
	board.focus_points = PackedInt32Array()
	# The first move is the proven answer; later ones are checked by searching.
	var good := path == _answer() if _at_start else CheckersPuzzles.good_moves(puzzle, _before, _moves_left, _base).has(path)
	_at_start = false
	if not good:
		_wrong()
		return
	_moves_left -= 1
	if CheckersPuzzles.is_solved(puzzle, board.state, _mover, _moves_left, _base):
		_solved()
		return
	_busy = true
	board.interactive = false
	_feedback.text = "Good. Now the computer answers…"
	var round_id := _round
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree() or round_id != _round:
		return
	await _settle()
	var reply := CheckersPuzzles.toughest_reply(puzzle, board.state, _moves_left, _base)
	if not reply.is_empty():
		board.play_move(reply)
	await _settle()
	if not is_inside_tree() or round_id != _round:
		return
	if CheckersPuzzles.is_solved(puzzle, board.state, _mover, _moves_left, _base):
		_solved()
		return
	_busy = false
	board.interactive = true
	board.refresh_targets()
	if revealed:
		var hint := CheckersPuzzles.good_moves(puzzle, board.state, _moves_left, _base)
		if not hint.is_empty():
			board.focus_points = hint[0]
	_feedback.text = tr("Your move · %d left") % _moves_left if _moves_left > 1 else "Your move · last one"


func _settle() -> void:
	while board.busy and is_inside_tree():
		await get_tree().process_frame


## Says why the move fails, then resets for another try.
func _wrong() -> void:
	Sfx.play("nope")
	_busy = true
	board.interactive = false
	var round_id := _round
	if str(puzzle["goal"]) == "win":
		_feedback.text = "Not quite: with that, they can hold out."
	else:
		_feedback.text = "Not quite: with their best replies, you don't come out ahead."
	await get_tree().create_timer(2.0).timeout
	if not is_inside_tree() or round_id != _round:
		return
	tries += 1
	_reset()


func _reveal() -> void:
	revealed = true
	_answer_button.disabled = true
	_reset()
	_feedback.text = "The ringed squares are the right move, in order."


func _solved() -> void:
	board.interactive = false
	_busy = true
	Sfx.vibrate(40)
	Sfx.play("solved")
	_feedback.text = ""
	Store.solve_puzzle(game_id, int(puzzle["id"]))
	_end_title.text = "Solved!" if not revealed else "Solved with a hint"
	_end_text.text = tr("First try!") if tries == 1 else tr("Solved in %d tries.") % tries
	for c in _end_row.get_children():
		c.queue_free()
	var next := Store.next_puzzle(game_id, int(puzzle["id"]))
	_end_row.add_child(Ui.button("Next puzzle", func() -> void: app.replace(create(next)), false, 104))
	_end_row.add_child(Ui.button("Done", func() -> void: app.pop(), true, 104))
	_end_card.visible = true
	_end_card.modulate.a = 0.0
	create_tween().tween_property(_end_card, "modulate:a", 1.0, 0.25).set_delay(0.3)

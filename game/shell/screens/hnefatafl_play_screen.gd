extends AppScreen
## A Hnefatafl game in progress (DISCUSSION.md section 41), on either board: the
## opponent's panel on top, the board, your panel below, each with the pieces they have
## left, and a one-line hint that follows the game: what each side is trying to do, what
## the other side just took, and a warning when the king has a clear way to a corner.
## The attackers (player 0) always move first; against the computer you chose a side.
## Modes: "computer", "pass" (two people, one phone; Player 1 attacks) and "online"
## (through the server, which checks every move; 45 seconds a move, set phrases and faces
## for chat; "first" is the attackers). Before a move by the king's side that could let a
## position come up a third time (which loses), you are asked first. Undo, against the
## computer, takes back your last move and the reply.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const Board := preload("res://games/hnefatafl/board/hnefatafl_board_view.gd")
const AI := preload("res://games/hnefatafl/ai/hnefatafl_opponent.gd")
const ResultScreen := preload("res://shell/screens/hnefatafl_result_screen.gd")

const LEVEL_NAMES := {"easy": "Easy", "medium": "Medium", "hard": "Hard"}
const END_PAUSE := 0.9  ## Seconds to look at the final board before the result card.
const BEAT := 0.3  ## Seconds before the computer moves, so its move can be followed.

var game_id := "hnefatafl7"
var mode := "computer"
var level := "medium"
var me := 0  ## Your player number: 0 attacking, 1 the king's side.
var tossed := false  ## Your side was decided by a coin toss.
var opponent := {}  ## Online: {name, avatar, colour}
var start_state := {}  ## Online: position sent by the server

var board: Board
var _ai := AI.new()
var _panels: Array = []  ## Per player number: [panel, pill, count label]
var _hint: Label
var _history: Array = []  ## States before each of your moves, for undo.
var _thinking := false
var _finished := false
var _game_id := 0  ## Bumps on restart and undo, so a pending computer move is dropped.
var _threads: Array[Thread] = []
var _lead := ""  ## What the other side took with its last move, said when yours begins.
var _deadline := 0  ## Online: when the current move runs out (ticks msec)
var _notice_until := 0  ## Online: a notice shows in the hint line until then


static func create(id: String, p_mode: String, p_level: String, p_attacking := true, p_tossed := false) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/hnefatafl_play_screen.gd").new()
	s.game_id = id
	s.mode = p_mode
	s.level = p_level
	s.me = H.ATTACKERS if p_attacking or p_mode == "pass" else H.KINGS_SIDE
	s.tossed = p_tossed
	return s


## An online game, from the server's "start" message.
static func create_online(msg: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/hnefatafl_play_screen.gd").new()
	s.game_id = str(msg.get("game", "hnefatafl7"))
	s.mode = "online"
	s.me = H.ATTACKERS if str(msg.get("you", "first")) == "first" else H.KINGS_SIDE
	s.opponent = msg.get("opponent", {})
	s.start_state = msg.get("state", {})
	s._deadline = Time.get_ticks_msec() + int(msg.get("turn_ms", 45000))
	return s


static func size_of(id: String) -> int:
	return 11 if id == "hnefatafl11" else 7


func _ready() -> void:
	var col := page(false, 64, 40)
	var help := Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, game_id))
	if mode == "online":
		var bar := Ui.hbox(24)
		bar.add_child(Ui.icon_button("arrow-left", _confirm_leave))
		var t := Ui.heading(tr("vs %s") % _them(), 48)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.clip_text = true
		bar.add_child(t)
		bar.add_child(help)
		col.add_child(bar)
	else:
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
	board.before_move.connect(func(s: H.State) -> void:
		if mode == "computer":
			_history.append(s))
	board.check_move = _check_move
	board.human_moved.connect(func(m: int) -> void:
		if mode == "online":
			Online.send({"t": "move", "m": m}))

	_panels[me] = _player_panel(me)
	col.add_child(_panels[me][0])

	_hint = Ui.label("", 30, Ui.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size.y = 80
	col.add_child(_hint)

	var row := Ui.hbox(18)
	if mode == "online":
		row.add_child(Ui.button("Chat", _open_chat))
		row.add_child(Ui.button("Resign", _confirm_resign))
		Online.message.connect(_on_online)
		OnlineLink.attach(self)
	else:
		row.add_child(Ui.button("Restart", _restart))
	if mode == "computer":
		row.add_child(Ui.button("Undo", _undo))
	col.add_child(row)
	if mode == "online":
		board.set_state(H.from_dict(start_state))
	else:
		board.new_game(size_of(game_id))


func _them() -> String:
	return str(opponent.get("name", "Player"))


func _player_name(p: int) -> String:
	if mode == "pass":
		return tr("Player %d") % (p + 1)
	if p == me:
		return tr("You")
	return _them() if mode == "online" else tr("Computer")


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
	elif mode == "online" and p != me:
		row.add_child(Ui.avatar(str(opponent.get("avatar", "goat")), int(opponent.get("colour", 0)), 84))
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
	text.add_child(Ui.label("Attackers · move first" if p == H.ATTACKERS else "King's side · the king and his defenders", 26, Ui.MUTED))
	var count := Ui.heading("0", 48)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(count)
	row.add_child(_stone(p))
	return [panel, pill, count]


## A piece in the side's colour, as on the board.
func _stone(p: int) -> Control:
	var tones: Array = Board.PIECES[p]
	var d := PanelContainer.new()
	d.custom_minimum_size = Vector2(72, 72)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.add_theme_stylebox_override("panel", Ui.box(tones[0], tones[1], 36, 5, 0))
	return d


## Pieces left: attackers, or defenders with the king.
static func pieces_left(s: H.State, p: int) -> int:
	return H.count(s, H.ATTACKER) if p == H.ATTACKERS else H.count(s, H.DEFENDER) + H.count(s, H.KING)


func _human_turn() -> bool:
	return mode == "pass" or board.state.turn == me


func _on_played(kind: String) -> void:
	match kind:
		"pick": Sfx.play("select")
		"move": Sfx.play("move")
		"capture": Sfx.play("capture")
		"nope": Sfx.play("nope")


## Before a move by the king's side that could bring a position round a third time (which
## loses), ask first; the move is held until then.
func _check_move(m: int) -> bool:
	var s := board.state
	if s.turn != H.KINGS_SIDE or not H.risks_repeat(s, m):
		return true
	Modal.show(app, "Repeat the position?", [Modal.text("This lets the same position come up a third time, and then the king's side loses.")], [
		["Move anyway", func() -> void: board.commit(m)],
		["Choose again", func() -> void: pass, true],
	])
	return false


func _pill_text(p: int, res: int) -> String:
	if res != H.ONGOING:
		return "Winner"
	if mode == "pass":
		return "To move"
	if mode == "computer":
		return "Your turn" if p == me else "Thinking…"
	var left := maxi(0, ceili((_deadline - Time.get_ticks_msec()) / 1000.0))
	return (tr("Your turn · %d") if p == me else tr("Their turn · %d")) % left


## How many corners the king could slide into now.
static func king_routes(s: H.State) -> int:
	var king := H.king_cell(s)
	if king < 0:
		return 0
	var next := H.neighbours(s.size)
	var routes := 0
	for d in 4:
		var c := next[king * 4 + d]
		while c >= 0 and s.board[c] == H.EMPTY:
			if H.is_corner(s.size, c):
				routes += 1
			c = next[c * 4 + d]
	return routes


## "The computer took 2 pieces. ", said when your turn comes after it took some.
func _took_line(p: int, n: int) -> String:
	if n <= 0 or (mode != "pass" and p == me):
		return ""
	var who := tr("The computer") if mode == "computer" else _player_name(p)
	return (tr("%s took a piece. ") % who) if n == 1 else (tr("%s took %d pieces. ") % [who, n])


## What the player to move is after, and how to move, by tapping.
func _your_line(s: H.State) -> String:
	var line: String
	var routes := king_routes(s)
	if s.turn == H.KINGS_SIDE:
		if routes > 0:
			line = tr("The king has a clear way to a corner!")
		else:
			line = tr("Get the king to a corner. Tap a glowing piece, then where it slides.") if board.show_hints else tr("Get the king to a corner. Tap a piece, then where it slides.")
	elif routes > 0:
		line = tr("The king can reach a corner next move. Block his way!")
	else:
		line = tr("Trap the king. Tap a glowing piece, then where it slides.") if board.show_hints else tr("Trap the king. Tap a piece, then where it slides.")
	if mode == "pass":
		line = tr("%s: ") % _player_name(s.turn) + line
	return line


func _line_now(s: H.State) -> String:
	if tossed and mode == "computer" and _history.is_empty() and s.turn == me:
		return tr("Coin toss: you attack. " if me == H.ATTACKERS else "Coin toss: you play the king's side. ") + _your_line(s)
	return _lead + _your_line(s)


func _on_changed() -> void:
	var s := board.state
	var res := H.result(s)
	var over := res != H.ONGOING
	for p in 2:
		var parts: Array = _panels[p]
		var active := (not over and s.turn == p) or (res == H.WIN_0 and p == 0) or (res == H.WIN_1 and p == 1)
		(parts[0] as PanelContainer).add_theme_stylebox_override("panel", Ui.box(Ui.PANEL, Ui.ACCENT if active else Ui.LINE, 36, 4 if active else 3, 22))
		(parts[1] as Label).visible = active
		(parts[1] as Label).text = _pill_text(p, res)
		(parts[2] as Label).text = str(pieces_left(s, p))
	board.interactive = not over and _human_turn() and not _finished
	# What the last move took, said to the side that lost the pieces.
	_lead = _took_line(1 - s.turn, board.last_taken)
	if mode == "online":
		if over:
			_hint.text = ResultScreen.end_line(s, _names())
		elif Time.get_ticks_msec() < _notice_until:
			pass
		elif s.turn != me:
			_hint.text = _lead + tr("Waiting for %s…") % _them()
		else:
			_hint.text = _line_now(s)
		return
	if over:
		_hint.text = ResultScreen.end_line(s, _names())
		_finish(res)
		return
	if not _human_turn():
		if s.moves_played == 0:
			_hint.text = "Coin toss: the computer attacks and moves first." if tossed else "The computer attacks and moves first."
		else:
			_hint.text = tr("The computer is thinking…")
		_computer_move()
		return
	_hint.text = _line_now(s)


## Names for the end line, per player number, as the subject of a sentence.
func _names() -> Array:
	if mode == "pass":
		return [_player_name(0), _player_name(1)]
	var them := _them() if mode == "online" else "The computer"
	return ["You", them] if me == 0 else [them, "You"]


func _computer_move() -> void:
	if _thinking:
		return
	_thinking = true
	board.interactive = false
	var id := _game_id
	await get_tree().create_timer(BEAT).timeout
	if not is_inside_tree() or _finished or id != _game_id:
		return
	var m: int
	if OS.has_feature("web"):
		m = _ai.choose_move(board.state, level, 700)  # Single-threaded: keep pauses short.
	else:
		var t := Thread.new()
		_threads.append(t)
		t.start(_ai.choose_move.bind(board.state, level))
		while t.is_alive():
			await get_tree().process_frame
		m = t.wait_to_finish()
		_threads.erase(t)
	if not is_inside_tree() or _finished or id != _game_id:
		return
	_thinking = false
	if m >= 0:
		board.play_move(m)


## Drops whatever the computer was about to do.
func _cancel() -> void:
	_game_id += 1
	_thinking = false


func _restart() -> void:
	_cancel()
	_history.clear()
	_finished = false
	_ai = AI.new()  # A search still running from the last game keeps its own copy.
	board.interactive = true
	board.new_game(size_of(game_id))


## Puts up another position (undo), forgetting what was under way.
func show_position(s: H.State) -> void:
	_cancel()
	board.set_state(s)


## Takes back your last move and the computer's reply.
func _undo() -> void:
	if _thinking or _history.is_empty() or _finished:
		return
	show_position(_history.pop_back())


func _outcome(res: int) -> String:
	if res == H.DRAW:
		return "draw"
	return "win" if (res == H.WIN_0) == (me == H.ATTACKERS) else "loss"


func _finish(res: int) -> void:
	if _finished:
		return
	_finished = true
	board.interactive = false
	Store.record_tafl_game(game_id, mode, me == H.ATTACKERS, level, _outcome(res))
	var id := _game_id
	await get_tree().create_timer(END_PAUSE).timeout  # A look at the final board first.
	if not is_inside_tree() or id != _game_id:
		return
	app.push(ResultScreen.create(board.state, game_id, mode, level, me, tossed))


# ---------- Online ----------

func _process(_delta: float) -> void:
	if mode != "online" or _finished or board == null or board.state == null:
		return
	var s := board.state
	if H.result(s) == H.ONGOING:
		(_panels[s.turn][1] as Label).text = _pill_text(s.turn, H.ONGOING)
	if _notice_until != 0 and Time.get_ticks_msec() >= _notice_until:
		_notice_until = 0
		_on_changed()


func _notice(text: String) -> void:
	_hint.text = text
	_notice_until = Time.get_ticks_msec() + 3500


func _my_side() -> String:
	return "first" if me == H.ATTACKERS else "second"


func _on_online(msg: Dictionary) -> void:
	if not is_inside_tree() or _finished:
		return
	match str(msg.get("t", "")):
		"moved":
			var server := H.from_dict(msg.get("state", {}))
			var m := int(msg.get("m", -1))
			# Their moves play out here; your own taps have already been shown.
			if str(msg.get("by", "")) != _my_side() and H.is_legal(board.state, m):
				board.play_move(m)
			if H.to_dict(board.state) != H.to_dict(server):
				board.set_state(server)
			_deadline = Time.get_ticks_msec() + int(msg.get("turn_ms", 45000))
		"sync", "start":  # "start" again: back after a lost connection.
			board.set_state(H.from_dict(msg.get("state", {})))
			_deadline = Time.get_ticks_msec() + int(msg.get("turn_ms", 45000))
		"timeout":
			if str(msg.get("side", "")) == _my_side():
				_notice("Time ran out, so a move was played for you. Next time the game is lost.")
			else:
				_notice(tr("%s ran out of time. A move was played for them.") % _them())
		"chat":
			if not bool(Store.data["online"]["muted"]):
				_bubble(false, int(msg.get("id", -1)))
		"opponent_away":
			_notice(tr("%s lost connection. Waiting up to a minute for them…") % _them())
			_notice_until = Time.get_ticks_msec() + 60000
		"opponent_back":
			_notice(tr("%s is back.") % _them())
		"end":
			_finish_online(msg)


func _finish_online(msg: Dictionary) -> void:
	_finished = true
	board.interactive = false
	var final_state := H.from_dict(msg.get("state", {}))
	var winner := str(msg.get("winner", ""))
	var outcome := "draw" if winner == "draw" else ("win" if winner == _my_side() else "loss")
	Store.record_tafl_game(game_id, "online", me == H.ATTACKERS, "", outcome)
	if board.busy:
		await board.changed  # Let the last piece land before the result pops up.
	if not is_inside_tree():
		return
	if H.to_dict(board.state) != H.to_dict(final_state):
		board.set_state(final_state)
	if H.result(final_state) != H.ONGOING:
		await get_tree().create_timer(END_PAUSE).timeout
	if not is_inside_tree():
		return
	var r: AppScreen = ResultScreen.create(final_state, game_id, "online", "", me, false)
	r.set("opponent", opponent)
	r.set("winner", winner)
	r.set("reason", str(msg.get("reason", "")))
	app.push(r)


func _confirm_leave() -> void:
	if _finished:
		app.pop()
		return
	Modal.show(app, "Leave this game?", [Modal.text("Leaving counts as a loss, and your opponent wins.")], [
		["Stay", func() -> void: pass, true],
		["Leave", func() -> void:
			Online.send({"t": "leave"})
			_finished = true
			app.pop()],
	])


func _confirm_resign() -> void:
	Modal.show(app, "Resign?", [Modal.text(tr("%s wins this game.") % _them())], [
		["Keep playing", func() -> void: pass, true],
		["Resign", func() -> void: Online.send({"t": "resign"})],
	])


func _open_chat() -> void:
	OnlineChat.open_picker(app, _them(), func(id: int) -> void:
		Online.send({"t": "chat", "id": id})
		_bubble(true, id))


func _bubble(mine: bool, id: int) -> void:
	OnlineChat.bubble(self, _panels[me if mine else 1 - me][0], mine, id)


func _exit_tree() -> void:
	for t in _threads:
		if t.is_started():
			t.wait_to_finish()
	if mode == "online" and not _finished:
		Online.send({"t": "leave"})

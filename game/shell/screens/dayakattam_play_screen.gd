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
##
## Online (`create_online`) the server throws the sticks and checks every move, as in Ludo:
## a tap on the sticks asks it to throw, a tapped token is sent to it, and what everyone
## does comes back as "rolled" and "moved", shown one after another in order.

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

var online := false
var people: Array = []  ## Online: each colour's seat from the server ({kind, name, ...}).
var start_state := {}
var _queue: Array = []
var _expect: D.State = null
var _pumping := false
var _asked := false
var _deadline := 0
var _notice := ""
var _notice_until := 0


static func create(p_seats: Array, p_level := "medium") -> AppScreen:
	var s: AppScreen = load("res://shell/screens/dayakattam_play_screen.gd").new()
	s.seats = p_seats.duplicate()
	s.level = p_level
	return s


## An online game, from the server's "start" message.
static func create_online(msg: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/dayakattam_play_screen.gd").new()
	s.online = true
	s.people = (msg.get("seats", []) as Array).duplicate(true)
	s.seats = LudoPlay.seats_online(s.people, int(msg.get("you", 0)))
	s.level = str(msg.get("level", "medium"))
	s.start_state = msg.get("state", {})
	var ms := int(msg.get("turn_ms", 0))
	s._deadline = Time.get_ticks_msec() + ms if ms > 0 else 0
	return s


func mode() -> String:
	return "online" if online else LudoPlay.mode_of(seats)


## What each colour is called on its pad: online, the other people's names.
func names() -> Array:
	var out := LudoPlay.names_of(seats)
	if online:
		for c in D.COLOURS:
			if seats[c] == "player":
				out[c] = str((people[c] as Dictionary).get("name", "Player"))
	return out


func me() -> int:
	return seats.find("you")


func _ready() -> void:
	dice.randomize()
	var col := page(false, 64, 40)
	var help := Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, "dayakattam"))
	if online:
		var bar := Ui.hbox(24)
		bar.add_child(Ui.icon_button("arrow-left", _confirm_leave))
		var t := Ui.heading("Dayakattam online", 48)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.clip_text = true
		bar.add_child(t)
		bar.add_child(help)
		col.add_child(bar)
	else:
		var title := "Pass and play" if mode() == "pass" else tr("vs Computer · %s") % tr(LEVEL_NAMES.get(level, "Medium"))
		col.add_child(top_bar(title, help))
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
	board.names = names()
	area.add_child(board)
	area.resized.connect(func() -> void: board.layout(area.size))
	board.changed.connect(_on_changed)
	board.played.connect(_on_played)
	board.rolled.connect(_on_rolled)
	board.roll_tapped.connect(func() -> void:
		if online:
			_ask_roll()
		else:
			board.roll_die(roll()))
	board.human_moved.connect(func(token: int) -> void:
		if online:
			Online.send({"t": "move", "m": token}))

	_hint = Ui.label("", 30, Ui.MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size.y = 80
	col.add_child(_hint)
	var row := Ui.hbox(18)
	if online:
		row.add_child(Ui.button("Chat", _open_chat))
	else:
		row.add_child(Ui.button("Restart", _restart))
	row.add_child(Ui.button("Throws", _show_rolls))
	col.add_child(row)
	if online:
		Online.message.connect(_on_online)
		OnlineLink.attach(self)
		board.set_state(D.from_dict(start_state))
	else:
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
	if online and seats[colour] == "player":
		return str((people[colour] as Dictionary).get("name", "Player"))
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
	if online:
		_on_changed_online(s)
		return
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


# ---------- Online ----------

func _on_changed_online(s: D.State) -> void:
	if not board.busy and _expect != null:
		var want := _expect
		_expect = null
		if not _same(s, want):
			board.set_state(want)
			return
	board.interactive = not _finished and not D.is_over(s) and s.turn == me() and _queue.is_empty() and not _asked \
			and not (s.phase == D.MOVE and _single_choice(s))
	_hint.text = _online_hint(s)
	if not board.busy:
		_pump()


static func _same(a: D.State, b: D.State) -> bool:
	return a.tokens == b.tokens and a.turn == b.turn and a.phase == b.phase and a.places == b.places and a.rolls.size() == b.rolls.size()


func _online_hint(s: D.State) -> String:
	if Time.get_ticks_msec() < _notice_until:
		return _notice
	if D.is_over(s):
		return _hint.text
	var lead := _note + " " if _note != "" else ""
	if s.rolls.is_empty():
		lead = tr("Drawn at random: you go first. ") if s.turn == me() else tr("Drawn at random: %s goes first. ") % _who(s.turn)
	if s.turn == me():
		var left := ""
		if _deadline > 0:
			var secs := ceili((_deadline - Time.get_ticks_msec()) / 1000.0)
			if secs <= 15:
				left = " " + tr("%d s left.") % maxi(secs, 0)
		var remind := " " + tr("Capture a token first, or you'll go round again.") if not s.cut[s.turn] and _near_the_turn(s, s.turn) else ""
		if s.phase == D.MOVE:
			return lead + tr("You threw a %d. Tap a glowing token to move it.") % s.dice + remind + left
		return lead + tr("Your turn: tap the sticks to throw.") + remind + left
	if s.phase == D.MOVE:
		return lead + tr("%s threw a %d.") % [_who(s.turn), s.dice]
	if seats[s.turn] == "computer":
		return lead + tr("%s is throwing…") % _who(s.turn)
	return lead + tr("Waiting for %s to throw…") % _who(s.turn)


func _process(_delta: float) -> void:
	if not online or _finished or board == null or board.state == null:
		return
	var text := _online_hint(board.state)
	if text != _hint.text:
		_hint.text = text


func _ask_roll() -> void:
	if _asked:
		return
	_asked = true
	board.interactive = false
	Online.send({"t": "roll"})


func _on_online(msg: Dictionary) -> void:
	if not is_inside_tree() or _finished:
		return
	var kind := str(msg.get("t", ""))
	match kind:
		"rolled", "moved", "sync", "start", "end":
			if kind != "end":
				var ms := int(msg.get("turn_ms", 0))
				_deadline = Time.get_ticks_msec() + ms if ms > 0 else 0
			_queue.append(msg)
			_pump()
		"timeout":
			var c := int(msg.get("colour", -1))
			if c == me():
				var next := "Next time the game is lost." if D.players(board.state).size() == 2 else "Next time a computer takes over."
				_show_notice(tr("Time ran out, so your turn was played for you. %s") % tr(next))
			else:
				_show_notice(tr("%s ran out of time. Their turn was played for them.") % _who(c))
		"chat":
			if not bool(Store.data["online"]["muted"]):
				_bubble(int(msg.get("colour", -1)), int(msg.get("id", -1)))
		"opponent_away":
			_show_notice(tr("%s lost connection. Waiting up to a minute for them…") % _who(int(msg.get("colour", -1))), 60.0)
		"opponent_back":
			_show_notice(tr("%s is back.") % _who(int(msg.get("colour", -1))))
		"opponent_left":
			_show_notice(tr("%s has left.") % _who(int(msg.get("colour", -1))))
		"taken_over":
			var c := int(msg.get("colour", -1))
			if c < 0 or c >= D.COLOURS:
				return
			var who := _who(c)
			seats[c] = "computer"
			people[c] = {"kind": "computer", "took_over": true}
			board.names = names()
			board.queue_redraw()
			var why: String = {"timeout": "%s ran out of time twice. A computer plays %s now.", "away": "%s didn't come back. A computer plays %s now."} \
				.get(str(msg.get("reason", "")), "%s left. A computer plays %s now.")
			_show_notice(tr(why) % [who, tr(D.COLOUR_NAMES[c])])
		"out":
			_finished = true
			board.interactive = false
			Store.record_result("dayakattam", "online", "", "loss")
			var away := str(msg.get("reason", "")) == "away"
			var why := "You were away for more than a minute, so a computer took over your tokens. This game counts as a loss." if away else "Time ran out twice, so a computer took over your tokens. This game counts as a loss."
			Modal.show(app, "You were away" if away else "Out of time", [Modal.text(why)],
				[["OK", func() -> void: app.pop(), true]])


func _show_notice(text: String, seconds := 3.5) -> void:
	_notice = text
	_notice_until = Time.get_ticks_msec() + int(seconds * 1000)
	_hint.text = text


func _pump() -> void:
	if _pumping:
		return
	_pumping = true
	while not _queue.is_empty() and not board.busy and not _finished:
		_apply(_queue.pop_front())
	_pumping = false
	if _queue.size() > 3 and board.busy:
		board.skip()


func _apply(msg: Dictionary) -> void:
	board.interactive = false
	var server := D.from_dict(msg.get("state", {}))
	var s := board.state
	match str(msg.get("t", "")):
		"rolled":
			_asked = false
			if s.phase == D.ROLL and s.turn == int(msg.get("colour", -1)) and s.rolls.size() == server.rolls.size() - 1:
				_expect = server
				board.roll_die(int(msg.get("value", 1)))
			else:
				board.set_state(server)
		"moved":
			if s.moves_played >= server.moves_played:  # Your own tap, already played here.
				_expect = server
				_on_changed()
			elif s.phase == D.MOVE and s.turn == int(msg.get("colour", -1)) and s.moves_played == server.moves_played - 1:
				_expect = server
				board.play_token(int(msg.get("m", -1)))
			else:
				board.set_state(server)
		"sync", "start":  # "start" again: back after a lost connection.
			_asked = false
			board.set_state(server)
		"end":
			_finish_online(msg)


func _finish_online(msg: Dictionary) -> void:
	_finished = true
	board.interactive = false
	var final_state := D.from_dict(msg.get("state", {}))
	var place := final_state.places.find(me())
	Store.record_race_game("dayakattam", "online", "", place)
	if not _same(board.state, final_state):
		board.set_state(final_state)
	var winner := D.winner(final_state)
	_hint.text = tr("%s win!") % tr("You") if winner == me() else tr("%s wins!") % _who(winner)
	await get_tree().create_timer(END_PAUSE).timeout
	if not is_inside_tree():
		return
	app.push(ResultScreen.create_online(final_state, seats, names(), str(msg.get("reason", ""))))


func _confirm_leave() -> void:
	if _finished:
		app.pop()
		return
	var two := D.players(board.state).size() == 2
	var text := "Leaving counts as a loss, and the other player wins." if two else "Leaving counts as a loss. A computer plays on for you, so the others can finish."
	Modal.show(app, "Leave this game?", [Modal.text(text)], [
		["Stay", func() -> void: pass, true],
		["Leave", func() -> void:
			Online.send({"t": "leave"})
			_finished = true
			Store.record_result("dayakattam", "online", "", "loss")
			app.pop()],
	])


func _open_chat() -> void:
	OnlineChat.open_picker(app, tr("the others"), func(id: int) -> void:
		Online.send({"t": "chat", "id": id})
		_bubble(me(), id))


func _bubble(colour: int, id: int) -> void:
	if colour < 0 or colour >= D.COLOURS or id < 0 or id >= OnlineChat.ITEMS.size():
		return
	var b := PanelContainer.new()
	b.add_theme_stylebox_override("panel", Ui.box(Ui.WHITE, LudoBoard.TONES[colour][0], 30, 4, 16))
	if OnlineChat.is_emote(id):
		b.add_child(Ui.icon(OnlineChat.value(id), 64, Ui.ACCENT))
	else:
		b.add_child(Ui.label(OnlineChat.value(id), 30, Ui.INK, "bold"))
	b.z_index = 60
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(b)
	await get_tree().process_frame
	if not is_instance_valid(b) or board == null:
		return
	var pad := board.get_global_transform() * board.pad_pos(colour)
	var above := pad.y > (board.get_global_transform() * board.frame.get_center()).y
	var x := clampf(pad.x - b.size.x * 0.5, 20.0, size.x - b.size.x - 20.0)
	b.global_position = Vector2(x, pad.y - b.size.y - board.unit() if above else pad.y + board.unit())
	if colour != me():
		Sfx.tap()
	var tw := b.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(b, "modulate:a", 0.0, 0.4)
	tw.tween_callback(b.queue_free)


func _exit_tree() -> void:
	if online and not _finished:
		Online.send({"t": "leave"})

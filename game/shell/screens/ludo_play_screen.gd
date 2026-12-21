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
##
## Online (`create_online`, D83, D85) the server rolls every die and checks every move: a
## tap on the die asks it to roll, a tapped token is sent to it, and what everyone does
## comes back as "rolled" and "moved", shown one after another in the order they happened.
## Other people's seats show their names; a computer plays for anyone who leaves.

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

var online := false
var people: Array = []  ## Online: each colour's seat from the server ({kind, name, ...}).
var start_state := {}  ## Online: the position the server started with.
var _queue: Array = []  ## Online: server events waiting for the board to finish the last one.
var _expect: L.State = null  ## Online: the server's position after the event being shown.
var _pumping := false
var _asked := false  ## Online: a roll was asked for and hasn't come back yet.
var _deadline := 0  ## Online: when your turn runs out (ticks msec), or 0.
var _notice := ""
var _notice_until := 0


static func create(p_seats: Array, p_length := "classic", p_level := "medium") -> AppScreen:
	var s: AppScreen = load("res://shell/screens/ludo_play_screen.gd").new()
	s.seats = p_seats.duplicate()
	s.length = p_length
	s.level = p_level
	return s


## An online game, from the server's "start" message.
static func create_online(msg: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/ludo_play_screen.gd").new()
	s.online = true
	s.people = (msg.get("seats", []) as Array).duplicate(true)
	s.seats = seats_online(s.people, int(msg.get("you", 0)))
	s.length = "quick" if str(msg.get("length", "")) == "quick" else "classic"
	s.level = str(msg.get("level", "medium"))
	s.start_state = msg.get("state", {})
	var ms := int(msg.get("turn_ms", 0))
	s._deadline = Time.get_ticks_msec() + ms if ms > 0 else 0
	return s


## The server's seats as this screen's: you, the other people ("player"), computers, empty.
static func seats_online(p_people: Array, me_colour: int) -> Array:
	var out := []
	for c in L.COLOURS:
		var kind := str((p_people[c] as Dictionary).get("kind", "empty")) if c < p_people.size() else "empty"
		if kind == "person" or kind == "gone":
			out.append("you" if c == me_colour else "player")
		elif kind == "computer":
			out.append("computer")
		else:
			out.append("empty")
	return out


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
	return "online" if online else mode_of(seats)


## What each colour is called on its pad: online, the other people's names.
func names() -> Array:
	var out := names_of(seats)
	if online:
		for c in L.COLOURS:
			if seats[c] == "player":
				out[c] = str((people[c] as Dictionary).get("name", "Player"))
	return out


func me() -> int:
	return seats.find("you")


func _ready() -> void:
	dice.randomize()
	var col := page(false, 64, 40)
	var help := Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, "ludo"))
	if online:
		var bar := Ui.hbox(24)
		bar.add_child(Ui.icon_button("arrow-left", _confirm_leave))
		var t := Ui.heading("Ludo online", 48)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(t)
		bar.add_child(help)
		col.add_child(bar)
	else:
		var title := "Pass and play" if mode() == "pass" else tr("vs Computer · %s") % tr(LEVEL_NAMES.get(level, "Medium"))
		col.add_child(top_bar(title, help))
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
	row.add_child(Ui.button("Rolls", _show_rolls))
	col.add_child(row)
	if online:
		Online.message.connect(_on_online)
		OnlineLink.attach(self)
		board.set_state(L.from_dict(start_state))
	else:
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
	if online and seats[colour] == "player":
		return str((people[colour] as Dictionary).get("name", "Player"))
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
	if online:
		_on_changed_online(s)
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


# ---------- Online ----------

func _on_changed_online(s: L.State) -> void:
	if not board.busy and _expect != null:
		var want := _expect
		_expect = null
		if not _same(s, want):
			board.set_state(want)  # Comes back here with the server's position.
			return
	# Your turn, unless a roll is on its way or the server will play the only choice.
	board.interactive = not _finished and not L.is_over(s) and s.turn == me() and _queue.is_empty() and not _asked \
			and not (s.phase == L.MOVE and _single_choice(s))
	_hint.text = _online_hint(s)
	if not board.busy:
		_pump()


static func _same(a: L.State, b: L.State) -> bool:
	return a.tokens == b.tokens and a.turn == b.turn and a.phase == b.phase and a.places == b.places and a.rolls.size() == b.rolls.size()


func _online_hint(s: L.State) -> String:
	if Time.get_ticks_msec() < _notice_until:
		return _notice
	if L.is_over(s):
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
		if s.phase == L.MOVE:
			return lead + tr("You rolled a %d. Tap a glowing token to move it.") % s.dice + left
		return lead + tr("Your turn: tap the die to roll.") + left
	if s.phase == L.MOVE:
		return lead + tr("%s rolled a %d.") % [_who(s.turn), s.dice]
	if seats[s.turn] == "computer":
		return lead + tr("%s is rolling…") % _who(s.turn)
	return lead + tr("Waiting for %s to roll…") % _who(s.turn)


func _process(_delta: float) -> void:
	if not online or _finished or board == null or board.state == null:
		return
	var text := _online_hint(board.state)  # The clock, and notices running out.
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
	var t := str(msg.get("t", ""))
	match t:
		"rolled", "moved", "sync", "start", "end":
			if t != "end":
				var ms := int(msg.get("turn_ms", 0))
				_deadline = Time.get_ticks_msec() + ms if ms > 0 else 0
			_queue.append(msg)
			_pump()
		"timeout":
			var c := int(msg.get("colour", -1))
			if c == me():
				var next := "Next time the game is lost." if L.players(board.state).size() == 2 else "Next time a computer takes over."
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
			if c < 0 or c >= L.COLOURS:
				return
			var who := _who(c)
			seats[c] = "computer"
			people[c] = {"kind": "computer", "took_over": true}
			board.names = names()
			board.queue_redraw()
			var why: String = {"timeout": "%s ran out of time twice. A computer plays %s now.", "away": "%s didn't come back. A computer plays %s now."} \
				.get(str(msg.get("reason", "")), "%s left. A computer plays %s now.")
			_show_notice(tr(why) % [who, tr(L.COLOUR_NAMES[c])])
		"out":
			_finished = true
			board.interactive = false
			Store.record_result("ludo", "online", "", "loss")
			var away := str(msg.get("reason", "")) == "away"
			var why := "You were away for more than a minute, so a computer took over your tokens. This game counts as a loss." if away else "Time ran out twice, so a computer took over your tokens. This game counts as a loss."
			Modal.show(app, "You were away" if away else "Out of time", [Modal.text(why)],
				[["OK", func() -> void: app.pop(), true]])


func _show_notice(text: String, seconds := 3.5) -> void:
	_notice = text
	_notice_until = Time.get_ticks_msec() + int(seconds * 1000)
	_hint.text = text


## Shows the server's events one at a time, each once the board has finished the last.
## If they pile up (a slow phone, a tab in the background), the animations are skipped.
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
	var server := L.from_dict(msg.get("state", {}))
	var s := board.state
	match str(msg.get("t", "")):
		"rolled":
			_asked = false
			if s.phase == L.ROLL and s.turn == int(msg.get("colour", -1)) and s.rolls.size() == server.rolls.size() - 1:
				_expect = server
				board.roll_die(int(msg.get("value", 1)))
			else:
				board.set_state(server)
		"moved":
			if s.moves_played >= server.moves_played:  # Your own tap, already played here.
				_expect = server
				_on_changed()
			elif s.phase == L.MOVE and s.turn == int(msg.get("colour", -1)) and s.moves_played == server.moves_played - 1:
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
	var final_state := L.from_dict(msg.get("state", {}))
	var place := final_state.places.find(me())
	Store.record_result("ludo", "online", "", "win" if place == 0 else "loss")
	if not _same(board.state, final_state):
		board.set_state(final_state)
	var winner := L.winner(final_state)
	_hint.text = tr("%s win!") % tr("You") if winner == me() else tr("%s wins!") % _who(winner)
	await get_tree().create_timer(END_PAUSE).timeout
	if not is_inside_tree():
		return
	app.push(ResultScreen.create_online(final_state, seats, names(), length, str(msg.get("reason", ""))))


func _confirm_leave() -> void:
	if _finished:
		app.pop()
		return
	var two := L.players(board.state).size() == 2
	var text := "Leaving counts as a loss, and the other player wins." if two else "Leaving counts as a loss. A computer plays on for you, so the others can finish."
	Modal.show(app, "Leave this game?", [Modal.text(text)], [
		["Stay", func() -> void: pass, true],
		["Leave", func() -> void:
			Online.send({"t": "leave"})
			_finished = true
			Store.record_result("ludo", "online", "", "loss")
			app.pop()],
	])


func _open_chat() -> void:
	OnlineChat.open_picker(app, tr("the others"), func(id: int) -> void:
		Online.send({"t": "chat", "id": id})
		_bubble(me(), id))


## A speech bubble by a player's pad for a few seconds.
func _bubble(colour: int, id: int) -> void:
	if colour < 0 or colour >= L.COLOURS or id < 0 or id >= OnlineChat.ITEMS.size():
		return
	var b := PanelContainer.new()
	b.add_theme_stylebox_override("panel", Ui.box(Ui.WHITE, Board.TONES[colour][0], 30, 4, 16))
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
	b.global_position = Vector2(x, pad.y - b.size.y - board.cell if above else pad.y + board.cell)
	if colour != me():
		Sfx.tap()
	var tw := b.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(b, "modulate:a", 0.0, 0.4)
	tw.tween_callback(b.queue_free)


func _exit_tree() -> void:
	if online and not _finished:
		Online.send({"t": "leave"})

extends AppScreen
## A Pachisi game in progress (DISCUSSION.md section 42): the cloth cross with a pad for
## each player, a one-line hint, and buttons to restart, pass or see the throw history.
## Seats come from the game page: in Partners a seat left empty is played by its partner's
## player (D121). You with only computers is a game against the computer; any Player seat
## makes it pass and play. The board turns so your colour's arm is at the bottom. The first
## player is drawn at random; each throw is six fair cowries (D122). The computer throws
## and moves (or passes) by itself. When a throw leaves only one choice it is played for
## you, unless the piece stands on a castle, where you might rather wait and Pass. Alone,
## once only computers are left in the race, their places are played out at once; in
## Partners the game plays on quickly, since your team's result is still to come.
##
## Online (`create_online`) the server throws the shells and checks every move and pass,
## as in Ludo and Dayakattam: a tap on your pad asks it to throw, a tapped piece or Pass is
## sent to it, and what everyone does comes back as "rolled", "moved" and "passed", shown
## one after another in order. In Partners a seat the server calls "partner" is played by
## whoever plays its partner, so you may have two colours to play.

const P := preload("res://games/pachisi/pachisi_rules.gd")
const AI := preload("res://games/pachisi/ai/pachisi_opponent.gd")
const Board := preload("res://games/pachisi/board/pachisi_board_view.gd")
const ResultScreen := preload("res://shell/screens/pachisi_result_screen.gd")

const LEVEL_NAMES := {"easy": "Easy", "medium": "Medium", "hard": "Hard"}
const END_PAUSE := 0.8
const COMPUTER_PAUSE := 0.4
const QUICK_PAUSE := 0.08  ## Partners, once no person is left to move.
const AUTO_PAUSE := 0.35

var seats: Array = ["you", "computer", "computer", "computer"]  ## As chosen on the page.
var partners := true
var level := "medium"
var played: Array = []  ## Who plays each colour: seats with Partner seats filled in.

var board: Board
var dice := RandomNumberGenerator.new()  ## Every throw; tests may seed it.
var _ai := PachisiOpponent.new()
var _hint: Label
var _pass_button: Button
var _finished := false
var _waiting := false
var _game_id := 0
var _note := ""  ## Said before the next hint: what happened to the last throw.
var _moves_seen := 0
var _captured := false

var online := false
var people: Array = []  ## Online: each colour's seat from the server ({kind, name, ...}).
var start_state := {}
var _queue: Array = []
var _expect: P.State = null
var _pumping := false
var _asked := false
var _deadline := 0
var _notice := ""
var _notice_until := 0


## An online game, from the server's "start" message.
static func create_online(msg: Dictionary) -> AppScreen:
	var s: AppScreen = load("res://shell/screens/pachisi_play_screen.gd").new()
	s.online = true
	s.people = (msg.get("seats", []) as Array).duplicate(true)
	s.partners = str(msg.get("mode", "partners")) == "partners"
	s.seats = seats_online(s.people, int(msg.get("you", 0)))
	s.level = str(msg.get("level", "medium"))
	s.start_state = msg.get("state", {})
	var ms := int(msg.get("turn_ms", 0))
	s._deadline = Time.get_ticks_msec() + ms if ms > 0 else 0
	return s


## The server's seats as the screen's: you, player (another person), computer, or empty
## (in Partners, played by its partner's player).
static func seats_online(p_people: Array, me_colour: int) -> Array:
	var out := []
	for c in P.COLOURS:
		var kind := str((p_people[c] as Dictionary).get("kind", "empty")) if c < p_people.size() else "empty"
		if kind == "person" or kind == "gone":
			out.append("you" if c == me_colour else "player")
		elif kind == "computer":
			out.append("computer")
		else:
			out.append("empty")
	return out


static func create(p_seats: Array, p_partners := true, p_level := "medium") -> AppScreen:
	var s: AppScreen = load("res://shell/screens/pachisi_play_screen.gd").new()
	s.seats = p_seats.duplicate()
	s.partners = p_partners
	s.level = p_level
	return s


## Who plays each colour. In Partners a seat left empty is played by its partner's player.
static func resolve(p_seats: Array, p_partners: bool) -> Array:
	var out := p_seats.duplicate()
	if p_partners:
		for c in P.COLOURS:
			if p_seats[c] == "empty":
				out[c] = p_seats[P.partner(c)]
	return out


## "computer" when You play with only computers, else "pass" (pass and play).
static func mode_for(p_played: Array) -> String:
	return "computer" if p_played.has("you") and not p_played.has("player") else "pass"


## What each colour is called on its pad and in the hints: You, Player 1, 2…, Computer,
## or Partner for a computer playing on your team. A Partner seat takes its partner's name.
static func names_for(p_seats: Array, p_partners: bool) -> Array:
	var out := []
	var n := 0
	for c in P.COLOURS:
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
	if p_partners:
		for c in P.COLOURS:
			if p_seats[c] == "empty":
				out[c] = out[P.partner(c)]
			elif p_seats[c] == "computer" and p_seats[P.partner(c)] == "you":
				out[c] = TranslationServer.translate("Partner")
	return out


func mode() -> String:
	return "online" if online else mode_for(played)


## What each colour is called on its pad: online, the other people's names (a Partner
## seat takes its partner's).
func names() -> Array:
	var out := names_for(seats, partners)
	if online:
		for c in P.COLOURS:
			if played[c] == "player":
				var at := c if seats[c] == "player" else P.partner(c)
				out[c] = str((people[at] as Dictionary).get("name", "Player"))
	return out


func me() -> int:
	return played.find("you")


func _ready() -> void:
	played = resolve(seats, partners)
	dice.randomize()
	var col := page(false, 64, 40)
	var help := Ui.icon_button("help-circle", func() -> void: Games.how_to_play(app, "pachisi"))
	if online:
		var bar := Ui.hbox(24)
		bar.add_child(Ui.icon_button("arrow-left", _confirm_leave))
		var t := Ui.heading("Pachisi online", 48)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.clip_text = true
		bar.add_child(t)
		bar.add_child(help)
		col.add_child(bar)
	else:
		var title := "Pass and play" if mode() == "pass" else tr("vs Computer · %s") % tr(LEVEL_NAMES.get(level, "Medium"))
		col.add_child(top_bar(title, help))
	var line := Ui.label(tr("Pachisi · Partners") if partners else tr("Pachisi · Alone"), 24, Ui.MUTED, "bold")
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
	_pass_button = Ui.button("Pass", _pass)
	row.add_child(_pass_button)
	row.add_child(Ui.button("Throws", _show_rolls))
	col.add_child(row)
	if online:
		Online.message.connect(_on_online)
		OnlineLink.attach(self)
		board.set_state(P.from_dict(start_state))
	else:
		_new_game()


## One throw of six cowries, each landing mouth up or down with equal chance.
func roll() -> int:
	var up := 0
	for k in 6:
		up += dice.randi_range(0, 1)
	return P.shells_value(up)


func _new_game() -> void:
	_game_id += 1
	_finished = false
	_waiting = false
	_note = ""
	_moves_seen = 0
	var playing := []
	var players := []
	for c in P.COLOURS:
		playing.append(played[c] != "empty")
		if played[c] != "empty":
			players.append(c)
	board.new_game(partners, playing, players[dice.randi_range(0, players.size() - 1)])


func _restart() -> void:
	_ai = PachisiOpponent.new()
	_new_game()


func _is_person(colour: int) -> bool:
	return played[colour] == "you" or played[colour] == "player"


## A colour's player in the hints: You, Player 1, or "Black (Computer)".
func _who(colour: int) -> String:
	if played[colour] == "you":
		return tr("You")
	var colour_name := tr(P.COLOUR_NAMES[colour])
	if played[colour] == "player":
		var two: bool = partners and played[P.partner(colour)] == "player" and names()[colour] == names()[P.partner(colour)]
		return tr("%s (%s)") % [names()[colour], colour_name] if two else str(names()[colour])
	if partners and played[P.partner(colour)] == "you":
		return tr("%s (your partner)") % colour_name
	return tr("%s (Computer)") % colour_name


func _on_played(kind: String) -> void:
	match kind:
		"roll":
			Sfx.play("select")
			_captured = false
		"out", "step": Sfx.play("move")
		"capture":
			Sfx.play("capture")
			_captured = true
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
			_note = tr("A %d, but no piece can move: %s throws again.") % [int(last[1]), who]
		_:
			_note = ""


func _on_changed() -> void:
	var s := board.state
	if s == null:
		return
	if s.moves_played > _moves_seen:  # A move was just played: say why the same player throws again.
		_moves_seen = s.moves_played
		var mover: int = s.last_move[0] if not s.last_move.is_empty() else -1
		if not P.is_over(s) and s.turn == mover and s.phase == P.ROLL:
			if _captured:
				_note = tr("A capture: %s throws again.") % _who(mover)
			elif P.is_grace(s.dice):
				_note = tr("A %d is a grace: %s throws again.") % [s.dice, _who(mover)]
	if online:
		_on_changed_online(s)
		return
	if P.is_over(s):
		_finish()
		return
	var person := _is_person(s.turn)
	board.interactive = person and not _finished
	_pass_button.disabled = not (person and s.phase == P.MOVE and not board.busy and not _finished)
	_hint.text = _hint_for(s)
	if board.busy or _finished:
		return
	if not partners and _only_computers_left():
		_play_out()
	elif not person:
		_computer_step()
	elif s.phase == P.MOVE and _single_choice(s):
		_auto_move()


func _hint_for(s: P.State) -> String:
	var lead := _note + " " if _note != "" else ""
	if s.rolls.is_empty():
		if played[s.turn] == "you":
			lead = tr("Drawn at random: you go first. ")
		elif _is_person(s.turn):
			lead = tr("Drawn at random: %s goes first. ") % _who(s.turn)
		else:
			return tr("Drawn at random: %s goes first.") % _who(s.turn)
	var many := played.filter(func(k: String) -> bool: return k == "player").size() > 0
	var whose := tr("Your turn with %s: ") % tr(P.COLOUR_NAMES[s.turn]) if _plays_two(s.turn) else ""
	if many and played[s.turn] != "you":
		whose = tr("%s: ") % _who(s.turn)
	if not _is_person(s.turn):
		if s.phase == P.MOVE:
			return lead + tr("%s threw a %d.") % [_who(s.turn), s.dice]
		return lead + tr("%s is throwing…") % _who(s.turn)
	if s.phase == P.MOVE:
		var first: bool = not s.started[s.turn]
		var how := tr("Your first throw brings a piece out: tap it.") if first else tr("Tap a glowing piece to move it, or Pass.")
		var thrown := tr("You threw a %d.") % s.dice if played[s.turn] == "you" else tr("%s threw a %d.") % [_who(s.turn), s.dice]
		return lead + whose + thrown + " " + how
	if not many and whose == "":
		return lead + tr("Tap your pad to throw the shells.")
	return lead + whose + tr("tap your pad to throw the shells.")


## You (or a Player) play this colour and its partner too.
func _plays_two(colour: int) -> bool:
	return partners and played[colour] == played[P.partner(colour)] and played[colour] == "you"


## Only one place to go (or one piece, or the pieces waiting in the Charkoni), and not
## from a castle on the loop, where the player might rather wait.
func _single_choice(s: P.State) -> bool:
	var moves := board.movable()
	if moves.is_empty():
		return false
	for t in moves:
		if s.tokens[s.turn][t] != s.tokens[s.turn][moves[0]]:
			return false
	var pos: int = s.tokens[s.turn][moves[0]]
	if pos >= P.TIP and pos <= P.BACK and P.is_castle(P.cell(s.turn, pos)):
		return false
	return true


func _only_computers_left() -> bool:
	var s := board.state
	for c in P.players(s):
		if _is_person(c) and not s.places.has(c):
			return false
	return true


func _computer_step() -> void:
	if _waiting:
		return
	_waiting = true
	var id := _game_id
	var pause := COMPUTER_PAUSE
	if partners and _only_computers_left():
		pause = QUICK_PAUSE
	await get_tree().create_timer(pause).timeout
	if id != _game_id:
		return
	_waiting = false
	if not is_inside_tree() or _finished or board.busy:
		return
	var s := board.state
	if _is_person(s.turn) or P.is_over(s):
		_on_changed()
		return
	if s.phase == P.ROLL:
		board.roll_die(roll())
		return
	var t := _ai.choose_token(s, level)
	if t == AI.PASS:
		_note = tr("%s passed.") % _who(s.turn)
		board.pass_move()
	else:
		board.play_token(t)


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
	if s.phase != P.MOVE or s.turn != turn or s.rolls.size() != rolls:
		return
	var moves := board.movable()
	if not moves.is_empty():
		board.before_move.emit(s)
		board.play_token(moves[0])


func _pass() -> void:
	var s := board.state
	if s == null or _finished or board.busy or s.phase != P.MOVE or not _is_person(s.turn):
		return
	if online:  # The server passes it; "passed" comes back to everyone.
		if played[s.turn] != "you" or not _queue.is_empty() or _asked:
			return
		_asked = true
		board.interactive = false
		_pass_button.disabled = true
		Online.send({"t": "pass"})
		return
	var who := _who(s.turn)
	var again := P.is_grace(s.dice)
	_note = (tr("%s passed, and the grace still throws again.") % who) if again else (tr("%s passed.") % who)
	board.pass_move()


func _play_out() -> void:
	var s := board.state.copy()
	var guard := 0
	while not P.is_over(s) and guard < 40000:
		guard += 1
		if s.phase == P.ROLL:
			P.roll(s, roll())
		else:
			var t := _ai.choose_token(s, "easy")
			P.move(s, t)
	board.set_state(s)


## Whether You won: your team in Partners, first place alone.
func won() -> bool:
	return me() >= 0 and P.has_won(board.state, me())


func _finish() -> void:
	if _finished:
		return
	_finished = true
	board.interactive = false
	_pass_button.disabled = true
	var s := board.state
	var winner := P.winner(s)
	if partners:
		var team_name := tr(P.TEAM_NAMES[s.team_won])
		_hint.text = tr("Your team wins!") if won() else tr("%s win!") % team_name
	else:
		_hint.text = tr("%s win!") % tr("You") if won() else tr("%s wins!") % _who(winner)
	Store.record_pachisi_game(partners, mode(), level, won(), s.places.find(me()) if me() >= 0 else -1)
	var id := _game_id
	await get_tree().create_timer(END_PAUSE).timeout
	if not is_inside_tree() or id != _game_id:
		return
	app.push(ResultScreen.create(s, seats, partners, level))


## The throw history (D122): how many times each player threw each value.
func _show_rolls() -> void:
	var s := board.state
	var counts := P.roll_counts(s)
	var grid := GridContainer.new()
	grid.columns = P.THROWS.size() + 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 14)
	grid.add_child(Ui.label("", 26))
	for v: int in P.THROWS:
		grid.add_child(_cell(str(v), Ui.ACCENT if P.is_grace(v) else Ui.MUTED, "bold"))
	grid.add_child(_cell("All", Ui.MUTED, "bold"))
	for c in P.players(s):
		var who := Ui.hbox(8)
		var disc := PanelContainer.new()
		disc.custom_minimum_size = Vector2(32, 32)
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		disc.add_theme_stylebox_override("panel", Ui.box(Board.TONES[c][0], Board.TONES[c][1], 16, 3, 0))
		who.add_child(disc)
		var n := Ui.label(tr(P.COLOUR_NAMES[c]), 26, Ui.INK, "bold" if played[c] == "you" else "body")
		n.custom_minimum_size.x = 100
		n.clip_text = true
		who.add_child(n)
		grid.add_child(who)
		var total := 0
		for k in P.THROWS.size():
			total += int(counts[c][k])
			var grace: bool = P.is_grace(P.THROWS[k])
			grid.add_child(_cell(str(counts[c][k]), Ui.ACCENT if grace else Ui.INK, "bold" if grace else "body"))
		grid.add_child(_cell(str(total), Ui.MUTED))
	var rows: Array = [Modal.text("Every throw is six fair cowries. A 3 comes up most; 25 and 6 about 1 throw in 64. The graces (6, 10 and 25) are in orange. Here is how each player's throws have fallen."), grid]
	if s.rolls.is_empty():
		rows = [Modal.text("No throws yet. Every throw is six fair cowries, and each one is counted here as the game goes.")]
	Modal.show(app, "Throw history", rows, [["Close", func() -> void: pass, true]])


func _cell(text: String, color: Color, kind := "body") -> Label:
	var l := Ui.label(text, 28, color, kind)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 44
	return l


# ---------- Online ----------

## A colour you play: your own, or in Partners your empty partner seat.
func _mine(colour: int) -> bool:
	return colour >= 0 and colour < played.size() and played[colour] == "you"


func _on_changed_online(s: P.State) -> void:
	if not board.busy and _expect != null:
		var want := _expect
		_expect = null
		if not _same(s, want):
			board.set_state(want)
			return
	var mine := not _finished and not P.is_over(s) and _mine(s.turn) and _queue.is_empty() and not _asked
	var single := s.phase == P.MOVE and _single_choice(s)  # The server plays it for you.
	board.interactive = mine and not single
	_pass_button.disabled = not (mine and s.phase == P.MOVE and not single and not board.busy)
	_hint.text = _online_hint(s)
	if not board.busy:
		_pump()


static func _same(a: P.State, b: P.State) -> bool:
	return a.tokens == b.tokens and a.turn == b.turn and a.phase == b.phase and a.places == b.places and a.rolls.size() == b.rolls.size()


func _online_hint(s: P.State) -> String:
	if Time.get_ticks_msec() < _notice_until:
		return _notice
	if P.is_over(s):
		return _hint.text
	var lead := _note + " " if _note != "" else ""
	if s.rolls.is_empty():
		lead = tr("Drawn at random: you go first. ") if _mine(s.turn) else tr("Drawn at random: %s goes first. ") % _who(s.turn)
	if _mine(s.turn):
		var left := ""
		if _deadline > 0:
			var secs := ceili((_deadline - Time.get_ticks_msec()) / 1000.0)
			if secs <= 15:
				left = " " + tr("%d s left.") % maxi(secs, 0)
		var two := _plays_two(s.turn)
		if s.phase == P.MOVE:
			var how := tr("Your first throw brings a piece out: tap it.") if not s.started[s.turn] else tr("Tap a glowing piece to move it, or Pass.")
			var thrown := tr("%s threw a %d.") % [tr(P.COLOUR_NAMES[s.turn]), s.dice] if two else tr("You threw a %d.") % s.dice
			return lead + thrown + " " + how + left
		var whose := tr("Your turn with %s: ") % tr(P.COLOUR_NAMES[s.turn]) if two else tr("Your turn: ")
		return lead + whose + tr("tap your pad to throw the shells.") + left
	if s.phase == P.MOVE:
		return lead + tr("%s threw a %d.") % [_who(s.turn), s.dice]
	if played[s.turn] == "computer":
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


## Whether nobody else plays on your side: then leaving or timing out loses the game,
## instead of a computer playing on for you.
func _on_my_own() -> bool:
	if partners:
		return played[P.partner(me())] != "player"
	return P.players(board.state).size() == 2


func _on_online(msg: Dictionary) -> void:
	if not is_inside_tree() or _finished:
		return
	var kind := str(msg.get("t", ""))
	match kind:
		"rolled", "moved", "passed", "sync", "start", "end":
			if kind != "end":
				var ms := int(msg.get("turn_ms", 0))
				_deadline = Time.get_ticks_msec() + ms if ms > 0 else 0
			_queue.append(msg)
			_pump()
		"timeout":
			var c := int(msg.get("colour", -1))
			if _mine(c):
				var next := "Next time a computer takes over."
				if _on_my_own():
					next = "Next time your team loses." if partners else "Next time the game is lost."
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
			if c < 0 or c >= P.COLOURS:
				return
			var who := _who(c)
			seats[c] = "computer"
			people[c] = {"kind": "computer", "took_over": true}
			played = resolve(seats, partners)
			board.names = names()
			board.queue_redraw()
			var why: String = {"timeout": "%s ran out of time twice. A computer plays %s now.", "away": "%s didn't come back. A computer plays %s now."} \
				.get(str(msg.get("reason", "")), "%s left. A computer plays %s now.")
			_show_notice(tr(why) % [who, tr(P.COLOUR_NAMES[c])])
		"out":
			_finished = true
			board.interactive = false
			_pass_button.disabled = true
			Store.record_pachisi_game(partners, "online", "", false, -1)
			var away := str(msg.get("reason", "")) == "away"
			var why := "You were away for more than a minute, so a computer took over your pieces. This game counts as a loss." if away else "Time ran out twice, so a computer took over your pieces. This game counts as a loss."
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
	var server := P.from_dict(msg.get("state", {}))
	var s := board.state
	match str(msg.get("t", "")):
		"rolled":
			_asked = false
			if s.phase == P.ROLL and s.turn == int(msg.get("colour", -1)) and s.rolls.size() == server.rolls.size() - 1:
				_expect = server
				board.roll_die(int(msg.get("value", 2)))
			else:
				board.set_state(server)
		"moved":
			if s.moves_played >= server.moves_played:  # Your own tap, already played here.
				_expect = server
				_on_changed()
			elif s.phase == P.MOVE and s.turn == int(msg.get("colour", -1)) and s.moves_played == server.moves_played - 1:
				_expect = server
				board.play_token(int(msg.get("m", -1)))
			else:
				board.set_state(server)
		"passed":
			_asked = false
			var c := int(msg.get("colour", -1))
			if c >= 0 and c < P.COLOURS:
				var who := _who(c)
				_note = (tr("%s passed, and the grace still throws again.") % who) if bool(msg.get("again", false)) else (tr("%s passed.") % who)
			if s.phase == P.MOVE and s.turn == c and s.rolls.size() == server.rolls.size():
				_expect = server
				board.pass_move()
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
	_pass_button.disabled = true
	var final_state := P.from_dict(msg.get("state", {}))
	var mine := me()
	var won_it := mine >= 0 and P.has_won(final_state, mine)
	var place := final_state.places.find(mine) if mine >= 0 else -1
	Store.record_pachisi_game(partners, "online", "", won_it, place)
	if not _same(board.state, final_state):
		board.set_state(final_state)
	if partners:
		_hint.text = tr("Your team wins!") if won_it else tr("%s win!") % tr(P.TEAM_NAMES[maxi(final_state.team_won, 0)])
	else:
		_hint.text = tr("%s win!") % tr("You") if won_it else tr("%s wins!") % _who(P.winner(final_state))
	await get_tree().create_timer(END_PAUSE).timeout
	if not is_inside_tree():
		return
	app.push(ResultScreen.create_online(final_state, seats, partners, names(), str(msg.get("reason", "")), int(msg.get("gone", -1))))


func _confirm_leave() -> void:
	if _finished:
		app.pop()
		return
	var text := "Leaving counts as a loss. A computer plays on for you, so the others can finish."
	if _on_my_own():
		text = "Leaving counts as a loss, and the other team wins." if partners else "Leaving counts as a loss, and the other player wins."
	Modal.show(app, "Leave this game?", [Modal.text(text)], [
		["Stay", func() -> void: pass, true],
		["Leave", func() -> void:
			Online.send({"t": "leave"})
			_finished = true
			Store.record_pachisi_game(partners, "online", "", false, -1)
			app.pop()],
	])


func _open_chat() -> void:
	OnlineChat.open_picker(app, tr("the others"), func(id: int) -> void:
		Online.send({"t": "chat", "id": id})
		_bubble(me(), id))


func _bubble(colour: int, id: int) -> void:
	if colour < 0 or colour >= P.COLOURS or id < 0 or id >= OnlineChat.ITEMS.size():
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
	var pad := board.get_global_transform() * board.pad_rect(colour).get_center()
	var above := pad.y > (board.get_global_transform() * board.frame.get_center()).y
	var x := clampf(pad.x - b.size.x * 0.5, 20.0, size.x - b.size.x - 20.0)
	b.global_position = Vector2(x, pad.y - b.size.y - board.unit() if above else pad.y + board.unit())
	if not _mine(colour):
		Sfx.tap()
	var tw := b.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(b, "modulate:a", 0.0, 0.4)
	tw.tween_callback(b.queue_free)


func _exit_tree() -> void:
	if online and not _finished:
		Online.send({"t": "leave"})

extends Node2D
## The Ludo board (DISCUSSION.md section 34, D86): a wooden board lying in the meadow,
## painted with the classic cross: four coloured yards in the corners, the cream track of
## 52 squares round them, a coloured home column up each arm and the four home triangles
## in the middle. Start squares are painted in their colour and the four stars are marked;
## both are safe. Red sits at the bottom left (`bottom_colour` turns the board round so
## any colour can sit there; play still goes clockwise).
##
## Each playing colour has a pad beside its corner, above or below the board; the die sits
## on the pad of the player to move. Tapping the die asks to roll (`roll_tapped`): the
## screen chooses the number (dice are kept outside the board and the rules, D83) and calls
## roll_die(), which tumbles the die and then plays the roll. Tokens that can move glow,
## with a dot where each would land; tap one (or its dot) to move it. It hops square by
## square, and any token it captures slides back to its yard. Tapping while something plays
## out skips to its end.

signal played(kind: String)  ## "roll", "pass", "three", "out", "step", "capture", "home", "nope", "end"
signal changed  ## The position on screen has settled.
signal before_move(state_before)  ## A human move is about to be played; used for undo.
signal roll_tapped  ## The player to move tapped the die: roll it with roll_die().
signal rolled(result: String)  ## The die settled and the roll was played: L.roll()'s result (just before `changed`).
signal human_moved(token: int)  ## A token the player moved by tapping.

const L := preload("res://games/ludo/ludo_rules.gd")

const GRASS := Color("#6E9A4C")
const FLOWER := Color("#FFF8E8")
const FLOWER_EYE := Color("#F6C66B")
const WOOD := Color("#A8743F")
const WOOD_EDGE := Color("#7A4E24")
const WOOD_SHINE := Color("#C99560")
const GRAIN := Color("#93622F")
const TRACK_SQ := Color("#F3E7CB")  ## The cream track squares.
const LINE := Color("#B79A6C")
const YARD_IN := Color("#F7EEDB")  ## The cream square inside each yard.
const SHADOW := Color(0.2, 0.12, 0.05, 0.28)
const HINT := Color("#FFFFFF")
const FOCUS := Color("#E26F2A")
const INK := Color("#3B2A1A")
const DIE_FACE := Color("#FBF7EE")
const DIE_EDGE := Color("#CFC4AE")
const PIP := Color("#2E2A26")
## Per colour (red, green, yellow, blue): [paint, dark, light].
const TONES := [
	[Color("#D6463A"), Color("#962B22"), Color("#F0857A")],
	[Color("#3B9A52"), Color("#256937"), Color("#76C487")],
	[Color("#EBBB2C"), Color("#A98310"), Color("#F7DA78")],
	[Color("#3878C0"), Color("#24538A"), Color("#76A8DF")],
]

const N := 15  ## The board is 15 squares across.
const MARGIN := 0.34  ## Wooden border, in squares.
const DIE_ROOM := 2.0  ## Room for the pads and die above and below the board, in squares.
const TOKEN_R := 0.36  ## Token radius, in squares.
const DIE_SIZE := 1.15
const STEP_LEN := 0.13  ## Seconds per square hopped.
const OUT_LEN := 0.3  ## Seconds to come out of the yard.
const BACK_LEN := 0.45  ## Seconds for a captured token to slide back to its yard.
const ROLL_LEN := 0.7  ## Seconds the die tumbles.
const PASS_HOLD := 0.75  ## Seconds the die stays when a roll passes the turn.
const LOOP_OFFSET := 40  ## Track square 0 (Red's start) is LOOP[40].
## Yard spots of the top-left yard, in squares; Quick mode uses the first and last.
const SPOTS := [Vector2(2.1, 2.1), Vector2(3.9, 2.1), Vector2(2.1, 3.9), Vector2(3.9, 3.9)]
const HOME_POINT := Vector2(6.55, 7.5)  ## In the left home triangle (the top-left yard's).
const STACK := [  ## Offsets (in squares) and size of tokens sharing a square.
	[[Vector2.ZERO], 1.0],
	[[Vector2(-0.16, 0.0), Vector2(0.16, 0.0)], 0.78],
	[[Vector2(-0.16, 0.1), Vector2(0.16, 0.1), Vector2(0.0, -0.16)], 0.68],
	[[Vector2(-0.18, -0.16), Vector2(0.18, -0.16), Vector2(-0.18, 0.16), Vector2(0.18, 0.16)], 0.6],
]

static var _loop: Array = []

const BACK := ["bottom_colour", "names", "cell", "frame", "_area", "compact"]  ## What _draw_back depends on.
const BACK_STATE := ["seats", "places", "tokens_each"]  ## The same, in the state.

var back_only := false  ## The copy that draws only the background, for BoardBack.
var state: L.State
var interactive := true  ## The player to move is a person on this device.
var show_hints := true
var reduce_motion := false
var bottom_colour := 0  ## The colour whose yard sits at the bottom left.
var only_tokens := PackedInt32Array()  ## When set, only these tokens may be moved (lessons).
var focus_points: Array = []  ## Grid cells (Vector2i, unturned) ringed in orange.
var busy := false  ## The die is tumbling, a roll is being shown, or a move plays out.
var compact := false  ## Small previews: just the board, no meadow, pads or die.
var names: Array = []  ## Per colour, the name written on its pad ("You", "Computer"…), or [].
var cell := 60.0  ## Width of one square in pixels; everything is sized from it.
var frame := Rect2()  ## The board, border included.

var _area := Vector2.ZERO
var _time := 0.0
var _die_colour := 0  ## Whose pad the die is on.
var _die_value := 6  ## The face shown.
var _rolling := false
var _roll_t := 0.0
var _hold := -1.0  ## Time left showing a roll that passed the turn, or -1.
var _pending := ""  ## The roll's result, sent once the hold ends.
# The move playing out:
var _anim_colour := -1
var _anim_token := -1
var _anim_points: Array = []  ## Grid points along the way.
var _anim_ends: Array = []  ## Per segment: the time it ends.
var _anim_back: Array = []  ## [colour, token, from point, to point] for each token captured.
var _anim_land := 0.0  ## When the token lands.
var _anim_t := 0.0
var _anim_len := 0.0
var _anim_steps := 0  ## Segments already announced.
var _anim_home := false


func new_game(seats := [true, true, true, true], tokens_each := 4, first := 0) -> void:
	set_state(L.new_game(seats, tokens_each, first))


## Shows any position without animation (new game, restored game, result screen).
func set_state(s: L.State) -> void:
	state = s
	busy = false
	_rolling = false
	_hold = -1.0
	_anim_colour = -1
	_die_colour = s.turn
	if s.dice > 0:
		_die_value = s.dice
	queue_redraw()
	changed.emit()


func layout(area: Vector2) -> void:
	_area = area
	var side := N + MARGIN * 2.0
	var room := 0.0 if compact else DIE_ROOM * 2.0
	cell = minf(area.x / (side + (0.1 if compact else 0.4)), area.y / (side + room + (0.1 if compact else 0.4)))
	frame = Rect2((area - Vector2(side, side) * cell) / 2.0, Vector2(side, side) * cell)
	queue_redraw()


# ---------- Geometry ----------

## The 52 track squares in order (clockwise), as grid cells of the board with Red at the
## bottom left: from the outer end of the left arm's top row, round to the square below it.
static func loop_cells() -> Array:
	if _loop.is_empty():
		var out := []
		for x in 6:
			out.append(Vector2i(x, 6))
		for y in range(5, -1, -1):
			out.append(Vector2i(6, y))
		out.append(Vector2i(7, 0))
		for y in 6:
			out.append(Vector2i(8, y))
		for x in range(9, 15):
			out.append(Vector2i(x, 6))
		out.append(Vector2i(14, 7))
		for x in range(14, 8, -1):
			out.append(Vector2i(x, 8))
		for y in range(9, 15):
			out.append(Vector2i(8, y))
		out.append(Vector2i(7, 14))
		for y in range(14, 8, -1):
			out.append(Vector2i(6, y))
		for x in range(5, -1, -1):
			out.append(Vector2i(x, 8))
		out.append(Vector2i(0, 7))
		_loop = out
	return _loop


## The grid cell of shared-track square `sq`, before the board is turned.
static func track_cell(sq: int) -> Vector2i:
	return loop_cells()[(sq + LOOP_OFFSET) % L.TRACK]


## Quarter turns that carry the top-left yard's drawing to `colour`'s yard (Green's yard
## is the top left; the colours go clockwise from Red at the bottom left).
static func corner(colour: int) -> int:
	return (colour + 3) % 4


## Quarter turns of the whole board, so `bottom_colour` sits at the bottom left.
func turns() -> int:
	return posmod(-bottom_colour, 4)


## A grid point turned clockwise `k` quarter turns about the middle of the board.
static func rot(g: Vector2, k: int) -> Vector2:
	for i in posmod(k, 4):
		g = Vector2(N - g.y, g.x)
	return g


## Screen position of a grid point (in squares from the board's top-left corner), after
## the board is turned.
func grid_pos(g: Vector2) -> Vector2:
	var t := rot(g, turns())
	return frame.position + (Vector2(MARGIN, MARGIN) + t) * cell


func cell_pos(c: Vector2i) -> Vector2:
	return grid_pos(Vector2(c) + Vector2(0.5, 0.5))


## The grid point (before turning) where token `t` of `colour` stands at `pos`.
func token_grid(colour: int, t: int, pos: int) -> Vector2:
	var k := corner(colour)
	if pos == L.YARD:
		var spot: Vector2 = SPOTS[t] if state == null or state.tokens_each > 2 else SPOTS[t * 3]
		return rot(spot, k)
	if pos < L.HOME_COLUMN:
		return Vector2(track_cell(L.track_square(colour, pos))) + Vector2(0.5, 0.5)
	if pos < L.HOME:
		return rot(Vector2(pos - L.HOME_COLUMN + 1.5, 7.5), k)
	return rot(HOME_POINT, k)


## Screen position of the square (or yard spot) for a token at `pos`.
func token_pos(colour: int, t: int, pos: int) -> Vector2:
	return grid_pos(token_grid(colour, t, pos))


## The middle of `colour`'s pad, above or below its corner of the board.
func pad_pos(colour: int) -> Vector2:
	var c := grid_pos(rot(Vector2(3, 3), corner(colour)))
	var top := c.y < frame.get_center().y
	var y := frame.position.y - DIE_ROOM * cell * 0.5 if top else frame.end.y + DIE_ROOM * cell * 0.5
	return Vector2(c.x, y)


func pad_size() -> Vector2:
	return Vector2(4.6 if not names.is_empty() else 3.4, 1.6) * cell


## Where the die sits for `colour`: on its pad, at the left end when the pad has a name.
func die_pos(colour: int) -> Vector2:
	var size := pad_size()
	if names.is_empty():
		return pad_pos(colour)
	return pad_pos(colour) - Vector2(size.x * 0.5 - size.y * 0.5, 0)


# ---------- Choosing ----------

func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or state == null:
		return
	var local := (make_input_local(event) as InputEventMouseButton).position
	if not frame.has_point(local) and not _on_die(local):
		return
	get_viewport().set_input_as_handled()
	if busy:
		skip()
		return
	if interactive:
		_tap(local)


func _tap(at: Vector2) -> void:
	if busy:
		skip()
		return
	if state == null or L.is_over(state):
		return
	if state.phase == L.ROLL:
		if _on_die(at):
			roll_tapped.emit()
		else:
			played.emit("nope")
		return
	var t := token_at(at)
	if t < 0:
		played.emit("nope")
		return
	before_move.emit(state)
	_play(t)
	human_moved.emit(t)


## A tap on the die, or anywhere on the pad it sits on.
func _on_die(at: Vector2) -> bool:
	if compact or state == null:
		return false
	var pad := Rect2(pad_pos(_die_colour) - pad_size() * 0.5, pad_size())
	return pad.has_point(at) or at.distance_to(die_pos(_die_colour)) < cell * DIE_SIZE


## The tokens the player to move may move now (all legal ones, or a lesson's).
func movable() -> PackedInt32Array:
	var out := PackedInt32Array()
	if state == null or state.phase != L.MOVE:
		return out
	for t in L.legal_moves(state):
		if only_tokens.is_empty() or only_tokens.has(t):
			out.append(t)
	return out


## The movable token under a tap (on the token, or on the dot where it would land), or -1.
## A token you can see wins over a landing dot on the same square: when one token would
## land where another stands, tapping that token means that token.
func token_at(at: Vector2) -> int:
	var drawn := _placed()
	for on_token: bool in [true, false]:
		var best := -1
		var best_d := cell * 0.75
		for t in movable():
			var spot := _drawn_at(drawn, state.turn, t) if on_token else token_pos(state.turn, t, L.target(state, state.turn, t, state.dice))
			var d := at.distance_to(spot)
			if d < best_d:
				best_d = d
				best = t
		if best >= 0:
			return best
	return -1


# ---------- Playing ----------

## Tumbles the die to `value`, then plays the roll (from roll_tapped, the computer's turn,
## or the server's roll online). `rolled` follows once it settles.
func roll_die(value: int) -> void:
	if busy:
		skip()
	if state == null or state.phase != L.ROLL:
		return
	_die_value = value
	_die_colour = state.turn
	_rolling = true
	_roll_t = 0.0
	busy = true
	played.emit("roll")
	if reduce_motion:
		_settle_roll()


## Moves token `t` of the player to move, animated (the computer, the other player online).
func play_token(t: int) -> void:
	if busy:
		skip()
	if state != null and state.phase == L.MOVE and L.legal_moves(state).has(t):
		_play(t)


## Jumps to the end of whatever is playing out.
func skip() -> void:
	if _rolling:
		_settle_roll()
	if _hold >= 0.0:
		_end_hold()
	elif busy:
		_finish()


func _settle_roll() -> void:
	_rolling = false
	var result := L.roll(state, _die_value)
	if result == "pass" or result == "three":
		played.emit(result)
		_pending = result
		_hold = 0.0 if reduce_motion else PASS_HOLD
		if reduce_motion:
			_end_hold()
		return
	busy = false
	queue_redraw()
	rolled.emit(result)  # First, so the screen knows the roll when it looks at the position.
	changed.emit()


func _end_hold() -> void:
	_hold = -1.0
	busy = false
	_die_colour = state.turn
	queue_redraw()
	rolled.emit(_pending)
	changed.emit()


func _play(t: int) -> void:
	var colour := state.turn
	var before := state.copy()
	var r := L.move(state, t)
	var from: int = r["from"]
	var to: int = r["to"]
	_anim_colour = colour
	_anim_token = t
	_anim_points = [token_grid(colour, t, from)]
	_anim_ends = []
	var speed := 0.5 if reduce_motion else 1.0
	var time := 0.0
	if from == L.YARD:
		_anim_points.append(token_grid(colour, t, 0))
		time += OUT_LEN * speed
		_anim_ends.append(time)
	else:
		for p in range(from + 1, to + 1):
			_anim_points.append(token_grid(colour, t, p))
			time += STEP_LEN * speed
			_anim_ends.append(time)
	_anim_land = time
	_anim_back = []
	for cap: Array in r["captured"]:
		var c: int = cap[0]
		var k: int = cap[1]
		_anim_back.append([c, k, token_grid(c, k, before.tokens[c][k]), token_grid(c, k, L.YARD)])
	_anim_len = time + (BACK_LEN * speed if not _anim_back.is_empty() else 0.0)
	_anim_home = bool(r["home"])
	_anim_t = 0.0
	_anim_steps = 0
	busy = true
	played.emit("out" if from == L.YARD else "step")
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _rolling:
		_roll_t += delta
		if _roll_t >= ROLL_LEN:
			_settle_roll()
	elif _hold >= 0.0:
		_hold += delta
		if _hold >= PASS_HOLD:
			_end_hold()
	elif busy and _anim_colour >= 0:
		var was := _anim_t
		_anim_t += delta
		while _anim_steps < _anim_ends.size() and _anim_t >= float(_anim_ends[_anim_steps]):
			_anim_steps += 1
			if _anim_steps > 1 and _anim_steps < _anim_ends.size():
				played.emit("step")
		if was < _anim_land and _anim_t >= _anim_land:
			_landed()
		if _anim_t >= _anim_len:
			_finish()
	if busy or _pulsing():
		queue_redraw()


func _landed() -> void:
	if not _anim_back.is_empty():
		played.emit("capture")
	if _anim_home:
		played.emit("home")


func _finish() -> void:
	if _anim_colour >= 0 and _anim_t < _anim_land:
		_landed()
	busy = false
	_anim_colour = -1
	_die_colour = state.turn
	queue_redraw()
	changed.emit()
	if L.is_over(state):
		played.emit("end")


func _pulsing() -> bool:
	if state == null or L.is_over(state):
		return false
	return not focus_points.is_empty() or (interactive and show_hints) or (interactive and state.phase == L.ROLL)


## Redraws the glows, e.g. after the screen changes whose turn it is to tap.
func refresh() -> void:
	if state != null and not busy:
		_die_colour = state.turn
	queue_redraw()


# ---------- Where things are drawn ----------

## Every token not being animated: {[colour, token]: [screen point, size]}, with tokens
## sharing a square drawn smaller, side by side.
func _placed() -> Dictionary:
	var groups := {}  # grid point key -> [[colour, token], ...]
	var points := {}
	for c in L.COLOURS:
		if not state.seats[c]:
			continue
		for t in state.tokens_each:
			if _animating(c, t):
				continue
			var g := token_grid(c, t, state.tokens[c][t])
			var key := Vector2i(roundi(g.x * 10.0), roundi(g.y * 10.0))
			if not groups.has(key):
				groups[key] = []
				points[key] = g
			groups[key].append([c, t])
	var out := {}
	for key: Vector2i in groups:
		var members: Array = groups[key]
		var shape: Array = STACK[mini(members.size(), 4) - 1]
		for i in members.size():
			var off: Vector2 = shape[0][i % 4]
			out[members[i]] = [grid_pos(points[key]) + off * cell, float(shape[1])]
	return out


func _drawn_at(drawn: Dictionary, colour: int, t: int) -> Vector2:
	var e: Variant = drawn.get([colour, t])
	return e[0] if e != null else token_pos(colour, t, state.tokens[colour][t])


func _animating(c: int, t: int) -> bool:
	if not busy or _anim_colour < 0:
		return false
	if c == _anim_colour and t == _anim_token:
		return true
	for b: Array in _anim_back:
		if b[0] == c and b[1] == t:
			return true
	return false


## The moving token's grid point now.
func _anim_grid() -> Vector2:
	var t0 := 0.0
	for i in _anim_ends.size():
		var t1: float = _anim_ends[i]
		if _anim_t <= t1 or i == _anim_ends.size() - 1:
			var k := clampf((_anim_t - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0)
			var a: Vector2 = _anim_points[i]
			var b: Vector2 = _anim_points[i + 1]
			return a.lerp(b, k * k * (3.0 - 2.0 * k))
		t0 = t1
	return _anim_points[_anim_points.size() - 1]


## How high the moving token is off the board now (a little hop per square).
func _anim_lift() -> float:
	var t0 := 0.0
	for i in _anim_ends.size():
		var t1: float = _anim_ends[i]
		if _anim_t <= t1:
			var k := clampf((_anim_t - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0)
			return sin(k * PI) * (0.35 if _anim_ends.size() == 1 else 0.22)
		t0 = t1
	return 0.0


# ---------- Drawing ----------

## The part that never moves, kept as a picture by BoardBack.
func _draw_back() -> void:
	if not compact:
		_draw_meadow()
	_draw_board()


func _draw() -> void:
	if state == null or frame.size == Vector2.ZERO:
		return
	if back_only or not BoardBack.ready_for(self):
		_draw_back()
	if back_only:
		return
	var pulse := 0.5 + 0.5 * sin(_time * 3.4)
	for g: Vector2i in focus_points:
		var c := cell_pos(g)
		draw_rect(Rect2(c - Vector2(cell, cell) * 0.5, Vector2(cell, cell)).grow(-cell * 0.04), Color(FOCUS, 0.55 + 0.45 * pulse), false, cell * 0.08)
	var hinting := show_hints and interactive and not busy and state.phase == L.MOVE
	var can := movable() if hinting else PackedInt32Array()
	var drawn := _placed()
	# Tokens further down the screen are drawn later, so they overlap the ones behind.
	var order: Array = drawn.keys()
	order.sort_custom(func(a: Array, b: Array) -> bool: return drawn[a][0].y < drawn[b][0].y)
	for key: Array in order:
		var e: Array = drawn[key]
		var glow: bool = can.has(key[1]) and key[0] == state.turn
		if glow:
			_ring(e[0] + Vector2(0, -cell * 0.05), cell * TOKEN_R * float(e[1]) * (1.15 + 0.08 * pulse), Color(HINT, 0.45 + 0.45 * pulse), cell * 0.06)
		_draw_token(e[0], key[0], float(e[1]))
	# Tokens that can move: a dot where each would land (on top, so a capture shows).
	for t in can:
		var c := token_pos(state.turn, t, L.target(state, state.turn, t, state.dice))
		Round.disc(self, c, cell * (0.2 + 0.04 * pulse), Color(HINT, 0.22 + 0.14 * pulse))
		Round.disc(self, c, cell * 0.1, Color(HINT, 0.7 + 0.3 * pulse))
	if busy and _anim_colour >= 0:
		for b: Array in _anim_back:  # Captured: wait for the mover, then slide back.
			var k := clampf((_anim_t - _anim_land) / maxf(_anim_len - _anim_land, 0.001), 0.0, 1.0)
			var g: Vector2 = (b[2] as Vector2).lerp(b[3], k * k * (3.0 - 2.0 * k))
			_draw_token(grid_pos(g), b[0], 1.0, 1.0, sin(k * PI) * 0.12)
		_draw_token(grid_pos(_anim_grid()), _anim_colour, 1.0, 1.0, _anim_lift())
	if not compact:
		_draw_pads(pulse)


## A token: a classic rounded pawn seen from above, a base with a white ring and a round
## head, in its colour. `lift` raises it off the board (hopping).
func _draw_token(c: Vector2, colour: int, size := 1.0, alpha := 1.0, lift := 0.0) -> void:
	var tones: Array = TONES[colour]
	var r := cell * TOKEN_R * size
	Round.disc(self, c + Vector2(0, r * 0.18 + lift * cell * 0.4), r * (1.0 - lift * 0.5), Color(0, 0, 0, 0.28 * alpha))
	var top := c - Vector2(0, lift * cell)
	Round.disc(self, top + Vector2(0, r * 0.12), r, Color(tones[1], alpha))  # The side.
	Round.disc(self, top, r * 0.97, Color(tones[0], alpha))
	Round.arc(self, top, r * 0.74, 0.0, TAU, 36, Color(1, 1, 1, 0.9 * alpha), r * 0.13)
	var head := top - Vector2(0, r * 0.22)
	Round.disc(self, head + Vector2(0, r * 0.1), r * 0.5, Color(tones[1], alpha))
	Round.disc(self, head, r * 0.48, Color(tones[0], alpha))
	Round.disc(self, head - Vector2(r * 0.16, r * 0.17), r * 0.15, Color(tones[2], alpha))
	Round.disc(self, head - Vector2(r * 0.19, r * 0.2), r * 0.07, Color(1, 1, 1, 0.75 * alpha))


## A screen rectangle for grid corners `a` and `b` of the top-left drawing, turned `k`
## quarter turns (plus the board's own turn).
func _grid_rect(a: Vector2, b: Vector2, k: int) -> Rect2:
	var p := grid_pos(rot(a, k))
	var q := grid_pos(rot(b, k))
	return Rect2(Vector2(minf(p.x, q.x), minf(p.y, q.y)), (p - q).abs())


func _draw_board() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD
	sb.set_corner_radius_all(int(cell * 0.4))
	sb.set_border_width_all(int(maxf(2.0, cell * 0.06)))
	sb.border_color = WOOD_EDGE
	sb.shadow_color = SHADOW
	sb.shadow_size = int(cell * 0.2)
	sb.shadow_offset = Vector2(0, cell * 0.14)
	sb.anti_aliasing = true
	draw_style_box(sb, frame)
	var shine := StyleBoxFlat.new()
	shine.bg_color = Color(0, 0, 0, 0)
	shine.set_corner_radius_all(int(cell * 0.32))
	shine.border_width_top = int(maxf(2.0, cell * 0.05))
	shine.border_color = Color(WOOD_SHINE, 0.8)
	shine.anti_aliasing = true
	draw_style_box(shine, frame.grow(-cell * 0.08))
	var inner := frame.grow(-MARGIN * cell)
	for k in 2:
		var off := cell * (0.1 + 0.13 * k)
		_grain(Vector2(frame.position.x + cell * 0.4, frame.position.y + off), Vector2(frame.end.x - cell * 0.4, frame.position.y + off), k)
		_grain(Vector2(frame.position.x + cell * 0.4, frame.end.y - off), Vector2(frame.end.x - cell * 0.4, frame.end.y - off), k + 2)
		_grain(Vector2(frame.position.x + off, inner.position.y), Vector2(frame.position.x + off, inner.end.y), k + 4)
		_grain(Vector2(frame.end.x - off, inner.position.y), Vector2(frame.end.x - off, inner.end.y), k + 6)
	draw_rect(inner.grow(cell * 0.05), WOOD_EDGE)
	draw_rect(inner, TRACK_SQ)
	for colour in L.COLOURS:
		_draw_yard(colour)
	# The track's squares.
	var lw := maxf(1.0, cell * 0.03)
	for sq in L.TRACK:
		var c := cell_pos(track_cell(sq))
		var r := Rect2(c - Vector2(cell, cell) * 0.5, Vector2(cell, cell))
		var own := -1
		if sq % 13 == 0:
			own = floori(sq / 13.0)
		if own >= 0:
			draw_rect(r, TONES[own][0])
			_draw_arrow_mark(c, own)
		elif L.is_safe(sq):
			_draw_star(c, cell * 0.36, Color(LINE, 0.95))
		draw_rect(r, LINE, false, lw)
	for colour in L.COLOURS:
		var k := corner(colour)
		for i in 5:
			var c := grid_pos(rot(Vector2(i + 1.5, 7.5), k))
			var r := Rect2(c - Vector2(cell, cell) * 0.5, Vector2(cell, cell))
			draw_rect(r, TONES[colour][0])
			draw_rect(r, LINE, false, lw)
		# An arrow on the square where its tokens turn off into the column.
		_draw_turn_arrow(colour)
	_draw_centre()
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, cell * 0.07)), Color(0, 0, 0, 0.1))


func _draw_yard(colour: int) -> void:
	var k := corner(colour)
	var tones: Array = TONES[colour]
	var out := _grid_rect(Vector2(0, 0), Vector2(6, 6), k)
	draw_rect(out, tones[0])
	draw_rect(out.grow(-cell * 0.06), Color(tones[1], 0.5), false, maxf(1.0, cell * 0.05))
	var sb := StyleBoxFlat.new()
	sb.bg_color = YARD_IN if state.seats[colour] else Color(YARD_IN, 0.55)
	sb.set_corner_radius_all(int(cell * 0.35))
	sb.set_border_width_all(int(maxf(1.0, cell * 0.05)))
	sb.border_color = tones[1]
	sb.anti_aliasing = true
	draw_style_box(sb, _grid_rect(Vector2(0.9, 0.9), Vector2(5.1, 5.1), k))
	var place := state.places.find(colour)
	var spots := state.tokens_each if place < 0 and state.seats[colour] else 0  # Finished: a medal instead.
	for i in spots:
		var g: Vector2 = SPOTS[i] if spots > 2 else SPOTS[i * 3]
		var c := grid_pos(rot(g, k))
		Round.disc(self, c, cell * 0.5, Color(tones[0], 0.9 if state.seats[colour] else 0.35))
		draw_circle(c, cell * 0.5, tones[1], false, maxf(1.0, cell * 0.04), true)
		Round.disc(self, c + Vector2(0, cell * 0.05), cell * 0.36, Color(tones[1], 0.35))
	if place >= 0:
		_draw_place(grid_pos(rot(Vector2(3, 3), k)), place)
	elif not state.seats[colour]:
		_draw_text(grid_pos(rot(Vector2(3, 3), k)), "Empty", cell * 0.42, Color(INK, 0.55))


## A medal with the place a finished colour came in.
func _draw_place(c: Vector2, place: int) -> void:
	var medal: Color = [Color("#F2C14E"), Color("#C9D0D6"), Color("#D08B4E"), Color("#B9A58A")][mini(place, 3)]
	Round.disc(self, c + Vector2(0, cell * 0.08), cell * 1.05, Color(0, 0, 0, 0.18))
	Round.disc(self, c, cell * 1.05, medal)
	draw_circle(c, cell * 0.88, Color(1, 1, 1, 0.25), false, cell * 0.06, true)
	_draw_text(c, ["1st", "2nd", "3rd", "4th"][mini(place, 3)], cell * 0.62, INK)


func _draw_text(c: Vector2, text: String, size: float, color: Color) -> void:
	var font := Ui.font("display")
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x
	draw_string(font, Vector2(c.x - w / 2.0, c.y + size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), color)


## A start square's mark: a small white arrow pointing the way its tokens set off.
func _draw_arrow_mark(c: Vector2, colour: int) -> void:
	var start := cell_pos(track_cell(colour * 13))
	var next := cell_pos(track_cell(colour * 13 + 1))
	var d := (next - start).normalized()
	_arrow(c - d * cell * 0.2, c + d * cell * 0.22, Color(1, 1, 1, 0.9), cell * 0.07)


## The arrow on the last track square before a colour's home column.
func _draw_turn_arrow(colour: int) -> void:
	var at := cell_pos(track_cell(L.track_square(colour, 50)))
	var into := token_pos(colour, 0, L.HOME_COLUMN)
	var d := (into - at).normalized()
	_arrow(at - d * cell * 0.22, at + d * cell * 0.24, TONES[colour][0], cell * 0.09)


func _arrow(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var d := (b - a).normalized()
	var side := d.orthogonal() * width * 1.8
	draw_line(a, b - d * width, color, width, true)
	draw_colored_polygon(PackedVector2Array([b, b - d * width * 2.4 + side, b - d * width * 2.4 - side]), color)


func _draw_star(c: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + TAU * i / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, Color(color, 0.35))
	pts.append(pts[0])
	draw_polyline(pts, color, maxf(1.0, cell * 0.04), true)


## The four home triangles meeting in the middle.
func _draw_centre() -> void:
	var mid := grid_pos(Vector2(7.5, 7.5))
	for colour in L.COLOURS:
		var k := corner(colour)
		var a := grid_pos(rot(Vector2(6, 6), k))
		var b := grid_pos(rot(Vector2(6, 9), k))
		draw_colored_polygon(PackedVector2Array([a, b, mid]), TONES[colour][0])
		draw_polyline(PackedVector2Array([a, b, mid, a]), LINE, maxf(1.0, cell * 0.03), true)
	Round.disc(self, mid, cell * 0.16, Color(1, 1, 1, 0.5))


## A pad beside each playing colour's corner; the die sits on the pad of the player to
## move, tumbling while it rolls and glowing while it waits for a tap.
func _draw_pads(pulse: float) -> void:
	for colour in L.COLOURS:
		if not state.seats[colour]:
			continue
		var c := pad_pos(colour)
		var here := colour == _die_colour and not L.is_over(state)
		var w := pad_size().x
		var h := pad_size().y
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(TONES[colour][0], 0.9 if here else 0.35)
		sb.set_corner_radius_all(int(h * 0.5))
		sb.border_color = Color(TONES[colour][1], 0.9 if here else 0.3)
		sb.set_border_width_all(int(maxf(1.0, cell * 0.05)))
		sb.shadow_color = Color(0, 0, 0, 0.18 if here else 0.0)
		sb.shadow_size = int(cell * 0.1)
		sb.shadow_offset = Vector2(0, cell * 0.06)
		sb.anti_aliasing = true
		draw_style_box(sb, Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)))
		if not here:
			_draw_token(die_pos(colour), colour, 0.8, 0.5)
		if colour < names.size() and str(names[colour]) != "":
			_draw_name(Rect2(c.x - w * 0.5 + h * 1.15, c.y - h * 0.5, w - h * 1.15 - h * 0.25, h), str(names[colour]), colour, here)
	if L.is_over(state):
		return
	var at := die_pos(_die_colour)
	var waiting := not busy and state.phase == L.ROLL and interactive
	if waiting:
		_ring(at, cell * DIE_SIZE * (0.78 + 0.05 * pulse), Color(HINT, 0.4 + 0.5 * pulse), cell * 0.07)
	if _rolling:
		var k := clampf(_roll_t / ROLL_LEN, 0.0, 1.0)
		var face := 1 + int(_roll_t / 0.07 + _die_value) % 6 if k < 0.85 else _die_value
		var bounce := absf(sin(k * PI * 3.0)) * (1.0 - k) * cell * 0.55
		_draw_die(at - Vector2(0, bounce), face, (1.0 - k) * (1.0 - k) * TAU * 1.6, 1.0)
	else:
		var bob := sin(_time * 3.4) * cell * 0.05 if waiting else 0.0
		_draw_die(at - Vector2(0, maxf(bob, 0.0)), _die_value, 0.0, 1.0)


## A player's name on their pad, shrunk to fit: white on the bright pad of the player
## to move, dark on the others.
func _draw_name(box: Rect2, text: String, colour: int, here: bool) -> void:
	var font := Ui.font("display")
	var size := int(cell * 0.46)
	while size > 10 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > box.size.x:
		size -= 1
	var at := Vector2(box.position.x, box.get_center().y + size * 0.36)
	if here:
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(2, int(cell * 0.06)), TONES[colour][1])
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)
	else:
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, 0.75))


## The die: a cream cube with rounded corners and dark pips, turned by `angle`.
func _draw_die(c: Vector2, face: int, angle: float, alpha: float) -> void:
	var s := cell * DIE_SIZE
	draw_set_transform(c, angle, Vector2.ONE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(DIE_FACE, alpha)
	sb.set_corner_radius_all(int(s * 0.2))
	sb.border_color = Color(DIE_EDGE, alpha)
	sb.border_width_bottom = int(maxf(2.0, s * 0.08))
	sb.border_width_right = int(maxf(1.0, s * 0.04))
	sb.border_width_left = int(maxf(1.0, s * 0.02))
	sb.border_width_top = int(maxf(1.0, s * 0.02))
	sb.shadow_color = Color(0, 0, 0, 0.22 * alpha)
	sb.shadow_size = int(s * 0.08)
	sb.shadow_offset = Vector2(0, s * 0.06)
	sb.anti_aliasing = true
	draw_style_box(sb, Rect2(-Vector2(s, s) * 0.5, Vector2(s, s)))
	var q := s * 0.25
	var pips := {
		1: [Vector2.ZERO],
		2: [Vector2(-q, -q), Vector2(q, q)],
		3: [Vector2(-q, -q), Vector2.ZERO, Vector2(q, q)],
		4: [Vector2(-q, -q), Vector2(q, -q), Vector2(-q, q), Vector2(q, q)],
		5: [Vector2(-q, -q), Vector2(q, -q), Vector2.ZERO, Vector2(-q, q), Vector2(q, q)],
		6: [Vector2(-q, -q), Vector2(q, -q), Vector2(-q, 0), Vector2(q, 0), Vector2(-q, q), Vector2(q, q)],
	}
	for p: Vector2 in pips.get(clampi(face, 1, 6), []):
		Round.disc(self, p, s * (0.11 if face == 1 else 0.085), Color(PIP if face != 1 else TONES[0][1], alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _grain(a: Vector2, b: Vector2, seed_k: int) -> void:
	var pts := PackedVector2Array()
	var steps := 24
	var across := (b - a).orthogonal().normalized()
	for i in steps + 1:
		var t := float(i) / steps
		pts.append(a.lerp(b, t) + across * sin(t * 9.0 + seed_k * 1.7) * cell * 0.025)
	draw_polyline(pts, Color(GRAIN, 0.3), maxf(1.0, cell * 0.016), true)


## Grass tufts and daisies scattered on the meadow around the board and pads.
func _draw_meadow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var spots := int(_area.x * _area.y / (cell * cell) * 0.4)
	var keep_out := frame.grow(cell * 0.3)
	var pads := []
	for colour in L.COLOURS:
		if state.seats[colour]:
			pads.append(Rect2(pad_pos(colour) - pad_size() * 0.5, pad_size()).grow(cell * 0.3))
	for i in spots:
		var p := Vector2(rng.randf() * _area.x, rng.randf() * _area.y)
		var daisy := rng.randf() < 0.22
		var h := cell * rng.randf_range(0.2, 0.28)
		if keep_out.has_point(p) or pads.any(func(r: Rect2) -> bool: return r.has_point(p)):
			continue
		if daisy:
			_daisy(p, cell * 0.1)
		else:
			_tuft(p, h)


func _tuft(base: Vector2, h: float) -> void:
	var pts := PackedVector2Array()
	for k in 7:
		var up := (h if k % 2 == 1 else 0.0) + (h * 0.3 if k == 3 else 0.0)
		pts.append(base + Vector2((k - 3) * h * 0.25, -up))
	draw_polyline(pts, GRASS, maxf(1.5, cell * 0.03), true)


func _daisy(c: Vector2, r: float) -> void:
	for k in 5:
		var a := TAU * k / 5.0
		Round.disc(self, c + Vector2(cos(a), sin(a)) * r, r * 0.75, FLOWER)
	Round.disc(self, c, r * 0.6, FLOWER_EYE)


func _ring(c: Vector2, r: float, color: Color, width: float) -> void:
	Round.arc(self, c, r, 0.0, TAU, 40, color, width)

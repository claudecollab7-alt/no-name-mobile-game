extends Node2D
## The Pachisi board (DISCUSSION.md section 42, D120–D124): an embroidered cloth cross on
## the meadow. Each arm is three columns of eight linen squares stitched in gold, its
## middle column tinted in its colour, with an arrow where its pieces set off and one just
## past the column's end showing the way round. The twelve castles carry an embroidered
## cross; the Charkoni in the middle is maroon with a gold rosette. The board turns so
## `bottom_colour`'s arm is at the bottom.
##
## Pieces waiting to come out sit in the Charkoni, each colour on the side of its own arm.
## Every playing colour has a pad in the corner of the cloth to the left of its arm (the
## bottom colour bottom left, then clockwise): its name, the team's sign in a Partners game
## (a sun for red and green, a moon for yellow and black), the six cowries on the pad of the
## player to move with the throw beside them, and its pieces once they are home. Tapping
## the pad asks to throw (`roll_tapped`); the screen chooses the throw (the shells stay
## outside the board and the rules) and calls roll_die(), which tumbles the shells and plays
## the throw. Pieces that can move glow, with a dot where each would land; tap one (or its
## dot) to move it; pass_move() declines the throw. A piece hops square by square, and any
## pieces it captures slide back to the Charkoni. The API follows the Ludo and Dayakattam
## boards, so the screens can follow theirs.

signal played(kind: String)  ## "roll", "pass", "again", "declined", "out", "step", "capture", "home", "nope", "end"
signal changed  ## The position on screen has settled.
signal before_move(state_before)  ## A human move is about to be played.
signal roll_tapped  ## The player to move tapped their pad: throw with roll_die().
signal rolled(result: String)  ## The shells settled and the throw was played: P.roll()'s result.
signal human_moved(token: int)  ## A piece the player moved by tapping.
signal human_passed  ## The player declined the throw (pass_move()).

const P := preload("res://games/pachisi/pachisi_rules.gd")
const Ludo := preload("res://games/ludo/board/ludo_board_view.gd")

## Per colour (red, yellow, green, black): [paint, dark, light].
const TONES := [
	[Color("#D6463A"), Color("#962B22"), Color("#F0857A")],
	[Color("#EBBB2C"), Color("#A07A0C"), Color("#F7DA78")],
	[Color("#3B9A52"), Color("#256937"), Color("#76C487")],
	[Color("#3A3431"), Color("#141110"), Color("#7A706A")],
]
const INK := Ludo.INK
const HINT := Ludo.HINT
const FOCUS := Ludo.FOCUS
const LINEN := Color("#F2E6CA")
const LINEN_DARK := Color("#E4D3AE")
const MAROON := Color("#7E2A2A")
const MAROON_DARK := Color("#5A1C1C")
const GOLD := Color("#C99A3A")
const GOLD_LIGHT := Color("#F2CF74")
const SHELL := Color("#F4EAD3")
const SHELL_BACK := Color("#E3CFA4")
const SHELL_EDGE := Color("#9C8156")
const SHELL_SPOT := Color("#B0855A")
const SLIT := Color("#5B3A22")

const N := 19
const MARGIN := 0.25  ## Room round the cross, in squares.
const PIECE_R := 0.36
const STEP_LEN := 0.11  ## Seconds a hop (shorter on long throws).
const MOVE_MOST := 1.8  ## The longest a move's hops take, in seconds.
const OUT_LEN := 0.3
const BACK_LEN := 0.5
const ROLL_LEN := 0.8
const PASS_HOLD := 0.75
const STACK := Ludo.STACK
const PAD := Vector2(7.2, 4.8)  ## A pad's size, in squares.
const WAIT := 0.62  ## Size of a piece waiting in the Charkoni.
const AT_HOME := 0.7  ## Size of a piece home, on its pad.

const BACK := ["bottom_colour", "cell", "frame", "_area", "compact"]  ## What _draw_back depends on.
const BACK_STATE := ["seats"]  ## The same, in the state.

var back_only := false  ## The copy that draws only the background, for BoardBack.
var state: P.State
var interactive := true
var show_hints := true
var reduce_motion := false
var bottom_colour := 0  ## The colour whose arm is at the bottom.
var only_tokens := PackedInt32Array()  ## When set, only these pieces may be moved (lessons).
var focus_points: Array = []  ## Board cells (Vector2i, unturned) ringed in orange.
var busy := false
var compact := false  ## Small previews: just the cross, no meadow or pads.
var names: Array = []
var cell := 50.0
var frame := Rect2()

var _area := Vector2.ZERO
var _time := 0.0
var _die_colour := 0
var _die_value := 3
var _shells := PackedByteArray([1, 1, 1, 0, 0, 0])  ## Which shells lie mouth up.
var _rolling := false
var _roll_t := 0.0
var _hold := -1.0
var _pending := ""
var _rng := RandomNumberGenerator.new()
var _anim_colour := -1
var _anim_token := -1
var _anim_points: Array = []
var _anim_ends: Array = []
var _anim_back: Array = []
var _anim_land := 0.0
var _anim_t := 0.0
var _anim_len := 0.0
var _anim_steps := 0
var _anim_home := false


func new_game(partners := true, seats := [true, true, true, true], first := 0) -> void:
	set_state(P.new_game(partners, seats, first))


func set_state(s: P.State) -> void:
	state = s
	busy = false
	_rolling = false
	_hold = -1.0
	_anim_colour = -1
	_die_colour = s.turn
	if s.dice > 0:
		_die_value = s.dice
		_shells = shells_for(s.dice)
	queue_redraw()
	changed.emit()


func layout(area: Vector2) -> void:
	_area = area
	var side := N + MARGIN * 2.0
	cell = minf(area.x, area.y) / (side + (0.0 if compact else 0.2))
	frame = Rect2((area - Vector2(side, side) * cell) / 2.0, Vector2(side, side) * cell)
	queue_redraw()


func unit() -> float:
	return cell


## How six shells could lie for a throw: which are mouth up (none for 25, one for 10, else
## as many as the throw). `pick` shuffles which ones.
static func shells_for(value: int, pick := 0) -> PackedByteArray:
	var up := 0 if value == 25 else (1 if value == 10 else clampi(value, 2, 6))
	var out := PackedByteArray([0, 0, 0, 0, 0, 0])
	var order := [0, 1, 2, 3, 4, 5]
	var rng := RandomNumberGenerator.new()
	rng.seed = pick
	for i in range(5, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = order[i]
		order[i] = order[j]
		order[j] = t
	for k in up:
		out[order[k]] = 1
	return out


# ---------- Geometry ----------

func turns() -> int:
	return posmod(-bottom_colour, 4)


func inner() -> Rect2:
	return frame.grow(-MARGIN * cell)


## A point on the screen from grid coordinates (squares from the turned board's top left).
func grid_pos(g: Vector2) -> Vector2:
	return inner().position + g * cell


func to_grid(p: Vector2) -> Vector2:
	return (p - inner().position) / cell


## Turns a grid point `k` quarter turns clockwise about the middle of the board.
static func rot_point(g: Vector2, k: int) -> Vector2:
	for i in posmod(k, 4):
		g = Vector2(N - g.y, g.x)
	return g


## The grid point at the middle of board cell `c` (unturned), after the board is turned.
func cell_grid(c: Vector2i) -> Vector2:
	return Vector2(P.rot(c, turns())) + Vector2(0.5, 0.5)


func cell_pos(c: Vector2i) -> Vector2:
	return grid_pos(cell_grid(c))


## Where piece `t` of `colour` waits in the Charkoni: a row on the side of its own arm.
func charkoni_grid(colour: int, t: int) -> Vector2:
	var red := Vector2(9.5 + (t - 1.5) * 0.4, 10.52)
	return rot_point(rot_point(red, colour), turns())


## The grid point of piece `t` of `colour` at `pos`: its square, its spot in the Charkoni,
## or its spot on its pad once home.
func token_grid(colour: int, t: int, pos: int) -> Vector2:
	if pos == P.CHARKONI:
		return charkoni_grid(colour, t)
	if pos == P.HOME:
		return to_grid(home_pos(colour, t))
	return cell_grid(P.cell(colour, pos))


func token_pos(colour: int, t: int, pos: int) -> Vector2:
	return grid_pos(token_grid(colour, t, pos))


## The pads sit in the corners of the cloth: the bottom colour bottom left, then clockwise.
func pad_rect(colour: int) -> Rect2:
	var i := posmod(colour - bottom_colour, 4)
	var corner: Vector2 = [Vector2(4, 15), Vector2(4, 4), Vector2(15, 4), Vector2(15, 15)][i]
	var c := grid_pos(corner)
	return Rect2(c - PAD * cell * 0.5, PAD * cell)


## Where the shells lie on a pad: across its middle.
func die_pos(colour: int) -> Vector2:
	var r := pad_rect(colour)
	return Vector2(r.get_center().x, r.position.y + cell * 2.3)


## Where piece `t` of `colour` rests on its pad once home: a row along the bottom.
func home_pos(colour: int, t: int) -> Vector2:
	var r := pad_rect(colour)
	return Vector2(r.position.x + cell * (1.0 + t * 0.95), r.end.y - cell * 0.85)


# ---------- Choosing ----------

func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or state == null:
		return
	var local := (make_input_local(event) as InputEventMouseButton).position
	if not frame.has_point(local):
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
	if state == null or P.is_over(state):
		return
	if state.phase == P.ROLL:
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


## A tap on the pad of the player to move.
func _on_die(at: Vector2) -> bool:
	if compact or state == null:
		return false
	return pad_rect(_die_colour).has_point(at)


func movable() -> PackedInt32Array:
	var out := PackedInt32Array()
	if state == null or state.phase != P.MOVE:
		return out
	for t in P.legal_moves(state):
		if only_tokens.is_empty() or only_tokens.has(t):
			out.append(t)
	return out


## The movable piece under a tap (on the piece, or on the dot where it would land), or -1.
## A piece you can see wins over a landing dot on the same square. Pieces waiting in the
## Charkoni all stand for the one the rules list.
func token_at(at: Vector2) -> int:
	if state == null:
		return -1
	var drawn := _placed()
	var can := movable()
	for on_token: bool in [true, false]:
		var best := -1
		var best_d := cell * 0.5
		for t in can:
			var spots := []
			if on_token:
				spots.append(_drawn_at(drawn, state.turn, t))
				if state.tokens[state.turn][t] == P.CHARKONI:
					for k in state.tokens_each:
						if state.tokens[state.turn][k] == P.CHARKONI:
							spots.append(_drawn_at(drawn, state.turn, k))
			else:
				spots.append(token_pos(state.turn, t, P.target(state, state.turn, t, state.dice)))
			for spot: Vector2 in spots:
				var d := at.distance_to(spot)
				if d < best_d:
					best_d = d
					best = t
		if best >= 0:
			return best
	return -1


# ---------- Playing ----------

## Tumbles the shells to `value`, then plays the throw. `rolled` follows once they settle.
func roll_die(value: int) -> void:
	if busy:
		skip()
	if state == null or state.phase != P.ROLL:
		return
	_die_value = value
	_shells = shells_for(value, _rng.randi())
	_die_colour = state.turn
	_rolling = true
	_roll_t = 0.0
	busy = true
	played.emit("roll")
	if reduce_motion:
		_settle_roll()


func play_token(t: int) -> void:
	if busy:
		skip()
	if state != null and state.phase == P.MOVE and P.legal_moves(state).has(t):
		_play(t)


## Declines the throw (the player to move would rather not move). A grace still throws again.
func pass_move() -> void:
	if busy:
		skip()
	if state == null or state.phase != P.MOVE:
		return
	before_move.emit(state)
	P.pass_throw(state)
	_die_colour = state.turn
	played.emit("declined")
	human_passed.emit()
	queue_redraw()
	changed.emit()


func skip() -> void:
	if _rolling:
		_settle_roll()
	if _hold >= 0.0:
		_end_hold()
	elif busy:
		_finish()


func _settle_roll() -> void:
	_rolling = false
	var result := P.roll(state, _die_value)
	if result == "pass" or result == "again":
		played.emit(result)
		_pending = result
		_hold = 0.0 if reduce_motion else PASS_HOLD
		if reduce_motion:
			_end_hold()
		return
	busy = false
	queue_redraw()
	rolled.emit(result)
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
	var r := P.move(state, t)
	var from: int = r["from"]
	var to: int = r["to"]
	_anim_colour = colour
	_anim_token = t
	_anim_points = [token_grid(colour, t, from)]
	_anim_ends = []
	var path := []
	for p in range(maxi(from + 1, 0), to + 1):
		path.append(p)
	var speed := 0.5 if reduce_motion else 1.0
	var hop := minf(STEP_LEN, MOVE_MOST / maxf(1.0, path.size())) * speed
	var time := 0.0
	for p: int in path:
		_anim_points.append(token_grid(colour, t, p))
		time += (OUT_LEN * speed if p == path[0] and from == P.CHARKONI else hop)
		_anim_ends.append(time)
	_anim_land = time
	_anim_back = []
	for cap: Array in r["captured"]:
		var c: int = cap[0]
		var k: int = cap[1]
		_anim_back.append([c, k, token_grid(c, k, before.tokens[c][k]), token_grid(c, k, P.CHARKONI)])
	_anim_len = time + (BACK_LEN * speed if not _anim_back.is_empty() else 0.0)
	_anim_home = bool(r["home"])
	_anim_t = 0.0
	_anim_steps = 0
	busy = true
	played.emit("out" if from == P.CHARKONI else "step")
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
	if P.is_over(state):
		played.emit("end")


func _pulsing() -> bool:
	if state == null or P.is_over(state):
		return false
	return not focus_points.is_empty() or (interactive and show_hints) or (interactive and state.phase == P.ROLL)


func refresh() -> void:
	queue_redraw()


# ---------- Where things are drawn ----------

## Every piece not moving: [colour, token] -> [screen point, size].
func _placed() -> Dictionary:
	var groups := {}
	var points := {}
	for c in P.COLOURS:
		if not state.seats[c]:
			continue
		for t in state.tokens_each:
			if _animating(c, t):
				continue
			var pos: int = state.tokens[c][t]
			if compact and pos == P.HOME:
				continue
			var g := token_grid(c, t, pos)
			if pos == P.CHARKONI or pos == P.HOME:
				var solo := Vector2i(roundi(g.x * 100.0), roundi(g.y * 100.0))
				groups[solo] = [[c, t, WAIT if pos == P.CHARKONI else AT_HOME]]
				points[solo] = g
				continue
			var key := Vector2i(roundi(g.x * 10.0), roundi(g.y * 10.0))
			if not groups.has(key):
				groups[key] = []
				points[key] = g
			groups[key].append([c, t, -1.0])
	var out := {}
	for key: Vector2i in groups:
		var members: Array = groups[key]
		var shape: Array = STACK[mini(members.size(), 4) - 1]
		for i in members.size():
			var m: Array = members[i]
			var size := float(shape[1]) if float(m[2]) < 0.0 else float(m[2])
			var off: Vector2 = shape[0][i % 4] if members.size() > 1 else Vector2.ZERO
			if members.size() > 4:
				off += Vector2(0, -0.08) * (i / 4)  # A second layer, a little higher.
			out[[m[0], m[1]]] = [grid_pos(points[key]) + off * cell, size]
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


func _anim_lift() -> float:
	var t0 := 0.0
	for i in _anim_ends.size():
		var t1: float = _anim_ends[i]
		if _anim_t <= t1:
			var k := clampf((_anim_t - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0)
			return sin(k * PI) * (0.3 if _anim_ends.size() == 1 else 0.18)
		t0 = t1
	return 0.0


# ---------- Drawing ----------

## The part that never moves, kept as a picture by BoardBack.
func _draw_back() -> void:
	if not compact:
		_draw_meadow()
	_draw_cloth()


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
	var hinting := show_hints and interactive and not busy and state.phase == P.MOVE
	var can := movable() if hinting else PackedInt32Array()
	if not compact:
		_draw_pads(pulse)
	var drawn := _placed()
	var order: Array = drawn.keys()
	order.sort_custom(func(a: Array, b: Array) -> bool: return drawn[a][0].y < drawn[b][0].y)
	var waiting_glow := false
	for t in can:
		waiting_glow = waiting_glow or state.tokens[state.turn][t] == P.CHARKONI
	for key: Array in order:
		var e: Array = drawn[key]
		var pos: int = state.tokens[key[0]][key[1]]
		var glow: bool = key[0] == state.turn and (can.has(key[1]) or (waiting_glow and pos == P.CHARKONI))
		if pos == P.CHARKONI:  # A linen seat, so every colour shows on the maroon.
			Round.disc(self, e[0] + Vector2(0, cell * 0.04), cell * PIECE_R * float(e[1]) * 1.12, Color(LINEN, 0.9))
		if glow:
			Round.arc(self, e[0] + Vector2(0, -cell * 0.05), cell * PIECE_R * float(e[1]) * (1.18 + 0.08 * pulse), 0.0, TAU, 40, Color(HINT, 0.45 + 0.45 * pulse), cell * 0.06)
		_draw_piece(e[0], key[0], float(e[1]))
	for t in can:
		var c := token_pos(state.turn, t, P.target(state, state.turn, t, state.dice))
		Round.disc(self, c, cell * (0.2 + 0.04 * pulse), Color(HINT, 0.25 + 0.14 * pulse))
		Round.disc(self, c, cell * 0.1, Color(HINT, 0.75 + 0.25 * pulse))
	if busy and _anim_colour >= 0:
		for b: Array in _anim_back:
			var k := clampf((_anim_t - _anim_land) / maxf(_anim_len - _anim_land, 0.001), 0.0, 1.0)
			var g: Vector2 = (b[2] as Vector2).lerp(b[3], k * k * (3.0 - 2.0 * k))
			_draw_piece(grid_pos(g), b[0], lerpf(1.0, WAIT, k), 1.0, sin(k * PI) * 0.12)
		_draw_piece(grid_pos(_anim_grid()), _anim_colour, 1.0, 1.0, _anim_lift())


## A beehive-shaped pawn: a round base, a dome and a knob on top.
func _draw_piece(c: Vector2, colour: int, size := 1.0, alpha := 1.0, lift := 0.0) -> void:
	var tones: Array = TONES[colour]
	var r := cell * PIECE_R * size
	Round.disc(self, c + Vector2(0, r * 0.2 + lift * cell * 0.4), r * (1.0 - lift * 0.5), Color(0, 0, 0, 0.3 * alpha))
	var base := c - Vector2(0, lift * cell) + Vector2(0, r * 0.25)
	draw_set_transform(base, 0.0, Vector2(1.0, 0.45))
	Round.disc(self, Vector2.ZERO, r, Color(tones[1], alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var dome := PackedVector2Array()
	for k in 17:
		var a := PI * k / 16.0
		dome.append(base + Vector2(cos(a) * r * 0.92, -sin(a) * r * 1.25))
	draw_colored_polygon(dome, Color(tones[0], alpha))
	draw_polyline(dome, Color(tones[1], alpha), maxf(1.0, r * 0.1), true)
	var top := base - Vector2(0, r * 1.25)
	Round.disc(self, top, r * 0.32, Color(tones[1], alpha))
	Round.disc(self, top - Vector2(0, r * 0.04), r * 0.27, Color(tones[0], alpha))
	Round.disc(self, top - Vector2(r * 0.09, r * 0.11), r * 0.09, Color(tones[2], alpha))
	draw_line(base + Vector2(-r * 0.45, -r * 0.35), base + Vector2(-r * 0.2, -r * 0.95), Color(tones[2], 0.75 * alpha), maxf(1.0, r * 0.13), true)
	Round.arc(self, base + Vector2(0, -r * 0.42), r * 0.62, PI * 0.15, PI * 0.85, 12, Color(1, 1, 1, 0.55 * alpha), maxf(1.0, r * 0.08))


## The cloth cross: a maroon hem, linen squares stitched in gold, each middle column tinted
## in its colour, the castles' embroidered crosses, and the Charkoni with its rosette.
func _draw_cloth() -> void:
	var hem := cell * 0.22
	var arms := [Rect2(grid_pos(Vector2(8, 0)), Vector2(3, N) * cell), Rect2(grid_pos(Vector2(0, 8)), Vector2(N, 3) * cell)]
	for r: Rect2 in arms:  # Shadow, then the hem.
		draw_rect(Rect2(r.position + Vector2(0, cell * 0.14), r.size).grow(hem), Color(0.15, 0.08, 0.03, 0.28))
	for r: Rect2 in arms:
		draw_rect(r.grow(hem), MAROON)
	for r: Rect2 in arms:
		draw_rect(r.grow(hem * 0.35), Color(GOLD, 0.85), false, maxf(1.0, cell * 0.035))
	var lw := maxf(1.0, cell * 0.035)
	for x in N:
		for y in N:
			var c := Vector2i(x, y)
			var in_arm := (x >= 8 and x <= 10) != (y >= 8 and y <= 10)
			if not in_arm:
				continue
			var r := Rect2(cell_pos(c) - Vector2(cell, cell) * 0.5, Vector2(cell, cell))
			draw_rect(r, LINEN if (x + y) % 2 == 0 else LINEN_DARK.lerp(LINEN, 0.55))
	for colour in P.COLOURS:  # The middle columns, each in its colour.
		for pos in range(0, P.TIP):
			var r := Rect2(cell_pos(P.cell(colour, pos)) - Vector2(cell, cell) * 0.5, Vector2(cell, cell))
			draw_rect(r, Color(TONES[colour][0], 0.22 if state.seats[colour] else 0.08))
	for x in N:
		for y in N:
			var in_arm := (x >= 8 and x <= 10) != (y >= 8 and y <= 10)
			if in_arm:
				var r := Rect2(cell_pos(Vector2i(x, y)) - Vector2(cell, cell) * 0.5, Vector2(cell, cell))
				draw_rect(r.grow(-cell * 0.05), Color(GOLD, 0.7), false, lw)
	for x in N:
		for y in N:
			if P.is_castle(Vector2i(x, y)):
				_draw_castle(cell_pos(Vector2i(x, y)))
	for colour in P.COLOURS:
		var tint := Color(TONES[colour][1], 0.85 if state.seats[colour] else 0.3)
		var a := cell_pos(P.cell(colour, 0))
		var b := cell_pos(P.cell(colour, 1))
		var d := (b - a).normalized()
		_arrow(a - d * cell * 0.22, a + d * cell * 0.26, tint, cell * 0.06)
		var on := cell_pos(P.cell(colour, P.TIP + 1))  # The way round, just past the column's end.
		var e := (cell_pos(P.cell(colour, P.TIP + 2)) - on).normalized()
		_arrow(on - e * cell * 0.22, on + e * cell * 0.26, tint, cell * 0.06)
	# The Charkoni.
	var mid := Rect2(grid_pos(Vector2(8, 8)), Vector2(3, 3) * cell)
	draw_rect(mid, MAROON)
	draw_rect(mid.grow(-cell * 0.08), Color(GOLD, 0.9), false, maxf(1.0, cell * 0.05))
	_draw_rosette(mid.get_center(), cell * 1.05)
	draw_rect(Rect2(grid_pos(Vector2(8, 0)), Vector2(3 * cell, cell * 0.05)), Color(0, 0, 0, 0.08))


## An embroidered castle: a cross in maroon thread inside a ring of stitches.
func _draw_castle(m: Vector2) -> void:
	var s := cell * 0.3
	var w := maxf(1.5, cell * 0.07)
	draw_line(m + Vector2(-s, -s), m + Vector2(s, s), Color(MAROON, 0.85), w, true)
	draw_line(m + Vector2(s, -s), m + Vector2(-s, s), Color(MAROON, 0.85), w, true)
	for k in 12:
		var a := TAU * k / 12.0
		Round.disc(self, m + Vector2(cos(a), sin(a)) * cell * 0.4, cell * 0.035, Color(MAROON, 0.6))
	Round.disc(self, m, cell * 0.08, GOLD)


## The Charkoni's rosette: eight gold petals round a gold eye.
func _draw_rosette(c: Vector2, r: float) -> void:
	for k in 8:
		var a := TAU * k / 8.0 + TAU / 16.0
		draw_set_transform(c + Vector2(cos(a), sin(a)) * r * 0.5, a, Vector2(1.0, 0.4))
		Round.disc(self, Vector2.ZERO, r * 0.45, Color(GOLD, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Round.arc(self, c, r * 0.95, 0.0, TAU, 48, Color(GOLD, 0.5), maxf(1.0, cell * 0.04))
	Round.disc(self, c, r * 0.2, Color(GOLD, 0.8))
	Round.disc(self, c, r * 0.09, Color(GOLD_LIGHT, 0.9))


func _arrow(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var d := (b - a).normalized()
	var side := d.orthogonal() * width * 1.8
	draw_line(a, b - d * width, color, width, true)
	draw_colored_polygon(PackedVector2Array([b, b - d * width * 2.4 + side, b - d * width * 2.4 - side]), color)


func _draw_pads(pulse: float) -> void:
	for colour in P.COLOURS:
		if not state.seats[colour]:
			continue
		var r := pad_rect(colour)
		var here := colour == _die_colour and not P.is_over(state)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(TONES[colour][0], 0.88 if here else 0.32)
		sb.set_corner_radius_all(int(cell * 0.6))
		sb.border_color = Color(TONES[colour][1], 0.9 if here else 0.3)
		sb.set_border_width_all(int(maxf(1.0, cell * 0.07)))
		sb.shadow_color = Color(0, 0, 0, 0.2 if here else 0.0)
		sb.shadow_size = int(cell * 0.14)
		sb.shadow_offset = Vector2(0, cell * 0.08)
		sb.anti_aliasing = true
		draw_style_box(sb, r)
		var top := r.position.y + cell * 0.8
		var x := r.position.x + cell * 0.55
		if state.partners:
			_draw_team(Vector2(x + cell * 0.25, top), P.team(colour), here)
			x += cell * 0.8
		if colour < names.size() and str(names[colour]) != "":
			_draw_name(Rect2(x, top - cell * 0.5, r.end.x - x - cell * 1.3, cell), str(names[colour]), colour, here)
		for t in state.tokens_each:  # Spots for the pieces home.
			Round.disc(self, home_pos(colour, t), cell * 0.3, Color(TONES[colour][1], 0.22))
		var place := state.places.find(colour)
		if P.is_over(state) and state.partners:
			if P.has_won(state, colour):
				_draw_medal(Vector2(r.end.x - cell * 0.9, r.end.y - cell * 0.85), "Won")
		elif place >= 0:
			_draw_medal(Vector2(r.end.x - cell * 0.9, r.end.y - cell * 0.85), ["1st", "2nd", "3rd", "4th"][mini(place, 3)])
	if P.is_over(state) or compact:
		return
	var at := die_pos(_die_colour)
	var waiting := not busy and state.phase == P.ROLL and interactive
	if waiting:
		var box := Rect2(at - Vector2(3.2, 0.85) * cell, Vector2(6.4, 1.7) * cell)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.set_corner_radius_all(int(cell * 0.6))
		sb.border_color = Color(HINT, 0.4 + 0.5 * pulse)
		sb.set_border_width_all(int(maxf(1.0, cell * 0.07)))
		draw_style_box(sb, box)
	if _rolling:
		var k := clampf(_roll_t / ROLL_LEN, 0.0, 1.0)
		var flip := int(_roll_t / 0.07)
		for i in 6:
			var up := ((flip + i * 3) % 2 == 0) if k < 0.85 else _shells[i] == 1
			var bounce := absf(sin(k * PI * 3.0 + i)) * (1.0 - k) * cell * 0.45
			var spin := (1.0 - k) * (1.0 - k) * (2.0 if i % 2 == 0 else -1.6) + _jitter(i)
			_draw_shell(_shell_pos(at, i) - Vector2(0, bounce), up, spin)
	else:
		var bob := maxf(sin(_time * 3.4), 0.0) * cell * 0.05 if waiting else 0.0
		for i in 6:
			_draw_shell(_shell_pos(at, i) - Vector2(0, bob), _shells[i] == 1, _jitter(i))
		if state.dice > 0:  # Once there's been a throw.
			_draw_badge(Vector2(pad_rect(_die_colour).end.x - cell * 0.75, pad_rect(_die_colour).position.y + cell * 0.8), _die_value)


func _shell_pos(at: Vector2, i: int) -> Vector2:
	return at + Vector2((i - 2.5) * cell * 1.0, (0.12 if i % 2 == 0 else -0.12) * cell)


func _jitter(i: int) -> float:
	return [0.25, -0.18, 0.1, -0.3, 0.2, -0.08][i]


## A cowrie shell: mouth up shows the toothed slit; mouth down its speckled back.
func _draw_shell(c: Vector2, up: bool, spin: float) -> void:
	var r := cell * 0.4
	draw_set_transform(c, spin, Vector2(0.78, 1.0))
	Round.disc(self, Vector2(0, r * 0.12), r, Color(0, 0, 0, 0.22))
	Round.disc(self, Vector2.ZERO, r, SHELL_EDGE)
	Round.disc(self, Vector2(0, -r * 0.04), r * 0.92, SHELL if up else SHELL_BACK)
	if up:
		draw_line(Vector2(0, -r * 0.72), Vector2(0, r * 0.72), SLIT, maxf(1.5, r * 0.16), true)
		for k in 5:
			var y := (k - 2) * r * 0.27
			draw_line(Vector2(-r * 0.22, y), Vector2(-r * 0.06, y), Color(SLIT, 0.75), maxf(1.0, r * 0.07), true)
			draw_line(Vector2(r * 0.06, y), Vector2(r * 0.22, y), Color(SLIT, 0.75), maxf(1.0, r * 0.07), true)
	else:
		for p: Vector2 in [Vector2(-0.3, -0.3), Vector2(0.25, -0.1), Vector2(-0.1, 0.3), Vector2(0.3, 0.42)]:
			Round.disc(self, p * r, r * 0.12, Color(SHELL_SPOT, 0.7))
		Round.arc(self, Vector2(-r * 0.2, -r * 0.25), r * 0.45, PI * 1.05, PI * 1.6, 10, Color(1, 1, 1, 0.6), maxf(1.0, r * 0.1))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A team's sign: a sun for red and green, a moon for yellow and black.
func _draw_team(c: Vector2, which: int, here: bool) -> void:
	var col := Color.WHITE if here else Color(INK, 0.7)
	var r := cell * 0.26
	if which == 0:
		Round.disc(self, c, r * 0.55, col)
		for k in 8:
			var a := TAU * k / 8.0
			draw_line(c + Vector2(cos(a), sin(a)) * r * 0.75, c + Vector2(cos(a), sin(a)) * r * 1.1, col, maxf(1.0, r * 0.16), true)
	else:  # A crescent opening to the right.
		var pts := PackedVector2Array()
		for k in 17:
			var a := -PI * 0.5 - PI * k / 16.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		for k in range(1, 16):
			var a := PI * k / 16.0
			pts.append(c + Vector2(-sin(a) * r * 0.3, cos(a) * r))
		draw_colored_polygon(pts, col)


## The throw, as a number in a small round badge.
func _draw_badge(c: Vector2, value: int) -> void:
	Round.disc(self, c, cell * 0.42, Color(1, 1, 1, 0.95))
	Round.arc(self, c, cell * 0.42, 0.0, TAU, 32, MAROON, maxf(1.0, cell * 0.05))
	_draw_text(c, str(value), cell * (0.46 if value < 10 else 0.4), INK)


func _draw_medal(c: Vector2, text: String) -> void:
	var medal: Color = Color("#F2C14E") if text in ["1st", "Won"] else (Color("#C9D0D6") if text == "2nd" else Color("#D08B4E"))
	Round.disc(self, c, cell * 0.55, medal)
	draw_circle(c, cell * 0.47, Color(1, 1, 1, 0.3), false, cell * 0.05, true)
	_draw_text(c, text, cell * 0.36, INK)


func _draw_name(box: Rect2, text: String, colour: int, here: bool) -> void:
	var font := Ui.font("display")
	var size := int(cell * 0.62)
	while size > 10 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > box.size.x:
		size -= 1
	var at := Vector2(box.position.x, box.get_center().y + size * 0.36)
	if here:
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(2, int(cell * 0.08)), TONES[colour][1])
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)
	else:
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, 0.75))


func _draw_text(c: Vector2, text: String, size: float, color: Color) -> void:
	var font := Ui.font("display")
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x
	draw_string(font, Vector2(c.x - w / 2.0, c.y + size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), color)


func _draw_meadow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var spots := int(_area.x * _area.y / (cell * cell) * 0.12)
	var keep_out := [Rect2(grid_pos(Vector2(8, 0)), Vector2(3, N) * cell).grow(cell * 0.5), Rect2(grid_pos(Vector2(0, 8)), Vector2(N, 3) * cell).grow(cell * 0.5)]
	for colour in P.COLOURS:
		if state.seats[colour]:
			keep_out.append(pad_rect(colour).grow(cell * 0.3))
	for i in spots:
		var p := Vector2(rng.randf() * _area.x, rng.randf() * _area.y)
		var daisy := rng.randf() < 0.22
		var h := cell * rng.randf_range(0.25, 0.35)
		if keep_out.any(func(r: Rect2) -> bool: return r.has_point(p)):
			continue
		if daisy:
			for k in 5:
				var a := TAU * k / 5.0
				Round.disc(self, p + Vector2(cos(a), sin(a)) * cell * 0.12, cell * 0.09, Ludo.FLOWER)
			Round.disc(self, p, cell * 0.07, Ludo.FLOWER_EYE)
		else:
			var pts := PackedVector2Array()
			for k in 7:
				var up := (h if k % 2 == 1 else 0.0) + (h * 0.3 if k == 3 else 0.0)
				pts.append(p + Vector2((k - 3) * h * 0.25, -up))
			draw_polyline(pts, Ludo.GRASS, maxf(1.5, cell * 0.04), true)

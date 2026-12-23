extends Node2D
## The Dayakattam board (DISCUSSION.md section 36, D96–D100): the same wooden board in the
## meadow as Ludo, a 7 by 7 grid whose rings go a shade deeper towards the centre. Each
## colour's start square (the middle of its side) is painted in its colour with an arrow
## the way its tokens set off; the eight safe squares carry crosses; a small arrow in each
## colour marks where its tokens turn in; the centre is gold with a rosette. The board turns
## so `bottom_colour` starts at the bottom.
##
## Each playing colour has a pad above or below the board (the bottom colour bottom left,
## then clockwise): the two brass stick dice sit on the pad of the player to move, with the
## throw beside them, and tokens not yet on the board wait at the pad's other end. Tapping
## the sticks asks to throw (`roll_tapped`); the screen chooses the throw (the dice stay
## outside the board and the rules) and calls roll_die(), which tumbles the sticks and plays
## the throw. Tokens that can move glow, with a dot where each would land; tap one (or its
## dot) to move it. It hops square by square (round the outside again while its player has
## no capture yet), and any token it captures slides back to its pad. The API follows the
## Ludo board, so the screens can follow Ludo's.

signal played(kind: String)  ## "roll", "pass", "again", "out", "step", "capture", "home", "nope", "end"
signal changed  ## The position on screen has settled.
signal before_move(state_before)  ## A human move is about to be played.
signal roll_tapped  ## The player to move tapped the sticks: throw them with roll_die().
signal rolled(result: String)  ## The sticks settled and the throw was played: D.roll()'s result.
signal human_moved(token: int)  ## A token the player moved by tapping.

const D := preload("res://games/dayakattam/dayakattam_rules.gd")
const Ludo := preload("res://games/ludo/board/ludo_board_view.gd")

const TONES := Ludo.TONES
const INK := Ludo.INK
const HINT := Ludo.HINT
const FOCUS := Ludo.FOCUS
const RINGS := [Color("#F3E7CB"), Color("#EBDAB4"), Color("#E2CB9C")]  ## Outer, middle, inner.
const CENTRE := Color("#F2C14E")
const CENTRE_DARK := Color("#B8862A")
const CROSS := Color("#8A5A2B")
const BRASS := Color("#D4A93A")
const BRASS_DARK := Color("#8A6A1F")
const BRASS_LIGHT := Color("#F2D57A")

const N := 7
const MARGIN := 0.3  ## Wooden border, in squares.
const DIE_ROOM := 2.0  ## Room for the pads, in pad units.
const TOKEN_R := 0.33
const STEP_LEN := 0.13
const OUT_LEN := 0.3
const BACK_LEN := 0.45
const ROLL_LEN := 0.75
const PASS_HOLD := 0.75
const STACK := Ludo.STACK
const LUDO_SIDE := Ludo.N + Ludo.MARGIN * 2.0

const BACK := ["bottom_colour", "cell", "frame", "_area", "compact"]  ## What _draw_back depends on.
const BACK_STATE := ["seats"]  ## The same, in the state.

var back_only := false  ## The copy that draws only the background, for BoardBack.
var state: D.State
var interactive := true
var show_hints := true
var reduce_motion := false
var bottom_colour := 0  ## The colour whose start is at the bottom.
var only_tokens := PackedInt32Array()  ## When set, only these tokens may be moved (lessons).
var focus_points: Array = []  ## Board cells (Vector2i, unturned) ringed in orange.
var busy := false
var compact := false  ## Small previews: just the board, no meadow or pads.
var names: Array = []
var cell := 60.0
var frame := Rect2()

var _area := Vector2.ZERO
var _time := 0.0
var _die_colour := 0
var _die_value := 3
var _sticks := Vector2i(1, 2)  ## The faces the two sticks show (0 blank .. 3).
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


func new_game(seats := [true, true, true, true], first := 0) -> void:
	set_state(D.new_game(seats, first))


func set_state(s: D.State) -> void:
	state = s
	busy = false
	_rolling = false
	_hold = -1.0
	_anim_colour = -1
	_die_colour = s.turn
	if s.dice > 0:
		_die_value = s.dice
		_sticks = sticks_for(s.dice)
	queue_redraw()
	changed.emit()


func layout(area: Vector2) -> void:
	_area = area
	var side := N + MARGIN * 2.0
	var k := side / LUDO_SIDE
	var room := 0.0 if compact else DIE_ROOM * 2.0 * k
	cell = minf(area.x / (side + (0.1 if compact else 0.4)), area.y / (side + room + (0.1 if compact else 0.4)))
	frame = Rect2((area - Vector2(side, side) * cell) / 2.0, Vector2(side, side) * cell)
	queue_redraw()


## Pads, sticks and waiting tokens are drawn at Ludo's square size for a board this wide.
func unit() -> float:
	return frame.size.x / LUDO_SIDE


## The faces two sticks could show for a throw: two blanks for 12, else a pair adding up.
static func sticks_for(value: int, pick := 0) -> Vector2i:
	if value == 12:
		return Vector2i(0, 0)
	var pairs := []
	for a in 4:
		var b := value - a
		if b >= 0 and b <= 3:
			pairs.append(Vector2i(a, b))
	return pairs[posmod(pick, pairs.size())] if not pairs.is_empty() else Vector2i(1, 2)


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


## The grid point at the middle of board cell `c` (unturned), after the board is turned.
func cell_grid(c: Vector2i) -> Vector2:
	return Vector2(D.rot(c, turns())) + Vector2(0.5, 0.5)


func cell_pos(c: Vector2i) -> Vector2:
	return grid_pos(cell_grid(c))


## The grid point of token `t` of `colour` at `pos`: its square, its pad spot while off the
## board, or its place in the centre once home.
func token_grid(colour: int, t: int, pos: int) -> Vector2:
	if pos == D.YARD:
		return to_grid(wait_pos(colour, t))
	if pos == D.HOME:
		var toward := (cell_grid(D.cell(colour, 0)) - Vector2(3.5, 3.5)).normalized()
		var side := toward.orthogonal()
		return Vector2(3.5, 3.5) + toward * 0.24 + side * (t - 1.5) * 0.16
	return cell_grid(D.cell(colour, pos))


func token_pos(colour: int, t: int, pos: int) -> Vector2:
	return grid_pos(token_grid(colour, t, pos))


## The pads: the bottom colour bottom left, then clockwise round the board.
func pad_pos(colour: int) -> Vector2:
	var i := posmod(colour - bottom_colour, 4)
	var left := i == 0 or i == 1
	var top := i == 1 or i == 2
	var x := frame.position.x + frame.size.x * (0.25 if left else 0.75)
	var y := frame.position.y - DIE_ROOM * unit() * 0.5 if top else frame.end.y + DIE_ROOM * unit() * 0.5
	return Vector2(x, y)


func pad_size() -> Vector2:
	return Vector2(7.0, 1.6) * unit()


## Where the sticks lie on a pad: its left end.
func die_pos(colour: int) -> Vector2:
	var size := pad_size()
	return pad_pos(colour) - Vector2(size.x * 0.5 - size.y * 0.55, 0)


## Where token `t` waits on its pad before it comes onto the board: the right end.
func wait_pos(colour: int, t: int) -> Vector2:
	var size := pad_size()
	var right := pad_pos(colour) + Vector2(size.x * 0.5 - size.y * 0.4, 0)
	return right - Vector2((3 - t) * unit() * 0.62, 0)


# ---------- Choosing ----------

func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or state == null:
		return
	var local := (make_input_local(event) as InputEventMouseButton).position
	if not frame.has_point(local) and not _on_die(local) and token_at(local) < 0:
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
	if state == null or D.is_over(state):
		return
	if state.phase == D.ROLL:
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


## A tap on the sticks, or anywhere on the pad they lie on.
func _on_die(at: Vector2) -> bool:
	if compact or state == null:
		return false
	var pad := Rect2(pad_pos(_die_colour) - pad_size() * 0.5, pad_size())
	return pad.has_point(at)


func movable() -> PackedInt32Array:
	var out := PackedInt32Array()
	if state == null or state.phase != D.MOVE:
		return out
	for t in D.legal_moves(state):
		if only_tokens.is_empty() or only_tokens.has(t):
			out.append(t)
	return out


## The movable token under a tap (on the token, or on the dot where it would land), or -1.
## A token you can see wins over a landing dot on the same square.
func token_at(at: Vector2) -> int:
	if state == null:
		return -1
	var drawn := _placed()
	for on_token: bool in [true, false]:
		var best := -1
		var best_d := cell * 0.45
		for t in movable():
			var spot := _drawn_at(drawn, state.turn, t) if on_token else token_pos(state.turn, t, D.target(state, state.turn, t, state.dice))
			var d := at.distance_to(spot)
			if d < best_d:
				best_d = d
				best = t
		if best >= 0:
			return best
	return -1


# ---------- Playing ----------

## Tumbles the sticks to `value`, then plays the throw. `rolled` follows once they settle.
func roll_die(value: int) -> void:
	if busy:
		skip()
	if state == null or state.phase != D.ROLL:
		return
	_die_value = value
	_sticks = sticks_for(value, _rng.randi())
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
	if state != null and state.phase == D.MOVE and D.legal_moves(state).has(t):
		_play(t)


func skip() -> void:
	if _rolling:
		_settle_roll()
	if _hold >= 0.0:
		_end_hold()
	elif busy:
		_finish()


func _settle_roll() -> void:
	_rolling = false
	var result := D.roll(state, _die_value)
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
	var circling: bool = not before.cut[colour]
	var r := D.move(state, t)
	var from: int = r["from"]
	_anim_colour = colour
	_anim_token = t
	_anim_points = [token_grid(colour, t, from)]
	_anim_ends = []
	var speed := 0.5 if reduce_motion else 1.0
	var time := 0.0
	if from == D.YARD:
		_anim_points.append(token_grid(colour, t, 0))
		time += OUT_LEN * speed
		_anim_ends.append(time)
	else:
		var p := from
		for k in before.dice:  # Square by square; round the outside again while circling.
			p = (p + 1) % D.OUTER if circling and p < D.OUTER else p + 1
			_anim_points.append(token_grid(colour, t, p))
			time += STEP_LEN * speed
			_anim_ends.append(time)
	_anim_land = time
	_anim_back = []
	for cap: Array in r["captured"]:
		var c: int = cap[0]
		var k: int = cap[1]
		_anim_back.append([c, k, token_grid(c, k, before.tokens[c][k]), token_grid(c, k, D.YARD)])
	_anim_len = time + (BACK_LEN * speed if not _anim_back.is_empty() else 0.0)
	_anim_home = bool(r["home"])
	_anim_t = 0.0
	_anim_steps = 0
	busy = true
	played.emit("out" if from == D.YARD else "step")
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
	if D.is_over(state):
		played.emit("end")


func _pulsing() -> bool:
	if state == null or D.is_over(state):
		return false
	return not focus_points.is_empty() or (interactive and show_hints) or (interactive and state.phase == D.ROLL)


func refresh() -> void:
	queue_redraw()


# ---------- Where things are drawn ----------

func _placed() -> Dictionary:
	var groups := {}
	var points := {}
	for c in D.COLOURS:
		if not state.seats[c]:
			continue
		for t in state.tokens_each:
			if _animating(c, t):
				continue
			var pos: int = state.tokens[c][t]
			if compact and pos == D.YARD:
				continue
			var g := token_grid(c, t, pos)
			if pos == D.YARD or pos == D.HOME:
				var solo := Vector2i(roundi(g.x * 100.0), roundi(g.y * 100.0))
				groups[solo] = [[c, t, 0.62 if pos == D.HOME else 0.0]]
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
			var size := float(shape[1])
			if float(m[2]) > 0.0:
				size = float(m[2])
			elif float(m[2]) == 0.0:
				size = 0.82 * unit() / cell  # Waiting on the pad: pad-sized.
			var off: Vector2 = shape[0][i % 4] if members.size() > 1 else Vector2.ZERO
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
			return sin(k * PI) * (0.3 if _anim_ends.size() == 1 else 0.2)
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
		draw_rect(Rect2(c - Vector2(cell, cell) * 0.5, Vector2(cell, cell)).grow(-cell * 0.04), Color(FOCUS, 0.55 + 0.45 * pulse), false, cell * 0.07)
	var hinting := show_hints and interactive and not busy and state.phase == D.MOVE
	var can := movable() if hinting else PackedInt32Array()
	if not compact:
		_draw_pads(pulse)
	var drawn := _placed()
	var order: Array = drawn.keys()
	order.sort_custom(func(a: Array, b: Array) -> bool: return drawn[a][0].y < drawn[b][0].y)
	for key: Array in order:
		var e: Array = drawn[key]
		var glow: bool = can.has(key[1]) and key[0] == state.turn
		if glow:
			Round.arc(self, e[0] + Vector2(0, -cell * 0.05), cell * TOKEN_R * float(e[1]) * (1.15 + 0.08 * pulse), 0.0, TAU, 40, Color(HINT, 0.45 + 0.45 * pulse), cell * 0.055)
		_draw_token(e[0], key[0], float(e[1]))
	for t in can:
		var c := token_pos(state.turn, t, D.target(state, state.turn, t, state.dice))
		Round.disc(self, c, cell * (0.18 + 0.04 * pulse), Color(HINT, 0.22 + 0.14 * pulse))
		Round.disc(self, c, cell * 0.09, Color(HINT, 0.7 + 0.3 * pulse))
	if busy and _anim_colour >= 0:
		for b: Array in _anim_back:
			var k := clampf((_anim_t - _anim_land) / maxf(_anim_len - _anim_land, 0.001), 0.0, 1.0)
			var g: Vector2 = (b[2] as Vector2).lerp(b[3], k * k * (3.0 - 2.0 * k))
			_draw_token(grid_pos(g), b[0], 1.0, 1.0, sin(k * PI) * 0.12)
		_draw_token(grid_pos(_anim_grid()), _anim_colour, 1.0, 1.0, _anim_lift())


func _draw_token(c: Vector2, colour: int, size := 1.0, alpha := 1.0, lift := 0.0) -> void:
	var tones: Array = TONES[colour]
	var r := cell * TOKEN_R * size
	Round.disc(self, c + Vector2(0, r * 0.18 + lift * cell * 0.4), r * (1.0 - lift * 0.5), Color(0, 0, 0, 0.28 * alpha))
	var top := c - Vector2(0, lift * cell)
	Round.disc(self, top + Vector2(0, r * 0.12), r, Color(tones[1], alpha))
	Round.disc(self, top, r * 0.97, Color(tones[0], alpha))
	Round.arc(self, top, r * 0.74, 0.0, TAU, 36, Color(1, 1, 1, 0.9 * alpha), r * 0.13)
	var head := top - Vector2(0, r * 0.22)
	Round.disc(self, head + Vector2(0, r * 0.1), r * 0.5, Color(tones[1], alpha))
	Round.disc(self, head, r * 0.48, Color(tones[0], alpha))
	Round.disc(self, head - Vector2(r * 0.16, r * 0.17), r * 0.15, Color(tones[2], alpha))
	Round.disc(self, head - Vector2(r * 0.19, r * 0.2), r * 0.07, Color(1, 1, 1, 0.75 * alpha))


func _draw_board() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Ludo.WOOD
	sb.set_corner_radius_all(int(cell * 0.3))
	sb.set_border_width_all(int(maxf(2.0, cell * 0.05)))
	sb.border_color = Ludo.WOOD_EDGE
	sb.shadow_color = Ludo.SHADOW
	sb.shadow_size = int(cell * 0.16)
	sb.shadow_offset = Vector2(0, cell * 0.11)
	sb.anti_aliasing = true
	draw_style_box(sb, frame)
	var shine := StyleBoxFlat.new()
	shine.bg_color = Color(0, 0, 0, 0)
	shine.set_corner_radius_all(int(cell * 0.25))
	shine.border_width_top = int(maxf(2.0, cell * 0.04))
	shine.border_color = Color(Ludo.WOOD_SHINE, 0.8)
	shine.anti_aliasing = true
	draw_style_box(shine, frame.grow(-cell * 0.06))
	draw_rect(inner().grow(cell * 0.04), Ludo.WOOD_EDGE)
	var lw := maxf(1.0, cell * 0.025)
	for y in N:
		for x in N:
			var c := Vector2i(x, y)
			var ring := mini(mini(x, y), mini(N - 1 - x, N - 1 - y))
			var r := Rect2(cell_pos(c) - Vector2(cell, cell) * 0.5, Vector2(cell, cell))
			draw_rect(r, CENTRE if ring == 3 else RINGS[ring])
			draw_rect(r, Color(Ludo.LINE, 0.8), false, lw)
	for colour in D.COLOURS:
		var start := D.cell(colour, 0)
		var r := Rect2(cell_pos(start) - Vector2(cell, cell) * 0.5, Vector2(cell, cell))
		draw_rect(r, Color(TONES[colour][0], 0.85 if state.seats[colour] else 0.35))
		draw_rect(r, Color(Ludo.LINE, 0.8), false, lw)
		var d := (cell_pos(D.cell(colour, 1)) - cell_pos(start)).normalized()
		_arrow(cell_pos(start) + d * cell * 0.18 - d.orthogonal() * cell * 0.28, cell_pos(start) + d * cell * 0.42 - d.orthogonal() * cell * 0.28, Color(1, 1, 1, 0.85), cell * 0.05)
		# Where its tokens turn in.
		var at := cell_pos(D.cell(colour, D.OUTER - 1))
		var into := cell_pos(D.cell(colour, D.OUTER))
		var e := (into - at).normalized()
		_arrow(at + e * cell * 0.12, at + e * cell * 0.38, Color(TONES[colour][0], 0.9 if state.seats[colour] else 0.35), cell * 0.06)
	for c: Vector2i in D.SAFE:
		var m := cell_pos(c)
		var s := cell * 0.34
		var w := maxf(1.5, cell * 0.045)
		var col := Color(CROSS, 0.55) if c not in [D.cell(0, 0), D.cell(1, 0), D.cell(2, 0), D.cell(3, 0)] else Color(1, 1, 1, 0.7)
		draw_line(m + Vector2(-s, -s), m + Vector2(s, s), col, w, true)
		draw_line(m + Vector2(s, -s), m + Vector2(-s, s), col, w, true)
	_draw_rosette(cell_pos(Vector2i(3, 3)), cell * 0.38)
	draw_rect(Rect2(inner().position, Vector2(inner().size.x, cell * 0.05)), Color(0, 0, 0, 0.1))


## The centre: an eight-petal rosette.
func _draw_rosette(c: Vector2, r: float) -> void:
	for k in 8:
		var a := TAU * k / 8.0
		draw_set_transform(c + Vector2(cos(a), sin(a)) * r * 0.5, a, Vector2(1.0, 0.45))
		Round.disc(self, Vector2.ZERO, r * 0.5, Color(CENTRE_DARK, 0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Round.disc(self, c, r * 0.28, Color(CENTRE_DARK, 0.8))
	Round.disc(self, c, r * 0.14, Color(1, 1, 1, 0.6))


func _arrow(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var d := (b - a).normalized()
	var side := d.orthogonal() * width * 1.8
	draw_line(a, b - d * width, color, width, true)
	draw_colored_polygon(PackedVector2Array([b, b - d * width * 2.4 + side, b - d * width * 2.4 - side]), color)


func _draw_pads(pulse: float) -> void:
	var u := unit()
	for colour in D.COLOURS:
		if not state.seats[colour]:
			continue
		var c := pad_pos(colour)
		var here := colour == _die_colour and not D.is_over(state)
		var w := pad_size().x
		var h := pad_size().y
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(TONES[colour][0], 0.9 if here else 0.35)
		sb.set_corner_radius_all(int(h * 0.5))
		sb.border_color = Color(TONES[colour][1], 0.9 if here else 0.3)
		sb.set_border_width_all(int(maxf(1.0, u * 0.05)))
		sb.shadow_color = Color(0, 0, 0, 0.18 if here else 0.0)
		sb.shadow_size = int(u * 0.1)
		sb.shadow_offset = Vector2(0, u * 0.06)
		sb.anti_aliasing = true
		draw_style_box(sb, Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)))
		var place := state.places.find(colour)
		if place >= 0:
			_draw_medal(die_pos(colour), place)
		if colour < names.size() and str(names[colour]) != "":
			_draw_name(Rect2(c.x - w * 0.5 + h * 1.15, c.y - h * 0.5, w - h * 1.15 - u * 3.05, h), str(names[colour]), colour, here)
		for t in D.TOKENS:  # Empty spots for tokens not yet on the board.
			Round.disc(self, wait_pos(colour, t), u * 0.26, Color(TONES[colour][1], 0.25))
	if D.is_over(state):
		return
	var at := die_pos(_die_colour)
	var waiting := not busy and state.phase == D.ROLL and interactive
	if waiting:
		Round.arc(self, at, u * (0.9 + 0.05 * pulse), 0.0, TAU, 40, Color(HINT, 0.4 + 0.5 * pulse), u * 0.07)
	if _rolling:
		var k := clampf(_roll_t / ROLL_LEN, 0.0, 1.0)
		var flip := int(_roll_t / 0.08)
		var faces := Vector2i(flip % 4, (flip * 3 + 1) % 4) if k < 0.85 else _sticks
		var bounce := absf(sin(k * PI * 3.0)) * (1.0 - k) * u * 0.5
		_draw_sticks(at - Vector2(0, bounce), faces, (1.0 - k) * (1.0 - k) * 1.4)
	else:
		var bob := sin(_time * 3.4) * u * 0.05 if waiting else 0.0
		_draw_sticks(at - Vector2(0, maxf(bob, 0.0)), _sticks, 0.0)
		if state.dice > 0:  # Once there's been a throw.
			_draw_badge(at + Vector2(u * 0.5, -u * 0.64), _die_value)


## Two brass sticks side by side, each showing a face: dots for 1 to 3, a groove for blank.
func _draw_sticks(c: Vector2, faces: Vector2i, spin: float) -> void:
	var u := unit()
	var size := Vector2(u * 0.34, u * 1.25)
	for i in 2:
		var face := faces.x if i == 0 else faces.y
		var at := c + Vector2((i - 0.5) * u * 0.46, 0)
		draw_set_transform(at, spin * (1.0 if i == 0 else -0.8), Vector2.ONE)
		var sb := StyleBoxFlat.new()
		sb.bg_color = BRASS
		sb.set_corner_radius_all(int(size.x * 0.35))
		sb.border_color = BRASS_DARK
		sb.border_width_bottom = int(maxf(2.0, u * 0.06))
		sb.border_width_right = int(maxf(1.0, u * 0.03))
		sb.border_width_left = int(maxf(1.0, u * 0.02))
		sb.border_width_top = int(maxf(1.0, u * 0.02))
		sb.shadow_color = Color(0, 0, 0, 0.22)
		sb.shadow_size = int(u * 0.06)
		sb.shadow_offset = Vector2(0, u * 0.05)
		sb.anti_aliasing = true
		draw_style_box(sb, Rect2(-size * 0.5, size))
		draw_line(Vector2(-size.x * 0.28, -size.y * 0.42), Vector2(-size.x * 0.28, size.y * 0.38), Color(BRASS_LIGHT, 0.7), maxf(1.0, u * 0.03), true)
		if face == 0:
			draw_line(Vector2(0, -size.y * 0.3), Vector2(0, size.y * 0.3), Color(BRASS_DARK, 0.8), maxf(1.0, u * 0.04), true)
		else:
			for k in face:
				var y := (k - (face - 1) * 0.5) * size.y * 0.28
				Round.disc(self, Vector2(0, y), size.x * 0.2, Ludo.PIP)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The throw, as a number in a small round badge (two blanks make 12).
func _draw_badge(c: Vector2, value: int) -> void:
	var u := unit()
	Round.disc(self, c, u * 0.3, Color(1, 1, 1, 0.95))
	Round.arc(self, c, u * 0.3, 0.0, TAU, 32, BRASS_DARK, maxf(1.0, u * 0.04))
	_draw_text(c, str(value), u * 0.34, INK)


func _draw_medal(c: Vector2, place: int) -> void:
	var u := unit()
	var medal: Color = [Color("#F2C14E"), Color("#C9D0D6"), Color("#D08B4E"), Color("#B9A58A")][mini(place, 3)]
	Round.disc(self, c, u * 0.62, medal)
	draw_circle(c, u * 0.53, Color(1, 1, 1, 0.3), false, u * 0.05, true)
	_draw_text(c, ["1st", "2nd", "3rd", "4th"][mini(place, 3)], u * 0.42, INK)


func _draw_name(box: Rect2, text: String, colour: int, here: bool) -> void:
	var font := Ui.font("display")
	var size := int(unit() * 0.46)
	while size > 10 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > box.size.x:
		size -= 1
	var at := Vector2(box.position.x, box.get_center().y + size * 0.36)
	if here:
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(2, int(unit() * 0.06)), TONES[colour][1])
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)
	else:
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, 0.75))


func _draw_text(c: Vector2, text: String, size: float, color: Color) -> void:
	var font := Ui.font("display")
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x
	draw_string(font, Vector2(c.x - w / 2.0, c.y + size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), color)


func _draw_meadow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var spots := int(_area.x * _area.y / (cell * cell) * 0.5)
	var keep_out := frame.grow(cell * 0.25)
	var pads := []
	for colour in D.COLOURS:
		if state.seats[colour]:
			pads.append(Rect2(pad_pos(colour) - pad_size() * 0.5, pad_size()).grow(unit() * 0.3))
	var u := unit()
	for i in spots:
		var p := Vector2(rng.randf() * _area.x, rng.randf() * _area.y)
		var daisy := rng.randf() < 0.22
		var h := u * rng.randf_range(0.2, 0.28)
		if keep_out.has_point(p) or pads.any(func(r: Rect2) -> bool: return r.has_point(p)):
			continue
		if daisy:
			for k in 5:
				var a := TAU * k / 5.0
				Round.disc(self, p + Vector2(cos(a), sin(a)) * u * 0.1, u * 0.075, Ludo.FLOWER)
			Round.disc(self, p, u * 0.06, Ludo.FLOWER_EYE)
		else:
			var pts := PackedVector2Array()
			for k in 7:
				var up := (h if k % 2 == 1 else 0.0) + (h * 0.3 if k == 3 else 0.0)
				pts.append(p + Vector2((k - 3) * h * 0.25, -up))
			draw_polyline(pts, Ludo.GRASS, maxf(1.5, u * 0.03), true)

extends Node2D
## The Snakes and Ladders board (DISCUSSION.md section 35, D91–D95), for the classic board
## and Paramapadham: the same wooden board in the meadow, pawns, pads and tumbling die as
## Ludo, painted with numbered squares winding back and forth from the bottom left. Ladders
## are wooden, snakes curl down the board, and the last square is gold (a star on the
## classic board; a lotus for Vaikuntha on Paramapadham, whose ladders and snakes carry
## their virtue and vice names).
##
## Each playing colour has a pad beside a corner of the board; the die sits on the pad of
## the player to move, and a token not yet on the board waits at the pad's other end.
## Tapping the die asks to roll (`roll_tapped`): the screen chooses the number (dice stay
## outside the board and the rules) and calls roll_die(), which tumbles the die and plays
## the whole move: hop square by square (to the end and back on a bounce), then climb a
## ladder or slide down a snake. `rolled` follows with what happened. There's nothing to
## choose, so the only tap is the die. Tapping while something plays out skips to its end.

signal played(kind: String)  ## "roll", "step", "ladder", "snake", "finish", "wait", "three", "end", "nope"
signal changed  ## The position on screen has settled.
signal roll_tapped  ## The player to move tapped the die: roll it with roll_die().
signal rolled(result: Dictionary)  ## S.roll()'s result, once the move has played out (just before `changed`).

const S := preload("res://games/snakes/snakes_rules.gd")
const Ludo := preload("res://games/ludo/board/ludo_board_view.gd")

const TONES := Ludo.TONES
const INK := Ludo.INK
const HINT := Ludo.HINT
## Square colours per board, alternating.
const SQUARES := {
	"classic": [Color("#F3E7CB"), Color("#E6D2A6")],
	"paramapadham": [Color("#F8ECD2"), Color("#F0CF96")],
}
const GOAL := Color("#F2C14E")
const GOAL_DARK := Color("#B8862A")
const LADDER := Color("#C98B4A")
const LADDER_DARK := Color("#8A5A2B")
## Snake colours: [body, dark, belly].
const SNAKE_TONES := [
	[Color("#5E9E3A"), Color("#3D6B24"), Color("#C9E08A")],
	[Color("#8A5BB0"), Color("#5C3A7A"), Color("#D9C2EC")],
	[Color("#E07B39"), Color("#A44F1C"), Color("#F7C79B")],
	[Color("#2E9C95"), Color("#1E6B66"), Color("#A6E0DA")],
	[Color("#B8483F"), Color("#7E2A24"), Color("#F0A79E")],
]
const VIRTUE := Color("#3E7D3A")
const VICE := Color("#A53A2E")

const MARGIN := 0.34  ## Wooden border, in squares.
const DIE_ROOM := 2.0  ## Room for the pads above and below the board, in squares.
const TOKEN_R := 0.34
const DIE_SIZE := 1.15
const STEP_LEN := 0.12  ## Seconds per square hopped.
const CLIMB_LEN := 0.55  ## Seconds to climb a ladder.
const SLIDE_LEN := 0.85  ## Seconds to slide down a snake.
const ROLL_LEN := 0.7  ## Seconds the die tumbles.
const HOLD := 0.75  ## Seconds a roll that doesn't move stays on view.
const STACK := Ludo.STACK
const LUDO_SIDE := Ludo.N + Ludo.MARGIN * 2.0  ## Ludo's board width in its squares.

const BACK := ["names", "cell", "frame", "_area", "compact"]  ## What _draw_back depends on.
const BACK_STATE := ["seats", "board"]  ## The same, in the state.

var back_only := false  ## The copy that draws only the background, for BoardBack.
var state: S.State
var interactive := true  ## The player to move is a person on this device.
var reduce_motion := false
var compact := false  ## Small previews: just the board, no meadow, pads or die.
var names: Array = []  ## Per colour, the name written on its pad, or [].
var busy := false  ## The die is tumbling, a roll is being shown, or a move plays out.
var cell := 60.0  ## Width of one square in pixels; everything is sized from it.
var frame := Rect2()  ## The board, border included.

var _area := Vector2.ZERO
var _time := 0.0
var _die_colour := 0
var _die_value := 6
var _rolling := false
var _roll_t := 0.0
var _hold := -1.0
var _result := {}
var _anim_colour := -1
var _anim_points: Array = []  ## Grid points along the way (see grid_point()).
var _anim_ends: Array = []  ## Per segment: the time it ends.
var _anim_hops: Array = []  ## Per segment: true for a hop (lifted), false for a glide.
var _anim_jump_at := -1  ## The segment where a climb or slide begins, or -1.
var _anim_t := 0.0
var _anim_steps := 0


func new_game(board := S.CLASSIC, seats := [true, true, true, true], first := 0) -> void:
	set_state(S.new_game(board, seats, first))


## Shows any position without animation.
func set_state(s: S.State) -> void:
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


func cols() -> int:
	return int(S.info(state.board if state != null else S.CLASSIC)["cols"])


func rows() -> int:
	return int(S.info(state.board if state != null else S.CLASSIC)["rows"])


func layout(area: Vector2) -> void:
	_area = area
	var w := cols() + MARGIN * 2.0
	var h := rows() + MARGIN * 2.0
	var k := w / LUDO_SIDE  # Pad units per square.
	var room := 0.0 if compact else DIE_ROOM * 2.0 * k
	cell = minf(area.x / (w + (0.1 if compact else 0.4)), area.y / (h + room + (0.1 if compact else 0.4)))
	frame = Rect2((area - Vector2(w, h) * cell) / 2.0, Vector2(w, h) * cell)
	queue_redraw()


## The size the pads, die and waiting tokens are drawn at: Ludo's square on a board of the
## same width, so they look the same in both games whatever this board's squares are.
func unit() -> float:
	return frame.size.x / LUDO_SIDE


# ---------- Geometry ----------

func inner() -> Rect2:
	return frame.grow(-MARGIN * cell)


## A point on the board in squares: x from the left edge, y up from the bottom edge.
func grid_pos(g: Vector2) -> Vector2:
	var r := inner()
	return Vector2(r.position.x + g.x * cell, r.end.y - g.y * cell)


func to_grid(p: Vector2) -> Vector2:
	var r := inner()
	return Vector2((p.x - r.position.x) / cell, (r.end.y - p.y) / cell)


## The middle of square `n`, in squares.
func grid_point(n: int) -> Vector2:
	var c := S.cell_of(state.board, n)
	return Vector2(c.x + 0.5, c.y + 0.5)


func square_pos(n: int) -> Vector2:
	return grid_pos(grid_point(n))


## Where a colour's token is drawn: its square, or its pad while off the board.
func token_pos(colour: int, at: int) -> Vector2:
	return wait_pos(colour) if at <= 0 else square_pos(at)


## The pads: Red bottom left, Green top left, Yellow top right, Blue bottom right.
func pad_pos(colour: int) -> Vector2:
	var left := colour == 0 or colour == 1
	var top := colour == 1 or colour == 2
	var x := frame.position.x + frame.size.x * (0.25 if left else 0.75)
	var y := frame.position.y - DIE_ROOM * unit() * 0.5 if top else frame.end.y + DIE_ROOM * unit() * 0.5
	return Vector2(x, y)


func pad_size() -> Vector2:
	return Vector2(5.4 if not names.is_empty() else 4.2, 1.6) * unit()


## The die's place on a pad: its left end.
func die_pos(colour: int) -> Vector2:
	var size := pad_size()
	return pad_pos(colour) - Vector2(size.x * 0.5 - size.y * 0.5, 0)


## Where a token waits on its pad before it is on the board: the pad's right end.
func wait_pos(colour: int) -> Vector2:
	var size := pad_size()
	return pad_pos(colour) + Vector2(size.x * 0.5 - size.y * 0.5, 0)


## A snake's body from head to tail, in squares: a gentle wave along the straight line,
## the same every time it's drawn.
func snake_points(head: int, tail: int) -> Array:
	var a := grid_point(head)
	var b := grid_point(tail)
	var d := b - a
	var n := Vector2(-d.y, d.x).normalized()
	var waves := maxf(1.0, roundf(d.length() / 2.2))
	var out := []
	for i in 29:
		var t := i / 28.0
		out.append(a + d * t + n * sin(t * waves * PI) * 0.34 * (1.0 - 0.35 * t))
	return out


# ---------- Tapping ----------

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
	if state == null or S.is_over(state):
		return
	if _on_die(at):
		roll_tapped.emit()
	else:
		played.emit("nope")


## A tap on the die, or anywhere on the pad it sits on.
func _on_die(at: Vector2) -> bool:
	if compact or state == null:
		return false
	var pad := Rect2(pad_pos(_die_colour) - pad_size() * 0.5, pad_size())
	return pad.has_point(at) or at.distance_to(die_pos(_die_colour)) < unit() * DIE_SIZE


# ---------- Playing ----------

## Tumbles the die to `value`, then plays the roll: the move, any climb or slide.
func roll_die(value: int) -> void:
	if busy:
		skip()
	if state == null or state.phase != S.ROLL:
		return
	_die_value = value
	_die_colour = state.turn
	_rolling = true
	_roll_t = 0.0
	busy = true
	played.emit("roll")
	if reduce_motion:
		_settle_roll()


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
	var colour := state.turn
	var before: int = state.pos[colour]
	_result = S.roll(state, _die_value)
	if _result["result"] != "move":
		played.emit(str(_result["result"]))
		_hold = 0.0
		if reduce_motion:
			_end_hold()
		return
	_start_move(colour, before)


func _end_hold() -> void:
	_hold = -1.0
	busy = false
	_die_colour = state.turn
	queue_redraw()
	rolled.emit(_result)
	changed.emit()


## The path of a move: hop square by square (to the end and back on a bounce), then climb
## or slide.
func _start_move(colour: int, from: int) -> void:
	var last := S.last_square(state)
	var reached: int = _result["reached"]
	var to: int = _result["to"]
	var speed := 0.5 if reduce_motion else 1.0
	_anim_colour = colour
	_anim_points = [to_grid(wait_pos(colour)) if from == 0 else grid_point(from)]
	_anim_ends = []
	_anim_hops = []
	var squares := []
	var far := mini(from + _die_value, last)
	for n in range(from + 1, far + 1):
		squares.append(n)
	for n in range(last - 1, reached - 1, -1):  # Bouncing back.
		if from + _die_value > last:
			squares.append(n)
	var time := 0.0
	for n: int in squares:
		_anim_points.append(grid_point(n))
		time += STEP_LEN * speed
		_anim_ends.append(time)
		_anim_hops.append(true)
	_anim_jump_at = -1
	if to != reached:
		_anim_jump_at = _anim_ends.size()
		if to > reached:
			_anim_points.append(grid_point(to))
			time += CLIMB_LEN * speed
			_anim_ends.append(time)
			_anim_hops.append(false)
		else:
			var body := snake_points(reached, to)
			for i in range(1, body.size()):
				_anim_points.append(body[i])
				time += SLIDE_LEN * speed / (body.size() - 1)
				_anim_ends.append(time)
				_anim_hops.append(false)
	_anim_t = 0.0
	_anim_steps = 0
	busy = true
	played.emit("step")
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _rolling:
		_roll_t += delta
		if _roll_t >= ROLL_LEN:
			_settle_roll()
	elif _hold >= 0.0:
		_hold += delta
		if _hold >= HOLD:
			_end_hold()
	elif busy and _anim_colour >= 0:
		_anim_t += delta
		while _anim_steps < _anim_ends.size() and _anim_t >= float(_anim_ends[_anim_steps]):
			_anim_steps += 1
			if _anim_steps < _anim_ends.size() and _anim_steps == _anim_jump_at:
				played.emit(str(_result["jump"]))
			elif _anim_steps < _anim_ends.size() and _anim_hops[_anim_steps]:
				played.emit("step")
		if _anim_ends.is_empty() or _anim_t >= float(_anim_ends[-1]):
			_finish()
	if busy or _pulsing():
		queue_redraw()


func _finish() -> void:
	busy = false
	_anim_colour = -1
	_die_colour = state.turn
	queue_redraw()
	if bool(_result.get("finished", false)):
		played.emit("finish")
	rolled.emit(_result)
	changed.emit()
	if S.is_over(state):
		played.emit("end")


func _pulsing() -> bool:
	return state != null and not S.is_over(state) and interactive and state.phase == S.ROLL


## Where the moving token is now, in squares, and how high it is lifted.
func _anim_now() -> Array:
	var prev := 0.0
	for i in _anim_ends.size():
		var end := float(_anim_ends[i])
		if _anim_t < end:
			var k := clampf((_anim_t - prev) / maxf(end - prev, 0.001), 0.0, 1.0)
			var a: Vector2 = _anim_points[i]
			var b: Vector2 = _anim_points[i + 1]
			if _anim_hops[i]:
				var e := k * k * (3.0 - 2.0 * k)
				return [a.lerp(b, e), sin(k * PI) * 0.28]
			return [a.lerp(b, k), 0.04]
		prev = end
	return [_anim_points[-1], 0.0]


# ---------- Drawing ----------

## The part that never moves, kept as a picture by BoardBack.
func _draw_back() -> void:
	if not compact:
		_draw_meadow()
	_draw_board()
	_draw_squares()
	_draw_jumps()


func _draw() -> void:
	if state == null or frame.size == Vector2.ZERO:
		return
	if back_only or not BoardBack.ready_for(self):
		_draw_back()
	if back_only:
		return
	_draw_tokens()
	if busy and _anim_colour >= 0:
		var now := _anim_now()
		_draw_token(grid_pos(now[0]), _anim_colour, 1.0, 1.0, float(now[1]))
	if not compact:
		_draw_pads(0.5 + 0.5 * sin(_time * 3.4))


func _draw_board() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Ludo.WOOD
	sb.set_corner_radius_all(int(cell * 0.4))
	sb.set_border_width_all(int(maxf(2.0, cell * 0.06)))
	sb.border_color = Ludo.WOOD_EDGE
	sb.shadow_color = Ludo.SHADOW
	sb.shadow_size = int(cell * 0.2)
	sb.shadow_offset = Vector2(0, cell * 0.14)
	sb.anti_aliasing = true
	draw_style_box(sb, frame)
	var shine := StyleBoxFlat.new()
	shine.bg_color = Color(0, 0, 0, 0)
	shine.set_corner_radius_all(int(cell * 0.32))
	shine.border_width_top = int(maxf(2.0, cell * 0.05))
	shine.border_color = Color(Ludo.WOOD_SHINE, 0.8)
	shine.anti_aliasing = true
	draw_style_box(shine, frame.grow(-cell * 0.08))
	draw_rect(inner().grow(cell * 0.05), Ludo.WOOD_EDGE)


func _draw_squares() -> void:
	var tones: Array = SQUARES.get(state.board, SQUARES[S.CLASSIC])
	var last := S.last_square(state)
	var lw := maxf(1.0, cell * 0.025)
	var font := Ui.font("display")
	var size := int(cell * 0.27)
	for n in range(1, last + 1):
		var c := S.cell_of(state.board, n)
		var r := Rect2(grid_pos(Vector2(c.x, c.y + 1)), Vector2(cell, cell))
		draw_rect(r, GOAL if n == last else tones[(c.x + c.y) % 2])
		draw_rect(r, Color(Ludo.LINE, 0.7), false, lw)
		if size >= 7 and n != last:
			draw_string(font, r.position + Vector2(cell * 0.08, size * 0.95), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, 0.45))
	var g := square_pos(last)
	if state.board == S.PARAMAPADHAM:
		_draw_lotus(g, cell * 0.36)
		if cell * 0.2 >= 7:
			_draw_text(g + Vector2(0, -cell * 0.33), "Vaikuntha", cell * 0.19, Color(INK, 0.8))
	else:
		_draw_star(g, cell * 0.36, GOAL_DARK)
	if size >= 7 and state.board != S.PARAMAPADHAM:
		draw_string(font, grid_pos(Vector2(S.cell_of(state.board, last)) + Vector2(0, 1)) + Vector2(cell * 0.08, size * 0.95), str(last), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, 0.6))
	draw_rect(Rect2(inner().position, Vector2(inner().size.x, cell * 0.07)), Color(0, 0, 0, 0.08))


## Ladders first, then snakes over them; Paramapadham's names last, on top.
func _draw_jumps() -> void:
	var jumps: Dictionary = S.info(state.board)["jumps"]
	var keys: Array = jumps.keys()
	keys.sort()
	for from: int in keys:
		if S.jump(state.board, from) > from:
			_draw_ladder(from, S.jump(state.board, from))
	var i := 0
	for from: int in keys:
		if S.jump(state.board, from) < from:
			_draw_snake(from, S.jump(state.board, from), SNAKE_TONES[i % SNAKE_TONES.size()])
			i += 1
	if cell * 0.24 >= 8.0:
		for from: int in keys:
			var label := S.jump_name(state.board, from)
			if label != "":
				_draw_label(square_pos(from) + Vector2(0, cell * 0.24), label, VIRTUE if S.jump(state.board, from) > from else VICE)


func _draw_ladder(from: int, to: int) -> void:
	var a := square_pos(from)
	var b := square_pos(to)
	var d := (b - a).normalized()
	var side := d.orthogonal() * cell * 0.2
	var w := maxf(2.0, cell * 0.075)
	var shadow := Vector2(cell * 0.05, cell * 0.07)
	for s: Vector2 in [side, -side]:
		draw_line(a + s + shadow, b + s + shadow, Color(0, 0, 0, 0.16), w, true)
	var length := a.distance_to(b)
	var gap := cell * 0.42
	var steps := maxi(1, int((length - cell * 0.3) / gap))
	for k in steps + 1:
		var p := a + d * (cell * 0.15 + (length - cell * 0.3) * k / steps)
		draw_line(p + side, p - side, LADDER_DARK, w * 0.85, true)
	for s: Vector2 in [side, -side]:
		draw_line(a + s, b + s, LADDER_DARK, w * 1.35, true)
		draw_line(a + s, b + s, LADDER, w, true)


## A snake: a tapering curving body with spots, its head at the square it starts on.
func _draw_snake(head: int, tail: int, tones: Array) -> void:
	var pts: Array = snake_points(head, tail)
	var screen := []
	for g: Vector2 in pts:
		screen.append(grid_pos(g))
	var n := screen.size()
	var width := func(i: int) -> float: return cell * (0.3 - 0.2 * float(i) / (n - 1))
	for i in n - 1:  # Shadow.
		draw_line(screen[i] + Vector2(cell * 0.05, cell * 0.07), screen[i + 1] + Vector2(cell * 0.05, cell * 0.07), Color(0, 0, 0, 0.14), width.call(i), true)
	for i in n - 1:
		draw_line(screen[i], screen[i + 1], tones[1], width.call(i) + cell * 0.05, true)
	for i in n:
		Round.disc(self, screen[i], (width.call(mini(i, n - 2)) + cell * 0.05) * 0.5, tones[1])
	for i in n - 1:
		draw_line(screen[i], screen[i + 1], tones[0], width.call(i), true)
	for i in n:
		Round.disc(self, screen[i], width.call(mini(i, n - 2)) * 0.5, tones[0])
	for i in range(2, n - 1, 3):  # Spots along the back.
		Round.disc(self, screen[i], width.call(i) * 0.22, Color(tones[2], 0.9))
	# The head, looking away from the body.
	var h: Vector2 = screen[0]
	var look := ((screen[0] as Vector2) - (screen[2] as Vector2)).normalized()
	var r := cell * 0.25
	draw_set_transform(h, look.angle(), Vector2(1.3, 1.0))
	Round.disc(self, Vector2.ZERO, r + cell * 0.03, tones[1])
	Round.disc(self, Vector2.ZERO, r, tones[0])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var tip := h + look * r * 1.3
	var fork := look.orthogonal() * cell * 0.06
	draw_line(tip, tip + look * cell * 0.14, Color("#D64545"), maxf(1.0, cell * 0.03), true)
	draw_line(tip + look * cell * 0.14, tip + look * cell * 0.2 + fork, Color("#D64545"), maxf(1.0, cell * 0.025), true)
	draw_line(tip + look * cell * 0.14, tip + look * cell * 0.2 - fork, Color("#D64545"), maxf(1.0, cell * 0.025), true)
	for s: float in [1.0, -1.0]:
		var e := h + look * r * 0.45 + look.orthogonal() * r * 0.45 * s
		Round.disc(self, e, r * 0.24, Color.WHITE)
		Round.disc(self, e + look * r * 0.06, r * 0.12, Color("#1E1A16"))


## Paramapadham: a virtue or vice name on a small pill.
func _draw_label(c: Vector2, text: String, color: Color) -> void:
	var font := Ui.font("display")
	var size := int(cell * 0.24)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var box := Rect2(c - Vector2(w * 0.5 + cell * 0.08, size * 0.62), Vector2(w + cell * 0.16, size * 1.24))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.88)
	sb.set_corner_radius_all(int(box.size.y * 0.5))
	sb.border_color = color
	sb.set_border_width_all(int(maxf(1.0, cell * 0.025)))
	sb.anti_aliasing = true
	draw_style_box(sb, box)
	draw_string(font, Vector2(c.x - w * 0.5, c.y + size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _draw_tokens() -> void:
	var on := {}  ## square -> colours there
	for c in S.COLOURS:
		if not state.seats[c] or c == _anim_colour:
			continue
		var at: int = state.pos[c]
		if at <= 0:
			continue  # Waiting on its pad (drawn with the pads).
		if not on.has(at):
			on[at] = []
		on[at].append(c)
	var squares: Array = on.keys()
	squares.sort_custom(func(a: int, b: int) -> bool: return square_pos(a).y < square_pos(b).y)
	for n: int in squares:
		var here: Array = on[n]
		var layout: Array = STACK[mini(here.size(), 4) - 1]
		for i in here.size():
			var off: Vector2 = layout[0][mini(i, 3)]
			_draw_token(square_pos(n) + off * cell, here[i], float(layout[1]))


## A token: the same pawn as Ludo's, seen from above. `lift` raises it off the board.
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


func _draw_pads(pulse: float) -> void:
	for colour in S.COLOURS:
		if not state.seats[colour]:
			continue
		var c := pad_pos(colour)
		var here := colour == _die_colour and not S.is_over(state)
		var w := pad_size().x
		var h := pad_size().y
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(TONES[colour][0], 0.9 if here else 0.35)
		sb.set_corner_radius_all(int(h * 0.5))
		sb.border_color = Color(TONES[colour][1], 0.9 if here else 0.3)
		sb.set_border_width_all(int(maxf(1.0, unit() * 0.05)))
		sb.shadow_color = Color(0, 0, 0, 0.18 if here else 0.0)
		sb.shadow_size = int(unit() * 0.1)
		sb.shadow_offset = Vector2(0, unit() * 0.06)
		sb.anti_aliasing = true
		draw_style_box(sb, Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)))
		var place := state.places.find(colour)
		if place >= 0:
			_draw_medal(die_pos(colour), place)
		if colour < names.size() and str(names[colour]) != "":
			_draw_name(Rect2(c.x - w * 0.5 + h * 1.15, c.y - h * 0.5, w - h * 2.3, h), str(names[colour]), colour, here)
		if state.pos[colour] <= 0 and colour != _anim_colour:
			_draw_token(wait_pos(colour), colour, 0.9 * unit() / cell)
	if S.is_over(state):
		return
	var at := die_pos(_die_colour)
	var waiting := not busy and state.phase == S.ROLL and interactive
	if waiting:
		Round.arc(self, at, unit() * DIE_SIZE * (0.78 + 0.05 * pulse), 0.0, TAU, 40, Color(HINT, 0.4 + 0.5 * pulse), unit() * 0.07)
	if _rolling:
		var k := clampf(_roll_t / ROLL_LEN, 0.0, 1.0)
		var face := 1 + int(_roll_t / 0.07 + _die_value) % 6 if k < 0.85 else _die_value
		var bounce := absf(sin(k * PI * 3.0)) * (1.0 - k) * unit() * 0.55
		_draw_die(at - Vector2(0, bounce), face, (1.0 - k) * (1.0 - k) * TAU * 1.6)
	else:
		var bob := sin(_time * 3.4) * unit() * 0.05 if waiting else 0.0
		_draw_die(at - Vector2(0, maxf(bob, 0.0)), _die_value, 0.0)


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


func _draw_die(c: Vector2, face: int, angle: float) -> void:
	var s := unit() * DIE_SIZE
	draw_set_transform(c, angle, Vector2.ONE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Ludo.DIE_FACE
	sb.set_corner_radius_all(int(s * 0.2))
	sb.border_color = Ludo.DIE_EDGE
	sb.border_width_bottom = int(maxf(2.0, s * 0.08))
	sb.border_width_right = int(maxf(1.0, s * 0.04))
	sb.border_width_left = int(maxf(1.0, s * 0.02))
	sb.border_width_top = int(maxf(1.0, s * 0.02))
	sb.shadow_color = Color(0, 0, 0, 0.22)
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
		Round.disc(self, p, s * (0.11 if face == 1 else 0.085), Ludo.PIP if face != 1 else TONES[0][1])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_text(c: Vector2, text: String, size: float, color: Color) -> void:
	var font := Ui.font("display")
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x
	draw_string(font, Vector2(c.x - w / 2.0, c.y + size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), color)


func _draw_star(c: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + TAU * i / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, Color(color, 0.55))
	pts.append(pts[0])
	draw_polyline(pts, color, maxf(1.0, cell * 0.04), true)


## A lotus for Vaikuntha: petals fanned above a base.
func _draw_lotus(c: Vector2, r: float) -> void:
	var petal := Color("#F6B8C8")
	var edge := Color("#C05E7E")
	for a: float in [-0.95, -0.48, 0.48, 0.95, 0.0]:
		draw_set_transform(c + Vector2(sin(a) * r * 0.5, r * 0.15 - cos(a) * r * 0.42), a, Vector2(0.42, 1.0))
		Round.disc(self, Vector2.ZERO, r * 0.55, edge)
		Round.disc(self, Vector2.ZERO, r * 0.48, petal)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_line(c + Vector2(-r * 0.7, r * 0.55), c + Vector2(r * 0.7, r * 0.55), Color("#4E8A4A"), maxf(1.5, r * 0.14), true)


func _draw_meadow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var spots := int(_area.x * _area.y / (cell * cell) * 0.4)
	var keep_out := frame.grow(cell * 0.3)
	var pads := []
	for colour in S.COLOURS:
		if state.seats[colour]:
			pads.append(Rect2(pad_pos(colour) - pad_size() * 0.5, pad_size()).grow(cell * 0.3))
	for i in spots:
		var p := Vector2(rng.randf() * _area.x, rng.randf() * _area.y)
		var daisy := rng.randf() < 0.22
		var h := cell * rng.randf_range(0.2, 0.28)
		if keep_out.has_point(p) or pads.any(func(r: Rect2) -> bool: return r.has_point(p)):
			continue
		if daisy:
			for k in 5:
				var a := TAU * k / 5.0
				Round.disc(self, p + Vector2(cos(a), sin(a)) * cell * 0.1, cell * 0.075, Ludo.FLOWER)
			Round.disc(self, p, cell * 0.06, Ludo.FLOWER_EYE)
		else:
			var pts := PackedVector2Array()
			for k in 7:
				var up := (h if k % 2 == 1 else 0.0) + (h * 0.3 if k == 3 else 0.0)
				pts.append(p + Vector2((k - 3) * h * 0.25, -up))
			draw_polyline(pts, Ludo.GRASS, maxf(1.5, cell * 0.03), true)

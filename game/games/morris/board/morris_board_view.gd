extends Node2D
## The Nine Men's Morris board (DISCUSSION.md section 38): a square wooden board lying in
## the meadow with the three squares and the lines joining them inlaid in dark wood, a
## small hollow at each of the 24 points, and smooth river stones for pieces, light for
## player 0 (who moves first) and dark for player 1. The stones each player still has to
## place lie in a row beside their side of the board: `bottom` is the player whose row is
## at the bottom (you, in a game against the computer or online).
##
## Playing a move: while placing, tap an empty point and a stone comes over from your
## row. Once all are placed, tap one of your stones (those that can move glow when hints
## are on), then the point it goes to; with three left, any empty point. When the move
## makes a mill, the mill lights up and the stones you may take glow red: tap one to take
## it. Tapping the stone you just placed or moved puts it back. A move slides along its
## line (or flies, with three left); a taken stone lifts away. Tapping while a move plays
## out skips to its end.

signal played(kind: String)  ## "pick", "place", "move", "fly", "mill", "capture", "nope", "end"
signal changed  ## The position on screen has settled (after a move, or a new position).
signal before_move(state_before)  ## A human move is about to be played; used for undo.
signal human_moved(move: int)  ## A move the player made by tapping (sent to the server online).

const M := preload("res://games/morris/morris_rules.gd")

const GRASS := Color("#6E9A4C")
const FLOWER := Color("#FFF8E8")
const FLOWER_EYE := Color("#F6C66B")
const WOOD := Color("#A8743F")  ## The frame.
const WOOD_EDGE := Color("#7A4E24")
const WOOD_SHINE := Color("#C99560")
const GRAIN := Color("#93622F")
const MAPLE := Color("#E2C08A")  ## The playing surface.
const MAPLE_GRAIN := Color("#D3AC72")
const INLAY := Color("#6B4421")  ## The lines and the hollows at the points.
const INLAY_LIGHT := Color("#8C5E33")
const SHADOW := Color(0.2, 0.12, 0.05, 0.28)
const HINT := Color("#FFFFFF")
const FOCUS := Color("#E26F2A")
const LAST := Color("#F6C66B")
const MILL := Color("#F6C66B")  ## A mill's glow.
const TAKE := Color("#D2553F")  ## Stones that may be taken.
## Stone colours: [face, rim, shine] for light (player 0) and dark (player 1).
const STONES := [
	[Color("#F3EEE3"), Color("#BFB4A0"), Color("#FFFFFF")],
	[Color("#41464E"), Color("#1E2125"), Color("#6A717B")],
]

const MARGIN := 0.75  ## Frame and border around the outer square, in cells.
const HAND_ROW := 1.15  ## Height of each player's row of stones to place, in cells.
const STONE_R := 0.36  ## Stone radius on the board, in cells (inner points are 1 cell apart).
const HAND_R := 0.3  ## Stone radius in the rows beside the board.
const PLACE_LEN := 0.32  ## Seconds for a stone to come over from the row.
const STEP_LEN := 0.2  ## Seconds for a one-line slide (longer lines take a little more).
const FLY_LEN := 0.36
const MILL_LEN := 0.28  ## Seconds the new mill glows before the taken stone lifts.
const FADE_LEN := 0.22  ## Seconds for a taken stone to lift away.
const GLOW_LEN := 0.9  ## Seconds a new mill keeps glowing after it is made.

const BACK := ["cell", "frame", "_area", "compact"]  ## What _draw_back depends on.
const BACK_STATE := []  ## The same, in the state.

var back_only := false  ## The copy that draws only the background, for BoardBack.
var state: M.State
var interactive := true  ## False for the result screen and while the computer thinks.
var show_hints := true
var reduce_motion := false
var bottom := 0  ## The player whose row of stones is at the bottom.
var only_moves := PackedInt32Array()  ## When set, only these moves may be played (tutorial).
var focus_points := PackedInt32Array()  ## Points ringed in orange (tutorial, puzzles).
var busy := false  ## A move is playing out.
var compact := false  ## Small previews: just the board, no meadow or rows.
var cell := 100.0  ## One step of the 7 × 7 grid in pixels; everything is sized from it.
var frame := Rect2()  ## The board, frame included.
var picked := -1  ## Your stone picked up to move, or -1.
var pending := -1  ## The point your stone went to when it made a mill and waits for a take.

var _area := Vector2.ZERO
var _time := 0.0
var _moves := PackedInt32Array()  ## Legal moves in this position (cached).
var _pending_from := M.NONE
# The move playing out:
var _anim_move := -1
var _anim_mover := 0
var _anim_from := Vector2.ZERO
var _anim_to := Vector2.ZERO
var _anim_kind := ""  ## "place", "move" or "fly".
var _anim_travel := 0.0  ## When the stone arrives.
var _anim_take_t := 0.0  ## When the taken stone starts to lift.
var _anim_t := 0.0
var _anim_len := 0.0
var _anim_sent := {}  ## Signals already sent for this move ("mill", "capture").
var _glow: Array = []  ## Mills glowing after the last move.
var _glow_t := -1.0  ## Time since they began glowing, or -1.


func new_game() -> void:
	set_state(M.new_game())


## Shows any position without animation (new game, restored game, result screen).
func set_state(s: M.State) -> void:
	state = s
	busy = false
	picked = -1
	pending = -1
	_anim_move = -1
	_glow = []
	_glow_t = -1.0
	_moves = M.legal_moves(s)
	queue_redraw()
	changed.emit()


## Plays a move chosen elsewhere (the computer, the other player online), animated.
func play_move(m: int) -> void:
	if busy:
		skip()
	picked = -1
	pending = -1
	if _moves.has(m):
		_play(m, false)


## Jumps to the end of the move playing out.
func skip() -> void:
	if busy:
		_finish()


func layout(area: Vector2) -> void:
	_area = area
	var side := 6.0 + MARGIN * 2.0
	if compact:
		cell = minf(area.x, area.y) / (side + 0.1)
	else:
		cell = minf(area.x / (side + 0.4), area.y / (side + HAND_ROW * 2.0 + 0.4))
	var px := side * cell
	frame = Rect2((area - Vector2(px, px)) / 2.0, Vector2(px, px))
	queue_redraw()


# ---------- Geometry ----------

## Centre of a point on the board.
func point_pos(p: int) -> Vector2:
	var g: Vector2i = M.POINTS[p]
	return frame.position + Vector2(MARGIN + g.x, MARGIN + g.y) * cell


## The point under a tap, or -1.
func point_at(pos: Vector2) -> int:
	var best := -1
	var best_d := cell * 0.5
	for p in M.POINTS_COUNT:
		var d := point_pos(p).distance_to(pos)
		if d < best_d:
			best_d = d
			best = p
	return best


## Where the i-th stone still to place sits in a player's row beside the board.
func hand_pos(player: int, i: int) -> Vector2:
	var y := frame.end.y + HAND_ROW * cell * 0.5 if player == bottom else frame.position.y - HAND_ROW * cell * 0.5
	var gap := cell * 0.72
	var x := frame.get_center().x + (i - (M.PIECES - 1) / 2.0) * gap
	return Vector2(x, y)


# ---------- Choosing a move ----------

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
		_tap(point_at(local))


## The legal moves the player may make now (all of them, or a lesson's).
func allowed() -> PackedInt32Array:
	if only_moves.is_empty():
		return _moves
	var out := PackedInt32Array()
	for m in _moves:
		if only_moves.has(m):
			out.append(m)
	return out


## Your stones that can move now (none while placing).
func movable() -> PackedInt32Array:
	var out := PackedInt32Array()
	for m in allowed():
		var f := M.from_of(m)
		if f != M.NONE and not out.has(f):
			out.append(f)
	return out


## Where a stone from `from` (M.NONE: a new one) may go now.
func targets_from(from: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for m in allowed():
		if M.from_of(m) == from and not out.has(M.to_of(m)):
			out.append(M.to_of(m))
	return out


## The stones a move from `from` to `to` may take (M.NONE alone when it makes no mill).
func takes_for(from: int, to: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for m in allowed():
		if M.from_of(m) == from and M.to_of(m) == to:
			out.append(M.take_of(m))
	return out


func _placing() -> bool:
	return M.placing(state, state.turn)


func _tap(p: int) -> void:
	if busy:
		skip()
		return
	if p < 0 or M.is_over(state):
		return
	if pending >= 0:
		if p == pending:
			pending = -1  # Put it back.
			played.emit("pick")
			queue_redraw()
		elif takes_for(_pending_from, pending).has(p):
			_complete(M.encode(_pending_from, pending, p), true)
		else:
			played.emit("nope")
		return
	if _placing():
		_go(M.NONE, p)
		return
	if picked < 0:
		_pick(p)
	elif p == picked:
		picked = -1  # Put it back.
		played.emit("pick")
		queue_redraw()
	elif targets_from(picked).has(p):
		_go(picked, p)
	elif movable().has(p):
		_pick(p)
	else:
		played.emit("nope")


func _pick(p: int) -> void:
	if not movable().has(p):
		played.emit("nope")
		return
	picked = p
	played.emit("pick")
	queue_redraw()


## Sends a stone from `from` to `to`: played at once, or held for a take if it makes a mill.
func _go(from: int, to: int) -> void:
	if not targets_from(from).has(to):
		played.emit("nope")
		return
	var takes := takes_for(from, to)
	if takes.size() == 1 and takes[0] == M.NONE:
		_complete(M.encode(from, to), false)
		return
	pending = to
	_pending_from = from
	played.emit("mill")
	queue_redraw()


func _complete(m: int, already_there: bool) -> void:
	picked = -1
	pending = -1
	before_move.emit(state)
	_play(m, already_there)
	human_moved.emit(m)


## The board as you see it while a mill waits for its take: your stone moved.
func _pending_board() -> PackedInt32Array:
	var b := state.board.duplicate()
	if _pending_from != M.NONE:
		b[_pending_from] = -1
	b[pending] = state.turn
	return b


# ---------- Animation ----------

## Plays `m` in place. `already_there`: the stone was already shown on its point (the
## player made a mill and then chose the stone to take), so only the take plays out.
func _play(m: int, already_there: bool) -> void:
	var from := M.from_of(m)
	var to := M.to_of(m)
	var take := M.take_of(m)
	var mover := state.turn
	var flying := from != M.NONE and M.can_fly(state, mover)
	_anim_from = hand_pos(mover, state.in_hand[mover] - 1) if from == M.NONE else point_pos(from)
	_anim_to = point_pos(to)
	_anim_kind = "place" if from == M.NONE else ("fly" if flying else "move")
	_anim_move = m
	_anim_mover = mover
	_anim_sent = {}
	state = M.after(state, m)
	_moves = M.legal_moves(state)
	var speed := 0.5 if reduce_motion else 1.0
	var travel := 0.0
	if not already_there:
		match _anim_kind:
			"place":
				travel = PLACE_LEN
			"fly":
				travel = FLY_LEN
			_:
				travel = STEP_LEN * sqrt(maxf(1.0, _anim_from.distance_to(_anim_to) / cell))
	_anim_travel = travel * speed
	_anim_take_t = _anim_travel
	_anim_len = _anim_travel
	if take != M.NONE:
		_anim_take_t = _anim_travel + (0.0 if already_there else MILL_LEN * speed)
		_anim_len = _anim_take_t + FADE_LEN * speed
		_glow = M.mills_through(state.board, to)
		_glow_t = -1.0
		if already_there:
			_anim_sent["mill"] = true  # Sent when the mill was made.
			_glow_t = 0.0
	else:
		_glow = []
	_anim_t = 0.0
	busy = true
	if not already_there:
		played.emit(_anim_kind)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _glow_t >= 0.0:
		_glow_t += delta
	if busy:
		_anim_t += delta
		_send_due()
		if _anim_t >= _anim_len:
			_finish()
	if busy or _pulsing() or (_glow_t >= 0.0 and _glow_t < GLOW_LEN):
		queue_redraw()


## Sends the mill and capture signals once their moment in the animation has come.
func _send_due() -> void:
	if _anim_move < 0 or M.take_of(_anim_move) == M.NONE:
		return
	if not _anim_sent.has("mill") and _anim_t >= _anim_travel:
		_anim_sent["mill"] = true
		_glow_t = 0.0
		played.emit("mill")
	if not _anim_sent.has("capture") and _anim_t >= _anim_take_t:
		_anim_sent["capture"] = true
		played.emit("capture")


func _finish() -> void:
	_anim_t = _anim_len
	_send_due()  # A skipped move still reports its mill and its capture.
	busy = false
	_anim_move = -1
	queue_redraw()
	changed.emit()
	if M.is_over(state):
		played.emit("end")


func _pulsing() -> bool:
	return not focus_points.is_empty() or picked >= 0 or pending >= 0 or (show_hints and interactive and state != null and not M.is_over(state))


## Where the moving stone is drawn now, and how high it is lifted.
func _anim_stone() -> Array:
	var k := clampf(_anim_t / maxf(_anim_travel, 0.001), 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	var pos := _anim_from.lerp(_anim_to, e)
	var lift := 0.0
	if _anim_kind != "move":
		lift = sin(k * PI) * (0.35 if _anim_kind == "fly" else 0.25)
	return [pos, lift]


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
	var board := _pending_board() if pending >= 0 else state.board
	# The last move: where it came from, faintly, and where it went.
	var last := state.last_move
	var settled := not busy and picked < 0 and pending < 0
	if settled and last >= 0 and M.from_of(last) != M.NONE:
		Round.disc(self, point_pos(M.from_of(last)), cell * 0.2, Color(LAST, 0.45))
	# Mills glowing: the one waiting for its take, or one just made.
	var glow := _glow
	var glow_a := 0.0
	if pending >= 0:
		glow = M.mills_through(board, pending)
		glow_a = 0.55 + 0.35 * pulse
	elif _glow_t >= 0.0 and _glow_t < GLOW_LEN:
		glow_a = 0.9 * (1.0 - _glow_t / GLOW_LEN)
	for mill: Array in glow:
		if glow_a > 0.0:
			_draw_mill(mill, glow_a)
	# The rows of stones still to place.
	if not compact:
		for player in 2:
			var left: int = state.in_hand[player]
			if pending >= 0 and _pending_from == M.NONE and player == state.turn:
				left -= 1  # The stone placed for a mill is already on its point.
			for i in left:
				_draw_stone(hand_pos(player, i), player, HAND_R, 1.0)
	# Stones on the board.
	var hidden := -1
	if busy and _anim_move >= 0:
		hidden = M.to_of(_anim_move)
	for p in M.POINTS_COUNT:
		if board[p] < 0 or p == hidden or p == picked:
			continue
		_draw_stone(point_pos(p), board[p], STONE_R, 1.0)
	# A stone being taken: still there until the mill has glowed, then lifting away.
	if busy and _anim_move >= 0 and M.take_of(_anim_move) != M.NONE:
		var since := _anim_t - _anim_take_t
		var k := clampf(since / (FADE_LEN * (0.5 if reduce_motion else 1.0)), 0.0, 1.0) if since > 0.0 else 0.0
		if k < 1.0:
			_draw_stone(point_pos(M.take_of(_anim_move)) - Vector2(0, k * cell * 0.3), 1 - _anim_mover, STONE_R, 1.0 - k)
	var hinting := show_hints and interactive and not busy and not M.is_over(state)
	if pending >= 0:
		for p in takes_for(_pending_from, pending):
			if p != M.NONE:
				_ring(point_pos(p), cell * (STONE_R + 0.06 + 0.02 * pulse), Color(TAKE, 0.55 + 0.4 * pulse), cell * 0.06)
		_ring(point_pos(pending), cell * (STONE_R + 0.05), Color(HINT, 0.9), cell * 0.04)
	elif picked >= 0:
		for p in targets_from(picked):
			_dot(point_pos(p), pulse)
		var at := point_pos(picked)
		_draw_stone(at, state.turn, STONE_R, 1.0, 0.08)  # Picked up.
		_ring(at - Vector2(0, cell * 0.08), cell * (STONE_R + 0.06), Color(HINT, 0.9), cell * 0.05)
	elif hinting:
		if _placing():
			for p in targets_from(M.NONE):
				_dot(point_pos(p), pulse * 0.6)
		else:
			for p in movable():
				_ring(point_pos(p), cell * (STONE_R + 0.05 + 0.02 * pulse), Color(HINT, 0.35 + 0.4 * pulse), cell * 0.045)
	if settled and last >= 0 and board[M.to_of(last)] >= 0:
		_ring(point_pos(M.to_of(last)), cell * (STONE_R + 0.06), Color(LAST, 0.95), cell * 0.05)
	for p in focus_points:
		_ring(point_pos(p), cell * (0.46 + 0.02 * pulse), Color(FOCUS, 0.55 + 0.45 * pulse), cell * 0.06)
	if busy and _anim_move >= 0:
		var a := _anim_stone()
		var r := HAND_R + (STONE_R - HAND_R) * clampf(_anim_t / maxf(_anim_travel, 0.001), 0.0, 1.0) if _anim_kind == "place" else STONE_R
		_draw_stone(a[0], _anim_mover, r, 1.0, a[1])


## A target point: a soft white dot that pulses.
func _dot(c: Vector2, pulse: float) -> void:
	Round.disc(self, c, cell * (0.17 + 0.03 * pulse), Color(HINT, 0.14 + 0.12 * pulse))
	Round.disc(self, c, cell * 0.09, Color(HINT, 0.55 + 0.35 * pulse))


## A mill: a warm glow along its line under the stones.
func _draw_mill(mill: Array, alpha: float) -> void:
	var a := point_pos(mill[0])
	var b := point_pos(mill[2])
	draw_line(a, b, Color(MILL, alpha * 0.45), cell * 0.5, true)
	draw_line(a, b, Color(MILL, alpha), cell * 0.16, true)


## A smooth river stone: shadow, rim, face and a soft shine. `lift` raises it.
func _draw_stone(c: Vector2, player: int, radius: float, alpha := 1.0, lift := 0.0) -> void:
	var tones: Array = STONES[player]
	var r := cell * radius
	Round.disc(self, c + Vector2(0, r * 0.16 + lift * cell * 0.6), r * (1.0 - lift * 0.8), Color(0, 0, 0, 0.26 * alpha))
	var top := c - Vector2(0, lift * cell)
	Round.disc(self, top + Vector2(0, r * 0.1), r, Color(tones[1], alpha))
	Round.disc(self, top, r * 0.97, Color(tones[1], alpha))
	Round.disc(self, top - Vector2(0, r * 0.04), r * 0.88, Color(tones[0], alpha))
	Round.disc(self, top - Vector2(r * 0.3, r * 0.34), r * 0.26, Color(tones[2], 0.35 * alpha))
	Round.arc(self, top - Vector2(0, r * 0.04), r * 0.7, PI * 1.12, PI * 1.5, 12, Color(tones[2], 0.5 * alpha), r * 0.1)


func _draw_board() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD
	sb.set_corner_radius_all(int(cell * 0.3))
	sb.set_border_width_all(int(maxf(2.0, cell * 0.05)))
	sb.border_color = WOOD_EDGE
	sb.shadow_color = SHADOW
	sb.shadow_size = int(cell * 0.16)
	sb.shadow_offset = Vector2(0, cell * 0.12)
	sb.anti_aliasing = true
	draw_style_box(sb, frame)
	var shine := StyleBoxFlat.new()
	shine.bg_color = Color(0, 0, 0, 0)
	shine.set_corner_radius_all(int(cell * 0.24))
	shine.border_width_top = int(maxf(2.0, cell * 0.04))
	shine.border_color = Color(WOOD_SHINE, 0.8)
	shine.anti_aliasing = true
	draw_style_box(shine, frame.grow(-cell * 0.07))
	# The maple surface, with a little grain.
	var inner := frame.grow(-cell * 0.3)
	draw_rect(inner.grow(cell * 0.03), WOOD_EDGE)
	draw_rect(inner, MAPLE)
	for k in 9:
		var y := inner.position.y + inner.size.y * (k + 0.5) / 9.0
		_grain(Vector2(inner.position.x + cell * 0.1, y), Vector2(inner.end.x - cell * 0.1, y), k, MAPLE_GRAIN, 0.5)
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, cell * 0.05)), Color(0, 0, 0, 0.08))
	# The inlaid lines: the three squares and the four lines joining them.
	var w := maxf(2.0, cell * 0.1)
	for sq in 3:
		var a := point_pos([0, 3, 6][sq])
		var b := point_pos([23, 20, 17][sq])
		_inlay_rect(Rect2(a, b - a), w)
	for pair: Array in [[1, 7], [16, 22], [9, 11], [12, 14]]:
		_inlay_line(point_pos(pair[0]), point_pos(pair[1]), w)
	# A small hollow at each point.
	for p in M.POINTS_COUNT:
		var c := point_pos(p)
		Round.disc(self, c, cell * 0.16, INLAY)
		Round.disc(self, c + Vector2(0, cell * 0.025), cell * 0.11, INLAY_LIGHT)
	# Grain on the frame.
	for k in 2:
		var off := cell * (0.1 + 0.1 * k)
		_grain(Vector2(frame.position.x + cell * 0.3, frame.position.y + off), Vector2(frame.end.x - cell * 0.3, frame.position.y + off), k, GRAIN, 0.3)
		_grain(Vector2(frame.position.x + cell * 0.3, frame.end.y - off), Vector2(frame.end.x - cell * 0.3, frame.end.y - off), k + 2, GRAIN, 0.3)


func _inlay_line(a: Vector2, b: Vector2, w: float) -> void:
	draw_line(a + Vector2(0, w * 0.25), b + Vector2(0, w * 0.25), Color(1, 1, 1, 0.18), w, true)  # A lit lower edge.
	draw_line(a, b, INLAY, w, true)


func _inlay_rect(r: Rect2, w: float) -> void:
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		_inlay_line(c[i], c[(i + 1) % 4], w)
	for p: Vector2 in c:
		Round.disc(self, p, w * 0.5, INLAY)  # Square corners, no gaps.


func _grain(a: Vector2, b: Vector2, seed_k: int, color: Color, alpha: float) -> void:
	var pts := PackedVector2Array()
	var steps := 24
	var across := (b - a).orthogonal().normalized()
	for i in steps + 1:
		var t := float(i) / steps
		pts.append(a.lerp(b, t) + across * sin(t * 9.0 + seed_k * 1.7) * cell * 0.025)
	draw_polyline(pts, Color(color, alpha), maxf(1.0, cell * 0.016), true)


## Grass tufts and daisies scattered on the meadow around the board and the rows.
func _draw_meadow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var spots := int(_area.x * _area.y / (cell * cell) * 0.5)
	var keep_out := frame.grow(cell * 0.3)
	var rows := Rect2(frame.position.x, frame.position.y - HAND_ROW * cell, frame.size.x, frame.size.y + HAND_ROW * cell * 2.0)
	for i in spots:
		var p := Vector2(rng.randf() * _area.x, rng.randf() * _area.y)
		var daisy := rng.randf() < 0.22
		var h := cell * rng.randf_range(0.14, 0.2)
		if keep_out.has_point(p) or rows.grow(cell * 0.1).has_point(p) and absf(p.x - frame.get_center().x) < cell * 3.6:
			continue
		if daisy:
			_daisy(p, cell * 0.07)
		else:
			_tuft(p, h)


func _tuft(base: Vector2, h: float) -> void:
	var pts := PackedVector2Array()
	for k in 7:
		var up := (h if k % 2 == 1 else 0.0) + (h * 0.3 if k == 3 else 0.0)
		pts.append(base + Vector2((k - 3) * h * 0.25, -up))
	draw_polyline(pts, GRASS, maxf(1.5, cell * 0.022), true)


func _daisy(c: Vector2, r: float) -> void:
	for k in 5:
		var a := TAU * k / 5.0
		Round.disc(self, c + Vector2(cos(a), sin(a)) * r, r * 0.75, FLOWER)
	Round.disc(self, c, r * 0.6, FLOWER_EYE)


func _ring(c: Vector2, r: float, color: Color, width: float) -> void:
	Round.arc(self, c, r, 0.0, TAU, 40, color, width)


## Redraws the glows, e.g. after the computer's move hands the turn back.
func refresh_targets() -> void:
	_moves = M.legal_moves(state) if state != null else PackedInt32Array()
	queue_redraw()

extends Node
## Saves pictures of the Hnefatafl board for design review (BUILD_PLAN.md G14.2).
## Needs a window, not --headless; run as a scene so the app's autoloads exist:
##   godot --path game res://tools/shot_hnefatafl.tscn -- --out=C:/some/folder

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")
const Board := preload("res://games/hnefatafl/board/hnefatafl_board_view.gd")
const SIZE := Vector2i(1080, 1300)


func _ready() -> void:
	_run.call_deferred()


## A position drawn top row first: "x" attackers, "o" defenders, "k" the king.
func _pos(rows: Array, turn := H.ATTACKERS, reason := "", last := "") -> H.State:
	var n := rows.size()
	var s := H.new_game(n)
	for i in n:
		for col in n:
			s.board[Grid.cell(n, col, n - 1 - i)] = {"x": H.ATTACKER, "o": H.DEFENDER, "k": H.KING}.get(rows[i][col], H.EMPTY)
	s.turn = turn
	if reason != "":
		s.outcome = H.WIN_1 if reason in [H.ESCAPED, H.FORT] else H.WIN_0
		s.reason = reason
	if last != "":
		s.last_move = H.encode(n, _c(n, last.substr(0, last.find("-"))), _c(n, last.substr(last.find("-") + 1)))
	return s


func _c(n: int, name: String) -> int:
	return Grid.cell(n, "abcdefghijk".find(name[0]), int(name.substr(1)) - 1)


func _run() -> void:
	var out := "user://"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	var capture := _pos([
		"...x...",
		"...x...",
		".x.ox..",
		"x.oko.x",
		"..xo.x.",
		".......",
		"...x...",
	])
	var kings_turn := H.new_game(11)
	kings_turn.turn = H.KINGS_SIDE
	var shots := [
		["hnefatafl_start11", H.new_game(11), "", -1],
		["hnefatafl_start7", H.new_game(7), "", -1],
		["hnefatafl_pick11", kings_turn, "f8", -1],
		["hnefatafl_capture7", capture, "", H.encode(7, _c(7, "f3"), _c(7, "e3"))],
		["hnefatafl_escaped7", _pos([
			"k..x...",
			"...x...",
			".x.o...",
			"x..o..x",
			"...o.x.",
			"x......",
			"...x...",
		], H.ATTACKERS, H.ESCAPED, "a5-a7"), "", -1],
		["hnefatafl_taken11", _pos([
			"...xxxxx...",
			".....x.....",
			"...........",
			"x....o....x",
			"x...o.o...x",
			"xx.o...o.xx",
			"x...xkx...x",
			"x....x.o..x",
			"...........",
			".....x.....",
			"...xx.xx...",
		], H.KINGS_SIDE, H.KING_TAKEN, "h4-f4"), "", -1],
		["hnefatafl_fort11", _pos([
			"...x.xx....",
			".....x.....",
			"..........x",
			"x.........x",
			"x...x.....x",
			"x......x..x",
			"x...x......",
			"x..x.......",
			"....oo.....",
			"....o.o..x.",
			"..x.oko....",
		], H.ATTACKERS, H.FORT, "b3-e3"), "", -1],
		["hnefatafl_ring11", _pos([
			"...........",
			"...xxx.....",
			"..x.o.xx...",
			".x.o.o..x..",
			"x..o..o.x..",
			"x..o...ox..",
			".x..ok...x.",
			".x.o..o..x.",
			"..x..o..x..",
			"...xxx.x...",
			"......x....",
		], H.KINGS_SIDE, H.RING, "b1-g1"), "", -1],
	]
	for shot: Array in shots:
		var vp := SubViewport.new()
		vp.size = SIZE
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var bg := ColorRect.new()
		bg.color = Ui.MEADOW
		bg.size = SIZE
		vp.add_child(bg)
		var board: Board = Board.new()
		vp.add_child(board)
		board.layout(Vector2(SIZE))
		board.set_state(shot[1])
		if shot[2] != "":
			board._tap(_c(board.size, shot[2]))
		if int(shot[3]) >= 0:  # Caught as the taken pieces lift away.
			board.play_move(shot[3])
			board._anim_t = board._anim_slide + 0.07
		await _frames(20 if int(shot[3]) < 0 else 1)
		await _save(vp, "%s/%s.png" % [out, shot[0]])
		vp.queue_free()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(vp: SubViewport, path: String) -> void:
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(path)
	print("saved ", path)

extends Node
## Saves pictures of the Nine Men's Morris board for design review (BUILD_PLAN.md G11.2).
## Needs a window, not --headless; run as a scene so the app's autoloads exist:
##   godot --path game res://tools/shot_morris.tscn -- --out=C:/some/folder

const M := preload("res://games/morris/morris_rules.gd")
const Board := preload("res://games/morris/board/morris_board_view.gd")
const SIZE := Vector2i(1080, 1400)


func _ready() -> void:
	_run.call_deferred()


## A position from 24 characters ("." empty, "0", "1"), stones in hand and whose turn.
func _pos(text: String, hand0: int, hand1: int, turn := 0, last := -1) -> M.State:
	var s := M.new_game()
	for p in 24:
		s.board[p] = -1 if text[p] == "." else int(text[p])
	s.in_hand = PackedInt32Array([hand0, hand1])
	s.turn = turn
	s.last_move = last
	s.history = PackedStringArray([M.key(s)])
	return s


func _run() -> void:
	var out := "user://"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	# Placing, a few stones down each; light can make a mill at 2.
	var placing := _pos("00.1.....1..0..1....1...", 6, 5, 0, M.encode(M.NONE, 20))
	# Moving, with a stone picked up.
	var moving := _pos("0.01.1.10.01.0.10.1.0.0.", 0, 0, 0, M.encode(4, 5))
	# Light has three left and flies.
	var flying := _pos("1...0..1.1.....0.1..1.0.", 0, 0, 0, M.encode(19, 20))
	var shots := [["morris_start", M.new_game()], ["morris_placing", placing], ["morris_take", placing],
		["morris_mill", placing], ["morris_pick", moving], ["morris_fly", flying]]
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
		board.set_state((shot[1] as M.State).copy())
		match shot[0]:
			"morris_take":  # Place at 2 to make a mill: the stones it may take glow red.
				board._tap(2)
			"morris_mill":  # Take one: caught as the mill glows and the stone lifts.
				board._tap(2)
				board._tap(9)
				board.set_process(false)  # Held partway: picture saving makes frame times jump.
				board._anim_t = 0.09
				board._glow_t = 0.09
				board.queue_redraw()
			"morris_pick":
				board._tap(10)
			"morris_fly":
				board._tap(4)
		await _frames(30 if shot[0] != "morris_mill" else 1)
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

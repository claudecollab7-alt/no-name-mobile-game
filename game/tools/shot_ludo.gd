extends Node
## Saves pictures of the Ludo board for design review (BUILD_PLAN.md G7.2).
## Needs a window, not --headless; run as a scene so the app's autoloads exist:
##   godot --path game res://tools/shot_ludo.tscn -- --out=C:/some/folder

const L := preload("res://games/ludo/ludo_rules.gd")
const Board := preload("res://games/ludo/board/ludo_board_view.gd")
const SIZE := Vector2i(1080, 1400)


func _ready() -> void:
	_run.call_deferred()


## Tokens out on the board (not in the yard, not home).
func _out(s: L.State) -> int:
	var n := 0
	for c in L.COLOURS:
		for t in s.tokens_each:
			if s.tokens[c][t] != L.YARD and s.tokens[c][t] != L.HOME:
				n += 1
	return n


## Red's token whose move captures, or -1.
func _capture(s: L.State) -> int:
	for t in L.legal_moves(s):
		var to := L.target(s, 0, t, s.dice)
		var sq := L.track_square(0, to)
		if sq < 0 or L.is_safe(sq):
			continue
		for c in range(1, 4):
			for k in s.tokens_each:
				if L.track_square(c, s.tokens[c][k]) == sq:
					return t
	return -1


## A seeded random 4-player game, played until Red has rolled and can capture, with
## plenty of tokens out and a choice of moves.
func _busy_game() -> L.State:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for attempt in 400:
		var s := L.new_game()
		for i in 600:
			if L.is_over(s):
				break
			if s.phase == L.MOVE:
				if s.turn == 0 and i > 120 and _out(s) >= 9 and L.legal_moves(s).size() >= 3 and _capture(s) >= 0:
					return s
				var moves := L.legal_moves(s)
				L.move(s, moves[rng.randi_range(0, moves.size() - 1)])
			else:
				L.roll(s, rng.randi_range(1, 6))
	return L.new_game()


## Quick mode, three players, Green at the bottom: Yellow has finished, tokens share squares.
func _quick() -> L.State:
	return L.from_dict({
		"seats": [true, true, true, false], "tokens_each": 2, "turn": 1, "phase": "roll", "dice": 4,
		"tokens": [[14, 30], [-1, 53], [56, 56], [-1, -1]], "places": [2],
	})


func _run() -> void:
	var out := "user://"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	var game := _busy_game()
	for shot: Array in [["ludo_start", L.new_game(), 0], ["ludo_move", game, 0], ["ludo_quick", _quick(), 1]]:
		var vp := SubViewport.new()
		vp.size = SIZE
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var bg := ColorRect.new()
		bg.color = Ui.MEADOW
		bg.size = SIZE
		vp.add_child(bg)
		var board: Board = Board.new()
		board.bottom_colour = shot[2]
		vp.add_child(board)
		board.layout(Vector2(SIZE))
		board.set_state(shot[1].copy())
		await _frames(30)
		await _save(vp, "%s/%s.png" % [out, shot[0]])
		if shot[0] == "ludo_start":  # The die caught mid-tumble.
			board.roll_die(6)
			await _frames(16)
			await _save(vp, "%s/ludo_roll.png" % out)
		elif shot[0] == "ludo_move":  # The capture, caught mid-hop.
			board.play_token(_capture(game))
			var steps: int = board._anim_ends.size()
			while board.busy and board._anim_t < board._anim_land - Board.STEP_LEN * 0.5:
				await get_tree().process_frame
			await _save(vp, "%s/ludo_hop.png" % out)
			while board.busy and board._anim_t < board._anim_land + Board.BACK_LEN * 0.45:
				await get_tree().process_frame
			await _save(vp, "%s/ludo_capture.png" % out)
			print("hop steps ", steps)
		vp.queue_free()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(vp: SubViewport, path: String) -> void:
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(path)
	print("saved ", path)

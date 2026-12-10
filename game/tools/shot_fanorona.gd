extends Node
## Saves pictures of the Fanorona board for design review (BUILD_PLAN.md G13.2).
## Needs a window, not --headless; run as a scene so the app's autoloads exist:
##   godot --path game res://tools/shot_fanorona.tscn -- --out=C:/some/folder

const F := preload("res://games/fanorona/fanorona_rules.gd")
const Board := preload("res://games/fanorona/board/fanorona_board_view.gd")
const TALL := Vector2i(1080, 1500)
const WIDE := Vector2i(1500, 900)


func _ready() -> void:
	_run.call_deferred()


func _p(name: String) -> int:
	return F.point("abcdefghi".find(name[0]), int(name[1]) - 1)


## A game played at random from a fixed seed until light, to move, is partway through a
## chain with more than one way to go on.
func _mid_chain() -> F.State:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for g in 200:
		var s := F.new_game()
		while not F.is_over(s) and s.moves_played < 200:
			var moves := F.legal_moves(s)
			s = F.after(s, moves[rng.randi_range(0, moves.size() - 1)])
			if s.chain >= 0 and s.turn == 0 and s.moves_played > 12 and F.legal_moves(s).size() >= 3:
				return s
	return F.new_game()


func _run() -> void:
	var out := "user://"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	var shots := ["fanorona_start", "fanorona_pick", "fanorona_choose", "fanorona_capture", "fanorona_chain", "fanorona_flat"]
	for name: String in shots:
		var size := WIDE if name == "fanorona_flat" else TALL
		var vp := SubViewport.new()
		vp.size = size
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var bg := ColorRect.new()
		bg.color = Ui.MEADOW
		bg.size = size
		vp.add_child(bg)
		var board: Board = Board.new()
		vp.add_child(board)
		board.layout(Vector2(size))
		board.set_state(_mid_chain() if name == "fanorona_chain" else F.new_game())
		match name:
			"fanorona_pick":
				board._tap(_p("e2"))
			"fanorona_choose":  # d3 to the centre could take f3 or c3.
				board._tap(_p("d3"))
				board._tap(F.CENTRE)
			"fanorona_capture":  # Caught as the taken stones lift away.
				board._tap(_p("f2"))
				board._tap(F.CENTRE)
				board.set_process(false)  # Held partway: picture saving makes frame times jump.
				board._anim_t = board._anim_travel + 0.1
				board.queue_redraw()
		await _frames(30 if name != "fanorona_capture" else 1)
		await _save(vp, "%s/%s.png" % [out, name])
		vp.queue_free()
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(vp: SubViewport, path: String) -> void:
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(path)
	print("saved ", path)

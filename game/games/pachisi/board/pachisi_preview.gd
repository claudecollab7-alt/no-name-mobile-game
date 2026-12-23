class_name PachisiPreview
extends Control
## A non-interactive Pachisi board showing any position: home card, game page.

const Board := preload("res://games/pachisi/board/pachisi_board_view.gd")
const P := preload("res://games/pachisi/pachisi_rules.gd")

var board: Board


static func create(s: P.State, height := 260.0, compact := true) -> PachisiPreview:
	var p := PachisiPreview.new()
	p.custom_minimum_size.y = height
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.board = Board.new()
	p.board.interactive = false
	p.board.show_hints = false
	p.board.reduce_motion = true
	p.board.compact = compact
	StillView.hold(p, p.board)
	p.board.set_state(s)
	p.resized.connect(func() -> void: p.board.layout(p.size))
	return p

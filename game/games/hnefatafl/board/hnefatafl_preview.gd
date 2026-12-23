class_name HnefataflPreview
extends Control
## A non-interactive Hnefatafl board showing any position: home card, game page.

const Board := preload("res://games/hnefatafl/board/hnefatafl_board_view.gd")
const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")

var board: Board


static func create(s: H.State, height := 260.0, compact := false) -> HnefataflPreview:
	var p := HnefataflPreview.new()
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

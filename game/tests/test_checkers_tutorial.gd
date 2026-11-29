extends GdUnitTestSuite
## Checkers lessons (BUILD_PLAN.md G6.6), both rule sets: every lesson is a live position
## whose accepted moves are exactly the kind it teaches, the lessons play through by
## tapping, the first-play offer per rule set, and the ways in (game page, rules card).

const C := preload("res://games/checkers/checkers_rules.gd")
const TutorialScreen := preload("res://shell/screens/checkers_tutorial_screen.gd")
const GamePage := preload("res://shell/screens/checkers_game_page.gd")
const IDS := ["checkers", "checkers_intl"]

var app: Node
var _saved := {}
var _saved_last := {}


func before_test() -> void:
	for id: String in IDS:
		_saved[id] = (Store.data["games"][id] as Dictionary).duplicate(true)
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	for id: String in IDS:
		Store.data["games"][id] = _saved[id]
	Store.data["last"] = _saved_last
	Store.save_data()


func _top() -> Node:
	return app._stack[-1] if not app._stack.is_empty() else null


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _texts(root: Node) -> Array:
	var out: Array = []
	for l in root.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return out


func _buttons(root: Node) -> Dictionary:
	var out := {}
	for b in root.find_children("*", "Button", true, false):
		out[(b as Button).text] = b
	return out


func test_every_lesson_is_a_live_position_that_accepts_only_what_it_teaches() -> void:
	for v: String in [C.ENGLISH, C.INTERNATIONAL]:
		var steps := CheckersTutorial.steps(v)
		assert_int(steps.size()).is_equal(5)
		for step: Dictionary in steps:
			var label := "%s: %s" % [v, step["title"]]
			var s := CheckersTutorial.position(v, step)
			assert_int(s.turn).is_equal(0)
			assert_str(s.variant).is_equal(v)
			assert_int(C.result(s)).override_failure_message(label).is_equal(C.ONGOING)
			assert_bool(CheckersTutorial.KINDS.has(step["kind"])).override_failure_message(label).is_true()
			var ok := CheckersTutorial.accepted(v, step)
			assert_bool(ok.is_empty()).override_failure_message(label + ": nothing accepted").is_false()
			for m: C.Move in C.legal_moves(s):
				assert_bool(ok.has(m.path)).override_failure_message(label).is_equal(CheckersTutorial.fits(s, m, str(step["kind"])))
			# Every lesson after the first has another move to refuse, so it really teaches.
			if step["kind"] != "step":
				assert_int(C.legal_moves(s).size()).override_failure_message(label).is_greater(ok.size())
			for sq in CheckersTutorial.focus_cells(step):
				assert_int(C.owner(s.board[sq])).override_failure_message(label).is_equal(0)
	# The lessons teach what really differs between the rule sets.
	var english := CheckersTutorial.steps(C.ENGLISH).map(func(st: Dictionary) -> String: return st["title"])
	var intl := CheckersTutorial.steps(C.INTERNATIONAL).map(func(st: Dictionary) -> String: return st["title"])
	assert_bool(intl.has("Flying kings") and intl.has("Men jump backwards too")).is_true()
	assert_bool(english.has("Flying kings")).is_false()


func test_a_king_lesson_move_really_crowns() -> void:
	for v: String in [C.ENGLISH, C.INTERNATIONAL]:
		for step: Dictionary in CheckersTutorial.steps(v):
			if step["kind"] != "crown":
				continue
			var s := CheckersTutorial.position(v, step)
			for path: PackedInt32Array in CheckersTutorial.accepted(v, step):
				var a := C.after(s, C.find_move(s, path))
				assert_bool(C.is_king(a.board[path[path.size() - 1]])).is_true()


func test_the_lessons_play_through_by_tapping_and_lead_into_a_game() -> void:
	for id: String in IDS:
		Store.data["games"][id]["tutorial_done"] = false
		app.push(TutorialScreen.create(id))
		await _frames(2)
		var tut: Node = _top()
		assert_bool(_texts(tut).has(tr("Learn %s") % Games.title(id))).is_true()
		var count := CheckersTutorial.steps(tut.variant()).size()
		for i in count:
			var board: Node = tut.board
			var path: PackedInt32Array = board.only_moves[0]
			for sq in path:
				board._tap(sq)
			for k in 200:
				await get_tree().process_frame
				if tut._done_card.visible:
					break
			assert_bool(tut._done_card.visible).override_failure_message("%s lesson %d not completed" % [id, i + 1]).is_true()
			if i < count - 1:
				tut._next()
				await _frames(1)
		assert_bool(bool(Store.data["games"][id]["tutorial_done"])).is_true()
		tut._first_game()
		await _frames(1)
		assert_str(_top().get_script().resource_path).ends_with("checkers_play_screen.gd")
		assert_str(_top().game_id).is_equal(id)
		assert_int(_top().me).is_equal(0)
		assert_str(_top().level).is_equal("easy")
		app.pop()
		await _frames(1)


func test_a_lesson_refuses_moves_that_do_not_teach_it() -> void:
	app.push(TutorialScreen.create("checkers"))
	await _frames(2)
	var tut: Node = _top()
	tut.step_index = 3  # "Crown a king": the man at the bottom may not just step.
	tut._show_step()
	tut.board._tap(C.square(0, 0))
	tut.board._tap(C.square(1, 1))
	assert_int(tut.board.state.moves_played).is_equal(0)
	assert_bool(tut._done_card.visible).is_false()


func test_the_first_play_offers_each_rule_sets_lessons_once() -> void:
	for id: String in IDS:
		var g: Dictionary = Store.data["games"][id]
		g["tutorial_done"] = false
		g["tutorial_offered"] = false
		g["played"] = 0
	Store.set_last("mode", "pass")
	app.push(GamePage.create("checkers"))
	await _frames(2)
	var page: Node = _top()
	assert_bool(_texts(page).has("Learn to play")).is_true()
	page._start()
	await _frames(1)
	assert_bool(_texts(app).has("New to Checkers?")).is_true()
	(_buttons(app)["Learn first"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("checkers_tutorial_screen.gd")
	assert_str(_top().game_id).is_equal("checkers")
	app.pop()
	await _frames(2)
	page._start()  # English: asked once only.
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("checkers_play_screen.gd")
	app.pop()
	await _frames(2)
	page._set_rules("checkers_intl")  # International has its own first time.
	page._start()
	await _frames(1)
	assert_bool(_texts(app).has("New to International Checkers?")).is_true()


func test_the_rules_card_opens_the_lessons_for_its_rule_set() -> void:
	Games.how_to_play(app, "checkers_intl")
	await _frames(1)
	(_buttons(app)["Try the tutorial"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("checkers_tutorial_screen.gd")
	assert_str(_top().game_id).is_equal("checkers_intl")

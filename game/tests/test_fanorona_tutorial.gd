extends GdUnitTestSuite
## Fanorona lessons (BUILD_PLAN.md G13.6): each lesson's position and moves teach
## what it says, playing them through by tapping (a chain step by step, the row asked for), the
## first-play offer, and the ways in (game page, rules card).

const F := preload("res://games/fanorona/fanorona_rules.gd")
const TutorialScreen := preload("res://shell/screens/fanorona_tutorial_screen.gd")
const GamePage := preload("res://shell/screens/fanorona_game_page.gd")

var app: Node
var _saved := {}
var _saved_last := {}


func before_test() -> void:
	_saved = (Store.data["games"]["fanorona"] as Dictionary).duplicate(true)
	_saved_last = (Store.data["last"] as Dictionary).duplicate(true)
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await get_tree().process_frame
	Modal.close_top(app)


func after_test() -> void:
	Store.data["games"]["fanorona"] = _saved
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


func _p(name: String) -> int:
	return FanoronaTutorial.point(name)


## Plays the open lesson to its end by tapping, choosing the row holding `row` when asked.
func _play_lesson(tut: Node, row := "") -> void:
	var board: Node = tut.board
	for stage: Dictionary in tut._steps[tut.step_index]["stages"]:
		assert_str(tut._text.text).is_equal(stage["text"])
		assert_bool(board.interactive).is_true()
		var m: int = board.only_moves[0]
		if board.state.chain < 0:
			board._tap(F.from_of(m))
		board._tap(F.to_of(m))
		if board.pending >= 0:
			board._tap(_p(row) if row != "" else F.captured(board.state, m)[0])
		assert_bool(tut._done_card.visible).is_false()
		var stop := Time.get_ticks_msec() + 5000
		while (board.busy or tut._waiting) and Time.get_ticks_msec() < stop:
			await get_tree().process_frame
	assert_bool(tut._done_card.visible).override_failure_message("lesson %d not completed" % (tut.step_index + 1)).is_true()
	assert_bool(board.interactive).is_false()


func test_every_lesson_is_a_live_position_with_light_to_move() -> void:
	var steps := FanoronaTutorial.steps()
	assert_int(steps.size()).is_equal(6)
	for step: Dictionary in steps:
		var name_of: String = step["title"]
		var s := FanoronaTutorial.position(step)
		assert_int(s.turn).is_equal(0)
		assert_int(F.result(s)).override_failure_message(name_of).is_equal(F.ONGOING)
		for row: String in step["rows"]:
			assert_int(row.length()).override_failure_message(name_of).is_equal(F.COLS)
		assert_bool((step["stages"] as Array).size() == 1 or step["check"] == "chain").is_true()
		# The hint under the board isn't cut short: two lines on the card.
		for stage: Dictionary in step["stages"]:
			assert_int(str(stage["text"]).length()).override_failure_message(name_of).is_less_equal(90)


func test_each_lesson_move_teaches_its_point() -> void:
	for step: Dictionary in FanoronaTutorial.steps():
		var name_of: String = step["title"]
		var s := FanoronaTutorial.position(step)
		var start := s.copy()
		var kinds: Array = []
		var stages: Array = step["stages"]
		for i in stages.size():
			var ms := FanoronaTutorial.accepted(stages[i], s)
			assert_bool(ms.is_empty()).override_failure_message(name_of).is_false()
			for p in FanoronaTutorial.focus_points(stages[i]):
				for m in ms:
					assert_bool(p in [F.from_of(m), F.to_of(m)]).override_failure_message(name_of).is_true()
			for m in ms:
				var a := F.after(s, m)
				assert_int(F.result(a)).override_failure_message(name_of).is_equal(F.ONGOING)
				# Only a chain that the lesson carries on keeps the turn.
				assert_int(a.turn).override_failure_message(name_of).is_equal(0 if i < stages.size() - 1 else 1)
			match str(step["check"]):
				"step":
					assert_bool(F.must_capture(s)).is_false()
					var slant := false
					for m in ms:
						slant = slant or F.dir_of(m) % 2 == 1
					assert_bool(slant).is_true()  # Some steps go along slanting lines.
				"approach":
					assert_int(ms.size()).is_equal(1)
					assert_int(F.kind_of(ms[0])).is_equal(F.APPROACH)
					assert_array(Array(F.captured(s, ms[0]))).is_equal([_p("e3"), _p("f3")])
					assert_int(s.board[_p("h3")]).is_equal(1)  # Beyond the gap: it stays.
				"withdrawal":
					assert_int(ms.size()).is_equal(1)
					assert_int(F.kind_of(ms[0])).is_equal(F.WITHDRAWAL)
					assert_int(F.captured(s, ms[0]).size()).is_equal(2)
				"choice":
					assert_int(ms.size()).is_equal(2)
					assert_array([F.kind_of(ms[0]), F.kind_of(ms[1])]).contains_exactly_in_any_order([F.APPROACH, F.WITHDRAWAL])
				"chain":
					assert_int(ms.size()).is_equal(1)
					kinds.append(F.kind_of(ms[0]))
				"must":
					var can_step := {}
					for p in F.POINTS_COUNT:
						for d in 8:
							if s.board[p] == 0 and F.step(p, d) >= 0 and s.board[F.step(p, d)] == -1:
								can_step[p] = true
					assert_bool(can_step.size() > 1).is_true()
					for m in ms:
						assert_bool(F.is_capture(m)).is_true()
						assert_int(F.from_of(m)).is_equal(F.from_of(ms[0]))  # "Only the stone glowing gold".
				_:
					fail("unknown check in " + name_of)
			s = F.after(s, ms[0])
		if step["check"] == "chain":
			assert_array(kinds).is_equal([F.APPROACH, F.APPROACH, F.WITHDRAWAL])
			assert_int(F.count(start, 1) - F.count(s, 1)).is_equal(5)  # "Five stones in one turn!"


func test_the_lessons_play_through_by_tapping_and_lead_into_a_game() -> void:
	Store.data["games"]["fanorona"]["tutorial_done"] = false
	app.push(TutorialScreen.create())
	await _frames(3)
	var tut: Node = _top()
	assert_bool(_texts(tut).has("Learn Fanorona")).is_true()
	var count := FanoronaTutorial.steps().size()
	var cell: float = tut.board.cell
	for i in count:
		assert_str(tut._counter.text).is_equal("%d / 6" % (i + 1))
		await _play_lesson(tut)
		await _frames(2)
		assert_float(tut.board.cell).override_failure_message("the board changed size in lesson %d" % (i + 1)).is_equal(cell)
		if i < count - 1:
			(_buttons(tut)["Next"] as Button).pressed.emit()
			await _frames(2)
	assert_bool(bool(Store.data["games"]["fanorona"]["tutorial_done"])).is_true()
	(_buttons(tut)["Play the computer"] as Button).pressed.emit()
	await _frames(1)
	assert_str(_top().get_script().resource_path).ends_with("fanorona_play_screen.gd")
	assert_int(_top().me).is_equal(0)
	assert_str(_top().level).is_equal("easy")


func test_choosing_the_row_asks_first_and_either_row_will_do() -> void:
	app.push(TutorialScreen.create())
	await _frames(2)
	var tut: Node = _top()
	for pick: Array in [["f3", 1], ["b3", 2]]:
		tut.step_index = 3
		tut._show_step()
		var dark := F.count(tut.board.state, 1)
		tut.board._tap(_p("d3"))
		tut.board._tap(_p("e3"))
		assert_str(tut._text.text).starts_with("Both rows glow red.")
		tut.board._tap(_p("e3"))  # Putting the stone back asks for the step again.
		assert_str(tut._text.text).starts_with("This step moves away")
		assert_array(Array(tut.board.focus_points)).is_equal([_p("d3"), _p("e3")])
		tut.board._tap(_p("d3"))
		await _play_lesson(tut, pick[0])
		assert_int(F.count(tut.board.state, 1)).is_equal(dark - int(pick[1]))


func test_a_lesson_refuses_moves_that_do_not_teach_it() -> void:
	app.push(TutorialScreen.create())
	await _frames(2)
	var tut: Node = _top()
	tut.step_index = 1  # "Capture by moving closer": only c3 to d3.
	tut._show_step()
	var start := F.key(tut.board.state)
	tut.board._tap(_p("b2"))
	assert_int(tut.board.picked).is_equal(-1)
	tut.board._tap(_p("c3"))
	tut.board._tap(_p("c4"))
	assert_str(F.key(tut.board.state)).is_equal(start)
	# In the chain lesson you can't stop half-way.
	tut.step_index = 4
	tut._show_step()
	tut.board._tap(_p("b2"))
	tut.board._tap(_p("c2"))
	tut.board.skip()
	assert_int(tut.stage_index).is_equal(1)
	assert_bool(tut.board.can_stop()).is_false()
	tut.board._tap(_p("c2"))
	assert_int(tut.board.state.chain).is_equal(_p("c2"))
	assert_bool(tut._done_card.visible).is_false()


func test_the_first_play_offers_the_lessons_once() -> void:
	var g: Dictionary = Store.data["games"]["fanorona"]
	g["tutorial_done"] = false
	g["tutorial_offered"] = false
	g["played"] = 0
	Store.set_last("mode", "pass")
	app.push(GamePage.create("fanorona"))
	await _frames(2)
	var page: Node = _top()
	assert_bool(_texts(page).has("Learn to play")).is_true()
	page._start()
	await _frames(1)
	assert_bool(_texts(app).has("New to Fanorona?")).is_true()
	(_buttons(app)["Learn first"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("fanorona_tutorial_screen.gd")
	app.pop()
	await _frames(2)
	page._start()  # Asked once only.
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("fanorona_play_screen.gd")


func test_the_rules_card_opens_the_lessons() -> void:
	Games.how_to_play(app, "fanorona")
	await _frames(1)
	(_buttons(app)["Try the tutorial"] as Button).pressed.emit()
	await _frames(2)
	assert_str(_top().get_script().resource_path).ends_with("fanorona_tutorial_screen.gd")

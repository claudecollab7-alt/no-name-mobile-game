extends GdUnitTestSuite
## The Play tab (D125): Start here for a new player and Jump back in after that, every game
## once as a tile in its group, the filters, and each tile opening its own page.

const Home := preload("res://shell/screens/home_screen.gd")

var app: Node
var home: Node
var _saved := {}


func before_test() -> void:
	_saved = Store.data.duplicate(true)
	Store.data = Store.defaults()
	app = auto_free(load("res://main.tscn").instantiate())
	add_child(app)
	await _frames(3)
	Modal.close_top(app)
	await _frames(2)
	home = app._tab_screens[0]


func after_test() -> void:
	Store.data = _saved
	Store.save_data()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _texts(root: Node) -> Array:
	return root.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _tiles(root: Node) -> Array:
	return root.find_children("*", "PanelContainer", true, false).filter(func(c: Node) -> bool: return c.has_meta("game"))


func test_a_new_player_is_shown_where_to_start() -> void:
	var texts := _texts(home._top)
	assert_bool(texts.has("Start here")).is_true()
	assert_bool(texts.has("Tiger & Goat")).is_true()
	home._learn()
	await _frames(2)
	assert_str(app._stack[-1].get_script().resource_path).ends_with("tutorial_screen.gd")


func test_games_opened_come_back_newest_first_three_at_most() -> void:
	for id: String in ["ludo", "morris", "kalah", "ludo", "pachisi"]:
		home.open_game(id)
		await _frames(1)
		app.pop()
	await _frames(2)
	assert_array(Store.recent_games()).is_equal(["pachisi", "ludo", "kalah"])
	assert_bool(_texts(home._top).has("Jump back in")).is_true()
	assert_bool(_texts(home._top).has("Start here")).is_false()
	assert_array(_tiles(home._top).map(func(t: Node) -> String: return t.get_meta("game"))).is_equal(["pachisi", "ludo", "kalah"])


func test_someone_who_played_before_sees_their_most_played_games() -> void:
	Store.data["games"]["dots5"]["played"] = 2
	Store.data["games"]["dots3"]["played"] = 3
	Store.data["games"]["checkers_intl"]["played"] = 1
	Store.data["stats"]["played"] = 9  # The other three were Tiger & Goat.
	assert_array(Store.recent_games()).is_equal(["dots", "aadupuli", "checkers"])


func test_every_game_is_in_one_group_and_every_tile_says_what_it_is() -> void:
	var ids := []
	for g: Array in Home.GROUPS:
		ids.append_array(g[3])
	assert_int(ids.size()).is_equal(Home.GAMES.size())
	for id: String in Home.GAMES:
		assert_int(ids.count(id)).override_failure_message(id).is_equal(1)
	for g: Array in Home.GROUPS:
		var tiles := _tiles(home._groups[g[0]])
		assert_int(tiles.size()).is_equal((g[3] as Array).size())
		for t: Node in tiles:
			var id: String = t.get_meta("game")
			var texts := _texts(t)
			assert_bool(texts.has(Home.title_of(id))).is_true()
			assert_bool(texts.has(Home.GAMES[id][0])).is_true()
			assert_bool(texts.any(func(x: String) -> bool: return x.contains("players") and x.contains("min"))).is_true()


func test_a_filter_shows_one_group_and_all_brings_them_back() -> void:
	home.set_filter("Dice")
	for n: String in home._groups:
		assert_bool(home._groups[n].visible).is_equal(n == "Dice")
	home.set_filter("All")
	for n: String in home._groups:
		assert_bool(home._groups[n].visible).is_true()


func test_every_tile_opens_its_own_page() -> void:
	for id: String in Home.GAMES:
		home.open_game(id)
		await _frames(2)
		assert_int(app._stack.size()).override_failure_message(id).is_equal(1)
		assert_bool(_texts(app._stack[-1]).has(Home.title_of(id))).override_failure_message(id).is_true()
		app.pop()
		await _frames(1)


func test_words_and_tiles_fit_the_width_of_a_phone() -> void:
	await _frames(3)
	var width: float = home.size.x
	for t: Control in _tiles(home) + home._chips.values():
		assert_float(t.get_global_rect().end.x).is_less_equal(width - 40.0)
	for l: Label in home.find_children("*", "Label", true, false):
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			assert_float(l.get_global_rect().end.x).override_failure_message(l.text).is_less_equal(width - 40.0)

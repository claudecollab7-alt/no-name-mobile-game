extends Node
## Everything the app remembers, kept only on this phone (D21, D47): profile, settings,
## stats and badges. One versioned JSON file, written to a temporary file and then
## renamed, so a crash mid-save cannot corrupt it.

signal changed

const PATH := "user://save.json"
const VERSION := 1

var data := {}


func _ready() -> void:
	load_data()


func defaults() -> Dictionary:
	var now := Time.get_date_dict_from_system()
	return {
		"version": VERSION,
		"profile": {"name": "", "avatar": "goat", "colour": 1, "since": "%04d-%02d" % [now["year"], now["month"]]},
		"settings": {"sound": true, "vibration": true, "hints": true, "reduce_motion": false, "theme": "meadow"},
		"last": {"mode": "computer", "level": "medium", "side": "goats", "seat": "first", "checkers": "checkers", "dots": "dots3",
			"hnefatafl": "hnefatafl7", "tafl_side": "kings",
			"ludo_seats": "you,empty,computer,empty", "ludo_length": "classic",
			"snakes_seats": "you,empty,computer,empty", "snakes_board": "classic",
			"dayakattam_seats": "you,empty,computer,empty",
			"pachisi_seats": "you,computer,computer,computer", "pachisi_mode": "partners"},
		"recent": [],  # The last games opened from the Play tab, newest first.
		"seen_rules": false,
		"tutorial_done": false,
		"stats": {"played": 0, "wins": 0, "losses": 0, "streak": 0, "best_streak": 0,
			"tiger_wins": 0, "tiger_losses": 0, "goat_wins": 0, "goat_losses": 0,
			"pass_games": 0, "hardest": "", "online_wins": 0, "online_losses": 0},
		"daily": {"streak": 0, "best": 0, "last_date": "", "solved": {}},
		# Per-game records for the games after Tiger & Goat (its record lives in "stats").
		"games": {
			"kalah": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0, "next_first": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			"pallanguzhi": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0, "next_first": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			"oware": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0, "next_first": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			"baghchal": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0,
				"tiger_wins": 0, "tiger_losses": 0, "goat_wins": 0, "goat_losses": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			"fourinrow": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0,
				"first_wins": 0, "first_losses": 0, "second_wins": 0, "second_losses": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			"reversi": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0,
				"first_wins": 0, "first_losses": 0, "second_wins": 0, "second_losses": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			"morris": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0,
				"first_wins": 0, "first_losses": 0, "second_wins": 0, "second_losses": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			"fanorona": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0,
				"first_wins": 0, "first_losses": 0, "second_wins": 0, "second_losses": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			# Dots and Boxes keeps each board apart (D110): "dots3" is 3 x 3 boxes, "dots5" 5 x 5.
			"dots3": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0,
				"first_wins": 0, "first_losses": 0, "second_wins": 0, "second_losses": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			"dots5": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0,
				"first_wins": 0, "first_losses": 0, "second_wins": 0, "second_losses": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			# Hnefatafl keeps each board apart (D118), with wins and losses by side.
			"hnefatafl11": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0,
				"attack_wins": 0, "attack_losses": 0, "defend_wins": 0, "defend_losses": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			"hnefatafl7": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0,
				"attack_wins": 0, "attack_losses": 0, "defend_wins": 0, "defend_losses": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			# Checkers keeps each rule set apart (D80): "checkers" is English, "checkers_intl" International.
			"checkers": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0,
				"first_wins": 0, "first_losses": 0, "second_wins": 0, "second_losses": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			"checkers_intl": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0,
				"first_wins": 0, "first_losses": 0, "second_wins": 0, "second_losses": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			# Ludo: places counts how often you came 1st, 2nd, 3rd and 4th against the computer.
			# Dayakattam (D96): places as for Ludo.
			"dayakattam": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0, "places": [0, 0, 0, 0],
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			# Pachisi (D120): places alone as for Ludo, and team results against the computer
			# kept apart from alone ones.
			"pachisi": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0, "places": [0, 0, 0, 0],
				"partners_wins": 0, "partners_losses": 0, "alone_wins": 0, "alone_losses": 0,
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			# Snakes and Ladders, per board (D91): places as for Ludo.
			"snakes": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0, "places": [0, 0, 0, 0],
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			"paramapadham": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0, "places": [0, 0, 0, 0],
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
			"ludo": {"played": 0, "wins": 0, "losses": 0, "draws": 0, "pass_games": 0, "places": [0, 0, 0, 0],
				"tutorial_done": false, "tutorial_offered": false, "puzzles_solved": []},
		},
		"online": {"token": "", "server": "", "muted": false, "search_side": "any", "room_side": "random",
			"search_seat": "any", "room_seat": "random",
			# Ludo online: quick-match size, Classic or Quick, and the room seats you set up.
			"ludo_players": 2, "ludo_length": "classic", "ludo_seats": "you,friend,empty,empty", "ludo_level": "medium"},
	}


func load_data() -> void:
	data = defaults()
	if FileAccess.file_exists(PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_merge(data, parsed)
	data["version"] = VERSION


func save_data() -> void:
	var tmp := PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Could not save progress: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	DirAccess.rename_absolute(tmp, PATH)
	changed.emit()


## Copies saved values over the defaults, so new settings in a later version get defaults.
func _merge(into: Dictionary, from: Dictionary) -> void:
	for k in from:
		if into.has(k) and into[k] is Dictionary and from[k] is Dictionary:
			_merge(into[k], from[k])
		elif into.has(k):
			into[k] = from[k]


# ---------- Settings ----------

func setting(key: String) -> Variant:
	return data["settings"].get(key)


func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	save_data()


func last(key: String) -> String:
	return str(data["last"].get(key, ""))


func set_last(key: String, value: String) -> void:
	data["last"][key] = value
	save_data()


# ---------- Profile ----------

func player_name() -> String:
	var n: String = str(data["profile"]["name"]).strip_edges()
	return n if n != "" else tr("Player")


func set_profile(player: String, avatar: String, colour: int) -> void:
	data["profile"]["name"] = player.strip_edges().left(16)
	data["profile"]["avatar"] = avatar
	data["profile"]["colour"] = colour
	save_data()


func avatar() -> String:
	return str(data["profile"]["avatar"])


func avatar_colour() -> int:
	return int(data["profile"]["colour"])


func since_text() -> String:
	var parts := str(data["profile"]["since"]).split("-")
	if parts.size() < 2:
		return ""
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return "%s %s" % [months[clampi(int(parts[1]) - 1, 0, 11)], parts[0]]


# ---------- Stats ----------

## mode "computer" or "pass"; side "tigers" or "goats" (the human's side vs the computer).
func record_game(mode: String, side: String, level: String, human_won: bool) -> void:
	var s: Dictionary = data["stats"]
	s["played"] += 1
	if mode == "pass":
		s["pass_games"] += 1
		save_data()
		return
	if mode == "online":
		s["online_wins" if human_won else "online_losses"] += 1
		save_data()
		return
	var key := "tiger_" if side == "tigers" else "goat_"
	if human_won:
		s["wins"] += 1
		s[key + "wins"] += 1
		s["streak"] += 1
		s["best_streak"] = maxi(s["best_streak"], s["streak"])
		var order := ["", "easy", "medium", "hard"]
		if order.find(level) > order.find(str(s["hardest"])):
			s["hardest"] = level
	else:
		s["losses"] += 1
		s[key + "losses"] += 1
		s["streak"] = 0
	save_data()


## Any game but Tiger & Goat. outcome: "win", "loss" or "draw" (the human's result;
## in pass and play only the game count changes). Also feeds the overall totals.
func record_result(game: String, mode: String, level: String, outcome: String) -> void:
	var g: Dictionary = data["games"][game]
	var s: Dictionary = data["stats"]
	g["played"] += 1
	s["played"] += 1
	if mode == "pass":
		g["pass_games"] += 1
		s["pass_games"] += 1
	elif mode == "online":  # Like Tiger & Goat: online results don't touch the computer streak.
		if outcome == "draw":
			g["draws"] += 1
		else:
			g["wins" if outcome == "win" else "losses"] += 1
			s["online_wins" if outcome == "win" else "online_losses"] += 1
	elif outcome == "draw":
		g["draws"] += 1
	elif outcome == "win":
		g["wins"] += 1
		s["wins"] += 1
		s["streak"] += 1
		s["best_streak"] = maxi(s["best_streak"], s["streak"])
		var order := ["", "easy", "medium", "hard"]
		if order.find(level) > order.find(str(s["hardest"])):
			s["hardest"] = level
	else:
		g["losses"] += 1
		s["losses"] += 1
		s["streak"] = 0
	save_data()


## Bagh-Chal: the overall record plus wins and losses by side (vs the computer).
func record_tiger_game(game: String, mode: String, side: String, level: String, human_won: bool) -> void:
	if mode == "computer":
		var g: Dictionary = data["games"][game]
		var key := ("tiger_" if side == "tigers" else "goat_") + ("wins" if human_won else "losses")
		g[key] += 1
	record_result(game, mode, level, "win" if human_won else "loss")


## Four in a Row: the overall record plus wins and losses moving first and second (vs
## the computer). outcome: "win", "loss" or "draw".
func record_seat_game(game: String, mode: String, moved_first: bool, level: String, outcome: String) -> void:
	if mode == "computer" and outcome != "draw":
		var key := ("first_" if moved_first else "second_") + ("wins" if outcome == "win" else "losses")
		data["games"][game][key] += 1
	record_result(game, mode, level, outcome)


## Hnefatafl: the overall record plus wins and losses attacking and defending (vs the
## computer). outcome: "win", "loss" or "draw".
func record_tafl_game(game: String, mode: String, attacking: bool, level: String, outcome: String) -> void:
	if mode == "computer" and outcome != "draw":
		var key := ("attack_" if attacking else "defend_") + ("wins" if outcome == "win" else "losses")
		data["games"][game][key] += 1
	record_result(game, mode, level, outcome)


## Ludo: `place` is where you finished (0 = 1st). Against the computer only 1st counts
## as a win; every place is kept for the profile.
func record_ludo_game(mode: String, level: String, place: int) -> void:
	record_race_game("ludo", mode, level, place)


## A race game for 2 to 4 (Ludo, Snakes and Ladders, Paramapadham): `place` is where you
## finished (0 = 1st). Against the computer only 1st counts as a win; every place is kept.
func record_race_game(game: String, mode: String, level: String, place: int) -> void:
	if mode == "computer" and place >= 0:
		var places: Array = data["games"][game]["places"]
		places[clampi(place, 0, 3)] = int(places[clampi(place, 0, 3)]) + 1
	record_result(game, mode, level, "win" if place == 0 else "loss")


## A Pachisi game: a team result in Partners, a place alone (-1 if You didn't play).
func record_pachisi_game(partners: bool, mode: String, level: String, won: bool, place: int) -> void:
	if mode == "computer":
		var g: Dictionary = data["games"]["pachisi"]
		var key := ("partners_" if partners else "alone_") + ("wins" if won else "losses")
		g[key] = int(g[key]) + 1
	if partners:
		record_result("pachisi", mode, level, "win" if won else "loss")
	else:
		record_race_game("pachisi", mode, level, place)


func game_stat(game: String, key: String) -> int:
	return int(data["games"].get(game, {}).get(key, 0))


## Who moves first in the next game of `game` (0 = you / player 1): it takes turns,
## because moving first is a real edge in these games (DISCUSSION.md section 29).
func take_first(game: String) -> int:
	var g: Dictionary = data["games"][game]
	var first := int(g["next_first"])
	g["next_first"] = 1 - first
	save_data()
	return first


# ---------- Game puzzles (seed games, Bagh-Chal) ----------

const RECENT := 3
## Games with two boards share one tile on the Play tab.
const TILE := {"dots3": "dots", "dots5": "dots", "hnefatafl7": "hnefatafl", "hnefatafl11": "hnefatafl",
	"checkers_intl": "checkers", "paramapadham": "snakes"}


## Puts a game first in Jump back in on the Play tab.
func note_opened(game: String) -> void:
	var list := recent_games()
	list.erase(game)
	list.push_front(game)
	data["recent"] = list.slice(0, RECENT)
	save_data()


## The last games opened, newest first. For someone who played before these were kept, the
## games played most. Empty for a new player.
func recent_games() -> Array:
	var list: Array = (data["recent"] as Array).duplicate()
	if not list.is_empty():
		return list
	var count := {"aadupuli": int(data["stats"]["played"])}
	for id: String in data["games"]:
		var n := int(data["games"][id]["played"])
		var tile: String = TILE.get(id, id)
		count[tile] = int(count.get(tile, 0)) + n
		count["aadupuli"] -= n  # Its own record is what's left of the total.
	list = count.keys().filter(func(id: String) -> bool: return count[id] > 0)
	list.sort_custom(func(a: String, b: String) -> bool: return count[a] > count[b])
	return list.slice(0, RECENT)


func puzzles_solved(game: String) -> Array:
	return data["games"][game]["puzzles_solved"]


func solve_puzzle(game: String, id: int) -> void:
	var solved := puzzles_solved(game)
	if not solved.has(id):
		solved.append(id)
		save_data()


## The next puzzle to offer: the first unsolved one after `after_id` (in order, easiest
## first), wrapping round; once all are solved, any other one. {} if there are none.
func next_puzzle(game: String, after_id := 0) -> Dictionary:
	var all: Array = Games.puzzles(game)
	if all.is_empty():
		return {}
	var solved := puzzles_solved(game)
	var start := 0
	for i in all.size():
		if int(all[i]["id"]) == after_id:
			start = i + 1
	for k in all.size():
		var p: Dictionary = all[(start + k) % all.size()]
		if not solved.has(int(p["id"])) and int(p["id"]) != after_id:
			return p
	return all[start % all.size()]  # All solved: simply the next one round.


func stat(key: String) -> int:
	return int(data["stats"].get(key, 0))


func win_rate() -> int:
	var decided := stat("wins") + stat("losses")
	return 0 if decided == 0 else roundi(100.0 * stat("wins") / decided)


func badges() -> Array:
	return [
		{"title": "First win", "icon": "trophy", "earned": stat("wins") > 0},
		{"title": "Trapper", "icon": "lock", "earned": stat("goat_wins") > 0},
		{"title": "Hunter", "icon": "paw", "earned": stat("tiger_wins") > 0},
		{"title": "Hard win", "icon": "star", "earned": str(data["stats"]["hardest"]) == "hard"},
	]


func reset_progress() -> void:
	var profile: Dictionary = data["profile"]
	var settings: Dictionary = data["settings"]
	data = defaults()
	data["profile"] = profile
	data["settings"] = settings
	save_data()

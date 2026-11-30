extends SceneTree
## Game-length check for the Snakes and Ladders boards (BUILD_PLAN.md G8.1): plays many
## games with random dice and reports, per board, how many turns one token takes to finish,
## how long 2- and 4-player games last (to the winner, and to the end), and how often the
## ladders and snakes are used.
##   godot --headless --path game -s res://tools/snakes_sim.gd -- --games=4000

const S := preload("res://games/snakes/snakes_rules.gd")
const SECONDS_PER_ROLL := 2.2  ## The die tumbling, the hops, a climb or slide, a short pause.

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	var games := 4000
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--games="):
			games = int(arg.trim_prefix("--games="))
	_rng.seed = 808
	for board: String in [S.CLASSIC, S.PARAMAPADHAM]:
		print("== %s (%d squares)" % [board, int(S.info(board)["squares"])])
		_solo(board, games)
		for n in [2, 4]:
			_table(board, n, games)
	quit()


## One token on its own: turns to finish.
func _solo(board: String, games: int) -> void:
	var turns := []
	var uses := {}
	for g in games:
		var s := S.new_game(board, [true, false, true, false], 0)  # A second seat that never rolls.
		var t := 0
		while not s.places.has(0) and t < 2000:
			t += 1
			while true:  # One turn, with its extra rolls.
				var r := S.roll(s, _rng.randi_range(1, 6))
				if r["jump"] != "":
					var key: int = r["reached"]
					uses[key] = int(uses.get(key, 0)) + 1
				if not r["again"] or s.places.has(0):
					break
			s.turn = 0
			s.phase = S.ROLL
		turns.append(t)
	turns.sort()
	print("  alone: turns to finish  mean %.1f  median %d  10%% %d  90%% %d  longest %d" % [
		_mean(turns), turns[turns.size() / 2], turns[turns.size() / 10], turns[turns.size() * 9 / 10], turns[-1]])
	var used := []
	for key: int in uses:
		used.append("%d%s %.2f" % [key, "↑" if S.jump(board, key) > key else "↓", float(uses[key]) / games])
	used.sort()
	print("  used per game: ", ", ".join(used))


## A game for `n` players: rolls to the winner and to the end, as minutes.
func _table(board: String, n: int, games: int) -> void:
	var seats := [true, false, true, false] if n == 2 else [true, true, true, true]
	var to_first := []
	var to_end := []
	for g in games:
		var s := S.new_game(board, seats, 0)
		var rolls := 0
		var first := -1
		while not S.is_over(s) and rolls < 20000:
			S.roll(s, _rng.randi_range(1, 6))
			rolls += 1
			if first < 0 and not s.places.is_empty():
				first = rolls
		to_first.append(first)
		to_end.append(rolls)
	to_first.sort()
	to_end.sort()
	print("  %d players: to the winner %.1f min (90%% %.1f), to the end %.1f min (90%% %.1f)" % [
		n, _mean(to_first) * SECONDS_PER_ROLL / 60.0, to_first[to_first.size() * 9 / 10] * SECONDS_PER_ROLL / 60.0,
		_mean(to_end) * SECONDS_PER_ROLL / 60.0, to_end[to_end.size() * 9 / 10] * SECONDS_PER_ROLL / 60.0])


func _mean(a: Array) -> float:
	var t := 0.0
	for v: int in a:
		t += v
	return t / maxf(1.0, a.size())

extends SceneTree
## Level ladder for the Dots and Boxes computer (BUILD_PLAN.md G12.3): each pairing plays
## half its games with each level moving first, on each board size asked for.
##   godot --headless --path game -s res://tools/dots_ladder.gd -- --games=20
## --pairs=easy:random,medium:easy picks the pairings; --sizes=3,5 the boards; --ms caps
## Hard's thinking time; "random" draws any line.

const D := preload("res://games/dots/dots_rules.gd")

var _rng := RandomNumberGenerator.new()
var tuning := {}


func _init() -> void:
	var games := 20
	var ms := 0
	var sizes := [3, 5]
	var pairs := ["easy:random", "medium:easy", "hard:medium"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--games="):
			games = int(arg.trim_prefix("--games="))
		elif arg.begins_with("--ms="):
			ms = int(arg.trim_prefix("--ms="))
		elif arg.begins_with("--sizes="):
			sizes = Array(arg.trim_prefix("--sizes=").split(",")).map(func(x: String) -> int: return int(x))
		elif arg.begins_with("--set="):
			for kv: String in arg.trim_prefix("--set=").split(","):
				tuning[kv.get_slice(":", 0)] = int(kv.get_slice(":", 1))
		elif arg.begins_with("--pairs="):
			pairs = Array(arg.trim_prefix("--pairs=").split(","))
	print("Dots ladder: %d games per pairing and size%s %s" % [games, ", Hard capped at %d ms" % ms if ms > 0 else "", tuning])
	for size: int in sizes:
		for p: String in pairs:
			var lv := p.split(":")
			_match(lv[0], lv[1], size, games, ms)
	quit()


func _choose(ai: DotsOpponent, s: D.State, level: String, ms: int) -> int:
	if level == "random":
		var moves := D.legal_moves(s)
		return moves[_rng.randi_range(0, moves.size() - 1)]
	return ai.choose_move(s, level, ms)


func _match(a: String, b: String, size: int, games: int, ms: int) -> void:
	var t0 := Time.get_ticks_msec()
	var ai_a := DotsOpponent.new(31)
	var ai_b := DotsOpponent.new(47)
	ai_a.tuning = tuning  # Only the first-named level, for A/B tests.
	var exact := 0
	_rng.seed = 5
	var a_wins := [0, 0]  ## a's wins moving first, moving second
	var b_wins := 0
	var margin := 0
	var think := [0, 0]
	var worst := [0, 0]
	var turns := [0, 0]
	for g in games:
		var a_first := g % 2 == 0
		var s := D.new_game(size)
		while not D.is_over(s):
			var a_moves := (s.turn == 0) == a_first
			var who := 0 if a_moves else 1
			var t := Time.get_ticks_msec()
			var l := _choose(ai_a if a_moves else ai_b, s, a if a_moves else b, ms)
			var took := Time.get_ticks_msec() - t
			if a_moves and ai_a.exact_used:
				exact += 1
			think[who] += took
			worst[who] = maxi(worst[who], took)
			turns[who] += 1
			D.play(s, l)
		var a_seat := 0 if a_first else 1
		var a_score: int = s.score[a_seat]
		var b_score: int = s.score[1 - a_seat]
		margin += a_score - b_score
		if a_score > b_score:
			a_wins[0 if a_first else 1] += 1
		elif b_score > a_score:
			b_wins += 1
	print("  %dx%d %s vs %s: %d-%d (%s %d first, %d second), %s by %+.1f boxes a game; think %s avg %d ms worst %d, %s avg %d worst %d; %d moves from the full search (%d s)" % [
		size, size, a, b, a_wins[0] + a_wins[1], b_wins, a, a_wins[0], a_wins[1], a, float(margin) / games,
		a, think[0] / maxi(1, turns[0]), worst[0], b, think[1] / maxi(1, turns[1]), worst[1], exact, (Time.get_ticks_msec() - t0) / 1000])

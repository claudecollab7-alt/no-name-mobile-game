extends SceneTree
## Level ladder for the Hnefatafl computer (BUILD_PLAN.md G14.3). The sides aren't equal,
## so each pairing plays half its games with each level as the attackers, and the result
## is shown by side.
##   godot --headless --path game -s res://tools/hnefatafl_ladder.gd -- --size=7 --games=20
## --pairs=easy:medium,medium:hard picks the pairings; --ms caps thinking time (0: the
## level's own); --open=2 starts each game with that many random moves; --set=guard:40
## overrides scoring weights for the first-named level only (A/B tests); "dN" is a fixed
## look-ahead of N moves; "random" plays any legal move; --seed varies the games.

const H := preload("res://games/hnefatafl/hnefatafl_rules.gd")

var tuning := {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	var games := 20
	var ms := 0
	var open := 2
	var size := 7
	var seed_value := 99
	var pairs := ["easy:random", "medium:easy", "hard:medium"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--games="):
			games = int(arg.trim_prefix("--games="))
		elif arg.begins_with("--ms="):
			ms = int(arg.trim_prefix("--ms="))
		elif arg.begins_with("--open="):
			open = int(arg.trim_prefix("--open="))
		elif arg.begins_with("--size="):
			size = int(arg.trim_prefix("--size="))
		elif arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--set="):
			for kv: String in arg.trim_prefix("--set=").split(","):
				tuning[kv.get_slice(":", 0)] = int(kv.get_slice(":", 1))
		elif arg.begins_with("--pairs="):
			pairs = Array(arg.trim_prefix("--pairs=").split(","))
	print("Hnefatafl ladder on %d x %d: %d games per pairing, %d random opening moves, thinking %s %s" % [
		size, size, games, open, "capped at %d ms" % ms if ms > 0 else "at each level's own time", tuning])
	for p: String in pairs:
		var lv := p.split(":")
		_match(lv[0], lv[1], games, ms, open, size, seed_value)
	quit()


func _choose(ai: HnefataflOpponent, s: H.State, level: String, ms: int) -> int:
	if level == "random":
		var moves := H.legal_moves(s)
		return moves[_rng.randi_range(0, moves.size() - 1)]
	if level.begins_with("d"):
		return ai.search(s, int(level.substr(1)), ms if ms > 0 else 20000, 0.0, 1)
	return ai.choose_move(s, level, ms)


## Half the games `a` plays the attackers, half the king's side.
func _match(a: String, b: String, games: int, ms: int, open: int, size: int, seed_value: int) -> void:
	var t0 := Time.get_ticks_msec()
	var ai_a := HnefataflOpponent.new(31 + seed_value)
	var ai_b := HnefataflOpponent.new(47 + seed_value)
	ai_a.tuning = tuning
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_rng.seed = 5 + seed_value
	var a_wins := [0, 0]  ## a's wins as the attackers, as the king's side
	var b_wins := [0, 0]
	var draws := 0
	var reasons := {}
	var moves_total := 0
	var depth := [0, 0]
	var turns := [0, 0]
	var think := [0, 0]
	for g in games:
		var a_attacks := g % 2 == 0
		var s := H.new_game(size)
		for i in open:
			var opening := H.legal_moves(s)
			H.play(s, opening[rng.randi_range(0, opening.size() - 1)])
		var n := 0
		while not H.is_over(s):
			var a_moves := (s.turn == H.ATTACKERS) == a_attacks
			var ai := ai_a if a_moves else ai_b
			var who := 0 if a_moves else 1
			var t1 := Time.get_ticks_msec()
			ai.depth_reached = 0
			var m := _choose(ai, s, a if a_moves else b, ms)
			var took := Time.get_ticks_msec() - t1
			if not H.is_legal(s, m):
				push_error("illegal move %d" % m)
				quit(1)
				return
			H.play(s, m)
			n += 1
			think[who] = maxi(think[who], took)
			if ai.depth_reached > 0:
				depth[who] += ai.depth_reached
				turns[who] += 1
		reasons[s.reason] = int(reasons.get(s.reason, 0)) + 1
		moves_total += n
		if s.outcome == H.DRAW:
			draws += 1
		elif (s.outcome == H.WIN_0) == a_attacks:
			a_wins[0 if a_attacks else 1] += 1
		else:
			b_wins[1 if a_attacks else 0] += 1
	var half := floori(games / 2.0)
	print("%-6s vs %-6s | %-6s won %d/%d attacking, %d/%d defending | %-6s won %d/%d attacking, %d/%d defending | draws %d %s | avg %d moves | look-ahead %.1f / %.1f | longest think %d / %d ms | %ds" % [
		a, b, a, a_wins[0], games - half, a_wins[1], half, b, b_wins[0], half, b_wins[1], games - half, draws, reasons,
		floori(moves_total / float(games)), float(depth[0]) / maxi(1, turns[0]), float(depth[1]) / maxi(1, turns[1]),
		think[0], think[1], floori((Time.get_ticks_msec() - t0) / 1000.0)])

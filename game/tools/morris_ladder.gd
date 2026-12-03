extends SceneTree
## Level ladder for the Nine Men's Morris computer (BUILD_PLAN.md G11.3): each pairing
## plays half its games with each level moving first, so a level's strength shows both ways.
##   godot --headless --path game -s res://tools/morris_ladder.gd -- --games=20
## --pairs=easy:medium,medium:hard picks the pairings; --ms caps thinking time (0: the
## level's own); --open=2 starts each game with that many random moves; --set=two:20
## overrides scoring weights for the first-named level only (A/B tests); "dN" is a fixed
## look-ahead of N moves; "random" plays any legal move; "greedy" takes whenever it can.

const M := preload("res://games/morris/morris_rules.gd")

var tuning := {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	var games := 20
	var ms := 0
	var open := 2
	var pairs := ["easy:greedy", "medium:easy", "hard:medium"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--games="):
			games = int(arg.trim_prefix("--games="))
		elif arg.begins_with("--ms="):
			ms = int(arg.trim_prefix("--ms="))
		elif arg.begins_with("--open="):
			open = int(arg.trim_prefix("--open="))
		elif arg.begins_with("--set="):
			for kv: String in arg.trim_prefix("--set=").split(","):
				tuning[kv.get_slice(":", 0)] = int(kv.get_slice(":", 1))
		elif arg.begins_with("--pairs="):
			pairs = Array(arg.trim_prefix("--pairs=").split(","))
	print("Morris ladder: %d games per pairing, %d random opening moves, thinking %s %s" % [
		games, open, "capped at %d ms" % ms if ms > 0 else "at each level's own time", tuning])
	for p: String in pairs:
		var lv := p.split(":")
		_match(lv[0], lv[1], games, ms, open)
	quit()


func _choose(ai: MorrisOpponent, s: M.State, level: String, ms: int) -> int:
	var moves := M.legal_moves(s)
	if level == "random":
		return moves[_rng.randi_range(0, moves.size() - 1)]
	if level == "greedy":
		var takes := Array(moves).filter(func(m: int) -> bool: return M.take_of(m) != M.NONE)
		var pool: Array = takes if not takes.is_empty() else Array(moves)
		return pool[_rng.randi_range(0, pool.size() - 1)]
	if level.begins_with("d"):
		return ai.search(s, int(level.substr(1)), ms if ms > 0 else 20000, 0.0, 1)
	return ai.choose_move(s, level, ms)


## Half the games `a` moves first, half second.
func _match(a: String, b: String, games: int, ms: int, open: int) -> void:
	var t0 := Time.get_ticks_msec()
	var ai_a := MorrisOpponent.new(31)
	var ai_b := MorrisOpponent.new(47)
	ai_a.tuning = tuning
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	_rng.seed = 5
	var a_wins := [0, 0]  ## a's wins moving first, moving second
	var b_wins := 0
	var draws := 0
	var reasons := {}
	var moves_total := 0
	var depth := [0, 0]
	var turns := [0, 0]
	var think := [0, 0]
	for g in games:
		var a_first := g % 2 == 0
		var s := M.new_game()
		for i in open:
			var opening := M.legal_moves(s)
			M.play(s, opening[rng.randi_range(0, opening.size() - 1)])
		while not M.is_over(s):
			var a_moves := (s.turn == 0) == a_first
			var ai := ai_a if a_moves else ai_b
			var who := 0 if a_moves else 1
			var t1 := Time.get_ticks_msec()
			ai.depth_reached = 0
			var m := _choose(ai, s, a if a_moves else b, ms)
			var took := Time.get_ticks_msec() - t1
			if not M.legal_moves(s).has(m):
				push_error("illegal move %d" % m)
				quit(1)
				return
			M.play(s, m)
			think[who] = maxi(think[who], took)
			if ai.depth_reached > 0:
				depth[who] += ai.depth_reached
				turns[who] += 1
		reasons[s.reason] = int(reasons.get(s.reason, 0)) + 1
		moves_total += s.moves_played
		if s.outcome == M.DRAW:
			draws += 1
		elif (s.outcome == M.WIN_0) == a_first:
			a_wins[0 if a_first else 1] += 1
		else:
			b_wins += 1
	var half := floori(games / 2.0)
	print("%-6s vs %-6s | %-6s won %d/%d first, %d/%d second | %-6s won %d | draws %d %s | avg %d moves | look-ahead %.1f / %.1f | longest think %d / %d ms | %ds" % [
		a, b, a, a_wins[0], games - half, a_wins[1], half, b, b_wins, draws, reasons,
		floori(moves_total / float(games)), float(depth[0]) / maxi(1, turns[0]), float(depth[1]) / maxi(1, turns[1]),
		think[0], think[1], floori((Time.get_ticks_msec() - t0) / 1000.0)])

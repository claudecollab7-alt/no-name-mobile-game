extends SceneTree
## Level ladder for the Fanorona computer (BUILD_PLAN.md G13.3): each pairing plays half
## its games with each level moving first, so a level's strength shows both ways.
##   godot --headless --path game -s res://tools/fanorona_ladder.gd -- --games=20
## --pairs=easy:medium,medium:hard picks the pairings; --ms caps thinking time (0: the
## level's own); --open=2 starts each game with that many random turns; --set=strong:5
## overrides scoring weights for the first-named level only (A/B tests); "dN" is a fixed
## look-ahead of N turns; "random" plays any legal turn; "greedy" takes the most it can.

const F := preload("res://games/fanorona/fanorona_rules.gd")

var tuning := {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	var games := 20
	var ms := 0
	var open := 2
	var pairs := ["easy:random", "greedy:easy", "medium:easy", "hard:medium"]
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
	print("Fanorona ladder: %d games per pairing, %d random opening turns, thinking %s %s" % [
		games, open, "capped at %d ms" % ms if ms > 0 else "at each level's own time", tuning])
	for p: String in pairs:
		var lv := p.split(":")
		_match(lv[0], lv[1], games, ms, open)
	quit()


func _choose(ai: FanoronaOpponent, s: F.State, level: String, ms: int) -> PackedInt32Array:
	if level == "random" or level == "greedy":
		ai._load(s)
		var turns: Array = ai._turns(s.turn)
		if level == "greedy":
			var most := 0
			for t: Array in turns:
				most = maxi(most, (t[3] as PackedInt32Array).size())
			turns = turns.filter(func(t: Array) -> bool: return (t[3] as PackedInt32Array).size() == most)
		return turns[_rng.randi_range(0, turns.size() - 1)][0]
	if level.begins_with("d"):
		return ai.search(s, int(level.substr(1)), ms if ms > 0 else 20000, 0.0, 1)
	return ai.choose_turn(s, level, ms)


## Plays a whole turn, checking each step is legal and the turn passes at its end.
func _play_turn(s: F.State, steps: PackedInt32Array) -> bool:
	var who := s.turn
	for m in steps:
		if not F.legal_moves(s).has(m):
			push_error("illegal step %d" % m)
			return false
		F.play(s, m)
	if s.turn == who and not F.is_over(s):
		push_error("the turn did not end")
		return false
	return true


## Half the games `a` moves first, half second.
func _match(a: String, b: String, games: int, ms: int, open: int) -> void:
	var t0 := Time.get_ticks_msec()
	var ai_a := FanoronaOpponent.new(31)
	var ai_b := FanoronaOpponent.new(47)
	ai_a.tuning = tuning
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	_rng.seed = 5
	var a_wins := [0, 0]  ## a's wins moving first, moving second
	var b_wins := 0
	var draws := 0
	var reasons := {}
	var turns_total := 0
	var depth := [0, 0]
	var turns := [0, 0]
	var think := [0, 0]
	for g in games:
		var a_first := g % 2 == 0
		var s := F.new_game()
		for i in open:
			ai_a._load(s)
			var opening: Array = ai_a._turns(s.turn)
			_play_turn(s, opening[rng.randi_range(0, opening.size() - 1)][0])
		var n := 0
		while not F.is_over(s):
			var a_moves := (s.turn == 0) == a_first
			var ai := ai_a if a_moves else ai_b
			var who := 0 if a_moves else 1
			var t1 := Time.get_ticks_msec()
			ai.depth_reached = 0
			var steps := _choose(ai, s, a if a_moves else b, ms)
			var took := Time.get_ticks_msec() - t1
			if not _play_turn(s, steps):
				quit(1)
				return
			n += 1
			think[who] = maxi(think[who], took)
			if ai.depth_reached > 0:
				depth[who] += ai.depth_reached
				turns[who] += 1
		reasons[s.reason] = int(reasons.get(s.reason, 0)) + 1
		turns_total += n
		if s.outcome == F.DRAW:
			draws += 1
		elif (s.outcome == F.WIN_0) == a_first:
			a_wins[0 if a_first else 1] += 1
		else:
			b_wins += 1
	var half := floori(games / 2.0)
	print("%-6s vs %-6s | %-6s won %d/%d first, %d/%d second | %-6s won %d | draws %d %s | avg %d turns | look-ahead %.1f / %.1f | longest think %d / %d ms | %ds" % [
		a, b, a, a_wins[0], games - half, a_wins[1], half, b, b_wins, draws, reasons,
		floori(turns_total / float(games)), float(depth[0]) / maxi(1, turns[0]), float(depth[1]) / maxi(1, turns[1]),
		think[0], think[1], floori((Time.get_ticks_msec() - t0) / 1000.0)])

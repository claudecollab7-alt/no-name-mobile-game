extends SceneTree
## Game-length check for Dayakattam (BUILD_PLAN.md G9.1): plays many games with real
## stick-dice throws and simple players (capture when you can, bring a token in, else move
## the token furthest behind or a random one), and reports throws per game, minutes, and
## how long players wait for their first capture (until then they can't go in, D99).
##   godot --headless --path game -s res://tools/dayakattam_sim.gd -- --games=2000

const D := preload("res://games/dayakattam/dayakattam_rules.gd")
const SECONDS_PER_THROW := 2.4  ## The sticks tumbling, a choice, the hops.

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	var games := 2000
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--games="):
			games = int(arg.trim_prefix("--games="))
	_rng.seed = 909
	var counts := [0, 0, 0, 0, 0, 0, 0]
	for i in 160000:
		counts[D.THROWS.find(_throw())] += 1
	print("throws 1,2,3,4,5,6,12: ", counts.map(func(n: int) -> String: return "%.3f" % (n / 160000.0)))
	for n in [2, 4]:
		var seats := [true, false, true, false] if n == 2 else [true, true, true, true]
		var lengths := []
		var first_cut := []
		var stuck := 0
		for g in games:
			var s := D.new_game(seats, 0)
			var throws := 0
			var cut_at := {}
			while not D.is_over(s) and throws < 6000:
				throws += 1
				if D.roll(s, _throw()) != "move":
					continue
				D.move(s, _choose(s))
				for c in D.players(s):
					if s.cut[c] and not cut_at.has(c):
						cut_at[c] = throws
			if not D.is_over(s):
				stuck += 1
			lengths.append(throws)
			for c in D.players(s):
				first_cut.append(int(cut_at.get(c, throws)))
		lengths.sort()
		first_cut.sort()
		print("%d players: throws mean %.0f median %d 90%% %d longest %d  (~%.1f min, 90%% %.1f)  unfinished %d" % [
			n, _mean(lengths), lengths[lengths.size() / 2], lengths[lengths.size() * 9 / 10], lengths[-1],
			_mean(lengths) * SECONDS_PER_THROW / 60.0, lengths[lengths.size() * 9 / 10] * SECONDS_PER_THROW / 60.0, stuck])
		print("   first capture after throws: median %d, 90%% %d" % [first_cut[first_cut.size() / 2], first_cut[first_cut.size() * 9 / 10]])
	quit()


## Two sticks, each blank / 1 / 2 / 3.
func _throw() -> int:
	return D.throw_value(_rng.randi_range(0, 3), _rng.randi_range(0, 3))


func _choose(s: D.State) -> int:
	var moves := D.legal_moves(s)
	for t in moves:  # A capture first.
		var to := D.target(s, s.turn, t, s.dice)
		if to >= 0 and to < D.HOME and not D.is_safe(D.cell(s.turn, to)):
			for c in D.COLOURS:
				if c != s.turn and s.seats[c]:
					for k in D.TOKENS:
						var p: int = s.tokens[c][k]
						if p >= 0 and p < D.HOME and D.cell(c, p) == D.cell(s.turn, to):
							return t
	for t in moves:  # Bring a token in.
		if s.tokens[s.turn][t] == D.YARD:
			return t
	return moves[_rng.randi_range(0, moves.size() - 1)]


func _mean(a: Array) -> float:
	var t := 0.0
	for v: int in a:
		t += v
	return t / maxf(1.0, a.size())

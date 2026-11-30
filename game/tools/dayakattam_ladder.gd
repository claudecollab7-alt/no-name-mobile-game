extends SceneTree
## Level ladder for the Dayakattam computer (BUILD_PLAN.md G9.3), as Ludo's: in 2-player
## games the two levels sit opposite and the first player is drawn at random; in 4-player
## games the first-named level takes one seat (in turn round the board) against three of
## the other, so equal levels would win 25%. Throws use the real stick odds.
##   godot --headless --path game -s res://tools/dayakattam_ladder.gd -- --games=400 --players=2
## --pairs=medium:easy,hard:medium picks pairings ("random" moves any token);
## --set=cut:20,risk:1.5 overrides scoring for the first-named level only (A/B tests).

const D := preload("res://games/dayakattam/dayakattam_rules.gd")


func _init() -> void:
	var games := 400
	var players := [2, 4]
	var seed_value := 1
	var tuning := {}
	var pairs := ["easy:random", "medium:easy", "hard:medium"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--games="):
			games = int(arg.trim_prefix("--games="))
		elif arg.begins_with("--players="):
			players = [int(arg.trim_prefix("--players="))]
		elif arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--set="):
			for kv: String in arg.trim_prefix("--set=").split(","):
				tuning[kv.get_slice(":", 0)] = float(kv.get_slice(":", 1))
		elif arg.begins_with("--pairs="):
			pairs = Array(arg.trim_prefix("--pairs=").split(","))
	print("Dayakattam ladder: %d games per pairing %s" % [games, tuning])
	for n: int in players:
		for p: String in pairs:
			var lv := p.split(":")
			var dice := RandomNumberGenerator.new()
			dice.seed = seed_value
			var a := DayakattamOpponent.new(seed_value * 7 + 1)
			a.tuning = tuning
			var b := DayakattamOpponent.new(seed_value * 7 + 2)
			var wins := 0
			var throws := 0
			var started := Time.get_ticks_msec()
			for g in games:
				var seats := [true, false, true, false] if n == 2 else [true, true, true, true]
				var a_seat := (g % 2) * 2 if n == 2 else g % 4
				var s := D.new_game(seats, [0, 2][dice.randi_range(0, 1)] if n == 2 else dice.randi_range(0, 3))
				var guard := 0
				while not D.is_over(s) and guard < 20000:
					guard += 1
					if s.phase == D.ROLL:
						D.roll(s, D.throw_value(dice.randi_range(0, 3), dice.randi_range(0, 3)))
						throws += 1
						continue
					var mine := s.turn == a_seat
					var level: String = lv[0] if mine else lv[1]
					var ai: DayakattamOpponent = a if mine else b
					var t := -1
					if level == "random":
						var moves := D.legal_moves(s)
						t = moves[dice.randi_range(0, moves.size() - 1)]
					else:
						t = ai.choose_token(s, level)
					D.move(s, t)
				if D.winner(s) == a_seat:
					wins += 1
			print("  %d players  %-7s vs %-7s  %s wins %5.1f%%  (fair: %d%%)  %.0f throws a game  %d ms" % [
				n, lv[0], lv[1], lv[0], 100.0 * wins / games, 50 if n == 2 else 25, float(throws) / games, Time.get_ticks_msec() - started])
	quit()

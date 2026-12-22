extends SceneTree
## Level ladder for the Pachisi computer (BUILD_PLAN.md G15.3), as Dayakattam's. Alone with
## 2 players the two levels sit opposite and the first player is drawn at random; alone
## with 4, the first-named level takes one seat (in turn round the board) against three of
## the other, so equal levels would win 25%. In Partners the first-named level plays one
## team (both its colours) against the other level's team, so equal levels would win 50%.
## Throws use the real shell odds.
##   godot --headless --path game -s res://tools/pachisi_ladder.gd -- --games=200 --mode=partners
## --mode=alone2|alone4|partners; --pairs=medium:easy,hard:medium picks pairings ("random"
## moves any piece); --set=risk:1.5,lag:0.3 overrides scoring for the first-named level only.

const P := preload("res://games/pachisi/pachisi_rules.gd")


func _init() -> void:
	var games := 200
	var modes := ["alone2", "alone4", "partners"]
	var seed_value := 1
	var tuning := {}
	var pairs := ["easy:random", "medium:easy", "hard:medium"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--games="):
			games = int(arg.trim_prefix("--games="))
		elif arg.begins_with("--mode="):
			modes = [arg.trim_prefix("--mode=")]
		elif arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--set="):
			for kv: String in arg.trim_prefix("--set=").split(","):
				tuning[kv.get_slice(":", 0)] = float(kv.get_slice(":", 1))
		elif arg.begins_with("--pairs="):
			pairs = Array(arg.trim_prefix("--pairs=").split(","))
	print("Pachisi ladder: %d games per pairing %s" % [games, tuning])
	for mode: String in modes:
		for p: String in pairs:
			var lv := p.split(":")
			var dice := RandomNumberGenerator.new()
			dice.seed = seed_value
			var a := PachisiOpponent.new(seed_value * 7 + 1)
			a.tuning = tuning
			var b := PachisiOpponent.new(seed_value * 7 + 2)
			var wins := 0
			var throws := 0
			var passes := 0
			var unfinished := 0
			var started := Time.get_ticks_msec()
			for g in games:
				var partners := mode == "partners"
				var seats := [true, false, true, false] if mode == "alone2" else [true, true, true, true]
				var a_seat := (g % 2) * 2 if mode == "alone2" else (g % 2 if partners else g % 4)
				var first: int = [0, 2][dice.randi_range(0, 1)] if mode == "alone2" else dice.randi_range(0, 3)
				var s := P.new_game(partners, seats, first)
				var guard := 0
				while not P.is_over(s) and guard < 5000:
					guard += 1
					if s.phase == P.ROLL:
						var up := 0
						for k in 6:
							up += dice.randi_range(0, 1)
						P.roll(s, P.shells_value(up))
						throws += 1
						continue
					var mine := s.turn == a_seat or (partners and s.turn == P.partner(a_seat))
					var level: String = lv[0] if mine else lv[1]
					var ai: PachisiOpponent = a if mine else b
					var t := -1
					if level == "random":
						var moves := P.legal_moves(s)
						t = moves[dice.randi_range(0, moves.size() - 1)]
					else:
						t = ai.choose_token(s, level)
					if t == PachisiOpponent.PASS:
						passes += 1
						P.pass_throw(s)
					else:
						P.move(s, t)
				if not P.is_over(s):
					unfinished += 1
				elif P.has_won(s, a_seat):
					wins += 1
			print("  %-8s %-7s vs %-7s  %s wins %5.1f%%  (fair: %d%%)  %.0f throws a game  %.1f passes  %d unfinished  %d ms" % [
				mode, lv[0], lv[1], lv[0], 100.0 * wins / games, {"alone2": 50, "alone4": 25, "partners": 50}[mode],
				float(throws) / games, float(passes) / games, unfinished, Time.get_ticks_msec() - started])
	quit()

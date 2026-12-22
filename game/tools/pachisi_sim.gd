extends SceneTree
## Game-length check for Pachisi (BUILD_PLAN.md G15.1): plays many games with fair cowrie
## throws and simple players, and reports throws per game, minutes, and how the throws are
## used. Players: "simple" captures when it can, brings a piece out on a grace while it
## has fewer than two out, keeps off squares a rival is close behind when it can, else
## moves the piece furthest ahead that isn't safe; "random" picks any piece.
##   godot --headless --path game -s res://tools/pachisi_sim.gd -- --games=400 --mode=partners --pieces=4 --player=simple

const P := preload("res://games/pachisi/pachisi_rules.gd")
const SECONDS_PER_THROW := 2.4  ## The shells falling, a choice, the hops (as Dayakattam).
const LIMIT := 20000

var _rng := RandomNumberGenerator.new()
var _player := "simple"


func _init() -> void:
	var games := 400
	var mode := "partners"
	var pieces := 4
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--games="):
			games = int(arg.trim_prefix("--games="))
		elif arg.begins_with("--mode="):
			mode = arg.trim_prefix("--mode=")
		elif arg.begins_with("--pieces="):
			pieces = int(arg.trim_prefix("--pieces="))
		elif arg.begins_with("--player="):
			_player = arg.trim_prefix("--player=")
	_rng.seed = 1515 + pieces * 7 + mode.length()
	var seats: Array = {"partners": [true, true, true, true], "alone4": [true, true, true, true], "alone2": [true, false, true, false], "alone3": [true, true, true, false]}[mode]
	var lengths := []
	var stuck := 0
	var passes := 0
	var all_throws := 0
	var captures := 0
	var red_team := 0
	for g in games:
		var s := P.new_game(mode == "partners", seats, g % 4, pieces)
		var throws := 0
		while not P.is_over(s) and throws < LIMIT:
			throws += 1
			if P.roll(s, _throw()) != "move":
				passes += 1
				continue
			var r := P.move(s, _choose(s))
			captures += (r["captured"] as Array).size()
		if not P.is_over(s):
			stuck += 1
		elif s.partners and s.team_won == 0:
			red_team += 1
		lengths.append(throws)
		all_throws += throws
	lengths.sort()
	var mean := all_throws / float(games)
	print("%s, %d pieces, %s players: throws mean %.0f median %d 90%% %d longest %d (~%.0f min, 90%% %.0f) unfinished %d" % [
		mode, pieces, _player, mean, lengths[games / 2], lengths[games * 9 / 10], lengths[-1],
		mean * SECONDS_PER_THROW / 60.0, lengths[games * 9 / 10] * SECONDS_PER_THROW / 60.0, stuck])
	print("   throws with no move %.0f%%, captures a game %.1f%s" % [100.0 * passes / all_throws, captures / float(games),
		", red and green won %.0f%%" % (100.0 * red_team / games) if mode == "partners" else ""])
	quit()


func _throw() -> int:
	var up := 0
	for k in 6:
		up += _rng.randi_range(0, 1)
	return P.shells_value(up)


func _choose(s: P.State) -> int:
	var moves := P.legal_moves(s)
	if _player == "random":
		return moves[_rng.randi_range(0, moves.size() - 1)]
	var me := s.turn
	var out := 0
	for t in s.tokens_each:
		if s.tokens[me][t] >= 0 and s.tokens[me][t] < P.HOME:
			out += 1
	var best := moves[0]
	var best_score := -1e9
	for t in moves:
		var from: int = s.tokens[me][t]
		var to := P.target(s, me, t, s.dice)
		var score := 0.0
		if to == P.HOME:
			score += 500
		elif to >= 0:
			var at := P.cell(me, to)
			if not P.is_castle(at) and P.rival_at(s, me, at):
				score += 1000
			if from == P.CHARKONI:
				score += 300 if out < 2 else -50
			if _threatened(s, me, to):
				score -= 200
			if from >= 0 and from < P.HOME and _threatened(s, me, from):
				score += 150
			score += to * 0.5
		score += _rng.randf()
		if score > best_score:
			best_score = score
			best = t
	return best


## Whether a rival piece stands 2 to 6, 10 or 25 squares behind `pos` on the loop.
func _threatened(s: P.State, me: int, pos: int) -> bool:
	if pos < P.TIP or pos >= P.BACK:
		return false
	var at := P.cell(me, pos)
	if P.is_castle(at):
		return false
	for c in P.COLOURS:
		if not s.seats[c] or not P.rivals(s, me, c):
			continue
		for t in s.tokens_each:
			var p: int = s.tokens[c][t]
			for v in P.THROWS:
				if p >= 0 and p + v < P.HOME and P.cell(c, p + v) == at:
					return true
	return false

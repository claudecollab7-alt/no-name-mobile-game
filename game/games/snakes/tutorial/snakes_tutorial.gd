class_name SnakesTutorial
extends RefCounted
## The Snakes and Ladders walkthrough (BUILD_PLAN.md G8.6, DISCUSSION.md section 35): one
## short lesson on the classic board in four steps. There are no choices in the game, so
## each step just sets up a position, rolls the number it needs when you tap the die (the
## only place the die isn't random, and the lesson says so), and says what happened.
## Data only: shell/screens/snakes_tutorial_screen.gd runs it. You are always Red, against
## Yellow, and it is always your roll.

const S := preload("res://games/snakes/snakes_rules.gd")


## Each step: title, text, done; red and yellow: squares (0 off the board); roll; and
## check: what the roll must do ("move", "ladder", "snake", "finish"), checked by the tests.
static func steps() -> Array:
	return [
		{
			"title": "Roll and move",
			"text": "You're Red. Tap the die: your token moves that many squares, starting at square 1.",
			"red": 0, "yellow": 0, "roll": 5, "check": "move",
			"done": "Your token moved 5 squares. The squares wind back and forth up the board.",
		},
		{
			"title": "Ladders lift you up",
			"text": "A ladder starts on square 3. Tap the die to land on its foot.",
			"red": 1, "yellow": 9, "roll": 2, "check": "ladder",
			"done": "You climbed from 3 all the way to 22! Ladders always take you up.",
		},
		{
			"title": "Snakes pull you down",
			"text": "Snake heads are bad luck. This roll lands you on one: tap the die and see.",
			"red": 14, "yellow": 22, "roll": 3, "check": "snake",
			"done": "The snake on 17 took you down to 6. It's all luck, so roll on and climb again.",
		},
		{
			"title": "Finish on the exact number",
			"text": "You're on 97 and need exactly 3 to reach 100. A bigger roll goes to the end and bounces back.",
			"red": 97, "yellow": 60, "roll": 3, "check": "finish",
			"done": "Exactly 3: you reached 100 first and win! A 6 also earns another roll, and on Paramapadham you begin with a 1.",
		},
	]


## The position for a step: Red against Yellow on the classic board, Red to roll.
static func position(step: Dictionary) -> S.State:
	var s := S.new_game(S.CLASSIC, [true, false, true, false], 0)
	s.pos[0] = int(step["red"])
	s.pos[2] = int(step["yellow"])
	return s


## True if `r` (S.roll()'s result for the step's roll) did what the step teaches.
static func did(step: Dictionary, r: Dictionary) -> bool:
	match str(step["check"]):
		"move":
			return r["result"] == "move" and r["jump"] == "" and int(r["to"]) == int(step["red"]) + int(step["roll"])
		"ladder":
			return r["jump"] == "ladder"
		"snake":
			return r["jump"] == "snake"
		"finish":
			return bool(r["finished"])
	return false

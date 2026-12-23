class_name Games
extends RefCounted
## What the app says about each game: name, one-liners and the rules card.
## Seed games are in SOWING; the tiger-and-goat games (one engine, two boards) in TIGER;
## the square-grid games in GRID.

const S := preload("res://games/sowing/sowing_rules.gd")

const SOWING := {
	"kalah": {
		"title": "Mancala",
		"line": "Sow and capture  ·  2 players  ·  about 5 min",
		"short": "Sow and capture",
		"about": "Sow seeds round the board and collect the most in your store. Land in your store to go again; land in an empty pit to capture.",
		"rules": [
			["Sow", "Pick up all the seeds in one of your pits and drop them one by one into the next pits, going anticlockwise. Your store is on the way; your opponent's is skipped."],
			["Go again", "If your last seed lands in your store, you play again."],
			["Capture", "If your last seed lands in an empty pit on your side, you take it and every seed in the pit opposite."],
			["Game end", "When one side runs out of seeds, each player keeps the seeds on their own side. Most seeds wins."],
		],
	},
	"pallanguzhi": {
		"title": "Pallanguzhi",
		"line": "Keep sowing, then capture  ·  2 players  ·  about 6 min",
		"short": "Keep sowing",
		"about": "A South Indian seed game with fourteen pits. Your sowing keeps going from pit to pit until it stops at an empty one, then you capture the pit beyond it.",
		"rules": [
			["Sow", "Pick up all the seeds in one of your pits and drop them one by one into the next pits, going anticlockwise round both rows."],
			["Keep going", "When your last seed drops, pick up all the seeds in the next pit and keep sowing."],
			["Capture", "If the next pit is empty, take every seed in the pit after it. Then your turn ends."],
			["Pasu", "Whenever a pit reaches exactly 6 seeds, the player whose side it is on takes them at once."],
			["Game end", "When the player to move has no seeds, the game ends. Seeds left go to the side they are on. Most seeds wins."],
		],
	},
	"oware": {
		"title": "Oware",
		"line": "Capture 2s and 3s  ·  2 players  ·  about 6 min",
		"short": "Capture 2s and 3s",
		"about": "West Africa's great seed game, played from Ghana to the Caribbean. Sow round twelve pits and capture wherever your last seed makes 2 or 3 on your opponent's side.",
		"rules": [
			["Sow", "Pick up all the seeds in one of your pits and drop them one by one into the next pits, going anticlockwise. With 12 or more, skip the pit you started from."],
			["Capture", "If your last seed lands on your opponent's side and makes 2 or 3, take them. Also take the pits just before it on their side, as long as each has 2 or 3."],
			["Grand slam", "A move that would take every seed your opponent has can be played, but it captures nothing."],
			["Feed", "If your opponent has no seeds, you must give them some. If no move can, the game ends and you keep the seeds on your side."],
			["Game end", "More than half the seeds (25) wins; 24 each is a draw. If a position comes round again, each player keeps the seeds on their side."],
		],
	},
}


## Square-grid games. Rules rows are [heading, text], as for the seed games.
const GRID := {
	"fourinrow": {
		"title": "Four in a Row",
		"line": "Line up four  ·  2 players  ·  about 3 min",
		"short": "Line up four",
		"about": "Take turns dropping discs into an upright frame. Line up four of yours across, up and down, or diagonally before your opponent does.",
		"lessons": true,
		"rules": [
			["Drop a disc", "On your turn, drop one disc into any column that isn't full. It falls to the lowest empty space."],
			["Four in a row", "The first to line up four of their discs wins: across, up and down, or diagonally."],
			["Full board", "If all 42 spaces fill up without four in a row, the game is a draw."],
			["Moving first", "Orange always moves first. Moving first is an advantage, so choose who starts before each game."],
		],
	},
	"reversi": {
		"title": "Reversi",
		"line": "Trap and flip  ·  2 players  ·  about 8 min",
		"short": "Trap and flip",
		"about": "Place discs to trap lines of your opponent's discs between yours, and every trapped disc flips to your colour. When the board fills up, most discs wins.",
		"lessons": true,
		"tutorial": "res://shell/screens/reversi_tutorial_screen.gd",
		"rules": [
			["Trap to flip", "Place a disc so that one or more straight lines of your opponent's discs sit between it and another of yours: across, up and down, or diagonally. Every trapped disc flips to your colour."],
			["Every move flips", "A move must flip at least one disc. The glowing dots show where you can play."],
			["No move? Pass", "If you have nowhere to play, you pass and your opponent goes again."],
			["Game end", "When neither player can move, usually with the board full, the game ends. Most discs wins; equal is a draw."],
			["Moving first", "Orange always moves first. Choose who starts before each game."],
		],
	},
	"checkers": {
		"title": "Checkers",
		"rules_name": "English",
		"line": "Jump and crown  ·  2 players  ·  about 10 min",
		"short": "Jump and crown",
		"about": "Move your pieces diagonally across the board and jump your opponent's pieces to take them. Reach the far side to be crowned a king. Take every piece, or leave them no move, to win.",
		"lessons": true,
		"tutorial": "res://shell/screens/checkers_tutorial_screen.gd",
		"rules": [
			["Move", "Men move one square diagonally forward, onto the dark squares only."],
			["Jump to capture", "Jump diagonally over an opponent's piece onto the empty square beyond to take it. Men jump forward only. Capturing is your choice, but once you jump you must keep jumping while you can."],
			["Kings", "Reach the far row and your man is crowned a king; the move ends there. Kings move and jump one square in any diagonal direction."],
			["Winning", "Take all your opponent's pieces, or leave them with no move."],
			["Draws", "The same position three times, or 50 moves in a row with no capture and no man moved, is a draw."],
		],
	},
	"checkers_intl": {
		"title": "International Checkers",
		"rules_name": "International",
		"line": "Jump and crown  ·  2 players  ·  about 8 min",
		"short": "Flying kings",
		"about": "Checkers as played in much of the world: men may also jump backwards, and kings fly along whole diagonals. Take every piece, or leave them no move, to win.",
		"lessons": true,
		"tutorial": "res://shell/screens/checkers_tutorial_screen.gd",
		"rules": [
			["Move", "Men move one square diagonally forward, onto the dark squares only."],
			["Jump to capture", "Jump diagonally over an opponent's piece onto the empty square beyond. Men may jump forwards or backwards. Capturing is your choice, but once you jump you must keep jumping while you can. Taken pieces are lifted off when the move ends."],
			["Flying kings", "A man that ends its move on the far row is crowned. Kings move any distance along a diagonal, and can jump a piece from afar, landing on any empty square beyond it."],
			["Winning", "Take all your opponent's pieces, or leave them with no move."],
			["Draws", "The same position three times, or 50 moves in a row with no capture and no man moved, is a draw."],
		],
	},
	"morris": {
		"title": "Nine Men's Morris",
		"line": "Make mills  ·  2 players  ·  about 8 min",
		"short": "Line up three, take a stone",
		"about": "One of the oldest board games still played. Place your nine stones, then move them along the lines. Line up three to make a mill and take one of your opponent's stones. Leave them two stones, or no move, to win.",
		"lessons": true,
		"tutorial": "res://shell/screens/morris_tutorial_screen.gd",
		"rules": [
			["Place", "Take turns placing your nine stones, one at a time, on any empty point."],
			["Move", "Once all are placed, move one of your stones along a line to the next point, if it is empty."],
			["Make a mill", "Three of your stones in a row along a line is a mill. Each time you make one, take one of your opponent's stones. Stones in a mill are safe, unless all their stones are in mills."],
			["Fly", "Down to three stones, you may move a stone to any empty point."],
			["Winning", "Leave your opponent with two stones, or with no move on their turn."],
			["Draws", "The same position three times, or 50 moves each with no stone taken, is a draw."],
			["Moving first", "Light always moves first. Choose who starts before each game."],
		],
	},
	# Fanorona (D113-D116): the full 5 x 9 board.
	"fanorona": {
		"title": "Fanorona",
		"line": "Capture whole rows  ·  2 players  ·  about 10 min",
		"short": "Capture whole rows at once",
		"about": "Madagascar's national game. Step towards a row of stones, or away from it, and take the whole row. Keep capturing with the same stone for as long as you can. Take every stone, or leave your opponent no move, to win.",
		"tutorial": "res://shell/screens/fanorona_tutorial_screen.gd",
		"rules": [
			["Step", "Move one of your stones along a line to the next empty point."],
			["Capture by approach", "Step towards an enemy stone, so it is next on the same line, and take it with every enemy stone in an unbroken row behind it."],
			["Capture by withdrawal", "Step straight away from an enemy stone next to you, and take it with the unbroken row behind it. If a step could capture both ways, tap the row you want."],
			["You must capture", "If any capture is possible, your turn has to start with one."],
			["Keep going", "After a capture the same stone may capture again, or you can stop. It can't go back to a point it has been on this turn, or move the same way twice running."],
			["Winning", "Take all your opponent's stones, or leave them with no move on their turn."],
			["Draws", "The same position three times, or 50 moves each with no stone taken, is a draw."],
			["Moving first", "Light always moves first. Choose who starts before each game."],
		],
	},
	# Hnefatafl (D117-D120): one card, two boards, each with its own record.
	"hnefatafl11": {
		"title": "Hnefatafl",
		"rules_name": "11 × 11",
		"line": "Viking chess  ·  2 players  ·  about 20 min",
		"short": "Viking chess: help the king escape",
		"about": "The board game of the Vikings. The king and his defenders start in the middle, surrounded by twice as many attackers. The king wins by reaching a corner; the attackers win by capturing him. The full game on the big board, with the Copenhagen rules.",
		"tutorial": "res://shell/screens/hnefatafl_tutorial_screen.gd",
		"rules": [
			["Two sides", "The attackers (dark) move first and try to capture the king. The king's side (light) tries to get him to a corner."],
			["Move", "Every piece, the king too, slides any number of empty squares along a row or column, like a rook in chess. Nothing jumps."],
			["Capture", "Trap an enemy piece between two of yours, in a row or a column, to take it. Moving in between two enemies is safe. The king helps to capture."],
			["Special squares", "Only the king may stop on the throne in the middle or on the four corners. Others may slide across the empty throne. Corners count as an enemy to both sides, and so does the empty throne."],
			["Capturing the king", "The king is captured with attackers on all four sides, or on three sides with the empty throne on the fourth. He can't be captured on the edge."],
			["Shieldwall", "Two or more pieces side by side on the edge, each with an enemy in front, are all taken when you close both ends of the row. The king isn't taken this way."],
			["Exit fort", "The king's side also wins when the king is on the edge, can still move, and his defenders wall him in so that no attacker could ever break in."],
			["Ring", "The attackers also win by surrounding the king and every defender with an unbroken ring."],
			["Other endings", "A player who can't move loses. If a position comes up for the third time, the king's side loses. 50 moves each with nothing captured is a draw."],
		],
	},
	"hnefatafl7": {
		"title": "Hnefatafl",
		"rules_name": "7 × 7",
		"line": "Viking chess  ·  2 players  ·  about 8 min",
		"short": "Viking chess: help the king escape",
		"about": "The board game of the Vikings. The king and his defenders start in the middle, surrounded by twice as many attackers. The king wins by reaching a corner; the attackers win by capturing him. A quick game on the small board, known as Brandubh.",
		"tutorial": "res://shell/screens/hnefatafl_tutorial_screen.gd",
		"rules": [
			["Two sides", "The attackers (dark) move first and try to capture the king. The king's side (light) tries to get him to a corner."],
			["Move", "Every piece, the king too, slides any number of empty squares along a row or column, like a rook in chess. Nothing jumps."],
			["Capture", "Trap an enemy piece between two of yours, in a row or a column, to take it. Moving in between two enemies is safe. The king helps to capture."],
			["Special squares", "Only the king may stop on the throne in the middle or on the four corners. Others may slide across the empty throne. Corners count as an enemy to both sides, and so does the empty throne."],
			["Capturing the king", "On this board the king is captured like any other piece, between two attackers or an attacker and a corner. On his throne it takes attackers on all four sides."],
			["Ring", "The attackers also win by surrounding the king and every defender with an unbroken ring."],
			["Other endings", "A player who can't move loses. If a position comes up for the third time, the king's side loses. 50 moves each with nothing captured is a draw."],
		],
	},
	# Dots and Boxes (D109, D110): one card, two boards, each with its own record.
	"dots3": {
		"title": "Dots and Boxes",
		"rules_name": "3 × 3",
		"line": "Close the boxes  ·  2 players  ·  about 3 min",
		"short": "Draw lines, close boxes",
		"about": "The pen-and-paper classic. Take turns joining two dots with a line. Close a box and it's yours, and you go again. Most boxes wins. A quick game on nine boxes.",
		"tutorial": "res://shell/screens/dots_tutorial_screen.gd",
		"rules": [
			["Draw a line", "Take turns drawing one line between two dots next to each other, across or down. Tap near the gap to draw it."],
			["Close a box", "Draw the fourth side of a box and it's yours. One line can close two boxes."],
			["Go again", "After closing a box you must draw another line. A line that closes nothing ends your turn."],
			["Careful with third sides", "A line that gives a box its third side lets your opponent close it. Near the end, every line does, so think about which boxes you give away."],
			["Winning", "When every line is drawn, whoever has more boxes wins. There are no draws."],
			["Moving first", "Red always moves first. Choose who starts before each game."],
		],
	},
	"dots5": {
		"title": "Dots and Boxes",
		"rules_name": "5 × 5",
		"line": "Close the boxes  ·  2 players  ·  about 8 min",
		"short": "Draw lines, close boxes",
		"about": "The pen-and-paper classic. Take turns joining two dots with a line. Close a box and it's yours, and you go again. Most boxes wins. The full game on 25 boxes, where the long chains decide it.",
		"tutorial": "res://shell/screens/dots_tutorial_screen.gd",
		"rules": [
			["Draw a line", "Take turns drawing one line between two dots next to each other, across or down. Tap near the gap to draw it."],
			["Close a box", "Draw the fourth side of a box and it's yours. One line can close two boxes."],
			["Go again", "After closing a box you must draw another line. A line that closes nothing ends your turn."],
			["Careful with third sides", "A line that gives a box its third side lets your opponent close it. Near the end, every line does, so think about which boxes you give away."],
			["Winning", "When every line is drawn, whoever has more boxes wins. There are no draws."],
			["Moving first", "Red always moves first. Choose who starts before each game."],
		],
	},
}


## Track-and-dice games (D82). Rules rows are [heading, text].
const TRACK := {
	"ludo": {
		"title": "Ludo",
		"line": "Roll, race and capture  ·  2 to 4 players  ·  about 15 min",
		"short": "Roll, race and capture",
		"about": "Race your tokens round the board and home to the middle before everyone else. Roll a 6 to come out, land on rivals to send them back, and shelter on the stars.",
		"lessons": true,
		"tutorial": "res://shell/screens/ludo_tutorial_screen.gd",
		"rules": [
			["Roll and move", "Roll the die and move one of your tokens that many squares, clockwise round the board."],
			["Come out on a 6", "Tokens start in your yard. Roll a 6 to bring one out onto your start square."],
			["Roll again", "A 6, a capture or bringing a token home earns another roll. Three 6s in a row lose the turn."],
			["Capture", "Land on a rival's token to send it back to its yard. Tokens on the start squares and the stars are safe."],
			["Home", "After going round, a token turns up your own coloured column to home in the middle. You need the exact roll to get there."],
			["Winning", "The first player with every token home wins; the others play on for the places. Quick games use two tokens each."],
		],
	},
	# Dayakattam (D96): Tamil Nadu's race game on a 7 by 7 board with two stick dice.
	"dayakattam": {
		"title": "Dayakattam",
		"line": "Throw the sticks, race and capture  ·  2 to 4 players  ·  8 to 25 min",
		"short": "Throw the sticks",
		"about": "Tamil Nadu's own race game. Throw the two brass sticks, bring your tokens in with a 1, go round the board and in to the centre. But first you must capture: until you do, you keep circling the outside.",
		"lessons": true,
		"tutorial": "res://shell/screens/dayakattam_tutorial_screen.gd",
		"rules": [
			["Throw the sticks", "Throw the two sticks: their dots add up, and two blanks make 12. A 3 comes up most; 6 and 12 are rare."],
			["Begin with a 1", "A 1 (the dayam) brings a token onto your start square. Each token needs its own 1."],
			["Round, then in", "Go round the outside, then turn in through the middle and inner rings to the centre. Until you've captured a rival token, your tokens keep circling the outside."],
			["Capture", "Land on rival tokens to send them back off the board. Tokens on the crossed squares are safe."],
			["Throw again", "A 1, 5, 6 or 12, or a capture, earns another throw."],
			["Winning", "The first to bring all four tokens to the centre wins; it takes the exact throw to get there. The others play on for the places."],
		],
	},
	# Pachisi (D120): India's cross-and-circle race game, with six cowries, Partners or Alone.
	"pachisi": {
		"title": "Pachisi",
		"line": "Throw the cowries, race in teams  ·  2 to 4 players  ·  7 to 19 min",
		"short": "Throw the cowries, race in teams",
		"about": "India's great race game, played on an embroidered cloth cross. Throw six cowrie shells and race your pieces round the cross and home, with a partner sitting opposite or each for yourself.",
		"lessons": true,
		"tutorial": "res://shell/screens/pachisi_tutorial_screen.gd",
		"rules": [
			["Throw the shells", "Throw six cowries and count the ones that land mouth up: two to six count as themselves, one is 10 and none is 25. A 3 comes up most; 6 and 25 are rare."],
			["Graces", "A 6, 10 or 25 is a grace: throw again. A capture earns another throw too."],
			["Coming out", "Every piece starts in the Charkoni, the big square in the middle. Your first throw brings your first piece out; after that, a grace can bring out another instead of moving."],
			["The route", "Go down your own middle column, all the way round the cross anticlockwise, and back up your column. Home needs the exact throw; one square short, any grace takes you home."],
			["Castles", "The crossed squares are castles. Pieces there can't be captured, and no rival may stop on one you hold."],
			["Capture", "Land on rival pieces off a castle to send them all back to the Charkoni."],
			["Pass", "You may choose not to move, for example to wait on a castle."],
			["Partners", "Red and Green play against Yellow and Black. You move only your own pieces; your team wins when all eight are home."],
			["Alone", "Each for themselves: the first with every piece home wins, and the others play on for the places."],
		],
	},
	# Snakes and Ladders (D91): one card, with Paramapadham as its second board. Records are
	# kept per board, so each board has its own entry.
	"snakes": {
		"title": "Snakes and Ladders",
		"rules_name": "Classic",
		"line": "Climb, slide and race  ·  2 to 4 players  ·  about 6 min",
		"short": "Climb and slide to 100",
		"about": "Race to the top of the board. Ladders lift you up, snakes take you down, and every roll is luck: a game for everyone, young and old.",
		"lessons": true,
		"tutorial": "res://shell/screens/snakes_tutorial_screen.gd",
		"rules": [
			["Roll and move", "Roll the die and move your token that many squares, winding up the board from square 1."],
			["Ladders and snakes", "Stop at the foot of a ladder and climb it. Stop on a snake's head and slide down to its tail."],
			["Roll again", "A 6 earns another roll. Three 6s in a row end your turn."],
			["The last square", "You need the exact number to reach 100. Roll too much and you go to the end and back, and a snake there still bites."],
			["Winning", "The first to reach 100 wins; the others play on for the places."],
		],
	},
	"paramapadham": {
		"title": "Paramapadham",
		"rules_name": "Paramapadham",
		"line": "132 squares to Vaikuntha  ·  2 to 4 players  ·  about 8 min",
		"short": "The road to Vaikuntha",
		"about": "The traditional Snakes and Ladders of Tamil Nadu, often played on Vaikunta Ekadasi. Virtues lift you up the ladders, vices pull you down the snakes, on the way to Vaikuntha.",
		"lessons": true,
		"tutorial": "res://shell/screens/snakes_tutorial_screen.gd",
		"rules": [
			["Begin with a 1", "Every token waits off the board until it rolls a 1, then enters on square 1."],
			["Roll and move", "Roll the die and move your token that many squares, winding up the 132 squares."],
			["Virtues and vices", "Ladders are virtues, like Kindness and Truth: climb them. Snakes are vices, like Anger and Pride: they pull you down."],
			["Roll again", "A 6 earns another roll. Three 6s in a row end your turn."],
			["Vaikuntha", "You need the exact number to reach square 132. Roll too much and you go to the end and back. The first to arrive wins; the others play on for the places."],
		],
	},
}


## Rules rows are [is_tiger, heading, text]: the token beside each row shows whose rule it is.
const TIGER := {
	"aadupuli": {
		"title": "Tiger & Goat",
		"line": "Hunt or trap  ·  2 players  ·  about 8 min",
		"about": "Three tigers hunt fifteen goats on a hill. Tigers win by capturing 5 goats; goats win by trapping every tiger.",
		"lessons": true,
		"rules": [
			[false, "Goats go first", "Place one goat per turn on any empty point. Goats can't move until all 15 are on the board."],
			[true, "Tigers hunt", "Move one step along a path, or jump over a goat to the empty point behind it to capture it."],
			[true, "Tigers win", "by capturing 5 goats."],
			[false, "Goats win", "by trapping all 3 tigers so none can move, or by holding out: once all goats are placed, if the tigers make 40 moves without a capture, the goats win."],
			[false, "No endless shuffling", "You can't make a move that repeats the same position a third time."],
		],
	},
	"baghchal": {
		"title": "Bagh-Chal",
		"line": "Hunt or trap  ·  2 players  ·  about 10 min",
		"short": "Four tigers, twenty goats",
		"about": "Nepal's tiger game. Four tigers start in the corners and hunt twenty goats. Tigers win by capturing 5 goats; goats win by trapping all four tigers.",
		"lessons": true,
		"rules": [
			[false, "Goats go first", "Place one goat per turn on any empty point. Goats can't move until all 20 are on the board."],
			[true, "Tigers hunt", "Move one step along a line, or jump over a goat to the empty point behind it to capture it. Tigers may hunt while goats are still being placed."],
			[true, "Tigers win", "by capturing 5 goats."],
			[false, "Goats win", "by trapping all 4 tigers so none can move."],
			[false, "No going back", "Once all goats are placed, no move may bring back a position that has already happened."],
		],
	},
}


static func tiger_info(board: String) -> Dictionary:
	return TIGER.get(board, TIGER["aadupuli"])


static func rules_for(id: String) -> Dictionary:
	return S.config_for(id)


static func info(id: String) -> Dictionary:
	if GRID.has(id):
		return GRID[id]
	if TRACK.has(id):
		return TRACK[id]
	return SOWING.get(id, SOWING["kalah"])


static func title(id: String) -> String:
	if TIGER.has(id):
		return str(TIGER[id]["title"])
	return str(info(id)["title"])


## A game's own puzzle list, easiest first (Tiger & Goat's live in the daily puzzle).
static func puzzles(id: String) -> Array:
	if id == "baghchal":
		return BaghchalPuzzleData.PUZZLES
	if id == "fourinrow":
		return FourPuzzleData.PUZZLES
	if id == "reversi":
		return ReversiPuzzleData.PUZZLES
	if id == "checkers":
		return CheckersPuzzleData.ENGLISH
	if id == "checkers_intl":
		return CheckersPuzzleData.INTERNATIONAL
	if id == "ludo":
		return LudoPuzzleData.PUZZLES
	if id == "dayakattam":
		return DayakattamPuzzleData.PUZZLES
	if id == "pachisi":
		return PachisiPuzzleData.PUZZLES
	if id == "morris":
		return MorrisPuzzleData.PUZZLES
	if id == "fanorona":
		return FanoronaPuzzleData.PUZZLES
	if id == "dots3":
		return DotsPuzzleData.THREE
	if id == "dots5":
		return DotsPuzzleData.FIVE
	if id == "hnefatafl7":
		return HnefataflPuzzleData.SEVEN
	if id == "hnefatafl11":
		return HnefataflPuzzleData.ELEVEN
	return SowingPuzzleData.PUZZLES.get(id, [])


## The tiger games (Tiger & Goat, Bagh-Chal) share one set of screens.
static func is_tiger(id: String) -> bool:
	return TIGER.has(id)


## Shows the rules card for a seed game or a grid game.
static func how_to_play(host: Node, id: String) -> void:
	var rows: Array = []
	for step: Array in info(id)["rules"]:
		var row := Ui.hbox(28)
		var ic := Ui.icon("circle-dot", 56, Ui.ACCENT)
		ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(ic)
		var words := Ui.vbox(2)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(Ui.heading(step[0], 38))
		var body := Ui.muted(step[1], 30)
		body.custom_minimum_size.x = 700
		words.add_child(body)
		row.add_child(words)
		rows.append(row)
	var actions: Array = [["Got it", func() -> void: pass, true]]
	if bool(info(id).get("lessons", true)):
		var lessons := "res://shell/screens/four_tutorial_screen.gd" if GRID.has(id) else "res://shell/screens/sowing_tutorial_screen.gd"
		lessons = str(info(id).get("tutorial", lessons))
		actions.push_front(["Try the tutorial", func() -> void: host.push(load(lessons).create(id))])
	Modal.show(host, TranslationServer.translate("How to play %s") % TranslationServer.translate(title(id)), rows, actions)

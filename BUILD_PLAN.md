# Build Plan — Trial Week and Release 1

- **Written:** 2026-11-16
- **Covers:** the one-week Godot trial and release 1 (Tiger & Goat: the Aadupuli rules for a global audience).
- **Companion:** [DISCUSSION.md](DISCUSSION.md) holds every decision and its reason. Its "Current plan at a glance" table is the source of truth. If this plan and that table disagree, stop and ask.
- **Who does what:** Opus writes the code. You review, test on a real phone, and make the decisions listed in [section 12](#12-decisions-you-owe-and-when).
- **Pace:** 10–20 hours a week. If late, cut from the bottom of the stretch list and keep the date.

Anything marked *(verify)* is from memory and must be checked against the installed Godot version or the current store rules before relying on it.

---

## 1. How to use this plan

### For each working session

1. Read the "Current plan at a glance" in DISCUSSION.md and the [progress tracker](#13-progress-tracker) here.
2. Pick the next unticked task. Do one task per session.
3. Build it to its "Done when" line. Run the automated tests.
4. Tell the user exactly what to check on the phone or in the Godot editor.
5. Tick the task in the tracker and add a line to the [session log](#14-session-log).

### Ground rules for the code

- **Rules and computer opponent are plain GDScript classes** (extending `RefCounted`), with no nodes, no scenes and no screen code. They must run from the command line.
- **Check [docs/engine-reference](docs/engine-reference/README.md) before writing Godot code.** AI knowledge of Godot stops around 4.3–4.4; those notes list what changed up to 4.7 and which APIs are deprecated.
- **Typed GDScript everywhere** (`var x: int`, typed arrays, return types).
- **The shell knows nothing about Aadupuli.** It talks to a game only through the module contract in [section 3](#3-architecture).
- **Every rule has a test.** A rule change without a test change is not done.
- **All visible text goes through translation keys.** No player-facing text hard-coded in scripts or scenes, so more languages can be added later.
- **No new decisions in code.** If a task needs a product decision that DISCUSSION.md does not answer, stop and ask.
- **Opus cannot see the Godot editor or a phone.** Anything visual or tactile ends with a short checklist for the user.
- **Commits:** the user decides when to commit. Suggest a commit at the end of each finished task.

---

## 2. Week 0 — your preparation

Nothing here needs Opus. Tick these before the trial week.

| # | Task | Notes |
|---|---|---|
| P1 | Install Godot 4, latest stable, standard (not .NET) build | Done 2026-11-16: **4.7.2 pinned**. Full setup in [docs/SETUP.md](docs/SETUP.md). |
| P2 | Do the official "Your first 2D game" tutorial | 2–3 hours. The goal is being able to read GDScript and find your way round the editor. |
| P3 | Install Android build tools | Android Studio (for the SDK) and JDK 17 *(verify the JDK version Godot asks for)*. Follow Godot's "Exporting for Android" page. |
| P4 | Install Git and create a free private GitHub repository | The project folder is not a Git repository yet. |
| P5 | Get a cheap Android test phone | Borrow or buy the lowest-end phone you can (2–3 GB memory). Turn on USB debugging. This phone is the judge for every speed target. |
| P6 | Play 20–30 games of Aadupuli on paper | Use the rules in DISCUSSION.md section 17. Note where it drags and where it's exciting. |
| P7 | **Verify the board** — done 2026-11-16 | Board confirmed against your picture and tiger start points confirmed; see [section 4](#4-the-board-verified-2026-11-16). |
| P8 | Play the competitor's Aadupuli app for an hour | Note what confuses, what is missing, what they do well. |
| P9 | Open a Google Play developer account | One-time $25. Identity checks can take days, so start early. |
| P10 | Start asking 12 people to be testers | They need Android phones and Google accounts, and must stay opted in for 14 days in a row in weeks 13–14. Ask 15–18 so drop-outs don't reset the clock. |

---

## 3. Architecture

### Folder layout

| Path | Contents |
|---|---|
| `game/` | The Godot project |
| `game/shell/` | Start-up, home shelf, mode picker, settings, profile, stats, saving, sound, language, sharing |
| `game/games/aadupuli/` | The Aadupuli module: `rules/`, `ai/`, `board/`, `tutorial/`, `puzzles/`, `text/` |
| `game/shared/` | Pieces reused by every game: tutorial engine, puzzle frame, search runner, UI parts, theme |
| `game/tests/` | Automated tests, run from the command line |
| `tools/` | Command-line scripts: self-play balance runner, puzzle generator, test runner |
| `site/` | The plain website; the web build is copied under `site/play/` |
| `DISCUSSION.md`, `BUILD_PLAN.md` | The two planning documents |

### Layers

```text
Shell (screens, navigation, profile, saving, language, sound, sharing)
   │  talks only through the game module contract
   ▼
Game module (Aadupuli)
   ├── Board view      draws a state, turns taps into moves
   ├── Tutorial data   scripted steps
   ├── Puzzle data     bundled daily puzzles
   ├── Opponent        picks a move for a state, a level and a time budget
   └── Rules           the only place that knows what is legal
```

Dependencies point downward only. Rules depend on nothing.

### The game module contract

Every game supplies these pieces. Names are a starting point; keep them identical across games.

| Piece | Kind | Responsibility |
|---|---|---|
| `GameDefinition` | Resource | Id, title key, family-name key, supported modes, variants, options with defaults, links to the scenes and data below |
| `Rules` | `RefCounted` | `initial_state(options)`, `legal_moves(state)`, `apply_move(state, move)`, `result(state)`, `to_dict(state)`, `from_dict(data)` |
| `Opponent` | `RefCounted` | `choose_move(state, level, time_budget_ms)`; must be interruptible and never touch the screen |
| `BoardView` | Scene | `show_state(state)`, `set_legal_hints(moves)`, signal `move_chosen(move)`; plays its own animations and sounds |
| `TutorialScript` | Data file | Ordered steps: board position, highlighted targets, text key, the move that completes the step |
| `PuzzleSet` | Data file | Bundled puzzles: position, side to move, goal, solution line, difficulty |
| Text | Translation file | Every string for this game, in English (more languages later) |

`apply_move` returns a new state and never changes the one it was given. That makes undo, replay, search and tests simple.

### Aadupuli state

Kept small and integer-based so the opponent can search quickly.

| Field | Type | Meaning |
|---|---|---|
| `tigers` | three ints (0–22) | Point index of each tiger |
| `goats` | int used as 23 bits | Which points hold a goat |
| `goats_in_hand` | int | Goats not yet placed (starts at 15) |
| `captured` | int | Goats taken by tigers |
| `to_move` | int | Goats or tigers |
| `position_counts` | Dictionary | How many times each full position has occurred, for the no-repeat rule |

Always true: goats on board + `goats_in_hand` + `captured` = 15. Tests check this after every move.

Two lookup tables are built once from the board data: `NEIGHBOURS[point]` (points one step away) and `JUMPS[point]` (pairs of "over" and "landing" points in a straight line).

### Options (set per game, not hard-coded)

| Option | Release 1 value | Why it is an option |
|---|---|---|
| `capture_target` | 5 | Decision D10: settled by self-play in phase 2; later a house rule |
| `start_mode` | `fixed` | Decision D11: other start modes arrive later |
| `repeat_limit` | 3 | Decision D12: a move creating a position for the third time is illegal |
| `board_id` | `classic_23` | Decision D34: more boards may be added later |
| `tiger_count`, `goat_count` | 3 and 15 | Decision D34: other counts may be offered later |

### Saving

One versioned JSON file in Godot's `user://` folder, written to a temporary file and then renamed so a crash cannot corrupt it. Holds settings, stats, puzzle streak, ladder progress, unlocked themes and any game in progress. A `version` number and a small upgrade function are there from the first save.

---

## 4. The board (verified 2026-11-16)

**Verified against the board picture you supplied**, saved as [docs/board-reference.png](docs/board-reference.png). The picture shows exactly this layout: one top point, three rows of six joined by the rectangle's left and right sides, four lines fanning down from the top, and a bottom row of four. 23 points, 38 connections, 3 tigers, 15 goats.

You decided to start with this board and add more boards or piece-count options later if needed. So the board is a data file, and the number of tigers and goats are options, never fixed numbers in the code.

```text
Row 0 (top point):                 0

Row 1:              1     2     3     4     5     6
Row 2:              7     8     9    10    11    12
Row 3:             13    14    15    16    17    18

Row 4 (bottom):          19    20    21    22
```

| Lines | Points in order |
|---|---|
| Four lines fanning down from the top | 0–2–8–14–19, 0–3–9–15–20, 0–4–10–16–21, 0–5–11–17–22 |
| Three long rows | 1–2–3–4–5–6, 7–8–9–10–11–12, 13–14–15–16–17–18 |
| Bottom row | 19–20–21–22 |
| Left and right sides | 1–7–13 and 6–12–18 |

- 23 points and 38 connections.
- The side lines (1–7–13 and 6–12–18) are confirmed by the picture.
- A tiger jumps only along one of these lines: over the next point, landing on the one after.
- Fixed start: tigers on 0, 3 and 4 (the top point plus the two centre points of the first row). **Confirmed by you on 2026-11-16.**

---

## 5. Phase 0 — trial week (week 1)

A throwaway proof. Its code is not kept. Its only job is a go or no-go on Godot.

| # | Task | Done when |
|---|---|---|
| T0.1 | New Godot project: Compatibility renderer, portrait, 1080×1920 base size with stretch enabled | Project opens and runs on the PC |
| T0.2 | Draw the draft board in code; place 3 tigers and a few goats; tap a piece, tap a point, it slides there | Pieces move smoothly on the PC |
| T0.3 | Bundled fonts, one sound on move, one vibration on capture. Draw the board in the starting palette (now "Hill and meadow", DISCUSSION.md section 24). *(Changed 2026-11-25: Tamil text dropped for the global focus; fonts are now Fredoka and Figtree.)* | Text, sound and vibration all present; board readable on the cheap phone indoors and in sunlight |
| T0.4 | Export to Android and install on the cheap phone | The app runs on the phone |
| T0.5 | Export to web; serve it locally; open it in the phone's browser | The game loads and plays in the browser |
| T0.6 | Timing test: a rough move generator and a simple look-ahead, run on the phone | Numbers recorded for depth reached in 1 second |
| T0.7 | Look up, without building, a Godot plugin for Google Play Games saved games | One-paragraph finding: workable, risky or not available |

### Go or no-go measurements (on the cheap phone)

| Measure | Pass | Worry | Fail |
|---|---|---|---|
| Android download size | under 30 MB | 30–45 MB | over 45 MB |
| Time from tap to first screen | under 3 s | 3–5 s | over 5 s |
| Smoothness while a piece slides | steady, no visible stutter | occasional stutter | constant stutter |
| Text | crisp and readable at small sizes | slightly soft | blurry or clipped |
| Web: transfer size / load on mobile data | under 15 MB / under 10 s | up to 25 MB / 20 s | worse |
| Opponent look-ahead in 1 second | 6 or more moves deep | 4–5 | 3 or fewer |

Thresholds are my proposals.

### Trial results so far (2026-11-19)

The trial project is in [trial/](trial/README.md). It plays a real pass-and-play game: goats place then move, tigers move and jump, captures and wins are counted.

| Measure | Result | Verdict |
|---|---|---|
| Board data | 23 points, 38 connections, all two-way | Pass |
| Rule sanity | 300 random games all finished; goat total never broke | Pass |
| Android download size | 27.7 MB debug APK, arm64 only (an empty project is 27 MB) | **Pass, but close to 30 MB.** Real content will push it over; plan an engine trim before release |
| Web transfer size | 10.4 MB compressed (game data itself is 0.6 MB) | Pass |
| Tamil text (since dropped) | Joined correctly in the web build before Tamil was removed from the app on 2026-11-25 | No longer tested |
| Look-ahead, this laptop, native | 5–8 moves deep in 1 s, about 46,000 positions a second | Reference only |
| Look-ahead, this laptop, browser | 6 moves deep in 1 s, about 56,000 positions a second | Reference only |
| Look-ahead on the cheap phone | Not measured yet | Expect roughly 4–5 moves; likely a **worry**, fixable in phase 2 with a position table and better ordering |
| Start-up, smoothness, sunlight, sound, vibration | Not measured yet | Needs the phone |
| Google Play Games saved games (T0.7) | A Godot 4 plugin exists ("Google Play Games Services for Godot", MIT, Asset Library). Needs Gradle builds (verified working), the Drive app-folder permission and Play Console set-up. Google is removing the old games v1 SDK in 2026, so the plugin's sign-in path must be checked first | **Workable but risky.** Keep as stretch item 3; drop to 1.1 at the first sign of trouble |

Seen while playing, to carry into phase 1:

- **Taps were swallowed by layout containers** until they were told to let input through. The real shell must set this deliberately.
- **The top of the board is crowded:** points 2, 3, 4 and 5 are close together, and the two starting tigers almost touch. Piece sizes and tap areas must be tuned on the real phone; a slightly larger board or a small zoom on the top area may be needed.
- **Empty space above and below the board** on tall screens. The real layout should give the board more of the height.

Still to do in the trial: T0.4 and the phone half of T0.5 (needs the test phone), the start-up/smoothness/sunlight checks, choosing the font, and listening to the sounds.

- **All pass, or only worries:** go. Note the worries as risks.
- **Web fails, Android passes:** go; release 1 ships Android plus the website without web play, and web play follows later.
- **Android size, start-up, smoothness or text fails:** stop. Revisit the stack with the user before spending more.

---

## 6. Phase 1 — rules, board, pass-and-play (weeks 2–3)

| # | Task | Done when |
|---|---|---|
| 1.1 | Project set-up: real project in `game/`, folder layout, project settings as in T0.1, gdUnit4 6.2.x as the test framework (the engine reference records 6.2.2 running headless on Godot 4.7.2, with its exact command and exit codes; install it from the editor's Asset Store, which replaced the Asset Library in 4.7), and a `tools/run_tests` script | One command runs an example test and reports pass or fail |
| 1.2 | Board data from the verified board: points with screen positions, connections, and the generated `NEIGHBOURS` and `JUMPS` tables. Also a printable numbered board image for the user | Tests confirm 23 points, the agreed connection count, and that every connection is two-way. User signs off the printout. |
| 1.3 | Rules: state, `initial_state`, `legal_moves`, `apply_move`, `result` | All rule tests in 1.4 pass |
| 1.4 | Rule tests (list below) plus a "golden games" file: complete games as move lists with the expected result | Tests pass from the command line; at least 10 golden games |
| 1.5 | Shell skeleton: start-up, home shelf with the Aadupuli card and a "coming next" card, mode picker, empty settings screen, back navigation, module loading through `GameDefinition` | From launch, two taps reach an empty game screen; the shell contains no Aadupuli-specific code |
| 1.6 | Board view: board and pieces drawn in code, tap to select and move, tap an empty point to place a goat, legal-move hints, slide and capture animations, sound and vibration hooks | A full game can be played by hand; illegal taps do nothing and give gentle feedback |
| 1.7 | Pass-and-play: choose sides or coin toss, turn banner, counters for goats in hand and goats captured, greyed-out repeat moves with a one-line reason, game-over screen, rematch | **Checkpoint A** |

### Rule tests required in 1.4

- Goats move first; goats place one per turn; goats cannot move until all 15 are placed.
- Tigers move one step along a line to an empty point, from their first turn.
- A tiger jumps one goat into the empty point directly beyond; the goat is removed and `captured` rises by one.
- No jumping a tiger, no jumping two goats, no jumping off a line, one jump per turn.
- Capturing is optional.
- Tigers win exactly when `captured` reaches `capture_target`.
- Goats win when no tiger has a legal move, including during placement.
- If goats have no legal move, tigers win.
- A move that would create the same full position for the third time is not in `legal_moves`.
- The 15-goat total always holds.
- Random play test: 2,000 random games all end, never crash and never break the 15-goat total.
- Saving and loading a state gives back an identical state.

### Checkpoint A

Two people can play a full, correct game on one phone, and the test suite is green. Check the date against the timeline.

---

## 7. Phase 2 — computer opponents (weeks 4–6)

| # | Task | Done when |
|---|---|---|
| 2.1 | Search: look-ahead with pruning, deepening one level at a time until the time budget runs out, captures tried first, a table of positions already examined. Runs off the main thread on Android; on web it works in small slices per frame *(Godot's web build runs single-threaded by default; verify)* | Returns a legal move within budget on the cheap phone; the screen never freezes |
| 2.2 | Position scoring, with all weights in one tunable resource: goats captured, goats that can be captured next turn, tiger freedom of movement, tigers already trapped, goats in hand, goats standing safely together | Beats a random player 99 times in 100 as either side |
| 2.3 | Three levels as data (table below), each with a name, portrait and a few lines in both languages | Each level feels clearly different to the user |
| 2.4 | `tools/self_play`: plays many computer-versus-computer games from the command line at capture targets 4, 5, 6 and 7 and writes a table of win rates and game lengths | Table produced from at least 500 games per target; user picks the target (D10) |
| 2.5 | Versus-computer mode: choose side or coin toss, thinking indicator, undo (takes back your move and the reply), resign | **Checkpoint B** |

### Level design

| Level | Look-ahead | Deliberate mistakes | Thinking time shown |
|---|---|---|---|
| Easy | 1–2 moves | Picks a weaker move about 1 time in 3; never misses an immediate win | about 0.6 s |
| Medium | 3–4 moves | Picks the second-best move about 1 time in 10 | about 0.8 s |
| Hard | As deep as 1–1.5 s allows | None | 1–1.5 s |

Numbers are starting points to tune by playing. The hard level is strong but not proven perfect (see DISCUSSION.md section 17).

### Also measure in 2.4

Average game length in moves and in minutes. The research warning was that Aadupuli can feel slow. If hard-versus-hard games regularly pass about 80 moves, raise it with the user before phase 3.

### Checkpoint B

All three levels are playable as either side on the cheap phone, and the capture target is chosen from data.

---

## 8. Phase 3 — tutorial, first run, text (weeks 7–8)

| # | Task | Done when |
|---|---|---|
| 3.1 | Tutorial engine in `shared/`, driven entirely by a data file: set a position, highlight targets, show one line, wait for the right move, advance | A two-step dummy tutorial runs from data alone |
| 3.2 | Aadupuli tutorial, five steps: place a goat; move a tiger; jump a goat; move a goat once all are placed; trap the last tiger. Skippable, replayable from the menu | A newcomer finishes it in under 90 seconds |
| 3.3 | One-screen rules summary and a short story page (history, regional names) | Both fit without scrolling on a small phone, in both languages |
| 3.4 | Text system: one translation file (English only at launch, ready for more), bundled fonts, layouts that survive longer words in other languages | Every screen correct; no clipped text, tested with a deliberately long dummy language |
| 3.5 | First-run flow: "How to play" card → offer tutorial → first game against Easy, playing tigers | A fresh install reaches a first move in under two minutes |
| 3.6 | Usability test, run by the user: five people who have never seen the game, watched silently | **Checkpoint C** |

### Checkpoint C

Five first-timers each finish a game with no help. Every point where one hesitated is written down and either fixed or consciously left.

---

## 9. Phase 4 — daily puzzle (weeks 9–10)

| # | Task | Done when |
|---|---|---|
| 4.1 | Puzzle format: position, side to move, goal ("tigers: capture a goat in N moves" or "goats: trap a tiger in N moves"), solution line, difficulty 1–5 | Format documented in the data file header and loadable |
| 4.2 | `tools/make_puzzles`: collect positions from self-play games, prove a forced win within N by full search, keep those with a single correct first move, grade difficulty by depth and number of tempting wrong moves | At least 120 proven puzzles spread across difficulties |
| 4.3 | Puzzle screen: the player moves, the computer answers with the best defence, tries are counted, solved or failed result | A puzzle can be solved and failed correctly |
| 4.4 | Daily choice and streak: puzzle picked by calendar date from the bundled list (easier early in the week), works offline, streak counted on the phone's local date | Changing the phone's date moves to the right puzzle; streak rises and resets correctly |
| 4.5 | Sharing: a short text result with a link to the website, through the Android share sheet and the browser's share feature | **Checkpoint D** |

Example share text:

```text
Tiger & Goat · Daily #42
Solved in 2 tries · 5-day streak
https://<site>/daily
```

### Checkpoint D

120 proven puzzles are bundled, the streak works, and a shared result opens the website. If the generator cannot find 120 good puzzles, ship with fewer and loop them; do not hand-write unproven ones.

---

## 10. Phase 5 — polish, website, stretch (weeks 11–12)

| # | Task | Done when |
|---|---|---|
| 5.1 | Visual identity pass: one palette, one type family, one piece style, all held in a single theme resource so later themes are a data swap. Direction is decided: brass-and-wood board on a light app (DISCUSSION.md section 22). The trial week and phase 1 already use the starting palette, so this pass is tuning, not invention. | Every screen uses the theme; nothing looks like a default control |
| 5.2 | Sounds: place, move, capture, trap, win, lose, button, puzzle solved. Free-licence or self-recorded, with sources listed in `CREDITS.md` | All eight present, balanced in volume, and can be switched off |
| 5.3 | Stats screen and the full save system from section 3 | Stats survive closing the app; an older save file still loads |
| 5.4 | Settings and comfort: sound, vibration, language, reduced motion; tigers and goats distinct by shape, not only colour; every tap target comfortably finger-sized | User passes a one-handed test on the cheap phone |
| 5.5 | Website in `site/`: home, rules, daily page, privacy policy, Play page with the web build if the trial allowed it; preview tags so shared links show a picture | Site live on free static hosting; pages load fast on mobile data |
| 5.6 | Stretch items, strictly in this order, stopping when week 12 ends | Feature freeze at the end of week 12 |

### Stretch order (from DISCUSSION.md section 18)

1. Opponent ladder: each opponent "cleared" by beating them as tigers and as goats.
2. One unlockable board theme: Heirloom, the brass-and-wood look (proposal: earned by a 7-day puzzle streak).
3. Google sign-in backup through Play Games saved games, Android only.
4. Replay with one hint after a loss.

Whatever is unfinished at the freeze moves to a 1.1 update. No exceptions.

### Rule for AI-assisted art

Board and pieces are drawn in code. AI-generated images are used only for backgrounds, story illustrations and store pictures, and every one is redrawn or corrected to the palette and style from 5.1 before it ships. Confirm the generating tool's licence allows commercial use.

---

## 11. Release 1: from finished games to Google Play

Rewritten 2026-12-23 after an audit of the app (findings and reasons in DISCUSSION.md section 45). It replaces phases 6 and 7 and what was left open in phases 1 to 5. Release 1 is **all 17 games, with everything online** (D126), on Android and the web. One step at a time, in this order; steps marked **You** need your account, money or signature.

| # | Step | Done when |
|---|---|---|
| **A** | **Ready on the phone** | |
| R.1 | **Name.** A new shortlist for English speakers worldwide, each checked for existing games, apps and web addresses. **You** pick; **you** check the trademark register for the winner. | One name is chosen, and the permanent app ID is made from it and written down |
| R.2 | **Phone fit.** Internet permission; pages keep clear of the camera cut-out and system bars; small text easier to read; the "Soon" rows removed (board themes, back up progress, friends list); Godot's and the other full licences shown in Credits; the Game server row hidden from players. | Pictures at phone sizes with a cut-out; every text pair meets the contrast bar; two phones on your Wi-Fi play an online game |
| R.3 | **Never lose a game.** Computer and pass-and-play games are kept when Android closes the app, and Jump back in offers Continue. | A test for every game closes and reopens it mid-game; a save from version 0.1.2 still loads |
| R.4 | **First five minutes.** A first-run path (name, avatar, Learn to play), and the 10 recorded Tiger & Goat games still owed from task 1.4. | A fresh install reaches its first move in under two minutes |
| **B** | **Online for real people** | |
| R.5 | **Block and report.** From the game and the result page: report a player (name, or behaviour) and block them; blocked players are never paired again. Short player rules agreed before the first online game. The name filter widened. Privacy text updated. | Tests: a block holds after both restart; a report reaches a file you can read; no online game starts before the rules are agreed |
| R.6 | **A server that can face the internet.** Limits on messages and connections for each address, safe handling of bad messages, a restart that lets games finish first, a log without personal details, and a load test. | 200 pretend players play at once on this computer; a flood of bad messages disturbs nobody else |
| R.7 | **Put it on the internet.** **You** rent a small server and the web address; I write the set-up scripts: secure connection (wss), starts by itself, updates, a daily check that it is alive. | A phone on mobile data plays a phone on Wi-Fi; the server comes back by itself after a restart |
| R.8 | **Every game, two real phones.** One online game of each of the 17, with a dropped connection, a resignation and a rematch among them. | A filled-in checklist, with every fault fixed |
| **C** | **The store** | |
| R.9 | **Website.** Home, privacy policy, player rules, contact, and the playable web version. | Pages open over https; the privacy policy matches what the app and server really do |
| R.10 | **Store build.** App bundle (needs Godot's Gradle build), the permanent app ID, and an upload key. **You** set its password and keep two copies away from this repository. | A signed bundle builds; you confirm both copies |
| R.11 | **Store page.** Icon, feature picture, screenshots, short and full description; draft answers for data safety, content rating and audience (13 and over). | Everything is in `docs/store/`, ready to paste |
| R.12 | **Play Console.** **You** open the developer account (fee and identity check), upload, and answer the forms from R.11. Internal test first. | The app installs from Google Play on your phone |
| **D** | **Test and launch** | |
| R.13 | **Closed test.** At least 12 testers who stay in for 14 days in a row; recruit 15 to 18. Five of them are people who have never played (the old Checkpoint C). Fixes in this order: crashes, rule errors, confusion. Only fixes from here on. | 14 days reached with 12 or more still in; no crash or rule error open |
| R.14 | **Launch.** Apply for production, describing the test and what it changed. Release to a part of the players first, then all. Answer reviews, read reports daily, write the 1.1 list. | **Release 1 is public** |

### What can run at the same time

- **Start early, because they wait on others:** finding testers (now), and the developer account (after R.1; Google checks your identity).
- **R.2 to R.6 need nothing from you** except looking at the result on your phone.
- **Fixed waits set by Google:** 14 days of closed test, then a review that usually takes up to 7 days.

### Release 1 is done when

| Measure | Bar |
|---|---|
| Automated tests | All pass |
| Crashes in the closed test | None unresolved |
| Fresh install to first move | Under two minutes |
| Start-up on a cheap phone | Under 3 seconds |
| Offline | Everything except online play works in aeroplane mode |
| Online | Two strangers on different networks finish a game; report and block work |
| Data | What leaves the phone matches the privacy policy and the data safety form exactly |

---

## 12. Decisions you owe, and when

| Decision | Needed by | Blocks |
|---|---|---|
| Board connections (P7) | Done 2026-11-16 | — |
| Tiger start points (top point plus 3 and 4) | Done 2026-11-16 | — |
| Go or no-go on Godot | End of week 1 | Everything |
| Capture target (4, 5, 6 or 7) from the self-play table | End of week 6 | Tutorial wording, puzzles |
| Names and personalities of the three opponents | Week 5 | Task 2.3 |
| Palette and piece style direction | Done 2026-11-25 ("Hill and meadow", DISCUSSION.md section 24; replaced brass and wood from 2026-11-16) | — |
| Font choice from the trial comparison | End of week 1 | Every screen |
| **Platform brand name** (Tiger & Goat is the game's name, D44) | **Step R.1** | The permanent app identifier, the website address |
| Which stretch items made it | Settled 2026-12-23: none, they follow release 1 (D128) | — |
| Renting the server and web address | Step R.7 | Online play outside your Wi-Fi, the closed test |
| Upload key password and its two copies | Step R.10 | Every upload to Google Play |

---

## 13. Risks

| Risk | Likelihood | Effect | Response |
|---|---|---|---|
| The board connections are wrong | Low (verified against your picture 2026-11-16) | Every rule, puzzle and opponent is wrong | Board kept as data, not code; a test checks the 23 points and 38 connections |
| Godot fails the trial on cheap phones or the web | Low to medium | Stack change | The trial exists for this; only a week is lost |
| The opponent is too slow in GDScript | Medium | Weak hard level | Time budget, integer state, position table; accept a shallower hard level before considering native code |
| Too few good puzzles can be generated | Medium | Daily puzzle repeats early | Ship fewer and loop; widen goals (two-move and three-move); never ship unproven puzzles |
| The game feels slow, as the research warned | Medium | Poor retention | Measured in 2.4; levers are capture target, animation speed and the puzzle mode |
| Text renders badly on some phones | Low | Looks broken | Bundled fonts, not the phone's; checked in the trial |
| Fewer than 12 testers stay opted in for 14 days | Medium | Release slips by weeks | Recruit 15–18 from week 0; remind them weekly |
| Scope creep | High | Missed date | Fixed stretch order; feature freeze at week 12 |
| Burnout | Medium | Project stalls | One full day off a week; every fourth week light |
| Signing key lost | Low | Cannot update the app | Step R.10, two copies |
| Brand name not chosen at R.1 | Medium | Web address, store build and account all wait | It is the first step |
| Few people online at launch, so searches find nobody | High | Online looks empty | The computer is offered after 20 seconds (D53); friends by code is shown first; watch the numbers in the closed test |
| Rude names or players | Medium | Complaints, or removal from Google Play | Block, report, player rules and a wider filter (R.5); you read reports daily after launch |
| The server stops while you are away | Medium | No online play | Restarts by itself and is checked daily (R.7); everything else works offline |

---

## 14. Progress tracker

### Week 0 (you)

- [x] P1 Godot installed, version noted (4.7.2, 2026-11-16; see docs/SETUP.md)
- [ ] P2 First-game tutorial done
- [x] P3 Android build tools installed (2026-11-16; test APK and web build exported successfully)
- [x] P4 Git and GitHub repository (2026-11-16; public by your choice, connected and pushed)
- [ ] P5 Cheap test phone ready
- [ ] P6 20–30 paper games played
- [x] P7 Board and tiger start points verified and signed off (2026-11-16)
- [ ] P8 Competitor app played
- [ ] P9 Play developer account open
- [ ] P10 Testers being recruited

### Phase 0 — trial

- [x] T0.1 Project (2026-11-19, `trial/`)
- [x] T0.2 Board and moving pieces (2026-11-19; playable pass-and-play)
- [ ] T0.3 Fonts, sound, vibration (built 2026-11-19; fonts changed to Fredoka and Figtree 2026-11-25; sound and vibration need you and the phone)
- [ ] T0.4 Android on the cheap phone (APK built: `trial/build/android/trial.apk`)
- [ ] T0.5 Web in the phone's browser (web build works on the laptop)
- [ ] T0.6 Look-ahead timing (laptop done; phone still to measure with "Think 1 s")
- [x] T0.7 Saved-games plugin finding (workable but risky; see trial results)
- [x] **Go or no-go recorded**: go (2026-12-23, you found the full app smooth on your phone)

### Phase 1 — rules, board, pass-and-play

- [x] 1.1 Project set-up and test runner (2026-11-26: `game/`, gdUnit4 6.2.2, `tools/run_tests.sh`)
- [x] 1.2 Board data (2026-11-26; verified against your picture earlier, printout skipped)
- [x] 1.3 Rules (2026-11-26, including the no-repeat rule and save/load)
- [ ] 1.4 Rule tests and golden games (22 rule tests pass; the 10 golden games file moved to R.4)
- [x] 1.5 Shell (2026-11-26: four tabs, home, game page, play, result, daily, friends, profile, settings; see DISCUSSION.md section 25)
- [x] 1.6 Board view (Hill and meadow, from the trial)
- [x] 1.7 Pass-and-play — **Checkpoint A** reached in the browser and in tests (2026-11-26), and on the phone (2026-12-23)

### Phase 2 — computer opponents

- [x] 2.1 Search (2026-11-26: position table, move ordering, worker thread on phones, short cap in browsers)
- [x] 2.2 Position scoring (captures, tiger freedom, threatened goats, trapped tigers, goat links, moves without a capture)
- [x] 2.3 Three levels (easy 2 deep with slips, medium 4 deep, hard as deep as 1.2 s allows)
- [x] 2.4 Self-play table; capture target chosen (5 kept; 40-move rule added; DISCUSSION.md section 28)
- [x] 2.5 Versus-computer mode — **Checkpoint B** (checked on the phone 2026-12-23)

### Phase 3 — tutorial, first run, text

- [x] 3.1 Tutorial engine (2026-11-27: lessons are data; the board can limit moves and spotlight points)
- [x] 3.2 Aadupuli tutorial (5 lessons: place, step, capture, goats move, trap; ends in a first game vs Easy as tigers)
- [ ] 3.3 Rules summary and story
- [ ] 3.4 Text system (English only for release 1, D40; a translation file waits until a second language is wanted)
- [ ] 3.5 First-run flow (moved to R.4)
- [ ] 3.6 Five first-timers — **Checkpoint C** (moved to R.13)

### Phase 4 — daily puzzle

- [x] 4.1 Puzzle format (2026-11-27: goals capture / safe / trap, with n moves, difficulty and answer)
- [x] 4.2 Puzzle generator, 194 puzzles (every one proven: forced solution, exactly one correct first move)
- [x] 4.3 Puzzle screen (toughest computer defence, tries, wrong-move explanations, Show answer)
- [x] 4.4 Daily choice and streak (same puzzle for everyone by date, easier early in the week, works offline)
- [x] 4.5 Sharing — **Checkpoint D** (Copy result to paste in WhatsApp; a link waits for the website)

### Phase 5 — polish, website, stretch

- [x] 5.1 Visual identity ("Hill and meadow"; the store pictures are R.11)
- [x] 5.2 Sounds (2026-11-27: eight sounds, all generated by `tools/make_sounds.py`: place, move, capture, win, lose, select, solved, nope)
- [ ] 5.3 Stats and saving (stats built; games in progress and the old-save test moved to R.3)
- [ ] 5.4 Settings and comfort (built; contrast and licences moved to R.2)
- [ ] 5.5 Website (moved to R.9)
- [ ] Stretch 1 Opponent ladder (after release 1)
- [ ] Stretch 2 One board theme (after release 1)
- [ ] Stretch 3 Sign-in backup (after release 1)
- [ ] Stretch 4 Replay with hint (after release 1)
- [ ] **Feature freeze** (from the start of R.13)

### Game 2 — Mancala (Kalah) and Pallanguzhi

- [x] G2.1 Rules (2026-11-27: one sowing core, `games/sowing/sowing_rules.gd`; 14 rule tests; self-play check in DISCUSSION.md section 29)
- [x] G2.2 Board and seed animation (2026-11-27: `games/sowing/board/sowing_board_view.gd`; 11 board tests; pictures in `docs/game2/`)
- [x] G2.3 Computer opponent (2026-11-27: `games/sowing/ai/sowing_opponent.gd`, easy/medium/hard; ladder in DISCUSSION.md section 29)
- [x] G2.3b Pallanguzhi rule fix (2026-11-27: pasu goes to the pit's owner, D63 revised; no forced win, ladder clean)
- [x] G2.4 In the app (2026-11-27: home cards, game page with rules card, play vs computer or pass and play, result popup, per-game records; online shows Soon)
- [x] G2.5a Tutorial (2026-11-27: four lessons per game, offered once on first play, leads into a first game vs Easy)
- [x] G2.5b Puzzles (2026-11-27: 110 proven puzzles per game, Puzzles card on each game page, progress saved)
- [x] G2.6 Online (2026-11-27: rooms and quick match carry the game; first/second sides swap on rematch; chat picker shared by all games; checked live)

### Game 3 — Bagh-Chal

- [x] G3.0 Rules researched and decided (2026-11-27: DISCUSSION.md section 30, D65–D67)
- [x] G3.1 Engine takes the board as data; Bagh-Chal rules and tests (2026-11-27: 11 rule tests, every Tiger & Goat test still passes; self-play in DISCUSSION.md section 30)
- [x] G3.2 Board drawing (2026-11-27: Himalayan touch; pictures in `docs/game3/`, made by `tools/shot_tiger.tscn`)
- [x] G3.3 Computer opponent and balance check (2026-11-27: Bagh-Chal scoring and levels; ladder by `tools/tiger_ladder.gd`; results in DISCUSSION.md section 30)
- [x] G3.4 In the app (2026-11-27: home card, game page, play, result, own record; online, lessons and puzzles hidden until built)
- [x] G3.5 Online (2026-11-27: lobby game "baghchal", online card on the page, rooms and quick match with sides, rematch, own record)
- [x] G3.6 Lessons (2026-11-27: five on the real board, incl. guarding a goat; from the page, rules card and a one-time offer on first play)
- [x] G3.7 Puzzles (2026-11-27: 130 proven puzzles of four kinds, Puzzles card on the page, solved ones remembered)

### Game 4 — Four in a Row

- [x] G4.0 Rules and look decided (2026-11-27: DISCUSSION.md section 31, D68–D71)
- [x] G4.1 Grid engine and Four in a Row rules (2026-11-27: `games/grid/grid.gd`, `games/fourinrow/four_rules.gd` with bitboards; 14 tests: wins in every direction, draw, full columns, no wrap between columns, save and load, random games)
- [x] G4.2 Board drawing (2026-11-27: wooden stand in the meadow, orange and cream discs, drop with a bounce, winning four highlighted; pictures in `docs/game4/`, made by `tools/shot_four.tscn`; 8 board tests)
- [x] G4.3 Computer opponent (2026-11-27: bitboard search, wins/blocks/never under a threat; Easy, Medium, Hard; ladder by `tools/four_ladder.gd`, results in DISCUSSION.md section 31)
- [x] G4.4 In the app (2026-11-27: home card, game page with First / Second / Coin toss, play vs computer or pass and play, result, record by seat on the profile; online, lessons and puzzles hidden until built)
- [x] G4.5 Online (2026-11-27: lobby game "fourinrow" with first/second seats, seat choice in quick match and rooms, rematch swaps who moves first, checked live)
- [x] G4.6 Lessons (2026-11-28: four on the real frame: drop, four wins, block, diagonals; from the page, rules card and a one-time offer on first play)
- [x] G4.7 Puzzles (2026-11-28: 130 proven puzzles of four kinds, checked again by a plain solver; Puzzles card on the page, solved ones remembered)

### Game 5 — Reversi

- [x] G5.0 Rules and look decided (2026-11-28: DISCUSSION.md section 32, D72–D75)
- [x] G5.1 Reversi rules (2026-11-28: `games/reversi/reversi_rules.gd` on masked 64-bit bitboards; 10 tests incl. a cross-check against plain rules in 1,500+ positions)
- [x] G5.2 Board drawing (2026-11-28: `games/reversi/board/reversi_board_view.gd` and a preview; discs turn over one after another along each line; pictures in `docs/game5/`; 10 board tests)
- [x] G5.3 Computer opponent (2026-11-28: `games/reversi/ai/reversi_opponent.gd`, search on hand-unrolled bitboards; ladder: Medium beat Easy 40/40, Hard beat Medium 30/40; 7 tests)
- [x] G5.4 In the app (2026-11-28: home card, game page with First / Second / Coin toss, play screen with live disc counts and automatic passes, result, record by seat on the Profile; 8 tests; checked in the browser)
- [x] G5.5 Online (2026-11-28: lobby game "reversi", seat choice, the server passes at once for a player with no move, rematch swaps who starts; 4 lobby tests and 2 screen tests with the real server)
- [x] G5.6 Lessons (2026-11-28: five lessons on the real tray, offered once on first play, from the page and the rules card; 6 tests)
- [x] G5.7 Puzzles (2026-11-28: 130 proven puzzles, make them pass and endings of 4 to 12 empty squares played to the end; Puzzles card on the page; 6 tests incl. a plain-rules cross-check)

### Game 6 — Checkers

- [x] G6.0 Rules and look decided (2026-11-28: DISCUSSION.md section 33, D76–D81)
- [x] G6.1 Checkers rules (2026-11-28: `games/checkers/checkers_rules.gd`, English and International in one move finder; 11 tests incl. a cross-check against plain rules in 2,000+ positions)
- [x] G6.2 Board drawing (2026-11-28: `games/checkers/board/checkers_board_view.gd` and a preview; capture chains tapped one landing at a time; pictures in `docs/game6/`; 8 board tests)
- [x] G6.3 Computer opponent (2026-11-28: `games/checkers/ai/checkers_opponent.gd`, both rule sets, captures followed past the look-ahead; ladder: Medium beat Easy 37/40, Hard beat Medium 21/24 with 3 draws; 6 tests)
- [x] G6.4 In the app (2026-11-29: one home card, game page with the English / International chip and First / Second / Coin toss, play screen with pieces left and the board turned round for Red, result, records per rule set on the Profile; 8 tests)
- [x] G6.5 Online (2026-11-29: lobby games "checkers" and "checkers_intl", moves sent as paths and checked, seat choice, rematch swaps who starts; 5 lobby tests and a screen test with the real server)
- [x] G6.6 Lessons (2026-11-29: five per rule set on the real board, offered once per rule set on first play, from the page and each rules card; 6 tests)
- [x] G6.7 Puzzles (2026-11-30: 80 proven puzzles per rule set, win pieces or win the game in a few moves; Puzzles card per rule set; 6 tests incl. a plain-rules cross-check)

### Game 7 — Ludo

- [x] G7.0 Rules and look decided (2026-11-30: DISCUSSION.md section 34, D82–D87)
- [x] G7.1 Ludo rules (2026-11-30: `games/ludo/ludo_rules.gd`, dice kept outside the rules; 12 tests incl. 120 random games with mixed seats)
- [x] G7.2 Board drawing (2026-11-30: `games/ludo/board/ludo_board_view.gd` and a preview; pads with a tumbling die, hopping tokens, captures sliding home, board turned for any colour; pictures in `docs/game7/`; 10 board tests)
- [x] G7.3 Computer opponent (2026-11-30: `games/ludo/ai/ludo_opponent.gd`, beginner / scored position / one roll ahead; `tools/ludo_ladder.gd`; 6 tests)
- [x] G7.4 In the app (2026-11-30: home and profile cards, game page with the seat setup and Classic / Quick, play with the roll history and automatic single moves, result with places, records; 9 tests)
- [x] G7.5 Online platform (2026-11-30: `server/ludo_lobby.gd`; rooms for up to four with host-set seats, quick match for 2 or 4 with fill, server-rolled dice, computers on the server, a computer taking over when someone leaves; 15 tests)
- [x] G7.6 Online screens (2026-11-30: `ludo_online_screen.gd`, `ludo_room_screen.gd`, online play and result; 3 tests with the real server)
- [x] G7.7 Lessons (2026-11-30: `games/ludo/tutorial/ludo_tutorial.gd` and its screen; five lessons, offered once on first play; 6 tests)
- [x] G7.8 Puzzles (2026-11-30, D88–D90: 100 from `tools/make_ludo_puzzles.gd`, 25 each of Capture, Escape, Capture safely, Two rolls; every answer proven twice; Puzzles card on the Ludo page; 7 tests)

### Game 8 — Snakes and Ladders, with Paramapadham

- [x] G8.0 Rules and look decided (2026-11-30: DISCUSSION.md section 35, D91–D95)
- [x] G8.1 Rules for both boards (2026-11-30: `games/snakes/snakes_rules.gd`, our own layouts balanced by `tools/snakes_sim.gd`: about 40 turns for one token on the classic board, 52 on Paramapadham; 12 tests)
- [x] G8.2 Board drawing (2026-11-30: `games/snakes/board/snakes_board_view.gd` and a preview; winding squares, wooden ladders, curling snakes, Paramapadham's names and lotus, hop / climb / slide, pads and die as in Ludo; pictures in `docs/game8/`; 9 tests)
- [x] G8.3 In the app (2026-11-30: home and profile cards, game page with the board chip and seats, play with hints for every climb and slide and the roll history, result with places, records per board; 8 tests)
- [x] G8.4 Online platform (2026-11-30: `server/race_lobby.gd`, Ludo's rooms generalised for both race games; Snakes rooms per board, the roll is the whole move, quick match by game, board and size; 8 tests)
- [x] G8.5 Online screens (2026-11-30: Ludo's online and room screens serve both race games; Snakes online play and result with Rematch; Play online card; 3 tests with the real server)
- [x] G8.6 Lesson (2026-11-30: one walkthrough in four steps, `games/snakes/tutorial/snakes_tutorial.gd` and its screen; offered once on first play; 5 tests. No levels or puzzles: the roll decides every move)

### Game 9 — Dayakattam

- [x] G9.0 Rules decided (2026-11-30: DISCUSSION.md section 36, D96–D100)
- [x] G9.1 Rules (2026-11-30: `games/dayakattam/dayakattam_rules.gd`; route, safe squares, finish and captures settled with a route picture; `tools/dayakattam_sim.gd`: about 8 minutes for 2, 25 for 4; 12 tests)
- [x] G9.2 Board drawing (2026-11-30: `games/dayakattam/board/dayakattam_board_view.gd` and a preview; rings, crossed safe squares, turn-in arrows, brass stick dice with the throw on a badge, pads, hops, circling, captures; pictures in `docs/game9/`; 10 tests)
- [x] G9.3 Computer opponent (2026-12-01: `games/dayakattam/ai/dayakattam_opponent.gd`, Ludo's adapted for the stick odds, the routes and capture-first; `tools/dayakattam_ladder.gd`, each level about 65% / 43% (2 / 4 players) against the one below; 5 tests)
- [x] G9.4 In the app (2026-12-01: home and profile cards, game page with seats and level, play with the capture hints and the throw history, result with places, records; 9 tests)
- [x] G9.5 Online (2026-12-01: Dayakattam on `server/race_lobby.gd` with server-thrown sticks; shared online page, room and waiting screens; online play and result with Rematch; 6 server tests, 2 with the real server)
- [x] G9.6 Lessons (2026-12-01: `games/dayakattam/tutorial/dayakattam_tutorial.gd` and its screen; five lessons, offered once on first play; 6 tests)
- [x] G9.7 Puzzles (2026-12-01: 100 from `tools/make_dayakattam_puzzles.gd`, 25 each of Capture, Escape, Capture safely, Two throws; every answer proven twice; Puzzles card; 7 tests)

### Game 10 — Oware

- [x] G10.0 Rules decided (2026-12-01: DISCUSSION.md section 37, D101–D104)
- [x] G10.1 Rules (2026-12-01: `OWARE` in `games/sowing/sowing_rules.gd`; skipped pit, chain captures, grand slam captures nothing, feeding, repeats end the game; 14 tests)
- [x] G10.2 Board (2026-12-01: six pits a side with piles beside the tray; grand slam glow, repeat pause; pictures in `docs/game10`; 6 tests)
- [x] G10.3 Computer (2026-12-01: the sowing computer with Oware's own scoring, side seeds 10 not 25; ladder Easy 0–12 Medium, Medium 0–12 Hard, Hard vs Hard 5–6–1; 3 tests)
- [x] G10.4 In the app (2026-12-01: third seed card; page, play, result and records on the seed screens; grand slam and feeding hints; the result explains a repeat or a stuck game; lessons and online hidden until built; 8 tests)
- [x] G10.5 Online on the seed games' rooms and screens (2026-12-01: lobby rooms and quick match on Oware's rules; endings "repeat" and "stuck" explained on the result; Play online on the page; 8 tests)
- [x] G10.6 Lessons (four) (2026-12-01: the skipped pit, capturing 2s and 3s, a chain capture, feeding; Learn to play and the rules card's tutorial button back on; offered once on first play)
- [x] G10.7 Puzzles, proven as the other seed games' (2026-12-01: 110 from 400 self-play games; 60 most seeds, 25 win in one, 25 win in two; difficulty by pits taken; Mancala and Pallanguzhi puzzles kept as they were)

### Game 11 — Nine Men's Morris

- [x] G11.0 Rules decided (2026-12-03: DISCUSSION.md section 38, D105–D108)
- [x] G11.1 Rules (2026-12-03: `games/morris/morris_rules.gd`; a whole turn as one move (from, to, take); mills, protection, one piece for two mills, flying at three, losing on two pieces or no move, draws on a third repeat or 50 moves each; 20 tests)
- [x] G11.2 Board (2026-12-03: `games/morris/board/morris_board_view.gd` and a preview; wooden board with inlaid lines, river stones, rows of stones to place; a mill glows and the stones to take are ringed; place, slide, fly and lift animations; pictures in `docs/game11`; 10 tests)
- [x] G11.3 Computer (2026-12-04: `games/morris/ai/morris_opponent.gd`; search that follows mills past its look-ahead; a capture now preferred; the game's history so it presses on; `tools/morris_ladder.gd`: Easy 20–0 greedy, Medium 20–0 Easy, Hard 10–1–1 Medium; 7 tests)
- [x] G11.4 In the app (2026-12-04: home card after Checkers; `morris_game_page.gd`, `morris_play_screen.gd`, `morris_result_screen.gd`; hints for placing, mills and taking, flying; the result says why; records by seat and a profile card; 9 tests)
- [x] G11.5 Online (2026-12-05: "morris" in `server/lobby.gd`, sides first and second, moves checked by the rules including the take, endings with the rules' reasons; online and waiting screens; Play online on; 9 tests)
- [x] G11.6 Lessons (2026-12-09: `games/morris/tutorial/morris_tutorial.gd` and `morris_tutorial_screen.gd`; placing, making a mill, safe stones, moving, flying; a mill asks for its take; offered on first play and from the rules card; 6 tests)
- [x] G11.7 Puzzles (2026-12-10: 90 in `games/morris/puzzles/morris_puzzle_data.gd` from `tools/make_morris_puzzles.gd`: 25 win a stone, 25 a stone in two, 15 two stones in two, 15 win in two, 10 win in three; each proven by `morris_puzzles.gd` with the take part of the answer; `morris_puzzle_screen.gd` with the defence on a thread; 6 tests). **Game 11 complete.**

### Game 12 — Dots and Boxes

- [x] G12.0 Rules decided (2026-12-10: DISCUSSION.md section 39, D109–D112)
- [x] G12.1 Rules (2026-12-10: `games/dots/dots_rules.gd`; any size 1–9, the app's 3 and 5; a move is a line's number, each line knowing its boxes and each box its lines; closing a box claims it and goes again; most boxes wins when the last line is drawn; `closes` and `gives`; saving; 11 tests)
- [x] G12.2 Board (2026-12-10: `games/dots/board/dots_board_view.gd` and a preview; squared paper on wood, brass pins; red and blue ink, boxes washed and stamped (round for red, diamond for blue); tap the gap, the nearest open line; pencil line under a mouse; pictures in `docs/game12`; 10 tests)
- [x] G12.3 Computer (2026-12-10: `games/dots/ai/dots_opponent.gd`; Easy takes boxes and half the time a safe line, Medium safe lines then fewest given, Hard gives back two (or a ring's four) to keep control, searches 16 safe lines or 22 lines to the end; `tools/dots_ladder.gd`: Easy 40-0 random, Medium 31-9 / 37-3 Easy, Hard 38-2 / 40-0 Medium; 9 tests)
- [x] G12.4 In the app (2026-12-10: "dots3" and "dots5", each with its own record; home card after Morris; page with the Board choice, level and who moves first; play screen with each side's boxes and ink, hints, the computer drawing again while it closes boxes, undo; result with the boxes each side took; profile card; 9 tests)
- [x] G12.5 Online (2026-12-10: "dots3" and "dots5" in `server/lobby.gd`, matched apart; sides first and second; lines checked by the rules, a box keeps the turn; ending with reason "boxes"; the other player's lines drawn one by one; online and waiting screens; Play online on; 8 tests)
- [x] G12.6 Lessons (2026-12-10: `games/dots/tutorial/dots_tutorial.gd` and `shell/screens/dots_tutorial_screen.gd`; five on 3 × 3: a line, a box and go again, never the third side, a whole chain, giving two away; a lesson goes on while your turn does; offered once for both boards; 6 tests)
- [x] G12.7 Puzzles (2026-12-10: 30 a board in `games/dots/puzzles/dots_puzzle_data.gd` from `tools/make_dots_puzzles.gd`; take at least K of the boxes left, K the most the best defence allows; one right first line, a beginner's line wrong; themes give back, the safe line, sacrifice, open; `dots_puzzles.gd` and `dots_puzzle_screen.gd`; 6 tests). **Game 12 complete.**

### Game 13 — Fanorona

- [x] G13.0 Rules decided (2026-12-10: DISCUSSION.md section 40, D113–D116)
- [x] G13.1 Rules (2026-12-10: `games/fanorona/fanorona_rules.gd`; a step is one move, a chain several in one turn with STOP to end it; approach and withdrawal as separate moves; compulsory capture; the two chain limits; pieces, blocked, repeat and quiet endings; 13 tests)
- [x] G13.2 Board (2026-12-11: `games/fanorona/board/fanorona_board_view.gd` and a preview; carved board, river stones; upright when tall (your stones on the left), flat when wide; gold rings when a capture is compulsory; tap the row to take either way; a chain keeps the stone picked with a gold trail, ended by tapping it or `stop()`; taken stones lift away in turn; pictures in `docs/game13`; 11 tests)
- [x] G13.3 Computer (2026-12-16: `games/fanorona/ai/fanorona_opponent.gd` searches whole turns, chains and stopping points included, and returns the steps; follows forced captures past its look-ahead; `tools/fanorona_ladder.gd`: Easy 20–0 random and 18–2 greedy, Medium 19–1 Easy, Hard 20–0 Medium; 7 tests)
- [x] G13.4 In the app (2026-12-20: home card, page, play against the computer or pass and play, a Done button that lights up while a chain can stop, hints for compulsory captures and either-way steps, the computer's turn step by step, what it took told, undo a step at a time, result and records by seat, profile, rules card; pictures in `docs/game13`; 13 tests)
- [x] G13.5 Online (2026-12-21: "fanorona" in `server/lobby.gd`; a step at a time, checked by the rules, the turn staying with a side through its chain until STOP or its end; time running out in a chain ends the turn; the other player's steps played out one by one; online and waiting screens; Play online on; reconnecting after a lost connection fixed for every online game; pictures in `docs/game13`; 12 tests and 4 for reconnecting)
- [x] G13.6 Lessons (2026-12-21: six on the real board: a step, approach, withdrawal, which row, a chain of three steps told one by one, compulsory capture; the board keeps its size when the closing card appears; offered once on first play, from the page and the rules card; pictures in `docs/game13`; 7 tests)
- [x] G13.7 Puzzles (2026-12-21: 100 in `games/fanorona/puzzles/fanorona_puzzle_data.gd` from `tools/make_fanorona_puzzles.gd`: 70 take the most this turn, 20 win in two turns, 10 win in three; each proven by `fanorona_puzzles.gd`, the "take" ones again on the plain rules; a whole turn judged once it is over; the answer ringed step by step; pictures in `docs/game13`; 10 tests)

### Game 14 — Hnefatafl

- [x] G14.0 Rules decided (2026-12-21: DISCUSSION.md section 41, D117–D119)
- [x] G14.1 Rules, both boards (2026-12-21: `games/hnefatafl/hnefatafl_rules.gd`; moves, special squares, sandwiches, capturing the king, shieldwall, ring, exit fort, repeating with a warning, draws; 24 tests; captures checked against a second version on 188,000 moves, 20,000 forts attacked and none fell)
- [x] G14.2 Board (2026-12-22: `games/hnefatafl/board/hnefatafl_board_view.gd` and a preview; carved board with knotwork on the corners and throne, dark and pale stones, a crowned king; tap a piece then a dot, a tap near a dot counts; captures lift away; each ending marked; 11 tests; pictures in `docs/game14`)
- [x] G14.3 Computer (2026-12-22: `games/hnefatafl/ai/hnefatafl_opponent.gd`, `tools/hnefatafl_ladder.gd`; Easy, Medium and Hard for both sides and boards, each beating the one below; 7 × 7 Hard against Hard gives the king's side 65%, near the measured 58%; on 11 × 11 the computer's attackers are weak, see DISCUSSION.md section 41; 6 tests)
- [x] G14.4 In the app (2026-12-22: home card, `shell/screens/hnefatafl_game_page.gd` with the 7 × 7 / 11 × 11 chips and Attackers, King's side or Coin toss; play screen against the computer or pass and play, telling what was taken and when the king has a clear way to a corner; a warning before a third repeat; undo; result with why it ended; records by board and side; profile card; rules card for each board; 11 tests; pictures in `docs/game14`)
- [x] G14.5 Online (2026-12-22: `server/lobby.gd` plays "hnefatafl7" and "hnefatafl11", matched apart; first is the attackers, a rematch swaps sides; a move played on a timeout never repeats a third time if it can help it; the play and result screens online with chat, resign, rematch and the repeat warning held on the phone; 10 tests, and the reconnect tests cover both boards; pictures in `docs/game14`)
- [x] G14.6 Lessons (2026-12-22: `games/hnefatafl/tutorial/hnefatafl_tutorial.gd` and `shell/screens/hnefatafl_tutorial_screen.gd`; five lessons on both boards (slide, capture, corners and throne, the king's escape by a fork, capturing the king by each board's rule) and two more on 11 × 11 (shieldwall, exit fort); for either side; the attackers' answer played for them in the escape; offered once for both boards; 7 tests; pictures in `docs/game14`)
- [x] G14.7 Puzzles (2026-12-22: 42 on 7 × 7 and 30 on 11 × 11 in `games/hnefatafl/puzzles/hnefatafl_puzzle_data.gd` from `tools/make_hnefatafl_puzzles.gd`: get the king out or capture him within one to three moves (two at most on 11 × 11); each proven by `hnefatafl_puzzles.gd`, the one-move ones and the 7 × 7 two-move answers again on the plain rules; the computer plays its toughest defence; the answer ringed; pictures in `docs/game14`; 13 tests)

### Game 15 — Pachisi

- [x] G15.0 Rules decided (2026-12-22: DISCUSSION.md section 42, D120–D124)
- [x] G15.1 Rules (2026-12-22: `games/pachisi/pachisi_rules.gd` for Partners and Alone; the 84-step route on a 19 by 19 grid, 12 castles, six cowries, the first piece out on the first throw, graces, captures, passing, a grace taking a piece home from one step short; `tools/pachisi_sim.gd`: Partners about 425 throws (17 minutes), two alone 184 (7 minutes), so no Quick option; 15 tests)
- [x] G15.2 Board (2026-12-23: `games/pachisi/board/pachisi_board_view.gd`; the cloth cross with castles and the Charkoni, beehive pieces, waiting pieces in the Charkoni, pads in the corners with a sun or moon for each team, six tumbling cowries, hops that speed up on long throws; pictures in `docs/game15/`; 11 tests)
- [x] G15.3 Computer (2026-12-23: `games/pachisi/ai/pachisi_opponent.gd`; Easy, Medium and Hard in both modes, the partner's pieces counted as its own, passing to wait on a castle; `tools/pachisi_ladder.gd`: Medium beats Easy 84% / 70% / 94% and Hard beats Medium 76% / 56% / 85% (Alone 2, Alone 4 where 25% is even, Partners); 7 tests)
- [x] G15.4 In the app (2026-12-23: home card; a page with Partners / Alone and seats, where a Partner seat is played by its partner's player; play with Pass, single choices played for you except from a castle; a result for teams or places; records kept apart for Partners and Alone, on the profile; pictures in `docs/game15/`; 11 tests)
- [x] G15.5 Online: both modes on the race-game rooms (2026-12-23: Partners and Alone matched apart; a Partner seat played by its partner's player; the server throws the cowries and checks moves and passes; a team with nobody left loses; 13 tests)
- [x] G15.6 Lessons (2026-12-23: six lessons on the real cloth in Partners: the first throw, graces, capture, castles, passing to wait, home together; Learn to play, the rules card and a first-play offer; first game against Easy with a computer partner; 6 tests)
- [x] G15.7 Puzzles: "which piece?" (2026-12-23: 100 from 280 computer games, Capture, Escape, Capture safely and Two throws; Pass a choice in every puzzle and the answer in eight Escape puzzles; Partners and Alone; every answer proven twice; 8 tests. Pachisi is complete: all 17 launch games are built)

### Release 1 (section 11)

- [ ] R.1 Name and permanent app ID (you pick)
- [ ] R.2 Phone fit: internet permission, cut-outs, contrast, no "Soon" rows, licences
- [ ] R.3 Never lose a game: Continue after the app closes
- [ ] R.4 First five minutes, and the 10 recorded games
- [ ] R.5 Block, report and player rules
- [ ] R.6 Server ready for the internet
- [ ] R.7 Server on the internet (you rent it)
- [ ] R.8 All 17 games on two real phones
- [ ] R.9 Website and privacy policy
- [ ] R.10 Store build and upload key (you keep the key)
- [ ] R.11 Store page
- [ ] R.12 Play Console and internal test (you)
- [ ] R.13 Closed test, 14 days, 12 or more testers
- [ ] R.14 **Release 1 public**

---

## 15. Session log

Add one line per working session: date, task, result, anything the next session must know.

| Date | Task | Result | Notes |
|---|---|---|---|
| 2026-11-16 | Plan written | — | Godot version not yet pinned; board not yet verified |
| 2026-11-16 | Board verified | Matches the draft exactly | Picture saved at docs/board-reference.png |
| 2026-11-16 | Tiger start confirmed | Points 0, 3 and 4 | Nothing about the board is open now |
| 2026-12-23 | Release 1 planned | Audit of the app, Google's current rules checked, 14 steps R.1 to R.14 in section 11; everything online is in release 1 (D126); DISCUSSION.md section 45 | Start R.1: name shortlist |
| 2026-12-23 | Play tab reworked (D125) | Start here for a new player, Jump back in after that; every game as one kind of tile with what you do, players and minutes, in five groups with filters; pictures in docs/home; version 0.1.2; 7 tests, full suite 917 passing (DISCUSSION.md section 44). 0.1.1 was checked on the phone: smooth | See 0.1.2 on the phone, then plan release 1 |
| 2026-12-23 | First phone test: touch and smoothness | Scrolls may start on cards and buttons and tap nothing, flicks glide; previews and board backgrounds kept as pictures, smooth shapes drawn from ready-made ones (Play tab 4,500 draw calls to about 60 to 110; board redraws 3 to 19 times quicker on the heaviest boards); same looks, compared picture by picture; release APK 0.1.1; 12 tests, full suite 910 passing (DISCUSSION.md section 43) | Check 0.1.1 on the phone |
| 2026-12-23 | Game 15 puzzles (Game 15 complete) | 100 Pachisi puzzles in four goals, 25 each, made in four parts at once from 280 computer games in Partners and Alone; Pass offered beside the pieces in every puzzle and the only answer in eight Escape puzzles (safe now, every move would expose a piece); out of reach on castles, in your own column, or beyond every rival's single throw, partners never a threat; wrong choices say why; Puzzles card; pictures; 8 tests, full suite 898 passing. All 17 launch games are built | Choose what's next |
| 2026-12-23 | Game 15 lessons | Six Pachisi lessons on the real cloth, You as Red with Green as partner: the first throw out, graces, capture, castles, passing to wait on a castle (Pass is the move), home together for the team win; Learn to play card, Try the tutorial on the rules card, offered once on first play, first Partners game against Easy; picture; 6 tests, full suite 890 passing | G15.7 puzzles next |
| 2026-12-23 | Game 15 online | Pachisi on the race-game rooms: Partners or Alone on the online page, matched apart; Partner seats online, so two friends can each play a team; a Partners quick match seats one person per team; the server throws the six cowries and checks moves and passes, computers pass too; leaving Partners with nobody left on your team loses it for the team, with a teammate a computer plays on; online play screen with Chat, Pass and Throws, result with Rematch; 13 tests, full suite 884 passing | G15.6 lessons next |
| 2026-12-23 | Game 15 in the app | Pachisi in the app: home card, game page with Partners / Alone chips and seats (in Partners the Empty choice becomes Partner, so one person can play a team's two colours), play screen with Pass and hints for graces, captures and passing, the computer called Partner on your team, a single choice played for you except from a castle, result for a team or places, Partners and Alone records on the profile; online, lessons and puzzles still to come; 11 tests, full suite 871 passing | G15.5 online next |
| 2026-12-23 | Game 15 computer | The Pachisi computer: Easy as a beginner, Medium scoring progress, safety and the shell odds of being caught, Hard looking a throw ahead; in Partners its partner's pieces count as its own; Medium and Hard may pass. The castle bonus was too high (Hard waited on castles with nobody near, passing 35 to 50 times a game), so it came down from 5 to 1.5; passing still helps (a Hard that never passes wins 44%). Ladder: each level clearly beats the one below in all three modes; 7 tests, full suite 860 passing | G15.4 in the app next |
| 2026-12-23 | Game 15 board | The Pachisi board: an embroidered cloth cross with gold-stitched squares, each colour's column tinted, castles, a maroon Charkoni with a rosette; beehive pieces; waiting pieces in the Charkoni by their own arm; pads in the empty corners with names, a sun or moon for each team, the cowries and the pieces home; shells that tumble and settle mouth up or down; long throws hop faster; 11 tests, full suite 853 passing | G15.3 computer next |
| 2026-12-22 | Game 15 rules | Pachisi rules for Partners and Alone on a 19 by 19 grid: the 84-step route (down your column, round the 68-square loop, back up), 12 castles, six cowries, the first piece out on the first throw, graces, captures of a whole pile, passing, turns to the right. The first simulation stuck at 99% unused throws: no cowrie throw is 1, so a piece one short could never finish; a grace now takes it home, as one source says. Games then about 17 minutes for Partners and 7 for two alone, so no Quick option; 15 tests, full suite 842 passing | G15.2 board next |
| 2026-12-22 | Game 15 planned | Pachisi chosen (D120), the last launch game: Partners or Alone chosen on the page (D121), six cowrie shells with graces on 6, 10 and 25 (D122), the first piece free and then graces (D123), own pieces only (D124); the board, route, castles and captures from the sources, the rest to be tested by simulation; G15.1 to G15.7 planned | G15.1 rules next |
| 2026-12-22 | Game 14 puzzles (Game 14 complete) | 42 Hnefatafl puzzles on 7 × 7 and 30 on 11 × 11, each with exactly one proven first move and no quicker win: get the king out within one, two or three moves, capture him within one or two. The proof only tries moves that could win at once (a ring needs a square that cuts the open ground in two), which made it fast enough for phones; capture positions are rare in play, so the generator also moves an attacker or two in close; puzzles where a piece already sits between two enemies are left out. Pictures; 13 tests, full suite 827 passing; 16 of the 17 launch games built | Game 15: Pachisi, to discuss and plan |
| 2026-12-22 | Game 14 lessons | Five Hnefatafl lessons on each board and two more on 11 × 11, some as the attackers and some as the king's side; the escape teaches the fork, with the attackers' block played for them; the fort lesson's gap had to move, since the first position was already a fort; 7 tests, full suite 814 passing | G14.7 puzzles next |
| 2026-12-22 | Game 14 online | Hnefatafl online on both boards, each matched apart; the online page names the sides (Attackers, King's side; I attack, I'm the king); sides swap on a rematch; a timed-out move avoids a third repeat; the repeat warning holds the move on the phone until confirmed; 10 tests, full suite 807 passing | G14.6 lessons next |
| 2026-12-22 | Game 14 in the app | Hnefatafl on the home screen with both boards on one page, opening on 7 × 7 for someone new and then on the board last played; a side chosen as with the tigers and goats; the hint line tells each side about an open line to a corner; the king's side is asked before a move that could repeat a position a third time; records by board and side; 11 tests, full suite 797 passing | G14.5 online next |
| 2026-12-22 | Game 14 computer | One computer for both sides and boards, with its own fast board checked against the rules; at the first move the rules judge rings, forts, blocks and repeats; a fork check gives the attackers two more moves of warning; ladders: each level beats the one below; 7 × 7 balanced, 11 × 11 attackers weak (Hard's king's side won 7 of 8 against Hard's attackers); 6 tests, full suite 786 passing | G14.4 in the app next; 11 × 11 attackers to improve |
| 2026-12-22 | Game 14 board | Both sizes on one carved board view; knotwork on the corners and throne; the king larger and crowned; taps within three quarters of a square of a dot count; the end marked by how it came; 11 tests, full suite 780 passing | G14.3 computer next |
| 2026-12-21 | Game 14 rules | Hnefatafl rules for 11 × 11 and 7 × 7 in one file, the diagrams in the sources used as tests; a random attack on forts found that a corner inside a fort is still hostile, now fixed; 24 tests, full suite 769 passing | G14.2 board next |
| 2026-12-21 | Game 14 planned | Hnefatafl chosen (D117), 11 × 11 and 7 × 7 on one card (D118), Copenhagen rules on 11 × 11 (D119), the federation's Brandubh sheet on 7 × 7; rules, start positions and balance checked at the source; G14.1 to G14.7 planned | G14.1 rules next |
| 2026-12-21 | Game 13 puzzles (Game 13 complete) | 100 Fanorona puzzles, each with one proven first turn: 70 take the most stones this turn (2 to 14, chains of two to eight steps; in the medium ones the biggest first row is a trap), 20 win in two turns, 10 win in three. A turn is judged once it is over; Done ends a chain; Show answer rings the turn step by step; the computer plays its toughest defence. Pictures; 10 tests, 745 pass; 15 of the 17 launch games built | Game 14: Hnefatafl or Pachisi, to discuss and plan |
| 2026-12-21 | Game 13 lessons | Six Fanorona lessons on the real board: a step; capturing by moving closer and by moving away; choosing the row; a chain of three steps taking five stones, the card saying what to do at each; capturing is compulsory. The board keeps its size when the closing card appears. Offered once on first play, and from the page and rules card; the last one leads into a game against Easy; pictures; 7 tests, 735 pass | G13.7 puzzles next |
| 2026-12-21 | Connection notices | In every online game: a strip says "Connection lost" with the time left to come back, then "You're back"; no taps meanwhile; a silent line is noticed within twelve seconds; away for over a minute ends with its own reason, and the server keeps a missed result for an hour; a game lost to a server restart says so; leaving off line is honoured; searches and rooms carry on after a drop; pictures in `docs/connection`; 11 more tests, 728 pass | G13.6 lessons next |
| 2026-12-21 | Game 13 online | Fanorona online: a step at a time, checked by the server, 45 seconds a step, the turn kept through a chain and ended with Done; time running out in a chain ends the turn instead of playing a random step; the other player's chain played out step by step and told; chat, resign, rematch; a whole game played to its end over the server. Found and fixed on the way: the phone never reconnected after a lost connection, in any game; it now does, and every play screen shows what was missed; 16 tests, 717 pass | G13.6 lessons next |
| 2026-12-20 | Game 13 in the app | Fanorona in the app: home card after Morris with the flat board; page with level and who moves first; play screen with stones left, a hint line (must capture, which row, capture again or Done, what the other side took), Done beside Undo, lit only while a chain can stop; the computer's whole turn chosen once and played step by step; undo a step at a time; result, records by seat, profile and rules card; pictures; 13 tests, 701 pass | G13.5 online next |
| 2026-12-16 | Game 13 computer | Fanorona computer: searches whole turns (a step, or a capture and its chain, with every place it could stop) and hands back the steps to play one by one, from a turn's start or mid-chain; follows the three biggest forced captures for two turns past its look-ahead; strong points and closing in when ahead; a take-back bug (a chain ending where it took a stone) found by the tests and fixed; ladder Easy 20–0 random and 18–2 greedy, Medium 19–1 Easy, Hard 20–0 Medium; 7 tests, 688 pass | G13.4 in the app next |
| 2026-12-11 | Game 13 board | Fanorona board: a carved board with river stones, upright (9 rows of 5) in a tall space with your stones on the left, since each side starts along a long edge, and flat in a wide one; stones that can move ringed, gold when a capture is compulsory; a picked stone's steps shown with the stones each would take; either-way steps wait for a tap on the row; a chain keeps its stone picked with a gold trail, ended by tapping it or Done; taken stones lift away in turn; pictures; 11 tests, 681 pass | G13.3 computer next |
| 2026-12-10 | Game 13 rules | Fanorona rules: the 5×9 board with diagonals from the strong points (column + row even) and the middle row dark, light, dark, light, empty, dark, light, dark, light, both checked against the paper's drawing first moves; a step is one move, so a step that can capture either way is two moves and a chain is several in one turn, ended early by STOP; compulsory capture; never the same point or the same way twice in a chain; draws by a third repeat or 50 quiet turns each; 13 tests, 670 pass | G13.2 board next |
| 2026-12-10 | Game 13 planned | Fanorona chosen (D113), the first of the last three unique games; the full 5×9 board only, upright on a phone (D114); tap the row to take when a move can capture either way (D115); the standard rules, captures compulsory and chains optional with their two limits (D116); draws as in Morris; G13.1 to G13.7 planned | G13.1 rules next |
| 2026-12-10 | Game 12 puzzles (Game 12 complete) | 60 Dots and Boxes puzzles, 30 a board: take at least K of the boxes left, K proven by searching to the end; exactly one right first line and a beginner's line wrong in each; four themes spread evenly (give back, the safe line, sacrifice, open); later lines judged by the search, the computer defends with the line leaving the fewest answers, several lines a turn on both sides; a wrong line says what it leaves; a plain search agrees on the smaller 3 × 3 ones; 6 tests; 656 of 657 pass in the full run, and the other, a Dayakattam speed test (65 ms against its 60 ms limit, close to the edge on a busy machine), passes on rerun | Discuss game 13 |
| 2026-12-10 | Game 12 lessons | Dots and Boxes lessons on 3 × 3: draw a line; close a box and go again; never the third side (only the safe lines accepted); take the whole chain and win 5 to 4; give two away to keep control (6 to 3, where taking all loses 4 to 5, proven by the Hard search); a lesson lists what each of your lines may be and goes on while your turn does; positions written as pictures; offered once for both boards; pictures; 6 tests, 651 pass | G12.7 puzzles next |
| 2026-12-10 | Game 12 online | Dots and Boxes online: "dots3" and "dots5" as their own room kinds, so quick match keeps the sizes apart; lines checked by the rules, closing a box keeps the turn and each line has 45 seconds; ends with reason "boxes"; on the phone the other player's lines are queued and drawn one by one, yours show at once and are checked once all have come back, what they took is told; online screen names the board; chat, resign, rematch; 8 tests, 645 pass | G12.6 lessons next |
| 2026-12-10 | Game 12 in the app | Dots and Boxes in the app as two games, "dots3" and "dots5", with their own records; one home card after Morris; the page picks the board (3 × 3 or 5 × 5 boxes), the level and who moves first; play shows each side's boxes in their ink, hints that follow the game (a box closed so go again, a box ready, every line gives boxes away), what the computer took, the computer drawing again while it closes boxes, undo; the result says who took how many boxes; profile card; pictures; 9 tests, 637 pass | G12.5 online next |
| 2026-12-10 | Game 12 computer | Dots and Boxes computer on a bit-per-line board: Easy (boxes, then a safe line half the time), Medium (safe lines, then fewest given), Hard (gives back the last two of a chain or four of a ring when the next chain pays, tries every order of the last 16 safe lines, searches the last 22 lines with only take-or-give-back tried at offered boxes and a few lines per chain, opens the cheapest chain and splits twos); fixed a ring that could be given back being scored as taken; ladder Easy 40-0 random, Medium 31-9 and 37-3 Easy, Hard 38-2 and 40-0 Medium (19-1, 20-0 at 0.7 s); 9 tests, 628 pass | G12.4 in the app next |
| 2026-12-10 | Game 12 board | Dots and Boxes board: squared paper on a wooden board, brass pins; red and blue ink instead of light and dark (light ink doesn't show on paper); closed boxes washed in their owner's ink and stamped, round for red and diamond for blue; a tap means the nearest open line, a drawn line flashes no; pencil line under a mouse; lines draw, boxes fill, a skip still reports the box; orange focus for lessons and puzzles; picture tool and pictures; 10 tests, 619 pass | G12.3 computer next |
| 2026-12-10 | Game 12 rules | Dots and Boxes rules in their own file: lines across then down, each with its one or two boxes; who drew each line and closed each box; a line that closes a box (or two) claims it and goes again, any other passes the turn; the game ends with the last line, more boxes wins; `closes` and `gives` for the computer and hints; saving as text; random games on both sizes always end with every box claimed; 11 tests, 609 pass | G12.2 board next |
| 2026-12-10 | Game 12 planned | Dots and Boxes chosen (D109), the last popular game; 3×3 and 5×5 boxes chosen on the page (D110); tap the gap to draw a line (D111); the common rules, closing a box goes again, most boxes wins (D112); G12.1 to G12.7 planned | G12.1 rules next |
| 2026-12-10 | Game 11 puzzles (Game 11 complete) | 90 Morris puzzles, each with exactly one proven first move (the whole move, take included): 25 win a stone, 25 a stone within two moves, 15 two stones within two, 15 win in two, 10 win in three (a top-up run found the last four); proofs cut impossible lines; the puzzle screen finds the toughest defence on a thread (at most about a second); 6 tests, 598 pass | Discuss game 12 |
| 2026-12-09 | Game 11 lessons | Five Morris lessons on the real board: place, make a mill, stones in a mill are safe, move along a line into a mill, fly with three; each accepts only its moves, and a mill asks for its take; first-play offer, rules-card button, a first game against Easy after; 6 tests, 592 pass | G11.7 puzzles next |
| 2026-12-05 | Game 11 online | Morris rooms in the shared lobby (first/second, rematch swaps), one-number moves checked by the rules so a mill must name its take, endings with the rules' reasons (pieces, blocked, repeat, quiet), time-outs place or move at random; online and waiting screens route to Morris; Play online on the page; 9 tests, 586 pass | G11.6 lessons next |
| 2026-12-04 | Game 11 in the app | Morris home card, page (first, second or coin toss; lessons, puzzles and online hidden until built), play screen with hints that follow placing, mills, taking and flying, and the computer's captures told; result with why it ended (two stones, no move, third repeat, 50 moves each); records by seat and a profile card; the board no longer shows a stone waiting for its take as still in the row; 9 tests, 577 pass | G11.5 online next |
| 2026-12-04 | Game 11 computer | Morris computer: alpha-beta with a position table on whole moves (the rules' numbers, checked in 300 positions); quiet search over mills (without it Hard 4–5–3 against Medium); scoring stones 100, mills 25, open twos 18, moves 4, blocked -8 (moves along lines proven to matter); take-now bonus and root repetition awareness; levels depth 1 / 3 / 1.2 s; ladder Easy 20–0 greedy, Medium 20–0 Easy, Hard 10–1–1 Medium; 7 tests, 568 pass | G11.4 in the app next |
| 2026-12-03 | Game 11 board | Morris board: wooden frame and maple surface with the squares inlaid, river stones (light first), each player's stones to place in a row by their side; tap to place, pick then point to move, any point when flying; a mill glows gold and the takeable stones ring red, tap to take or tap your stone to take the move back; arcs, slides, flights and lifts; a skipped move still reports its mill and capture; preview; picture tool and pictures; 10 tests, 561 pass | G11.3 computer next |
| 2026-12-03 | Game 11 rules | Nine Men's Morris rules in their own file: 24 points, 16 mills, lines from the mills; a turn is one number (from, to, take), a mill listed once per piece it may take; mill protection, two mills take one, flying only with all placed and three left; lose on two pieces or no move (never blocked while placing); draws on a third repeat or 50 moves each, cleared by a capture; history saved as text; random games about 77 moves; 20 tests, 551 pass | G11.2 board next |
| 2026-12-03 | Game 11 planned | Nine Men's Morris chosen (D105); flying at three pieces (D106); two mills at once take one piece (D107); the common modern rules (D108); draws on a third repeat or 50 moves each without a capture; G11.1 to G11.7 planned | G11.1 rules next |
| 2026-12-01 | Game 10 puzzles | 110 Oware puzzles (60 most seeds this turn, 25 win in one, 25 win in two), each with one proven first move; difficulty by how many pits the chain takes; repeat history set the same in the generator and on the screen; generator `--only=` keeps the other games' puzzles and ids; Puzzles card; pictures; seed puzzle tests widened to Oware, 531 pass. Oware complete (12 of 17) | Choose game 11 |
| 2026-12-01 | Game 10 lessons | Four Oware lessons on the real board (the skipped pit, 2s and 3s, a chain capture, feeding), each accepting only its teaching pit; Learn to play, the tutorial button and the first-play offer turned on; 2 new tests and the seed lesson tests widened to Oware, 531 (a Dayakattam timing check needed a rerun under load) pass | G10.7 puzzles next |
| 2026-12-01 | Game 10 online | Oware rooms and quick match on the seed games' lobby, started on Oware's own rules and checked move by move (feeding too); history sent with the state so a repeat is agreed; reasons "repeat" and "stuck" shown on the result like offline; Play online on the page; 8 tests, 529 pass | G10.6 lessons next |
| 2026-12-01 | Game 10 in the app | Oware's home card beside Mancala and Pallanguzhi; the seed screens with Oware's rules card; hints for a grand slam and an empty row to feed; the result explains a repeat or a stuck game; own record and profile line; lessons and online left off the page until built; a skipped move now still reports its grand slam, repeat and sweep; 8 tests, 521 pass | G10.5 online next |
| 2026-12-01 | Game 10 computer | The sowing computer plays Oware as is; Oware scores seeds on your side at 10 (not 25), which beat 25 by 22–11 in 34 depth-6 games; ladder Easy 0–12 Medium, Medium 0–12 Hard, Hard vs Hard 5–6 with 1 draw, Hard depth 8 at the start; self-play and stats tools take `--game=`; 3 tests, 513 pass | G10.4 in the app next |
| 2026-12-01 | Game 10 board | Oware on the sowing board: piles beside the tray as in Pallanguzhi; a grand slam rings the pits it would have taken and takes nothing (`grand`); a repeat pauses before the sweep (`repeat`); pits that can't feed refused; shot tool draws all three seed games; 6 tests, 510 pass | G10.3 computer next |
| 2026-12-01 | Game 10 rules | Oware on the sowing engine: sowing skipping the starting pit, chain captures of 2s and 3s, a grand slam capturing nothing, feeding as part of the legal moves, the end on 25 / 24 each / no move / a repeat (positions remembered since the last capture, saved as text); 14 tests, sowing tests unchanged, 504 pass | G10.2 board next |
| 2026-12-01 | Game 10 planned | Oware chosen (D101), standard Abapa rules (D102), a grand slam captures nothing (D103), a repeated position ends the game with each taking their side (D104); G10.1 to G10.7 planned. Counts corrected: 11 of 17 built | G10.1 rules next |
| 2026-12-01 | Game 9 puzzles | 100 Dayakattam puzzles from 450 computer games in Ludo's "which token?" form (Capture, Escape, Capture safely, Two throws), out of reach measured along each rival's route with the stick throws; wrong tokens explained; every answer proven again by plain play; Puzzles card; pictures; 7 tests, 490 pass. Dayakattam complete (11 of 17) | Choose game 10 |
| 2026-12-01 | Game 9 lessons | Five Dayakattam lessons on the real board with the sticks set to each throw: a 1 to begin, capture, going round again without a capture, a capture opening the way in, home with the exact throw; Learn to play card, Try the tutorial, offered once, first game against Easy; picture; 6 tests, 483 pass | G9.7 puzzles next |
| 2026-12-01 | Game 9 online | Dayakattam on the race-game rooms: server throws the sticks (faces sent), checked moves, single choices played at once, computers on the server, no variant in quick match; Play online card; shared online page (no variant row, level kept), room and waiting screens; online play with the server's throws in order and the capture hints; result with Rematch; 8 tests, 477 pass | G9.6 lessons next |
| 2026-12-01 | Game 9 in the app | Dayakattam home card; game page with seats and level; play on Ludo's pattern with the sticks, computers throwing by themselves, single choices played for you, hints for a first capture and a reminder to capture, throw history with 12; result with places; records and profile card; checked at phone size; 9 tests, 469 pass | G9.5 online next |
| 2026-12-01 | Game 9 computer | Dayakattam computer adapted from Ludo's: throws weighted by the stick odds, danger along each rival's route (circling included), a score for having captured, rings reached; ladder 65.5 / 64.5 / 65.0% (2 players), 45.5 / 43.0 / 42.5% (4 players, fair 25%); Hard about 60 ms a move; 5 tests, 460 pass | G9.4 in the app next |
| 2026-11-30 | Game 9 board | Dayakattam board: 7 by 7 rings shading to a gold centre rosette, coloured start squares with arrows, crossed safe squares, turn-in arrows; brass stick dice tumbling with the throw on a badge; waiting tokens on pads, home tokens in the centre; hops, circling, captures sliding back; Ludo's board API; pictures; 10 tests, 455 pass | G9.3 computer next |
| 2026-11-30 | Game 9 rules | Dayakattam rules: stick throws with the real odds, the 48-step route (outer ring anticlockwise, middle and inner rings clockwise, centre), entering on a 1, circling until a capture, captures send every rival on the square home, 8 safe squares, throw again on 1, 5, 6, 12 and captures, exact finish; simulation: every game ends, about 8 min for 2, 25 for 4; 12 tests, 445 pass | G9.2 board next |
| 2026-11-30 | Game 9 planned | Dayakattam chosen (D96): two stick dice, throws 1 to 6 and 12 with the real odds (D97), 7 by 7 board, four tokens, a 1 to enter (D98), capture before going in (D99), throw again on 1, 5, 6, 12 and captures (D100); G9.1 to G9.7 planned | G9.1 rules next |
| 2026-11-30 | Game 8 walkthrough | Snakes and Ladders walkthrough: roll and move, a ladder, a snake, the exact finish, with the die set to each step's roll; Learn to play card, Try the tutorial on both rules cards, offered once on first play, first game against the computer; picture; 5 tests, 433 pass. Game 8 complete (10 of 17: Snakes and Ladders and Paramapadham count as two) | Choose game 9 |
| 2026-11-30 | Game 8 online screens | Play online card on the Snakes page; Ludo's online page and room screen now serve both games (Board chip instead of Classic / Quick, no level); online play shows the server's rolls in order and checks the position, hints, countdown, notices, chat; result with Rematch; online results per board; 3 tests, Ludo's still pass, 428 pass | G8.6 lesson next |
| 2026-11-30 | Game 8 online platform | Ludo's rooms became race-game rooms (`server/race_lobby.gd`) serving Ludo and Snakes and Ladders: host seats, quick match for 2 or 4 kept apart by game and board, server dice with the whole move in "rolled", computers on the server, take-over on leaving, time-outs, rematch; 8 tests, Ludo's and the other games' room tests unchanged, 425 pass | G8.5 online screens next |
| 2026-11-30 | Game 8 in the app | Snakes and Ladders home card; game page with Classic / Paramapadham chip and seats (no levels); play with computers rolling by themselves, hints naming each climb, slide, bounce and Paramapadham's virtues and vices, roll history, computers' race played out; result with places; records per board, profile card; checked at phone size; 8 tests, 417 pass | G8.4 online platform next |
| 2026-11-30 | Game 8 board | Snakes and Ladders board for both boards: winding numbered squares, wooden ladders, curling spotted snakes, gold last square (star / lotus for Vaikuntha), Paramapadham's virtue and vice labels; pads and die sized to match Ludo's; a roll plays the whole move (hops, bounce, climb, slide); pictures; 9 tests, 409 pass | G8.3 in the app next |
| 2026-11-30 | Game 8 rules | Snakes and Ladders and Paramapadham rules (exact roll with bounce back, a 6 rolls again, Paramapadham starts on a 1); our own layouts tuned by simulation from 81 to 40 turns (classic) and 75 to 52 (Paramapadham), about 6 and 8 min for four; 12 tests, 400 pass | G8.2 board drawing next |
| 2026-11-30 | Game 8 planned | Snakes and Ladders chosen, with Paramapadham as a board chip (D91); exact roll with bounce back (D92), a 6 rolls again (D93), Paramapadham starts on a 1 (D94) with 132 squares and virtue / vice names (D95); no levels or puzzles; G8.1–G8.6 planned | G8.1 rules next |
| 2026-11-30 | Game 7 puzzles | 100 Ludo puzzles from 250 computer games: which token reaches the goal with the roll shown (Capture, Escape, Capture safely, Two rolls); wrong tokens explained; every answer proven again by plain play in the tests; Puzzles card; board tap now prefers the token standing on a square over another's landing dot; pictures; 8 tests, 388 pass. Ludo complete | Next game (8) |
| 2026-11-30 | Game 7 lessons | Five Ludo lessons on the real board with the die set to each lesson's roll: come out on a 6, move by the roll, capture, stars are safe, home with the exact roll; Learn to play card, Try the tutorial on the rules card, offered once on first play, first game against Easy; pictures; 6 tests, 380 pass | G7.8 puzzles next (form to decide) |
| 2026-11-30 | Game 7 online screens | Ludo page's online card; Ludo online page (find 2 or 4 players, invite friends with seats per colour, join by code); room screen (seats, host's chips and Start, quick match count with the computer offer or Start now with computers / empty seats); online play showing the server's rolls and moves in order, names on pads, countdown, notices, chat bubbles by the pads, computer taking over; result with Rematch; records; 3 tests, 374 pass | G7.7 lessons next |
| 2026-11-30 | Game 7 online platform | Ludo rooms in the lobby: host sets each seat (Friend / Computer / Empty) and starts, friends join by code; quick match for 2 or 4, Classic and Quick apart, fill with computers or empty seats; server rolls the dice and checks moves; computers step every 1.2 s; leaving hands your tokens to a computer (2-player: the other wins); time-outs, reconnects, computers' race played out, rematch, chat; 15 tests, 371 pass | G7.6 online screens next |
| 2026-11-30 | Game 7 in the app | Ludo home card, game page with You / Player / Computer / Empty per colour (one You, two seats and a person needed), level, Classic / Quick; play with names on the pads, random first player, computers rolling by themselves, single choices played for you, roll history, computers' race played out once the people finish; result with places; records with places on the profile; 9 tests, 356 pass; checked in the web build | G7.5 online platform next |
| 2026-11-30 | Game 7 computer | Ludo computer chooses the token, the game rolls: Easy a beginner, Medium scores progress, safety and danger (slips 30%), Hard looks a roll ahead (about 25 ms a move); ladder 2 players: Easy 62% vs random, Medium 80% vs Easy, Hard 77% vs Medium; 4 players (one vs three, fair 25%): 33%, 61%, 52%; scoring tweaks all within noise; 6 tests, 347 pass | G7.4 in the app next |
| 2026-11-30 | Game 7 board | Ludo board in the meadow: classic cross in four colours, start squares and stars, pads with a die that tumbles and glows for a tap, glowing tokens with landing dots, hops square by square, captured tokens sliding home, shared squares side by side, medals for places, board turned so any colour sits bottom left; preview; 6 pictures; 10 board tests, 341 pass | G7.3 computer next |
| 2026-11-30 | Game 7 rules | Ludo rules on the track engine: yard, shared track, home columns, safe squares, extra rolls, three 6s, captures, exact roll home, places, empty seats, Quick mode, roll history; 12 tests, 331 pass; random play: first player 52.6% (2 players), Quick about half as long | G7.2 board drawing next (pictures first) |
| 2026-11-30 | Game 7 planned | Ludo chosen (biggest audience, first track-and-dice game); classic rules, truly random dice with a roll history, each seat You / Player / Computer / Empty, host-set seats online, classic four colours, Classic or Quick (D82–D87); G7.1–G7.8 planned | G7.1 rules next |
| 2026-11-30 | Game 6 puzzles | Proofs of short goals against every defence; generator per rule set (about 50 games and 3.5 minutes each); 80 + 80 puzzles: win a piece in 1 (20) or 2 (20), two pieces in 2 (15), win the game in 2 (15) or 3 (10); puzzle screen with toughest defence; 6 tests, 319 pass | Checkers complete; game 7 next |
| 2026-11-29 | Game 6 lessons | Five Checkers lessons per rule set (move, capture or backward capture, chains, crowning, kings or flying kings), lesson screen, Learn card, first-play offer per rule set, rules-card buttons; 6 tests, 313 pass | G6.7 puzzles next |
| 2026-11-29 | Game 6 online | Checkers in the lobby per rule set (paths checked against the rules, timeouts play a legal path, ends by capture, blockade or the draw rules); online card, seat chips, waiting screen, online play and result with rematch; 5 lobby tests, 1 screen test on the real server, 307 pass | G6.6 lessons next |
| 2026-11-29 | Game 6 in the app | Checkers home card, game page with the rules chip (remembered), play screen (pieces left, board turned round for Red, undo, computer on a thread), result screen naming how the game ended, Profile record per rule set; 8 app tests, 301 pass. Browser check stopped part way because the pane was in use | G6.5 online next |
| 2026-11-28 | Game 6 computer | Checkers search with make and take back, position table, captures followed past the look-ahead; Easy 1 ahead, Medium 4, Hard about 7 (1.2 s); ladder: Medium beat Easy 37/40, Hard beat Medium 21/24 (3 draws, no losses); 6 tests, 293 pass | G6.4 in the app next |
| 2026-11-28 | Game 6 board | Checkers board in the meadow: cream and green squares, red and black pieces, crowns that pop on, glowing movable pieces and landing squares, chains tapped one landing at a time, hops with taken pieces lifting away, board turned round for Red; preview; 4 pictures; 8 board tests, 287 pass | G6.3 computer next |
| 2026-11-28 | Game 6 rules | Checkers rules for both rule sets: chains as one move, optional captures, crowning per rule set, flying kings, wins, automatic draws, save and load; 11 rule tests, 279 pass; 1,000 random games each: English 53% draws, International 4%; about 4,000 positions a second | G6.2 board drawing next (pictures first) |
| 2026-11-28 | Game 6 planned | Checkers chosen over Ludo (dice and 4-player rooms come as their own phase); English and International rules per game, optional captures with chains finished, red and black, player chooses who starts, automatic draws (D76–D81); G6.1–G6.7 planned | G6.1 rules next |
| 2026-11-28 | Game 5 puzzles | Exact end-of-game proofs on bitboards; generator (400 games, 134 s); 130 puzzles: make them pass 25, endings 4–6 30, 7–8 30, 9–10 25, 11–12 20; puzzle screen plays endings to the last disc; 6 tests, 268 pass; checked in the browser | Reversi complete; game 6 next |
| 2026-11-28 | Game 5 lessons | Five Reversi lessons (flip, line, eight directions, corner, pass) with a lesson screen, Learn card, first-play offer and rules-card button; 6 tests, 262 pass; checked in the browser | G5.7 puzzles next |
| 2026-11-28 | Game 5 online | Reversi in the lobby (moves checked, automatic passes, ends on the disc count); online card, seat chips, waiting screen, online play and result with rematch; 4 lobby tests, 2 screen tests on the real server, 256 pass | G5.6 lessons next |
| 2026-11-28 | Game 5 in the app | Reversi home card, game page, play screen (disc counts, passes explained, undo, computer on a thread), result screen, Profile record; 8 app tests, 250 pass; checked in the browser | G5.5 online next |
| 2026-11-28 | Game 5 computer | Negamax on bitboards, 60k–100k positions a second; Easy naive (disc count), Medium 4 ahead + perfect last 8, Hard 5 ahead + perfect last 10; ladder 40 games: Easy vs greedy 16–21–3, Medium beat Easy 40/40, Hard beat Medium 30/40; 7 tests, 242 pass | G5.4 in the app next |
| 2026-11-28 | Game 5 board | Wooden tray in the meadow, grass squares, discs that settle and turn over along each line, glowing dots for legal moves, last move ringed; preview; 4 pictures; 10 board tests, 235 pass | G5.3 computer next |
| 2026-11-28 | Game 5 rules | Reversi rules on bitboards (masked shifts for the sign bit and edges), passing, game end; 10 rule tests, 225 pass; 2,000 random games: first 45%, second 51%, draws 4%, about 11,000 positions a second | G5.2 board drawing next (pictures first) |
| 2026-11-28 | Game 5 planned | Reversi chosen; rules, first-move choice, look and hints decided (D72–D75); G5.1–G5.7 planned | G5.1 rules next |
| 2026-11-28 | Game 4 puzzles | Puzzle proofs on bitboards; generator (600 games, 75 s); 130 puzzles: make four now 25, saves 45, win in 2 35, win in 3 25; puzzle screen and page card; 6 tests incl. a plain-solver cross-check, 215 pass; checked in the browser | Four in a Row complete; game 5 next |
| 2026-11-28 | Game 4 lessons | Four Four in a Row lessons and their screen; Learn to play card, rules-card button and first-play offer; first game vs Easy moving first; 6 tests, 209 pass; played through in the browser at phone size | G4.7 puzzles next |
| 2026-11-27 | Game 4 online | Lobby plays "fourinrow" (seats first/second, results four or full); online card on the page; seat chips on the online screen; waiting screen routes to the Four in a Row play screen; 5 lobby tests and 1 screen test against the real server, 203 pass; checked live against a scripted player | G4.6 lessons next |
| 2026-11-27 | Game 4 in the app | Four in a Row home card, game page (first/second/coin toss), play and result screens, record by seat on the profile; rules card without tutorial until G4.6; 7 app tests, 197 pass; played against the computer in the browser at phone size | G4.5 online next |
| 2026-11-27 | Game 4 computer | Four in a Row search on bitboards with threat spaces, levels Easy/Medium/Hard; ladder: Medium beat Easy 38/40, Hard beat Medium 17/20; 9 opponent tests, 190 pass | G4.4 in the app next |
| 2026-11-27 | Game 4 board | Four in a Row board view and preview: wooden stand on feet in the meadow, orange and cream discs, falling disc with a bounce, landing hints, winning line; 8 board tests, 181 pass; pictures for approval | G4.3 computer opponent next |
| 2026-11-27 | Game 4 rules | Grid geometry (69 lines of four on 7 × 6); Four in a Row rules on bitboards; 14 rule tests, 173 pass; 5,000 random games: first player 56%, about 75,000 positions a second | G4.2 board drawing next (pictures first) |
| 2026-11-27 | Game 4 planned | Four in a Row chosen; rules, first-move choice, look and Hard level decided (D68–D71); G4.1–G4.7 planned | G4.1 grid engine and rules next |
| 2026-11-27 | Game 3 puzzles | Puzzle generator takes --board; 130 proven Bagh-Chal puzzles (safe 40, capture in 2 40, trap in 1 25, trap in 2 25); Puzzles card on the page, puzzle screen per board, solved remembered; 4 tests, 159 pass; checked in the browser at phone size | Bagh-Chal complete; game 4 next |
| 2026-11-27 | Game 3 lessons | Five Bagh-Chal lessons on the shared tutorial screen; Learn to play card, rules-card button and first-play offer; fixed pieces landing off their point when the board resizes mid-move; 6 tests, 155 pass; played through in the browser at phone size | Puzzles next (G3.7) |
| 2026-11-27 | Game 3 online | Lobby plays "baghchal" on the tiger rules; online card on the Bagh-Chal page; online and waiting screens route tiger games by board; online results on Bagh-Chal's record; 4 lobby tests and 1 screen test against the real server, 149 pass; checked in the browser against a second player | Lessons, puzzles next (G3.6–G3.7) |
| 2026-11-27 | Game 3 in the app | Bagh-Chal home card; Tiger & Goat page, play and result screens take the board; Bagh-Chal rules card and record (by side) on the profile; 4 app tests, 144 pass; checked in the browser at phone size | Online, lessons, puzzles next (G3.5–G3.7) |
| 2026-11-27 | Game 3 computer | Bagh-Chal opponent: captures checked past the horizon, look-ahead always ends with tigers to move, goats look one move further, edge and double-threat scoring; Tiger & Goat unchanged; level ladder tool; 6 opponent tests, 140 pass | Hard vs hard leans tigers (70%); app, online, lessons, puzzles next (G3.4) |
| 2026-11-27 | Game 3 board | Tiger board view draws any board; Bagh-Chal scene with snowy peaks, prayer flags and a square plateau; Tiger & Goat unchanged; 4 board tests, 134 pass | Not playable in the app yet (G3.4); goat play next (G3.3) |
| 2026-11-27 | Game 3 rules | Tiger engine takes the board as data (Tiger & Goat, Bagh-Chal); Bagh-Chal 5x5 board, 4 corner tigers, 20 goats, traditional no-repeat; 11 new tests, 130 pass; self-play: every game ends, tigers lead (100% at 3-move look-ahead, 65–75% deeper) | The computer's goat play needs Bagh-Chal scoring (G3.3); board drawing next (G3.2) |
| 2026-11-27 | Game 2 puzzles | 220 proven puzzles (most seeds this turn, win in 1, win in 2) generated in seconds by `tools/make_sowing_puzzles.gd`; puzzle screen with tries, Show answer and reasons; progress per game; checked in the browser; 119 tests pass | **Game 2 is complete.** Daily tab stays Tiger & Goat for now; a rotating daily is a later decision |
| 2026-11-27 | Game 2 lessons | Four hands-on lessons each for Mancala and Pallanguzhi (sow, go again or relay, capture or pasu, the end); Learn to play card, Try the tutorial on the rules card, one-time offer on first play; checked in the browser; 115 tests pass | Puzzles for the seed games (G2.5b) still to do; lesson timing to check with real first-timers |
| 2026-11-27 | Game 2 online | Server rooms and quick match know their game (old apps get Tiger & Goat); seed games online with timer, chat, resign, reconnect, rematch that swaps who starts; chat picker moved to shared code; checked live against a scripted player; 111 tests pass | Still to do for game 2: tutorial and puzzles (G2.5). Restart the game server after pulling (the running one must have the new lobby) |
| 2026-11-27 | Game 2 in the app | Both games playable: home cards, game page, play screen with panels and hints, result popup (shared base with Tiger & Goat), records and profile card; first player alternates per game; tried in the browser; 104 tests pass | Online (G2.6) and tutorial/puzzles (G2.5) still to do; timing in the browser pane was throttled, so feel needs checking on the phone |
| 2026-11-27 | Pallanguzhi pasu fix | Pasu now goes to the pit's owner (D63 revised); hard searches 9 deep, ladder clean, hard vs hard close (11 of 24 drawn); 98 tests pass | Next: put both games in the app (G2.4) |
| 2026-11-27 | Game 2 computer | Search opponent with three levels; Kalah ladder clean (each level beats the one below); found Pallanguzhi as ruled is a 7-move forced win for the first player; compared 7 variants; pasu-to-owner option added to the rules; 98 tests pass | Pallanguzhi pasu rule needs a decision before the app step |
| 2026-11-27 | Game 2 board | Wooden tray on the meadow, pebble seeds with count chips, Kalah stores or Pallanguzhi piles, one-tap moves, seeds animated one drop at a time with a new pebble sound, tap to skip; 92 tests pass | Not playable in the app yet (G2.4); pictures in docs/game2/, made by `tools/shot_sowing.tscn` |
| 2026-11-27 | Game 2 rules | Kalah and Pallanguzhi share one sowing core that records every step for animation; 14 new tests, 81 pass; 1,000-game self-play: all games end, first player has a clear edge (greedy: Kalah 58–32, Pallanguzhi 84–12) | First player must alternate in both games; next is the board and seed animation |
| 2026-11-27 | Polish pass 1 | Eight sounds; last-move trail on the board; meadow fills the full width; pick-up bounce; "nowhere to go" hint for stuck pieces; meadow-green start screen; 67 tests pass | Still to polish: visual identity review (5.1), stats/saving review (5.3), comfort checks on a real phone (5.4), website (5.5) |
| 2026-11-27 | Daily puzzle | 194 proven puzzles from 300 self-play games; Daily tab with today's puzzle, streak, best, practice; home card shows today's number; 64 tests pass | Puzzle #1 date is 2026-11-01 for now; reset to the launch date before release. Sharing copies text only until the website exists |
| 2026-11-27 | Tutorial | Five hands-on lessons; welcome card on first launch; Learn to play card on the game page, How to play card and Settings; fixed goats not placeable with Move hints off; 58 tests pass | First-timer timing (under 90 s) still to check with real people (Checkpoint C) |
| 2026-11-26 | Phase 2: computer opponent | New opponent with position table and background thinking; self-play tool (`game/tools/self_play.gd`); 5 captures kept; goats win after 40 tiger moves without a capture; summit spacing; 53 tests pass | Checkpoint B still needs the phone (levels feel, speed) |
| 2026-11-26 | End-of-game popup | Result now pops up over the board (confetti on a win) instead of a separate page; shown the moment the game ends and fades in after the last move; pieces no longer draw over it; 2 new tests (44 pass) | The browser pane was too laggy to replay the manual win reliably; the automated in-browser win showed the popup |
| 2026-11-26 | Online play (pulled forward, D54) | Server (`game/server/`, `tools/run_server.sh`), rooms with codes, quick match, server-checked moves, 45 s turns, chat faces and phrases, reconnect, rematch; 16 new tests including real-WebSocket end-to-end and app-screen tests; 42 tests pass; played live in the browser against a second connection | Server runs on this computer only; internet hosting, report/block and server restarts still to do |
| 2026-11-26 | Phase 1 started in `game/` | Rules with 22 tests, app shell with all screens, interim computer opponent, app walk-through test; all 26 tests pass; web and Android builds work | Remaining in phase 1: golden games file; phone checks. Phone server is now `app-web-phone` on port 8061 |
| 2026-11-25 | Trial redesign | Tiger & Goat, English only, Plato-like screen, "Hill and meadow" look | Decisions D40–D45 in DISCUSSION.md sections 23–24 |
| 2026-11-19 | Trial T0.1–T0.3, T0.6, T0.7 | Playable board in brass and wood; exports work; look-ahead 6 moves in 1 s on the laptop's browser | Phone checks outstanding. Run the web build with the `trial-web` preview (`.claude/launch.json`) |
| 2026-11-16 | Design direction | Brass-and-wood board, light app, shapes plus colour, kolam decoration | Starting palette in DISCUSSION.md section 22 |
| 2026-11-16 | Tools set up | Godot 4.7.2, JDK 17, Android SDK (API 35 and 36, NDK r28b), Android Studio, GitHub CLI; local Git repository | Empty test app: Android 27 MB, web 9.8 MB compressed. Android size will be near the trial's limit. Details in docs/SETUP.md |

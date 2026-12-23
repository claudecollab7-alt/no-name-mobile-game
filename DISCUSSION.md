# Traditional Games Project — Discussion Notes

Living document. Updated as the discussion moves. Newest changes are listed in the [Change log](#change-log) at the bottom.

- **Started:** 2026-11-14
- **Direction (confirmed 2026-11-16):** a global multiplayer games platform, built one game at a time. Sections 20 and 21 hold the current plan; where an older section disagrees with them, sections 20 and 21 win.
- **Build plan:** [BUILD_PLAN.md](BUILD_PLAN.md) holds the task-by-task plan for the trial week and release 1, with a progress tracker.
- **Stage:** All 17 launch games are built and checked on a phone (2026-12-23). Now getting ready for Google Play: section 45, steps R.1 to R.14.
- **Workflow:** Ideas and decisions with Fable → development with Opus. Order of work: discuss → decide architecture → detailed plan → build one piece at a time.
- **Caveat on numbers:** every figure here is a rough estimate from general knowledge, not fresh research. Anything marked *(verify)* must be researched before we rely on it.

---

## Current plan at a glance

The short version of everything decided so far. Details and reasons are in the numbered sections.

| Topic | Where things stand |
|---|---|
| Product | A global multiplayer board-games platform: play people or the computer. One app that grows a game at a time. |
| Signature | Rare traditional games alongside familiar world classics that act as doorways. Presented for a global audience, with no regional language or script in the app (section 23). |
| Audience | Players worldwide, English-speaking first. |
| First game | Aadupuli, sold as "Tigers & Goats". Rules in section 17. |
| Second game | Mancala, with Pallanguzhi as the unique variant. |
| Launch | All 17 games (D60): 8 popular, 9 unique. See section 28. |
| Release 1 | All 17 games: versus computer, on one phone, online (friends and finding a player), lessons, puzzles. No money features. Plan in section 45. |
| Later releases | Board themes, progress backup, friends list; then ranks, coins, cosmetics, opt-in ads. |
| Name | **Tiger & Goat** is the first game's name and its store title. The platform brand (and the permanent app identifier) is still open (D44). |
| Languages | English only at launch; text system ready for more languages later. |
| Platforms | Android and web first; iPhone later. |
| Tech | Godot (GDScript) for the game; Godot on a rented machine for the server; plain website with the game embedded. |
| Money | No forced ads, ever. Cosmetics and coins; opt-in ads for extra coins. |
| Chat | Preset phrases and emotes only. |
| Look | "Hill and meadow": the board is a sandy hill with the tigers' cave on the summit and a meadow below; orange tigers and fluffy goats; brass and wood becomes an unlockable theme (section 24). |
| Empty lobbies | Clearly labelled computer opponents after a short wait. No disguised bots. |
| Who builds | Opus writes the code; you review and test. 10–20 hours a week, almost no budget. |
| If late | Cut features, keep the date. |
| Still open | Platform brand name for the app identifier (needed by week 11); phone half of the Godot trial. The board and the tiger start are verified. |
| Build plan | [BUILD_PLAN.md](BUILD_PLAN.md): tasks, checkpoints, risks and the progress tracker. |

---

## 1. The idea

A mobile game (probably web too) that brings back old traditional games, starting with South India and growing outward.

Games named so far:

| Game | Type | Notes |
|---|---|---|
| Paramapadham | Dice race (ancestor of snakes and ladders) | Pure luck. Strong festival tie (Vaikuntha Ekadasi). Each snake/ladder carries a moral meaning. |
| Aadupuli (Aadu Puli Aattam) | Asymmetric strategy, 3 tigers vs 15 goats | Pure skill, no dice. Short matches. |
| Pallanguzhi | Sowing game (mancala family), 14 pits | Deep, but long and harder to teach. Many regional names and rules. |
| Goli (marbles) | Physical dexterity | Not a board game. Needs physics. Parked. |
| Pambaram (spinning top) | Physical dexterity | Not a board game. Needs physics. Parked. |
| Dayakattam / Thayam *(suggested)* | Dice race for 2–4, cousin of Ludo/Pachisi | Borrows existing Ludo demand. Best fit for 4-player multiplayer. |

### Stated preferences

- No forced in-game ads. At most opt-in rewarded ads for extra gold.
- Revenue from cosmetics and game-related purchases.
- Slow and steady growth, not an immediate hit.
- Wants hard truths, not encouragement.

---

## 2. Hard truths

1. **"Forgotten" means no demand.** Nobody searches the store for Pallanguzhi. People who remember it are mostly 40+, who download and pay least. People under 30 don't know the rules. The real product is the teaching, not the board.
2. **Rules can't be owned.** Pallanguzhi and Aadupuli apps already exist, and anyone can copy ours. One developer has had the same three games live since January 2026 with only about a hundred installs each (section 19).
3. **India gives downloads, not revenue.** Roughly 1–2% of players ever pay, in small amounts. Diaspora players (US, UK, Gulf, Singapore, Malaysia) are likely worth many times more each.
4. **Multiplayer is the most expensive feature and the worst one at small scale.** An empty lobby kills a game faster than no lobby.
5. **Goli and pambaram are a different kind of game.** They need a physics engine and a different feel. Parked.
6. **Art and feel are the bottleneck, not code.** Brass, wood, tamarind seeds, cowrie shells and the sound of seeds dropping are the delight.
7. **Most solo games earn close to nothing.** Plan this as a multi-year craft with near-zero running cost, not as income in year one.
8. **"Slow and steady" only works if retention is good.** Stores reward momentum, so fix how many players come back before spending anything on promotion.

---

## 3. Market: what gets downloaded most

Top multiplayer casual games in India: Ludo King, Carrom Pool, 8 Ball Pool, Callbreak.

What they share:

- Players already know the rules.
- Matches are short.
- Private play with friends and family.
- Work offline and on cheap phones, with a small download.

**Lesson for us:** our games fail the first point. Teaching in under a minute has to be excellent.

---

## 4. Retention: what makes people stay

| Honest hooks (use these) | Manipulative tricks the big ones use (avoid) |
|---|---|
| Private rooms with a WhatsApp invite link | Bots disguised as real people |
| 3–8 minute matches | Rigged early wins, then engineered losing streaks |
| Ranks and visible skill growth | Streaks built on loss aversion |
| Festival events and collections | Fake countdown offers and discounts |
| Friends list and rematch button | Betting coins until bankrupt, then selling coins |
| | Two currencies to hide real prices; notification spam |

**Position:** no disguised bots, no rigged dice. For a dice game, trust is the product. "Dice is rigged" is the most common 1-star review in this genre.

Rough retention targets for a casual board game *(verify)*: 35–40% return the next day, 12–15% after a week, 5%+ after a month.

---

## 5. Spending: what makes people pay

- Removing ads and coin packs (for betting) are the biggest earners in this genre.
- Cosmetics only sell when other people see them, so they need a social audience first.
- Season passes work once there are regular players.
- India price points must be small: about ₹10–₹89.
- A one-time "supporter" unlock may beat cosmetics for diaspora parents who want their children to know these games.

---

## 6. Ratings: what loses and earns stars

**Loses stars**

- Forced ads, especially mid-game
- Perceived rigged dice and fake players
- Opponents who stall or quit without penalty
- Coins lost to a dropped connection
- Crashes on cheap phones, or a forced login
- Wrong rules ("that's not how my grandmother played")
- Pay-to-win, toxic chat, notification spam

**Earns stars**

- Smooth reconnection
- Offline play
- House-rule toggles for regional variants
- Replying to reviews
- Asking for a rating only after a win

---

## 7. Moats: staying on top when copied

Leaders are not protected by complexity (Ludo has a thousand clones). They stay on top because:

- Your friends are already there.
- Matches are instant at any hour.
- Rating count and store rank compound.
- Players have years of progress and inventory.
- They have ad budgets.

Making the game complicated only hurts our own players.

**Moats a solo developer can build**

| Moat | How |
|---|---|
| Authenticity depth | Every regional variant, name and story, in regional languages. Big studios won't bother. |
| Home of the category | Each added game makes the whole collection harder to copy. |
| Web presence | Own "how to play Pallanguzhi" searches → play in browser → install. |
| Community | Tamil sangams, schools, festival tournaments. |
| Small niche | Too small for giants to care about, at least at first. |
| Player identity | Rank, friends, collection and history that players don't want to abandon. |

**Risk:** if it gets big, a giant can add our game as a mode within a month. By then the community must be the moat.

---

## 8. Ads

Not necessary. The plan (opt-in rewarded only) is right for ratings and retention. The cost: for most Indian casual games, ads are the majority of revenue.

| Ad type | India, per 1,000 views | US, per 1,000 views |
|---|---|---|
| Rewarded video | about $0.5–2 | about $10–20 |
| Interstitial | about $0.3–1.5 | about $5–12 |
| Banner | about $0.05–0.3 | about $0.5–1 |

*(verify all)*

Example: 1,000 daily Indian players × 2 rewarded ads each ≈ ₹4,000–10,000 a month.

Steps:

1. Open an AdMob account.
2. Add the SDK and a consent prompt.
3. Add rewarded placements.
4. Add mediation once there is volume.

If children are a target audience, only certified ad networks and non-personalised ads are allowed.

---

## 9. Ideas

- **Positioning:** "games your grandmother played", not "forgotten games". A *thinnai* (the veranda where these were played) as the home screen, possibly the name.
- **Mode order:** vs computer and pass-and-play first → friend links → public matchmaking last. Grandparent and grandchild on one phone is the core use case.
- **Honest bots with character:** a named "Paati" opponent, clearly labelled as a computer. Solves the empty lobby without lying.
- **Turn-by-turn play over WhatsApp links:** nobody waits in a lobby.
- **Preset phrases and emotes instead of free chat:** removes most moderation and child-safety problems.
- **Festival events:** Pongal, Vaikuntha Ekadasi (Paramapadham), Onam, Ugadi.
- **Each game ships with its story:** regional names, history, and house-rule toggles.
- **Scheduled play hours** (for example 8–10 pm IST) to concentrate players when public matchmaking arrives.

---

## 10. First game candidates

| Game | For | Against |
|---|---|---|
| **Aadupuli** *(my pick)* | Pure skill, no dice-trust issue. 5–10 minute matches. Strong computer opponent is easy. Looks like nothing else on the store. | Two players only. Unknown to most. |
| **Dayakattam** | Borrows Ludo demand. 2–4 players, good for families. | Dice trust must be earned. Competes with Ludo apps. Needs multiplayer early. |
| **Pallanguzhi** | Deep, beautiful, tactile. | Long matches, complex rules, hard to teach. Better second. |
| **Paramapadham** | Known rules, easy to build, festival hook. | Pure luck. Competes with every snakes-and-ladders app. |

**Status:** decided — Aadupuli is the first release.

---

## 11. Tech stack (decided 2026-11-15)

My first lean was TypeScript in an Android wrapper. You chose **Godot**, so the stack below is built around that choice.

| Part | Choice | Notes |
|---|---|---|
| Game (Android and web) | **Godot 4**, latest stable (4.7.x at time of writing *(verify on the official download page)*) | Language: GDScript. Renderer: Compatibility, for cheap phones and browsers. |
| Rules and computer opponent | Plain GDScript classes with no screen code in them | Must run without the editor so they can be tested from the command line and reused by the server. |
| Online server (release 2+) | **Godot itself, run without a screen, on a rented machine** | One copy of the rules checks every move. About $5 a month. Replaces the earlier Cloudflare idea. |
| Website | **Plain HTML, CSS and JavaScript**, with the Godot web build embedded on a "Play" page | Rules, history and Tamil/English pages that search engines can read. Free static hosting. |
| Who codes | **Opus writes; you review and test** | So: automated tests for every rule, and you do the visual checks in the Godot editor. |
| Source control | Git, with a free private GitHub repository | Not set up yet. |

### What Godot gives us

- Real game feel: smooth animation, particles, sound mixing, and the same look on every device.
- The parked physics games (goli, pambaram) become possible later in the same engine and the same app.
- Free and open source, with no royalties.
- One language for app, computer opponent and server.

### What Godot costs us (accepted trade-offs)

| Cost | Detail | How we limit it |
|---|---|---|
| Bigger download | Roughly 20–35 MB on Android against 5–10 MB for a web-wrapped app *(verify by a test export)* | Ship as an app bundle so each phone gets only its own files; trim the engine later if needed. |
| Heavy web version | The browser must download the engine before the game starts | Test load time on a cheap phone early; the website itself stays light and loads the game only on the Play page. |
| Invisible to search | A Godot game is a canvas | The separate plain website carries all the searchable content. |
| New language for you | GDScript is closer to Python than to PHP or JavaScript | Do the official "Your first 2D game" tutorial (2–3 hours) so you can read and review the code. |
| Opus cannot see the editor | It works through text files and command-line runs | Rules and opponent are tested from the command line; you check how things look and feel. |
| Slower scripting | GDScript runs slower than JavaScript, which matters for the hard opponent's look-ahead | Give the opponent a time limit per move and measure on a cheap phone in the trial below. |
| Server needs looking after | A rented machine must be secured, updated and restarted | Not needed until release 2; keep it to one small machine and one service. |
| Budget | About $5 a month from release 2 | Small, but it ends the "almost nothing" budget once online play starts. |

### Server cost, rough *(verify)*

| Daily players | Machines | Monthly cost |
|---|---|---|
| 1,000 | One small | about $5 |
| 10,000 | One small to medium | about $5–15 |
| 100,000 | One or two medium | about $20–80 |

Turn-based board games send a few tiny messages a minute, so one cheap machine goes a long way.

### First step before real building: a short trial

Before committing months to it, build a throwaway proof in about a week:

1. The 23-point board with pieces that move, one line of Tamil text and one sound.
2. Export it to Android and to the web.
3. Test on the cheapest Android phone you can borrow: download size, start-up time, smoothness, and whether Tamil letters join correctly.
4. Time the opponent's look-ahead on that phone.

If any of these fail badly, we revisit the stack before anything is lost.

### Proposed project layout

| Folder | Contents |
|---|---|
| `game/` | The Godot project: `rules/`, `ai/`, `scenes/`, `ui/`, `i18n/`, `tests/` |
| `site/` | The plain website, with the web build placed under its Play page |
| `tools/` | Command-line scripts: puzzle generator, self-play balance runner |
| `DISCUSSION.md` | This document |

The server is the same `game/` project started in server mode, so it needs no folder of its own.

### Store facts checked 2026-11-15

- **Google Play, new personal accounts:** you must run a closed test with at least 12 testers opted in for 14 days in a row before you can release publicly. Plan for this adding two to three weeks to the first launch, and start lining up 12 friends and family early. ([Google's help page](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en))
- **Selling digital items on Google Play** must go through Google's own billing.

---

## 12. Legal and store notes (all to verify)

- **Online Gaming Act 2025:** bans games played for money winnings. Free social games with cosmetics are the encouraged category. Keep all currency non-cashable.
- **DPDP Act:** parental consent rules for under-18s and limits on tracking children. Collect as little data as possible; no login required to play.
- **Store fees:** Google and Apple both take 15% from small developers (under $1M a year). Google account is a one-time $25; Apple is $99 a year.
- **Google Play:** new personal developer accounts must run a closed test with testers before public release.

---

## 13. Topics still to discuss

| # | Topic | Status |
|---|---|---|
| 1 | Smallest version that delights, and a sustainable weekly schedule | Decided (section 18) |
| 2 | Regional rule variants for each game, with sources | Aadupuli done (section 17); other games not started |
| 3 | Single-codebase stack and server costs | Decided (section 11, D15–D18); trial build still to do |
| 4 | Fair, server-controlled dice and showing players they're fair | Not started |
| 5 | Computer opponents: easy, medium, hard (and whether Aadupuli is solved) | Solved question answered (not solved; section 17); level design not started |
| 6 | In-game economy: currencies, earning, spending, price points | Not started |
| 7 | Empty-lobby problem without fake players | Decided (D5) |
| 8 | Design for ages 8 to 70 on cheap Android phones | Not started |
| 9 | Cost to acquire a player, lifetime value, break-even (India vs diaspora) | Not started |
| 10 | Store keyword research in six languages plus transliterations | Not started |
| 11 | GST, store fee tiers, company vs sole proprietorship | Not started |
| 12 | Compliance checklist: Online Gaming Act, DPDP, Play Families policy | Not started |
| 13 | Chat moderation and safety for minors | Decided: preset phrases and emotes only (D29) |
| 14 | Soft launch: region, success numbers, six-month festival calendar | Not started |
| 15 | Analytics events and first A/B tests | Not started |

---

## 14. Decisions

| # | Decision | Date |
|---|---|---|
| D1 | First game is **Aadupuli**. | 2026-11-14 |
| D2 | ~~Player number one is young adults, 18–30, in India.~~ **Replaced by D26.** | 2026-11-14 |
| D3 | Main goal for the first two years is **preserving the games**; money is a bonus. | 2026-11-14 |
| D4 | ~~**Phased releases.** Release 1: versus computer, pass-and-play, shareable daily puzzle. Release 2: friend link online. Release 3: public matchmaking.~~ **Replaced by D126.** | 2026-11-14 |
| D5 | Empty lobby is handled with a **clearly labelled computer opponent after a short wait**. No disguised bots. | 2026-11-14 |
| D6 | **Android and web first.** iPhone once revenue covers Apple's yearly fee. | 2026-11-14 |
| D7 | ~~Launch languages are English and Tamil.~~ **Replaced by D40.** | 2026-11-14 |
| D8 | Art is **AI-generated, then polished by hand**. | 2026-11-14 |
| D9 | Budget before revenue is **almost nothing** (under ₹5,000): store fee and a domain. | 2026-11-14 |
| D10–D14 | Aadupuli rules: see [section 17](#17-aadupuli-rules). | 2026-11-15 |
| D15 | The game is built in **Godot** (GDScript), for Android and web. | 2026-11-15 |
| D16 | **Opus writes the code; you review and test.** | 2026-11-15 |
| D17 | The online server (release 2+) is **Godot run on a rented machine**, checking every move with the same rules as the app. | 2026-11-15 |
| D18 | The web side is a **plain website with the Godot game embedded** on a Play page. You are most at home in plain JavaScript, so the site uses no framework. | 2026-11-15 |
| D19–D22 | Release 1 scope: see [section 18](#18-release-1-scope-and-schedule). | 2026-11-15 |
| D23–D24 | One app holding many games; game-led store title: see [section 19](#19-name-app-structure-and-competition). Brand name still open, needed by week 11. D24 is refined by D32. | 2026-11-15 |
| D25 | **Direction: a global multiplayer games platform, built one excellent game at a time.** Unique games are the signature; familiar games are the doorways. | 2026-11-16 |
| D26 | **Audience: players worldwide**, casual and strategy, English-speaking first. Replaces D2. | 2026-11-16 |
| D27 | **Release 1 is one deep game** (Aadupuli) inside the platform shell, with the home shelf showing what comes next. | 2026-11-16 |
| D28 | **The second game is Mancala with Pallanguzhi** as its unique variant. | 2026-11-16 |
| D29 | **Chat is preset phrases and emotes only.** No free typing. | 2026-11-16 |
| D30 | ~~English and Tamil at launch.~~ **Replaced by D40.** | 2026-11-16 |
| D31 | **Ads are never forced.** Opt-in ads for extra coins arrive with the coin economy and online play; release 1 still has no money features (D19 stands). | 2026-11-16 |
| D32 | **Store titles lead with the world family name** people search for, for example "Tigers & Goats", with the traditional name alongside. Refines D24. | 2026-11-16 |
| D33 | **Turn-based games only for now.** Live physics games (carrom, pool, goli, pambaram) stay parked. | 2026-11-16 |
| D34 | **Aadupuli starts on the classic 23-point board**, verified against your picture. More boards and piece-count options may be added later if needed. | 2026-11-16 |
| D35 | **Fixed start confirmed:** tigers begin on the top point and the two centre points of the first row. | 2026-11-16 |
| D36–D39 | Visual design: brass-and-wood board, pieces by shape and colour, light calm app, kolam patterns and unlockable themes. See [section 22](#22-visual-design-direction). D39 is narrowed by D40. | 2026-11-16 |
| D65–D67 | Bagh-Chal: own game card, traditional no-repeat rule, Himalayan touch on the hill and meadow look. See [section 30](#30-game-3-bagh-chal-rules). | 2026-11-27 |
| D61–D64 | Mancala: 4 seeds; Pallanguzhi: turn ends after capture, pasu goes to the pit's owner (D63, changed after self-play), one round. See [section 29](#29-game-2-mancala-kalah-and-pallanguzhi-rules). | 2026-11-27 |
| D10, D58–D60 | 5 captures kept; summit spacing; goats win after 40 tiger moves without a capture; launch with all 17 games. See [section 28](#28-balance-the-40-move-rule-and-launching-with-17-games). | 2026-11-26 |
| D55–D57 | Next games: Mancala with Pallanguzhi next; all four game families in year one; launch Tiger & Goat first. See [section 27](#27-the-next-games). | 2026-11-26 |
| D50–D54 | Online play: filtered names, 45-second turns, server on this computer for now, computer offer after 20 s, online before Mancala. See [section 26](#26-online-play). | 2026-11-26 |
| D46–D49 | App structure: four tabs, optional name and avatar, "Soon" items, phase 1 starts now. See [section 25](#25-app-structure-plato-style). | 2026-11-26 |
| D45 | Default look is "Hill and meadow"; brass and wood becomes the Heirloom theme. See [section 24](#24-hill-and-meadow-look). | 2026-11-25 |
| D40–D44 | Global focus: English only, Tiger & Goat as the first game's name, Fredoka and Figtree fonts, Plato-like play screen. See [section 23](#23-global-focus-and-the-name-tiger--goat). | 2026-11-25 |

---

## 15. Your answers

| Question | Answer |
|---|---|
| Strongest background | Web: PHP and JavaScript |
| Art and sound | AI-generated, then polished |
| Hours per week | 10–20 |
| Main goal | Preserve the games |
| Player number one | Young adults 18–30 in India |
| First game | Aadupuli |
| Modes wanted | Versus computer, pass-and-play, friend link, public matchmaking (all four, released in phases) |
| Budget | Almost nothing |
| Release phasing | Phased |
| Empty lobby | Labelled bot after a wait |
| Platforms | Android and web first |
| Languages | English and Tamil |

---

## 16. What the answers mean

### Rough timeline at 10–20 hours a week

| Release | Contents | Rough timing |
|---|---|---|
| 1 | Versus computer (easy, medium, hard), pass-and-play, interactive tutorial, daily puzzle, English and Tamil | Month 3–4 |
| 2 | Friend link online (WhatsApp invite), rematch, basic profile | Month 5–6 |
| 3 | Public matchmaking with labelled bot fallback, ranks | Month 8–10 |
| Later | Second game (Pallanguzhi or Dayakattam), cosmetics, iPhone | After release 3 |

### Tensions to watch

1. **Goal versus audience.** Preserving the games through young adults is the right pairing (they are the ones who need to learn them), but they don't know the rules and have no nostalgia. The hook must be "a sharp two-player strategy game", with heritage as flavour, not a history lesson.
2. **Young adults expect online play.** Release 1 has none. The daily puzzle and sharing have to carry interest until release 2.
3. **AI art consistency.** AI images drift in style between pictures. Suggestion: draw the board and pieces in code as clean vector shapes (kolam-like geometry), and use AI only for backgrounds, story illustrations and the store listing. Check the tool's licence allows commercial use.
4. **Near-zero budget means near-zero promotion.** Growth has to come from sharing, search and community. That makes the web version and the daily puzzle core features, not extras.
5. **PHP hosting does not suit live matches.** XAMPP-style hosting works for a website but not for real-time play. Release 1 needs no server at all. *(Settled 2026-11-15: the live server will be Godot on a rented machine, D17.)*

### New ideas from this round

- **Daily puzzle.** One position a day ("tiger to capture in two", "goats to trap in three") with a shareable result, like a daily word game. Needs no opponent and no server. Puzzles can be generated and checked automatically, because a short forced win is easy for a computer to prove.
- **Play both sides.** A match is two games, once as tigers and once as goats, so the asymmetry feels fair and ranks make sense.
- **Hard level as a deep-search player.** Strong but not provably perfect (see the correction in section 17); "easy" and "medium" make deliberate, human-looking mistakes.
- **Named computer opponents.** For young adults, give each level a character with a face and a line or two in Tamil and English.
- **Post-match replay with one hint.** "This was the move that lost it." Teaches the game and gives a reason to play again.
- **Other names for store search.** Aadu Puli Aattam, Puli Meka (Telugu), Adu Huli (Kannada), and the Nepali cousin Bagh-Chal. *(verify spellings and reach)*

---

## 17. Aadupuli rules

Researched 2026-11-14/15. Several rule pages could not be opened by automated reading, so the base is two documents read in full plus search summaries (marked).

### Sources

| Source | What it gave us | Reliability |
|---|---|---|
| [Funskool "Goats and Tigers" instruction sheet, 2022](https://funskoolindia.com/wp-content/uploads/2024/09/9548100-Goats-Tigers-2022-Instructions.pdf) | A complete commercial ruleset from an Indian publisher | Read in full |
| [Agarwal & Iida, "Analyzing thousand years old game: Tigers and Goats is still alive", APJITM 2018](https://doi.org/10.17576/apjitm-2018-0702-01) | Rules summary, repetition rule, comparison with Bagh-Chal | Read in full; small study, treat its numbers as weak evidence |
| [Wikipedia, "Lambs and tigers"](https://en.wikipedia.org/wiki/Lambs_and_tigers) | Regional names, history notes. Contains no rules of play. | Read in full |
| Other pages (Indian Culture Portal, Durham University, Singapore Indian Heritage Centre, blogs) | "Tigers win at 5 captures" | Search summaries only; pages would not open. *(verify)* |

### Where sources agree

- 23-point board, 3 tigers, 15 goats, two players.
- All three tigers are on the board from the start; one sits on the top point (apex).
- The goat player goes first, placing one goat per turn on any empty point.
- Tigers move from their first turn, one step along a line to an empty neighbouring point.
- A tiger captures by jumping over one neighbouring goat to the empty point directly behind it. Captures are allowed from the start.
- One goat per jump, one jump per turn. A tiger cannot jump a tiger or two goats in a row.
- Goats never jump and cannot move until all 15 have been placed.
- Goats win by trapping all three tigers so none can move.

### Where sources differ or are silent

| Point | Funskool | 2018 paper | Other sources |
|---|---|---|---|
| Tiger win | Capture all 15 goats | "A given number" of goats | Mostly 5 *(verify)* |
| Other two tigers | Any two of the four points nearest the top | Two fixed centre points (from its board picture) | — |
| Endless repetition | Silent | Same back-and-forth move at most three times in a row | One mentions a draw |
| Must a tiger capture when it can? | Silent (so: optional) | Silent | — |
| Match format | Silent | Each player plays once as goats and once as tigers | — |

### Board layout (verified 2026-11-16)

1 top point, then three rows of 6 points, then a bottom row of 4, joined by four lines fanning down from the top, by the horizontal rows, and by the rectangle's left and right sides. That is 23 points and 38 connections. **Confirmed against the board picture you supplied**, saved at [docs/board-reference.png](docs/board-reference.png). The numbered version is in BUILD_PLAN.md section 4.

**D34 (2026-11-16):** we start with this board. More boards ("maps") and other piece counts may be added later as options if needed, so the board is data and the counts are settings.

### Decisions from this round

| # | Decision | Date |
|---|---|---|
| D10 | Tigers win at **5 captured goats** as the working default. Before launch, the computer plays itself at 4, 5, 6 and 7 and we keep the most even setting. | 2026-11-15 |
| D11 | The tiger start is a **selectable game mode**, not one fixed rule (see below). | 2026-11-15 |
| D12 | **Repeating is not allowed.** A player cannot make a move that recreates an earlier position too many times; they must find a different move. No draws by repetition. | 2026-11-15 |
| D13 | Published rules are the base. You played as a child and remember it hazily, so you check each rule against memory. | 2026-11-15 |

### Start modes (D11)

Your answer was: "add game mode type fixed, coin decide, turn based, etc". My reading of it (the coin toss is confirmed; the other modes follow from your wording):

| Mode | What happens | Where used |
|---|---|---|
| **Fixed** | Tigers start on the top point and the two centre points below it. | Default. The only mode in ranked play and daily puzzles. |
| **Tiger's choice** | One tiger on top; the tiger player picks two of the four nearest points (Funskool rule). | Friendly and versus computer |
| **Placed in turns** | Tigers enter one at a time, alternating with the first goats. | Friendly and versus computer |
| **Coin toss** | A coin decides who plays tigers and who plays goats. | Any single game that is not a two-game match |

**Confirmed 2026-11-15 (D14):** "coin decide" is a toss for sides: the coin decides who plays tigers and who plays goats. It does not change the start position.

**Caution:** every mode needs its own tutorial line, computer-opponent testing and balance check. I'd ship release 1 with Fixed plus coin toss only, and add the other two in a later update.

### Details I propose (not yet confirmed)

- **Repetition, exactly:** a move that would create the same full board position for the third time is greyed out, with a one-line explanation. If that leaves a player with no legal move, they lose.
- **Trapped during placement:** if all three tigers are trapped before the 15th goat is placed, goats win immediately.
- **Goats with no legal move** (very rare): tigers win.
- **Capturing is optional.**
- **Match format:** one match is two games with sides swapped, so the lopsided roles are fair. Tie-break if each player wins one: more goats captured as tigers, then fewer total moves.
- **Turn timer:** 30 seconds per move in online play, none against the computer or in pass-and-play.
- **House rules for friendly games:** capture target (5, 7 or all), start mode, multiple jumps in one turn.

### Is the game solved? Correction to earlier notes

- The often-quoted "solved, it's a draw" result (Jin & Nievergelt, 2009) is for **Bagh-Chal**, the Nepali game on a 5×5 board with 4 tigers and 20 goats. The 2018 paper says so in its own text.
- I found **no published solution for the 23-point South Indian board**.
- My earlier note that it is "small enough to solve completely on a laptop" was too confident. My own rough count is on the order of ten billion positions: possible as a one-off overnight job on a PC, but far too large to ship inside the app.
- **What this changes:** the hard computer opponent will be a deep search, strong but not provably perfect. Daily puzzles are still safe, because a puzzle only needs a short forced win that the search can prove.

### A warning from the research

The 2018 paper measured Aadupuli as having far fewer choices per turn than Bagh-Chal (about 3 versus about 9) and longer games (about 50 moves versus 39), and argues this is why it faded while Bagh-Chal stayed popular. The study is small, so treat it as a caution, not a fact. If our own playtests feel slow, the levers are the capture target, the turn timer, quick animations and the puzzle mode.

### Suggested homework

- Draw the board on paper and play 20–30 games with coins and seeds before we build anything. Note where it drags and where it's exciting.
- Ask two or three elders how they played: tiger start, how tigers win, any special rules. Even a voice note each is valuable.

---

## 18. Release 1 scope and schedule

Decided 2026-11-15. Target: public release about four months after the trial week, at 10–20 hours a week.

### Decisions from this round

| # | Decision | Date |
|---|---|---|
| D19 | **No money features in release 1**: no ads, no shop, no purchases. | 2026-11-15 |
| D20 | **Come-back hooks wanted:** daily puzzle streak with sharing, ladder of named opponents, board themes unlocked by playing, replay with one hint after a loss. | 2026-11-15 |
| D21 | Progress is saved on the phone, with **optional Google sign-in backup**. | 2026-11-15 |
| D22 | **If late, cut features and keep the date.** Unfinished items move to a 1.1 update. | 2026-11-15 |

### Honest note on D20 and D21

You chose all four hooks plus sign-in backup. Together they add roughly four to six weeks to an offline game, so not all of them will fit by month 4. Because D22 says the date wins, the cut order below decides in advance what slips. I expect the last one or two items to land in 1.1.

### Core: release 1 does not ship without these

| Area | Contents |
|---|---|
| Play | Rules as in section 17. Fixed start. Coin toss or choose your side. Legal-move highlights, capture animation, sound, vibration. |
| Tutorial | Interactive, under 90 seconds, skippable: place a goat, move a tiger, jump, move goats after the 15th, trap to win. |
| Versus computer | Three named opponents (easy, medium, hard), playable as tigers or goats. Undo allowed. |
| Pass-and-play | Two people, one phone. No undo. |
| Daily puzzle | One puzzle a day, the same for everyone, working offline from a bundled set. Streak counter. Share the result to WhatsApp with a link. |
| Languages | English and Tamil, switchable in settings. All text in translation files. |
| Basics | Settings (sound, vibration, language), "How to play" and a short story of the game, simple stats, progress saved on the phone, privacy policy. |
| Website | Home, rules in English and Tamil, privacy policy, and the Play page if the web build passes the trial. |

### Stretch: built in this order, cut from the bottom

| Order | Item | Rough cost | Note |
|---|---|---|---|
| 1 | Opponent ladder | 2–3 days | Each opponent is "cleared" by beating them as tigers and as goats. Cheap because the opponents already exist. |
| 2 | One unlockable board theme | About a week | Start with one extra look, earned by a puzzle streak or by clearing the ladder. More themes follow in updates. |
| 3 | Google sign-in backup | About a week | Suggestion: use Google Play Games saved games, so backup lives in the player's own Google account and we run no server. Android only; the web version stays on-device. *(verify the Godot plugin in the trial)* |
| 4 | Replay with one hint | 1–2 weeks | Shows the move that lost the game. Most valuable for learning, but the costliest, so it is the first to slip to 1.1. |

### Out of release 1

Online play, accounts of our own, ranks, chat and emotes, shop and cosmetics for sale, ads, the other start modes, house-rule toggles, iPhone, more languages, a second game, and any analytics kit (proposal: rely on Google Play Console's own install and active-user figures for now).

### Timeline

| Weeks | Work | Checkpoint |
|---|---|---|
| 0 | **You:** install Godot and do the first-game tutorial; play 20–30 games on paper; verify the board; open the Google Play developer account ($25); start asking 12 testers. | — |
| 1 | Trial build (section 11): board, Tamil text, sound, exports, cheap-phone test. | **Go or no-go on Godot** |
| 2–3 | Rules with automated tests; board screen; pass-and-play. | **A:** two people can play a full, correct game on one phone |
| 4–6 | Three computer opponents; computer self-play to settle the capture target (D10). | **B:** all three levels playable, target chosen |
| 7–8 | Tutorial, first-run flow, Tamil throughout. | **C:** five first-timers finish a game with no help from you |
| 9–10 | Puzzle generator, puzzle screen, streak, sharing. | **D:** 120 checked puzzles bundled |
| 11–12 | Art, sound and animation polish; stats; settings; website; stretch items in order. | Feature freeze |
| 13–14 | Closed test with 12 testers for 14 days; bug fixes; store listing in English and Tamil. | Google's testing rule met |
| 15–16 | Buffer and public release. | **Release 1** |

At every checkpoint we check the date against the plan and cut from the bottom of the stretch list if behind.

### A sustainable week

- **Three weeknight sessions of about 2 hours** and **one weekend block of 4–6 hours**: 10–12 hours in a normal week, up to 16–18 in a good one.
- **One full day off** every week, with no project work.
- **One goal per week**, ending with a build you can open on your own phone.
- **Every fourth week is lighter:** play the game, tidy, review notes, no new features.
- **Working with Opus:** one task per session, starting from this document and the build plan. You test on the phone at the end and note problems for the next session.

### What "good" looks like before starting release 2

| Measure | Target |
|---|---|
| First-timers who finish the tutorial | 70% or more |
| Players who return the next day | 30% or more |
| Players who return after a week | 10% or more |
| Store rating | 4.3 or higher |
| Sessions without a crash | 99% or more |

*(Targets are my estimates.)* With no promotion, expect tens to low hundreds of installs in the first month, so these numbers will be noisy. What the 12 testers and early reviewers say matters more at this stage. Release 1's job is learning, not growth.

### Things to settle before the closed test

- **Brand name.** Structure is settled (one app, D23). The brand name is still open and is needed by week 11, because the app's permanent identifier carries it (section 19).
- **Privacy policy text.**
- **Store listing:** title, short description, screenshots, in English and Tamil.

---

## 19. Name, app structure and competition

Discussed 2026-11-15.

### Decisions from this round

| # | Decision | Date |
|---|---|---|
| D23 | **One app that grows to hold many games.** The home screen is a shelf that starts with Aadupuli. The permanent app identifier is based on the brand, not on one game. | 2026-11-15 |
| D24 | **Store title leads with the game, brand appears as the developer name**, for example "Aadu Puli: Tigers & Goats" by "<Brand> Games". The title can be changed later as games are added. | 2026-11-15 |
| — | **Brand name: to be decided later.** | Open |

### Brand name deadline

The app identifier is fixed for ever at the first upload to Google Play, and it should carry the brand. So the name must be chosen **by week 11** of the timeline, before the closed test in week 13. Until then the project uses a placeholder name.

### Shortlist so far

| Name | Meaning | For | Against |
|---|---|---|---|
| Thinnai *(my pick)* | The veranda where these games were played | Warm, easy to say, home screen can be a thinnai | Used by a Tamil literary magazine and restaurants (not in games); `thinnai.in` appears taken |
| Mutram | Open courtyard of a traditional house | Suggests a gathering place for many games | Less familiar word |
| Sozhi | Cowrie shells used as dice | Short, distinctive, ready-made logo | "zh" is hard for non-Tamil speakers |
| Aadukalam | Playing arena; pun on aadu (goat) | Competitive tone for young adults | Search dominated by the 2011 film |

Checks done 2026-11-15: web searches found no game or app using any of the four names. A quick lookup found no records for `thinnai.games`, `thinnaigames.com`, `playthinnai.com`, `mutram.games`, `mutramgames.com`, `sozhi.games`, `sozhigames.com` or `aadukalam.games`. That is a hint they are free, not proof; confirm at a registrar. Note that `.games` addresses usually cost more per year than `.com` or `.in`.

Still to check for the final choice: an exact search inside the Play Store, and the Indian trademark register.

### Competition found

Figures come from third-party trackers, not from Google, so treat them as rough.

| App | Developer | What it is | Installs (tracker) |
|---|---|---|---|
| [Aadu Puli – Tamil Board Game](https://appgoblin.info/apps/com.chozhanaadu.adupuliattam) | Chozhanaadu Apps | Offline, computer opponent at three levels, tigers win at 5. Released January 2026. | about 150 |
| [Thayam – Tamil Traditional Game](https://appgoblin.info/apps/com.chozhanaadu.thayam) | Chozhanaadu Apps | Dice game on a 7×7 board, ad-supported. Released January 2026. | about 130 |
| [Pallankuzhi](https://appgoblin.info/apps/in.chozhanaaduapp.pallankuzhi) | Chozhanaadu Apps | Friends or computer, offline, English and Tamil. | about 90 |
| [Aatalu: Indian Board Games](https://apkcombo.com/aatalu-indian-board-games/io.puya.games/) | puya.games | Seven games in one app, including Aadupuli. | near zero |
| Goats or Tigers; Puli Meka & More | Others | iPhone apps. | Not known |

### What the competition tells us

- **This is the hard truth about demand, measured.** A developer has had almost our exact plan (the same three games, offline, computer opponent, Tamil) live for about ten months and trackers show roughly a hundred installs per app. Putting a good version in the store is not enough; nobody is searching.
- **Splitting games into separate apps has not helped them.** Each app starts from zero. This supports D23.
- **Their feature list is our starting line, not our edge.** Offline play and three opponent levels are expected. Our differences have to be the tutorial, the daily puzzle with sharing, the feel, and the website that brings people in from search.
- **Homework:** install the Chozhanaadu Aadupuli app and play it for an hour. Note what is confusing, what is missing and what they do well.
- **Growth must be planned, not hoped for.** The sharing loop and the website matter as much as the game. This raises the priority of the launch and growth topic (14) and keyword research (10).

### A privacy point to settle with the legal topic

On a personal Google Play developer account, Google shows the developer's legal name publicly, and for accounts that earn money it also shows a full address *(verify current rule)*. An organisation account avoids putting a home address on show but needs a registered business and a D-U-N-S number. This belongs with topic 11 (company or sole proprietorship).

---

## 20. New direction: a global multiplayer games platform

Raised by you on 2026-11-16, after trying existing Tamil game apps (pagadai, aadu puli, goli and others).

### What you saw and proposed

- Existing Tamil game apps feel machine-made and blunt, have no pool of players, and many share the same Tamil names.
- **New direction:** aim at the **global market**, with one **multiplayer games platform** (against people and against the computer).
- **Games:** Tamil games, plus some of the most-played games, plus a few unique board games.
- **Ads:** never forced; available by choice for extra coins and similar rewards.
- **References:** Plato first (easy game selection, clear rule explanations, playability, no lag), then Ludo King and Carrom Pool.
- **Reasoning:** familiar games bring more players in.

### My assessment

**Where you are right**

- The gap you found is real: quality and a player pool, not the idea, are what is missing.
- Familiar games solve the "nobody searches for Aadupuli" problem. People arrive for what they know and discover the rest.
- A global audience is worth far more per player than an India-only one, and D23 (one app, many games) already points this way.
- Godot suits this vision better than my web-wrapper suggestion did.

**Hard truths**

1. **Plato is the product of a company, not a person.** It lists about 50 games, with chat rooms and voice chat, and says "10 million+" people *(its own store listing; unverified)*. Ludo King and Carrom Pool belong to large studios. Matching them game for game, solo and part-time with no budget, is not realistic.
2. **A platform makes the empty-lobby problem worse, not better.** Players are split across every game and every time zone. Five hundred people online across ten games worldwide means every lobby is empty.
3. **Nobody leaves Ludo King for a weaker Ludo.** A familiar game only pulls people in if ours is at least as good, or if the platform gives another reason to stay (friends, one identity, unique games).
4. **Physics games played live (carrom, pool, goli) are a different class of difficulty** from turn-based board games. They should wait a long time.
5. **"Looks AI-made" is our risk too.** The plan is AI-assisted art and AI-written code. Avoiding that look needs one consistent, deliberate style and a lot of care over feel.
6. **Global means more rules:** consent screens for European players, children's privacy law in the US, and age ratings, especially once ads are in.

### What I recommend: keep the vision, change the route

**The platform is the destination. One excellent game at a time is the road.**

- **The signature is the unique games; the familiar games are doorways.** Each Tamil game belongs to a family the world already searches for:

| Our game | World family people search for | Evidence of demand |
|---|---|---|
| Pallanguzhi | Mancala | One mancala app shows about 766,000 installs on a tracker *(rough)* |
| Dayakattam / Thayam | Ludo, Pachisi, Parcheesi | Ludo is the biggest board-game category in India |
| Paramapadham | Snakes and ladders | Universally known |
| Aadupuli | Tigers and goats, fox and geese, Bagh-Chal | Known among strategy-game fans; small |

  So the store can say "Mancala" and the game can offer Pallanguzhi as the variant nobody else has.

- **Build order by cost and reach, turn-based only:** Aadupuli → Pallanguzhi/Mancala → Dayakattam/Ludo → cheap world classics (Nine Men's Morris, Checkers, Reversi, Four in a Row, Dots and Boxes).
- **Use generic names** for classics. Several familiar names are trademarks (for example Othello, Connect Four, Battleship).
- **Take principles from Plato, not its look:** game picking in one tap, rules explained on one screen, instant start, no waiting. Our visual identity must be our own.
- **Design for an empty pool from day one:** every game is fully enjoyable against the computer; clearly labelled computer opponents fill empty lobbies (D5); friend links; turn-by-turn matches.
- **Realistic pace:** after the app shell exists, roughly one polished game every two to three months. In two years that is six to eight games with online play, which is a real platform.

### What this changes in earlier decisions (confirmed 2026-11-16, see D25–D33)

| Earlier decision | Change |
|---|---|
| D2: player number one is young adults in India | **Worldwide casual and strategy players**, 16–35, English-speaking first |
| D7: English and Tamil | **English first.** Tamil kept as a language option and as flavour (names, stories). More languages later. |
| D19: no money features in release 1 | Still none in release 1. **Opt-in ads for coins** arrive with the coin economy, alongside online play. |
| D4: online play in release 2 | Unchanged in order, but online play becomes the core of the product, so the shell is designed for many games and for accounts from the start. |
| D24: store title leads with the game | Title leads with the **world family name** people search for, for example "Tigers & Goats". |
| Brand shortlist (section 19) | Needs a name that works worldwide: short, easy to say and spell in English. Tamil-rooted names can stay if they pass that test. |
| Release 1 scope (section 18) | Aadupuli stays first. The shell is built as a multi-game shelf. Whether release 1 should hold two games is open. |

### Questions answered 2026-11-16

| Question | Your answer |
|---|---|
| One deep game in release 1, or two? | One deep game; the shelf shows what's next (D27) |
| Which doorway game is second? | Mancala with Pallanguzhi (D28) |
| How much chat? | Preset phrases and emotes only (D29) |
| Languages at launch? | English and Tamil (D30) |

---

## 21. The reworked plan

Written 2026-11-16 after you confirmed the platform direction.

### Positioning

**The world's classic board games in one place, including rare ones you can't play anywhere else.** Every game is easy to pick, explained on one screen, and playable in seconds against a person or the computer. The earlier "games your grandmother played" line (section 9) becomes flavour inside each game's story, not the headline.

### Roadmap

Timings are my estimates at 10–20 hours a week. The order of releases 3 and 4 is my proposal: the doorway game comes before public matchmaking, because it is what brings in enough players to make matchmaking worth opening.

| Release | When | Contents |
|---|---|---|
| 1 | Month 4 | Platform shell and **Aadupuli**: versus computer, pass-and-play, tutorial, daily puzzle. English and Tamil. Android and web. No money features. |
| 2 | Month 6–7 | **Online play with friends** by link. Guest identity with optional sign-in. Preset phrases and emotes. Godot server goes live. |
| 3 | Month 9–10 | **Mancala and Pallanguzhi**, in every mode the shell already supports. |
| 4 | Month 12–13 | **Public matchmaking** with clearly labelled computer opponents after a short wait, and ranks. **Coins, cosmetics and opt-in ads.** |
| Year 2 | — | Dayakattam with Ludo; cheap classics (Nine Men's Morris, Checkers, Reversi, Four in a Row); Paramapadham timed for a festival; iPhone; more languages. |

### The shell: what every game gets for free

The shell is the part that makes game two take two to three months instead of four.

| Shell provides | Each game supplies |
|---|---|
| Home shelf of game cards | Rules and legal moves |
| Mode picker: computer, same phone, friend, online | Computer opponent at three levels |
| Profile, stats and saved progress | Tutorial script, under 90 seconds |
| Settings, sound, vibration, language | Board and pieces |
| Sharing and daily-challenge frame | One-screen rules summary and story |
| Online connection, friends, phrases and emotes (release 2 onward) | Variants, as tabs (for example Kalah and Pallanguzhi) |

### Principles taken from the references (not their look)

- **Two taps to playing:** pick a game, pick a mode, play.
- **Rules on one screen**, plus the short interactive tutorial.
- **No waiting:** instant start against the computer; a labelled computer opponent after about 20 seconds in matchmaking.
- **Speed targets:** opens in under 3 seconds on a cheap phone, smooth animation, taps answered within a tenth of a second *(targets are mine; measured in the trial)*.
- **One identity across games:** profile, friends, stats and later coins.
- **Our own visual identity:** one palette, one type family, one piece style, tuned by hand. This is the answer to "looks AI-made".

### What changes in release 1 (section 18)

- **Added:** the home shelf with Aadupuli and a "coming next" card for Mancala and Pallanguzhi; the game written as a module behind the shell from day one.
- **Changed:** English-first wording that assumes no prior knowledge of the game; store title led by "Tigers & Goats" (D32).
- **Unchanged:** everything else in the core and stretch lists, the cut order, the weekly rhythm and the "cut features, keep the date" rule.
- **Timeline effect:** the shell skeleton adds about a week, taken from the buffer. Release 1 is now 16–17 weeks after the trial.

### Brand name, revisited

The name must now be easy to say and spell for English speakers worldwide. Against that test: Thinnai and Mutram pass, Sozhi struggles ("zh"), Aadukalam is long. The shortlist needs more candidates before the week 11 deadline.

### Notes for the legal topic

- Release 1 collects nothing: no ads, no analytics kit, no account. That keeps European consent rules and children's privacy rules simple at launch.
- Set the store audience to 13 and over, so the app is not treated as made for children.
- Ads and accounts in later releases bring consent screens and a fuller privacy policy; plan those with release 2 and release 4.

---

## 22. Visual design direction

Decided 2026-11-16 after comparing four board looks (brass and wood, kolam chalk, modern flat, temple stone) drawn on the real 23-point board.

### Decisions

| # | Decision | Date |
|---|---|---|
| D36 | **The default board is brass and wood:** a dark wooden plank with brass inlay lines and brass points, like an heirloom set. | 2026-11-16 |
| D37 | **Pieces differ by shape and colour**, never colour alone: tigers are larger round copper tokens with stripes; goats are smaller ivory tokens of a different shape. | 2026-11-16 |
| D38 | **The app around the board is light, friendly and calm:** light background, rounded cards, one warm accent, plenty of space. | 2026-11-16 |
| D39 | **Heritage shows through kolam-style patterns** as quiet decoration (backgrounds, loading screens, dividers) **and unlockable traditional board themes.** | 2026-11-16 |

### How the pieces fit together

The board is the one rich, crafted object on the screen; everything around it stays light and quiet. A dark wooden board on a cream page reads like a real set placed on a table, and keeps the menus clean like Plato.

### Starting palette (proposal, to tune in the trial)

| Use | Colour | Hex |
|---|---|---|
| App background | Warm cream | `#FAF6EE` |
| Cards and panels | White | `#FFFFFF` |
| Main text | Dark brown ink | `#2B2118` |
| Secondary text | Muted brown | `#6E6254` |
| Accent (buttons, highlights) | Copper | `#C25A22` |
| Board wood | Dark walnut | `#3A2415` |
| Board lines | Brass | `#C99A45` |
| Board points | Light brass | `#E3BF73` |
| Tiger token | Copper, dark stripes | `#D4682A` / `#4A1D08` |
| Goat token | Ivory, brown rim | `#F1E6CF` / `#8B6A3E` |
| Legal-move hint | Soft light ring | `#FFF3D6` at partial opacity |

### Type (proposal)

One family covering Latin and Tamil with an open licence, so both languages match in weight and size. Candidates: **Hind Madurai**, **Catamaran** or **Mukta Malar** (all on Google Fonts, SIL Open Font License) *(verify licence and Tamil joining in the trial)*.

### Theme plan

| Theme | When | How earned |
|---|---|---|
| Brass and wood | Default | — |
| Kolam chalk | Release 1 stretch item 2 (the one unlockable theme) | Proposal: a 7-day puzzle streak |
| Temple stone | Later update | Proposal: clear the opponent ladder |
| Modern flat | Later, optional | Could double as a high-contrast or low-power option |

Because every look lives in one theme resource (BUILD_PLAN task 5.1), adding a theme is a data change, not new code.

### Risks to check in the trial week

- **Cheap screens:** dark wood with brass can turn muddy on low-quality displays and in sunlight. Test on the cheap phone; if needed, raise line thickness and contrast before anything else.
- **Wood texture size:** a photographic wood texture costs download size and can look AI-made. Start with a flat walnut colour plus a few hand-tuned grain lines drawn in code; add a small texture only if it clearly earns its place.
- **Goat shape:** the mockup used circles; the chosen rule needs a different shape. Proposal: rounded squares, as in the flat mockup, in ivory with a brown rim.

---

## 23. Global focus and the name "Tiger & Goat"

Decided 2026-11-25 after you played the trial.

### What you said

- Remove the Tamil fonts and every Tamil mention: the focus is the global market, like Plato.
- Redesign the app to suit global players.
- The name is **Tiger & Goat**. The rules stay the same.

### Decisions

| # | Decision | Date |
|---|---|---|
| D40 | **English only at launch, with no Tamil script, Tamil names or Tamil-specific wording in the app.** The text system stays ready for other languages later. Replaces D7 and D30. Narrows D39: traditional board *looks* (brass, chalk, stone) can stay as visual themes, but nothing in the app is presented as Tamil. | 2026-11-25 |
| D41 | **Name: Tiger & Goat.** | 2026-11-25 |
| D42 | **Fonts: Fredoka** (rounded, friendly) for headings and buttons, **Figtree** (clean, very readable) for everything else. Both SIL Open Font License, from Google Fonts. Chosen to avoid the over-used defaults that make apps look machine-made. | 2026-11-25 |
| D43 | **Plato-like play screen:** a panel for each side with its goal ("Capture 5 goats to win", "Trap all 3 tigers to win"), the active side marked "To play", capture slots for the tigers, goats-to-place count, a one-line hint, and a one-screen "How to play" card shown before the first game and from a "?" button. | 2026-11-25 |

### One game or a platform? (decided 2026-11-25)

Earlier decisions (D23, D25) describe one app that grows into a platform of many games, with the brand name still open. "Tiger & Goat" reads as the name of this one game. Two ways to reconcile:

| Option | What it means |
|---|---|
| **A. Tiger & Goat is the first game's name; the platform brand stays open** | The store title is "Tiger & Goat" now. When more games arrive, they live under a separate brand, decided later. |
| **B. Tiger & Goat is the app's name for good** | The app stays focused on this one game. Other games would be separate apps, or the name changes later (store titles can change; the permanent app identifier cannot). |

**D44: you chose option A.** Tiger & Goat is the name of this first game and its store title. The app is still the multi-game platform from D23 and D25; its brand is decided later, still by week 11, because the permanent app identifier must carry the brand, not the game's name. Until then the project uses a neutral placeholder.

### What changed in the trial

- Tamil fonts and text removed; Fredoka and Figtree added.
- New layout: wordmark and "?" button, tigers' panel, board, goats' panel, hint line, "New game" and "How to play".
- The board now stretches taller on tall phones (up to 1.6×), filling the screen and spreading the rows apart for easier tapping.
- The web preview server no longer lets browsers cache old builds.

---

## 24. "Hill and meadow" look

Decided 2026-11-25, chosen from four sketched directions (Heirloom, Hill and meadow, Ink and paper, Night lantern), all drawn on the same mid-game position.

### Decision

| # | Decision | Date |
|---|---|---|
| D45 | **The default look is "Hill and meadow".** The board is a place, not a diagram: the tigers start at a cave on the summit of a sandy hill, the lines are worn paths, and the goats come up from a grassy meadow, under a pale sky with a setting sun and birds. Replaces brass and wood (D36) as the default; brass and wood becomes the unlockable "Heirloom" theme. | 2026-11-25 |

### Why this one

- It's memorable and recognisable in a store screenshot.
- The picture explains the rules: tigers come down from the hill, goats climb up to trap them.
- It avoids the generic look of machine-made apps, because the board has a story and a sense of place.

### Pieces

- **Tigers:** round orange faces with ears, dark stripes, a white muzzle and nose. They "breathe" gently so the board feels alive.
- **Goats:** fluffy white fleece with a dark face and ears.
- Shape and colour both still differ (D37 stands).

### Palette

| Use | Colour | Hex |
|---|---|---|
| Page (pale meadow sky) | Pale green | `#E6EFDA` |
| Panels and light buttons | Warm cream | `#F7F3E7` |
| Main text | Deep green ink | `#2F4128` |
| Secondary text | Muted green | `#647A58` |
| Panel borders | Soft green | `#D3DFC1` |
| Accent (turn badge, main button) | Tiger orange | `#E26F2A` |
| Far ridge | Sage | `#C9DCAE` |
| Hill | Sand | `#EBD5A8` |
| Paths | Cream on tan | `#FBF1DA` on `#D5B47D` |
| Points | Pebble | `#B48D55` |
| Cave | Dark earth | `#3A2A1E` |
| Tiger | Orange, dark stripes, cream muzzle | `#E8742A`, `#3A2416`, `#FFF4E4` |
| Goat | White fleece, grey-brown edge, dark face | `#FFFFFF`, `#D6CBB7`, `#5A4C40` |

Fonts stay Fredoka and Figtree (D42).

### Theme plan, updated

| Theme | When |
|---|---|
| Hill and meadow | Default |
| Heirloom (brass and wood) | First unlockable theme (release 1 stretch item 2, replacing kolam chalk) |
| Night lantern | Later update |
| Ink and paper | Later, optional |

---

## 25. App structure (Plato-style)

Decided 2026-11-26 after sketching five screens in the meadow style: home, game page, result, profile and settings.

### Decisions

| # | Decision | Date |
|---|---|---|
| D46 | **Bottom tabs: Play · Daily · Friends · Profile.** Friends shows "coming soon" until online play arrives in release 2. | 2026-11-26 |
| D47 | **Identity before accounts: an optional name and animal avatar**, kept on the phone. Players start instantly as "Player" and can change it any time in Profile. Nothing leaves the phone. | 2026-11-26 |
| D48 | **Unready games and modes are shown, clearly marked "Soon"** (for example Mancala, Ludo, play a friend online). | 2026-11-26 |
| D49 | **Phase 1 starts now in `game/`**, building the real project with these screens, rather than extending the throwaway trial. The trial's phone checks still happen. | 2026-11-26 |

### Screen map

| Tab or screen | Contents |
|---|---|
| **Play** (home) | Greeting with name and avatar; daily puzzle card with streak; game shelf with Tiger & Goat as a large illustrated card; smaller "Soon" cards |
| Game page | Board illustration and one-line description; modes: against the computer (Easy, Medium, Hard), pass and play, play a friend online ("Soon"); play as goats, tigers or coin toss; big Play button; "?" opens How to play |
| Play screen | The current trial screen: player panels, board, hint, pause menu |
| Result | Winner headline, final board, three numbers (moves, goats lost, streak), one key-move note, Rematch, Switch sides, Home |
| **Daily** | Today's puzzle and streak (puzzles themselves arrive in phase 4) |
| **Friends** | "Coming soon" until release 2 |
| **Profile** | Avatar, name, "playing since", totals, per-side record, badges, link to Settings |
| Settings | Sound, vibration, move hints, reduce motion, board theme; back up progress ("Soon"), reset progress; How to play, privacy, credits and version |

---

## 26. Online play

Built 2026-11-26, ahead of Mancala: you asked for online play next, so it moves before the second game in the roadmap (D54).

### Decisions

| # | Decision | Date |
|---|---|---|
| D50 | **Players see each other's chosen names, passed through a word filter.** Letters, digits and single spaces, 2–16 characters; blocked words are caught even when written with digits or symbols. Filters miss things, so a report button and someone to review reports will be needed before public launch. | 2026-11-26 |
| D51 | **45 seconds per move online.** The first time a player runs out, a random legal move is played for them and both players are told; the second time, they lose. | 2026-11-26 |
| D52 | **The game server runs on this computer for testing.** Phones on the same Wi-Fi can play each other. Putting it on the internet is a later step (see below). | 2026-11-26 |
| D53 | **Empty quick match: after 20 seconds, offer the computer** while still searching, clearly labelled (confirms D5). | 2026-11-26 |
| D54 | **Online play comes before Mancala.** Roadmap releases 2 and 3 now hold friends online *and* quick match; Mancala follows. | 2026-11-26 |

### What's built

- **Find a player** (quick match), with a side wish: any, tigers or goats. Two players wanting the same side aren't paired.
- **Invite a friend:** create a room, get a 5-character code (no 0/O or 1/I), copy an invite to paste into WhatsApp. Choose random, tigers or goats.
- **Join a friend** by typing the code.
- **Online game:** the server checks every move with the same rules code as the app; illegal or out-of-turn moves are refused and the true position is sent back. Countdown on the turn badge. Chat card with 6 faces and 8 phrases, sent as numbers only, at most one every 1.5 seconds, and a switch to hide the other player's messages. Resign (with confirmation). Leaving counts as a loss.
- **Connection drops:** the app reconnects by itself; the server holds the seat for 60 seconds, tells the other player, and gives the game away if the player doesn't return.
- **Result:** online wording ("Riya wins", "You resigned", "ran out of time twice", "left the game"), rematch request with sides swapped, online wins counted separately.
- **Privacy text** updated: online play sends name, avatar and moves to the server; nothing is stored afterwards.
- **Protocol version** check, so an old app is asked to update instead of misbehaving.

### Hostinger question (answered 2026-11-26)

- No database is needed yet: rooms and games live in the server's memory. A database becomes useful with accounts, friends lists or rankings.
- Hostinger's regular web hosting runs PHP pages on request and can't run a game server that keeps live connections open. A Hostinger **VPS** could host both the server and, later, a database.
- Using the database of another project would mix two projects' data and security; keep them separate.

### Before people outside your Wi-Fi can play

| Step | Why |
|---|---|
| Rent a small VPS (about $5 a month) and run the server there | Reachable from anywhere |
| A domain name and a secure connection (wss://) | Browsers and Play Store apps expect encrypted connections |
| Report and block buttons, and a way to review reports | Needed once strangers' names are visible (D50) |
| Server restarts without losing games | Currently a restart drops every game in progress |

---

## 27. The next games

Discussed 2026-11-26.

### Decisions

| # | Decision | Date |
|---|---|---|
| D55 | **Game 2 is Mancala with Pallanguzhi** (confirms D28). | 2026-11-26 |
| D56 | **The first year covers all four families:** more heritage hunt games, quick grid classics, dice race games, and more sowing games. | 2026-11-26 |
| D57 | **Launch Tiger & Goat on the Play Store when it is "pretty good"**, then rent the server; more games arrive as updates. | 2026-11-26 |

### Four engines, many games

Each family shares one "engine" (board model, move rules framework, drawing, computer opponent). The first game in a family pays for the engine; the rest are mostly rules and art.

| Engine | Status | Games |
|---|---|---|
| **Points and lines** (hunt games) | Built (Tiger & Goat) | Bagh-Chal (Nepal: 4 tigers, 20 goats, 5×5 board), Fox and Geese (Europe), Fanorona (Madagascar), Nine Men's Morris |
| **Pits and seeds** (sowing games) | Next | Kalah (the "Mancala" most people know), Pallanguzhi, Oware (West Africa), Bao (East Africa, advanced) |
| **Square grid** (quick classics) | Later | Four in a Row, Reversi, Checkers, Dots and Boxes |
| **Track and dice** (race games) | Later | Ludo with Dayakattam, Snakes and Ladders with Paramapadham, Pachisi. Needs visibly fair dice and 4-player online rooms |

Generic names only for trademarked classics: "Four in a Row" (not Connect Four), "Reversi" (not Othello).

### Proposed order (estimates at 10–20 hours a week)

| When | Work | Why this order |
|---|---|---|
| Now | Finish Tiger & Goat to "pretty good": real computer opponent, daily puzzle, polish, phone checks; then Play Store launch (D57) | One excellent game beats three rough ones |
| Next ~2 months | **Mancala + Pallanguzhi** (sowing engine) | Decided; worldwide search demand; 2 players fits online as built |
| +1–2 weeks | **Bagh-Chal** as a second board inside Tiger & Goat | Uses the existing engine; fulfils "more boards later" (D34) |
| +1–1.5 months | **Four in a Row**, then **Reversi** (grid engine) | Fast, familiar, ideal for quick online matches and new players |
| +2.5–3 months | **Ludo + Dayakattam**, then **Snakes and Ladders + Paramapadham** (dice engine) | Biggest audience, but needs fair dice and 4-player rooms, so it comes once the platform is steady |
| Afterwards | Oware, Checkers, Fox and Geese, Fanorona, Dots and Boxes, Nine Men's Morris | Mostly rules and art on existing engines |

Open question for later: whether the home shelf groups games by family ("Hunt", "Sow", "Race", "Quick") once there are more than about six.

---

## 28. Balance, the 40-move rule, and launching with 17 games

Decided 2026-11-26/27, after the new computer opponent played itself.

### Self-play results (80 games per row, both sides searching 3 moves ahead)

| Tigers need | Tigers win | Goats win | Unfinished (250+ moves) | Average length |
|---|---|---|---|---|
| 4 captures | 30% | 59% | 9 | 141 moves |
| 5 captures | 18% | 59% | 19 | 161 moves |
| 6 captures | 19% | 53% | 23 | 167 moves |
| 7 captures | 6% | 64% | 24 | 164 moves |
| **5 captures + 40-move rule** | **25%** | **74%** | **1** | **117 moves** |

With strong play on both sides the goats are favoured at every target. Beginners tend to find the tigers easier (2018 study), so for people this evens out more; the computer levels handle difficulty.

### Decisions

| # | Decision | Date |
|---|---|---|
| D10 (settled) | **Tigers win at 5 captures**, the traditional rule. A 4-capture "quick game" can be a house rule later. | 2026-11-26 |
| D58 | **The first row is drawn a little lower on the hill** (y 112 instead of 97 in the picture), each point kept on its fan line, so the starting tigers no longer touch. Connections unchanged. | 2026-11-26 |
| D59 | **Goats win by holding out:** once every goat is placed, if the tigers make 40 moves in a row without a capture, the goats win. The tigers' panel counts down the moves left (orange at 10 or fewer). | 2026-11-26 |
| D60 | **Launch with all 17 games** (replaces D57's "launch Tiger & Goat first"). | 2026-11-26 |

### The 17 launch games

| Popular | Unique |
|---|---|
| Ludo | Tiger & Goat (built) |
| Checkers | Pallanguzhi |
| Four in a Row | Dayakattam |
| Reversi | Paramapadham |
| Mancala (Kalah) | Bagh-Chal |
| Snakes and Ladders | Fanorona |
| Dots and Boxes | Hnefatafl |
| Nine Men's Morris | Oware |
| | Pachisi |

### By engine

| Engine | Games | Built? |
|---|---|---|
| Points and lines | Tiger & Goat, Bagh-Chal, Fanorona, Nine Men's Morris | Yes (with Tiger & Goat) |
| Pits and seeds | Mancala, Pallanguzhi, Oware | Next |
| Square grid | Checkers, Four in a Row, Reversi, Dots and Boxes, Hnefatafl | Later |
| Track and dice | Ludo, Dayakattam, Pachisi, Snakes and Ladders, Paramapadham | Later |

### Pace

Slow and steady, one game properly finished before the next (your words: "do one by one slow and steady don't rush it"). At 10–20 hours a week this is well over a year of work; shared engines make games after the first in each family much quicker.

---

## 29. Game 2: Mancala (Kalah) and Pallanguzhi rules

Researched and decided 2026-11-27.

### Sources

| Source | Gave us | Reliability |
|---|---|---|
| [Wikipedia, "Kalah"](https://en.wikipedia.org/wiki/Kalah) and its talk page | Standard Kalah rules; variants for leftover seeds | Good; matches Board Game Arena and other rule sheets |
| [Wikipedia, "Pallanguzhi"](https://en.wikipedia.org/wiki/Pallanguzhi) | 2 × 7 board; relay sowing; capture beyond an empty pit; pasu at 6; rounds with rubbish holes | Tagged "needs citations"; some internal contradictions |
| [Teacher Plus, "Pallankuzhi – a school math project" (Jayasree S, R. Ramanujam)](https://www.teacherplus.org/?p=27679) | 7 pits a side, 6 seeds each, anticlockwise from the next pit, relay sowing, capture the pit beyond the empty one and the turn ends | Clear, single-round version |
| [Bharatiya Khel, "Pallanguli"](https://bharatiyakhel.in/pallanguli/) | 6 seeds common (also 5, 7, 12); regional names (Ali Guli Mane, Vamana Guntalu, Kuzhipara) | General overview, little rule detail |

### Kalah (sold as "Mancala")

- 6 pits a side, a store at each end, **4 seeds per pit** (D61).
- Pick up all seeds from one of your pits and sow anticlockwise, one per pit, into your own store but **skipping your opponent's store**.
- **Last seed in your own store:** you play again.
- **Last seed in one of your own empty pits, with seeds opposite:** capture both into your store.
- **End:** when either side's pits are all empty, each player keeps the seeds still on their own side (the standard "Champion" rule). Most seeds wins; equal is a draw.
- Kalah with 6 pits and 4 seeds is mathematically a first-player win with perfect play, so online and against the computer the **first player alternates** each game.

### Pallanguzhi

- 7 pits a side, **6 seeds per pit** (two sources agree), no stores on the board: captured seeds go to each player's pile.
- Pick up all seeds from one of your own pits and sow anticlockwise, **starting with the next pit**.
- **Relay:** when the last seed drops, pick up all seeds in the next pit and keep sowing.
- **Capture:** if the next pit is empty, capture everything in the pit after it (even if that is empty too), and **your turn ends** (D62).
- **Pasu (D63, revised 2026-11-27):** whenever a seed you drop makes any pit hold exactly 6, those 6 go at once to **the player whose side the pit is on**. (We first chose the Wikipedia version, where the sower takes them; self-play showed that gives the first player a forced win, see below.)
- **One round, most seeds wins (D64):** the game ends when the player to move has no seeds in their pits; seeds left on the board go to the owner of the side they are on.
- Safety rule for the computer: a single turn that would go on for 400 drops ends there (relay sowing can, very rarely, loop).
- Later, as house rules: rounds with rubbish pits, pasu to the sower, 12 seeds. (5 seeds is broken under these rules: the first move ends the game.)

### Rules check by self-play (2026-11-27)

`game/tools/sowing_stats.gd`, 1,000 games per row, same player always first:

| Game | Players | First wins | Second wins | Draws | Average moves | Longest |
|---|---|---|---|---|---|---|
| Kalah | random | 49% | 46% | 5% | 44 | 82 |
| Kalah | greedy | 58% | 32% | 10% | 29 | 47 |
| Pallanguzhi | random | 58% | 40% | 2% | 37 | 168 |
| Pallanguzhi | greedy | 84% | 12% | 4% | 20 | 46 |

- Every game ended; no seed was ever lost; relay sowing never hit the 400-drop safety stop.
- Moving first is a real advantage in both games, much stronger in Pallanguzhi. So in **both** games the first player alternates (online, against the computer, and in pass-and-play rematches). Checked again with the real computer opponent.

### Decisions

| # | Decision | Date |
|---|---|---|
| D61 | Kalah starts with **4 seeds per pit** | 2026-11-27 |
| D62 | Pallanguzhi: **the turn ends after a capture** | 2026-11-27 |
| D63 | Pallanguzhi: **pasu included; a pit reaching 6 goes to the pit's owner** (revised from "to whoever dropped the seed", which allowed a 7-move forced win) | 2026-11-27 |
| D64 | Pallanguzhi: **one round, most seeds wins** | 2026-11-27 |

### The board (built 2026-11-27)

| Kalah | Pallanguzhi |
|---|---|
| ![Kalah board](docs/game2/kalah_start.png) | ![Pallanguzhi board](docs/game2/pallanguzhi_start.png) |

- A carved wooden tray lying on a band of meadow, in the same world as Tiger & Goat. Seeds are small mixed pebbles (cream, tan, chestnut, sage, terracotta) so the board feels alive without being busy.
- **Your row is always along the bottom**, left to right; the opponent's row is on top. The board turns round when you play the second side.
- Every pit shows its **count in a small chip**, so nobody has to count pebbles.
- Kalah stores sit at the ends of the tray (yours on the right). Pallanguzhi has no stores on the board: captured seeds pile up on the meadow beside each player.
- **One tap plays a pit.** Playable pits glow (follows the Move hints setting); the pit you last played from has a gold ring.
- **Seeds move one by one:** a handful lifts out of the pit and travels round, dropping one seed in each pit with a soft pebble click; captures fly to the store or pile. Long Pallanguzhi relays speed up so a turn stays under about 4 seconds, and **tapping the board skips to the end** of a move.

### Computer opponent (built 2026-11-27)

Same approach as Tiger & Goat: look-ahead search with a position memory. Kalah's extra turn is handled (the same player can move twice in a row). Score = seeds won, plus a little for seeds on your own side. Levels: easy looks 2 moves ahead and slips sometimes, medium 5 ahead, hard as deep as 1.2 s allows (about 9 moves in Kalah on the laptop).

Ladder, 12 games each, sides and first player swapped every game:

| Game | Match | Result | First player won |
|---|---|---|---|
| Kalah | easy vs medium | 0 – 11, 1 draw | 5 of 12 |
| Kalah | medium vs hard | 2 – 9, 1 draw | 7 of 12 |
| Kalah | hard vs hard | 6 – 6 | 12 of 12 |

Kalah behaves as expected: each level beats the one below, and between equals the first player wins (Kalah is a known first-player win), which is why the first player alternates.

### Solved: Pallanguzhi had a quick forced win (found and fixed 2026-11-27)

With our rules (6 seeds, pasu at 6 to the sower, turn ends after a capture, one round), **the first player can force a win from the start in 7 moves by opening with the third pit**. The hard computer finds it, so whenever it moves first it always wins, and the levels stop mattering (medium vs hard 6 – 6, first player won 12 of 12).

Variants checked (forced win searched 9 moves deep; then 12 hard-vs-hard games):

| Variant | Quick forced win? | First player won | Average moves |
|---|---|---|---|
| **Now:** 6 seeds, pasu at 6 to the sower | **Yes**, open with pit 3 | 12 of 12 | 23 |
| 6 seeds, pasu at 6 **to the pit's owner** | No | 1 of 12 | 27 |
| 6 seeds, **no pasu** | No | 7 of 12 | 51 |
| 6 seeds, pasu at 4 to the pit's owner | No | 1 of 12 | 28 |
| 4 seeds, pasu at 4 to the sower | No | 0 of 12 | 66 |
| 4 seeds, pasu at 4 to the pit's owner | No | 12 of 12 | 14 |
| 5 seeds (either pasu) | Broken: the first move ends the game | 12 of 12 | 1 |

**Decision (D63 revised): the pasu goes to the pit's owner.** It removes the forced win, keeps pasu (what makes Pallanguzhi feel different from Mancala) and is a real traditional variant. The old rule stays in the engine as an option (`"pasu_to": "sower"`).

Check with the new rule, 24 games per match:

| Match | Result | First player won |
|---|---|---|
| easy vs medium | 2 – 21, 1 draw | 10 of 24 |
| medium vs hard | 5 – 15, 4 draws | 8 of 24 |
| hard vs hard | 9 – 4, 11 draws (average margin 4 seeds) | 3 of 24 |

Hard now uses its full thinking time (9 moves deep at the start), each level beats the one below, and equal players are close. Moving second is a small edge, so the first player still alternates.

### In the app (built 2026-11-27)

- **Home:** Mancala and Pallanguzhi sit side by side under Tiger & Goat, each showing its board mid-game. The "Soon" row now shows Ludo, Four in a Row and More.
- **Game page:** board picture, one-line description, a "How to play" rules card, then the same play choices as Tiger & Goat: against the computer (Easy, Medium, Hard), pass and play, or online (see below).
- **Who starts takes turns** from game to game (remembered per game), and the page says so. In a computer game you are always the bottom row.
- **Play screen:** the opponent's panel on top, the board, your panel below, each with seeds won; a hint line ("Go again!", "The computer starts this game", whose turn in pass and play); Restart, and Undo against the computer.
- **Result:** the shared end-of-game popup (now one base for every game) with the seed score, Rules, Home and Play again, and who starts next.
- **Records:** each game keeps wins, losses, draws and pass-and-play games; they also count towards the overall totals, streak and badges. The profile has a "Seed games" card.

### Online (built 2026-11-27)

- **One server for every game.** Each room remembers its game ("aadupuli", "kalah" or "pallanguzhi"); an app that sends no game gets Tiger & Goat, so older builds keep working (protocol stays version 1). Quick match only pairs players looking for the same game; a room code works whichever game page you join from, because the room decides.
- **Sides are "first" and "second"** in the seed games: random in a new room, and a **rematch swaps them**, so who starts alternates online too. There is no side choice for these games.
- Same rules as Tiger & Goat online: the server checks every move, 45-second turns (first time-out plays a random pit, the second loses), set phrases and faces for chat, a minute to reconnect, resign, rematch. The result card says why ("You resigned", "ran out of time twice", "left the game") and counts online wins.
- **Your own row is always at the bottom**, even when you are the second player.
- Checked live in the browser against a scripted player: room code, join, moves both ways, chat bubble, resign, result.

### Lessons (built 2026-11-27)

Four hands-on lessons per game, on the real board, in the same style as Tiger & Goat's tutorial: one instruction, only the teaching move allowed (it glows, and orange rings show where to look), then one line on what happened once the seeds have landed.

| Mancala | Pallanguzhi |
|---|---|
| 1. Sow your seeds (any pit, from the start) | 1. Sow and capture (the pit beyond an empty one) |
| 2. Land in your store: go again | 2. Keep sowing (relay from pit to pit) |
| 3. Capture the pit opposite | 3. Pasu: a pit reaching six goes to its owner |
| 4. The end: leftovers stay on their side | 4. The end: the player to move has no seeds |

- Opened from **Learn to play** on the game page and **Try the tutorial** on the rules card.
- The **first time** you press Play in a seed game, a card offers the lessons once ("Learn first" or "Just play").
- The last lesson leads into a first game against Easy, and you start it.

### Puzzles (built 2026-11-27)

**110 proven puzzles per game** (220 in all), generated from self-play by `tools/make_sowing_puzzles.gd`. Like Tiger & Goat's, every one is proven by exact search to have exactly one right first move, and the computer defends as well as it can.

| Goal | What you do | Per game |
|---|---|---|
| **Most seeds** | "Win N seeds this turn. That's the most you can get." The best first move is the only one that gets there, and at least 3 seeds better than any other. In Mancala the best turn can be a chain of extra turns | 60 |
| **Win in 1** | Win the game with one move (more than half of all seeds, or end it ahead) | 25 |
| **Win in 2** | Win in 2 moves, whatever the opponent does (no win in 1 exists) | 25 |

- Opened from a **Puzzles** card on each game's page ("110 puzzles, easiest first · N solved"). It always opens the next unsolved puzzle; progress is kept per game.
- Same screen pattern as Tiger & Goat: tries, Start over, Show answer (rings the right pit), a reason when a move falls short ("that turn can win 5 seeds at most; you can win 9").
- **The Daily tab stays Tiger & Goat for now.** A daily that rotates between games is a later decision, once more games exist.

### How game 2 will be built

One **pits-and-seeds engine** serves both (and Oware later):

| Part | What |
|---|---|
| Rules | A shared sowing core: pits in anticlockwise order, stores optional, a move is "pick a pit". Each game is a small rules file: Kalah, Pallanguzhi. Every sowing step is recorded (pick up, drop, relay, capture, pasu, extra turn), so the board can animate the seeds one by one |
| Board | A wooden-tray look that fits the meadow world, seeds drawn as small pebbles or tamarind seeds with counts shown, captured piles beside each player |
| Computer | The same search approach as Tiger & Goat; score = seeds captured |
| App | A second card on the home shelf; game page, play, result, tutorial, puzzles reuse the shell |
| Online | The server learns which game a room is playing (needed before any second game goes online) |

---

## 30. Game 3: Bagh-Chal rules

Researched 2026-11-27. Bagh-Chal ("tiger moves") is Nepal's national board game and a close cousin of Tiger & Goat, so it runs on the same points-and-lines engine.

### Sources

| Source | Gave us | Reliability |
|---|---|---|
| [Wikipedia, "Bagh-chal"](https://en.wikipedia.org/wiki/Bagh-chal) | 5×5 points, 4 tigers in the corners, 20 goats, goats first, optional captures, 5 captures win, no repeated positions once all goats are placed | Good overview; does not show the diagonals |
| [baghchal.net rules](https://www.baghchal.net/rules) | Board lines (corner diagonals meeting in the middle, plus the inner diamond joining the edge midpoints); tigers may capture from the start; tigers also win if goats cannot move | A popular Bagh-Chal site; its home page contradicts its own rules page on captures during placement |
| Lim Yew Jin and J. Nievergelt, "Computing Tigers and Goats" (2004, linked from Wikipedia) | A computer analysis of the whole game; reported as a draw with perfect play | Not read in full; the site above also says goats can at least draw |

### The rules (as sources agree)

- **Board:** 5 × 5 points joined along rows and columns. Diagonals run through every other point: the two long diagonals corner to corner, and the diamond joining the middles of the four edges (the classic "alquerque" pattern).
- **Start:** 4 tigers on the 4 corners; 20 goats off the board. **Goats move first.**
- **Placing:** goats are placed one per turn on any empty point. Goats cannot move until all 20 are placed. Tigers move (and may capture) from their first turn.
- **Moving:** one step along a line to an empty point.
- **Capturing:** a tiger jumps over one adjacent goat to the empty point straight beyond it, along a line. One goat per turn. Captures are optional. (A goat in a corner can never be jumped: no line passes through a corner.)
- **Tigers win** by capturing **5 goats**. **Goats win** when no tiger can move. A side with no legal move loses (so tigers win in the rare case goats are stuck).
- **Repetition (Wikipedia):** once all goats are placed, no move may recreate a position that has already occurred.

### Decisions

| # | Decision | Date |
|---|---|---|
| D65 | Bagh-Chal gets **its own game card** (one of the 17 launch games), sharing the Tiger & Goat engine | 2026-11-27 |
| D66 | **Traditional no-repeat rule:** once all 20 goats are placed, no move may recreate an earlier position. Balance to be checked by self-play | 2026-11-27 |
| D67 | **Same hill and meadow world with a Himalayan touch:** snowy peaks behind, the 5 × 5 board worn into the hill | 2026-11-27 |

Not open: 5 captures to win, captures allowed during placement, optional captures (both sources and our Tiger & Goat agree).

### Rules built and checked by self-play (2026-11-27)

The tiger engine now takes the board as data: Tiger & Goat and Bagh-Chal are two boards with their own points, lines, start and limits; every Tiger & Goat test still passes. The no-repeat rule (D66) is the engine's repeat counter set to "never again" once all goats are placed, with no holding-out rule.

Computer against itself (`tools/self_play.gd --board=baghchal`), both sides equal:

| Look-ahead | Games | Tigers win | Goats win | Unfinished | Average moves |
|---|---|---|---|---|---|
| 3 moves | 40 | 100% | 0% | 0 | 34 |
| 4 moves | 20 | 65% | 35% | 0 | 101 |
| 5 moves (time-limited) | 20 | 75% | 25% | 0 | 68 |

- **Every game ends**: the no-repeat rule leaves no endless loops.
- **Tigers lead, but that is the computer, not the rules.** Its scoring was tuned for Tiger & Goat, and placing 20 goats safely needs foresight: shallow search loses goats early, deeper search does much better. Published analysis says Bagh-Chal is a draw with perfect play, so the goat side of the computer needs its own scoring before the levels feel fair. That is the computer step (G3.3).

### The board (built 2026-11-27)

| Start | Mid-game |
|---|---|
| ![Bagh-Chal start](docs/game3/baghchal_start.png) | ![Bagh-Chal mid-game](docs/game3/baghchal_mid.png) |

- The same hill and meadow world as Tiger & Goat (D67): snowy peaks behind, a string of prayer flags between two poles, and a square sandy plateau with the 5 × 5 board worn into it. Diagonals show only where the rules have them.
- Pieces are the Tiger & Goat tigers and goats, drawn larger because the square grid has more room between points.
- The board view now draws any tiger board from a small per-board setting (picture bounds, space around it, stretch, piece size); Tiger & Goat looks exactly as before.

### The computer opponent (built 2026-11-27)

Same search as Tiger & Goat, with Bagh-Chal's own scoring and levels. Checked with `tools/tiger_ladder.gd`, which plays each pairing with both sides swapped.

**What changed for Bagh-Chal only** (Tiger & Goat plays exactly as before):
- **Captures past the horizon.** When the look-ahead ends with tigers to move, the computer also checks the jumps available there. So even a 1-move look-ahead never places a goat where it can be jumped at once.
- **The look-ahead always ends with tigers to move.** Otherwise whichever side moved last before the horizon saw the captures and the other didn't. Results swung between about 70% tigers and 70% goats depending on whether the look-ahead was even or odd.
- **Goats look one move further than tigers.** At equal look-ahead the tigers won about 3 games in 4. With goats one move ahead it came out even. Easy: goats 3, tigers 2. Medium: goats 5, tigers 4 (up to 1 second). Hard: as deep as 1.2 seconds allows, about 6 moves for each side.
- **Scoring.** Goats on the outer edge count as safer, since they can only be jumped along the edge. Two goats threatened at once count as almost a goat lost, since only one can be saved.
- **Tried and dropped:** letting goats answer a threat past the horizon. It gave goats an extra move only in lines where they were threatened, so they started walking into threats: goats lost 40 of 40 at a 2-move look-ahead.

**Results** (computer against itself, sides swapped every game):

| Pairing | Games | Result |
|---|---|---|
| Easy vs easy | 40 | Tigers 55%, goats 45% |
| Medium vs medium | 40 | Tigers 50%, goats 50% |
| Hard vs hard | 40 | Tigers 70%, goats 30% |
| Medium vs easy | 20 | Medium won 20 |
| Hard vs medium | 20 | Hard won 19 |

- The ladder is clean, and easy and medium are fair at equal level.
- **Hard leans to tigers**: at the same thinking time, the goat side plays less well. This matches the game's reputation that goats are the harder side. A player taking the tigers against hard goats has a slightly easier game than the reverse. Kept as is; to revisit if players say hard goats feel weak.

### In the app (built 2026-11-27)

- **Home:** its own card under Tiger & Goat (D65), with the square board beside the name and a Play button.
- **Game page:** the Tiger & Goat page, now for either board. Against the computer (easy, medium, hard; play as goats, tigers or coin toss), pass and play, online, lessons and puzzles.
- **Play and result:** the same screens. The goats' panel says "Trap all 4 tigers to win" and starts at 20 to place, the rules card is Bagh-Chal's own, and Rematch and Switch sides stay on Bagh-Chal.
- **Record:** kept apart from Tiger & Goat, with wins and losses as tigers and as goats; shown on the profile. Wins against the computer also count towards the overall win streak.

### Online (built 2026-11-27)

- **The same server and screens as Tiger & Goat.** A room plays "baghchal" on the tiger rules with the Bagh-Chal board; sides are tigers and goats, picked the same way (any side, tigers or goats for quick match; random, tigers or goats for a room). A rematch swaps sides.
- **Quick match pairs Bagh-Chal players only**, never with Tiger & Goat.
- **The server checks the no-repeat rule.** The position's repeat counts travel with every move, so the phone and the server agree on which moves are allowed.
- **Record:** online wins and losses go on Bagh-Chal's own record and the overall online count. As with every game, they don't touch the win streak against the computer.

### Lessons (built 2026-11-27)

Five hands-on lessons on the real Bagh-Chal board, run by the Tiger & Goat tutorial screen: one instruction, only the teaching move allowed, then one line on what happened.

| # | Lesson | What you do |
|---|---|---|
| 1 | Goats go first | Place any goat (20 to place, tigers in the corners) |
| 2 | Tigers walk the lines | Step a corner tiger: along the edge or the drawn diagonal |
| 3 | Jump to capture | Jump a goat that has an empty point behind it |
| 4 | Guard your goat | Place a goat behind a threatened goat so it can't be jumped |
| 5 | Trap every tiger | All 20 goats placed, so goats move: one step traps the last free tiger |

- Lesson 4 is Bagh-Chal's own: placing goats safely is the heart of the goat side.
- Opened from **Learn to play** on the game page and **Try the tutorial** on the rules card. The **first time** you press Play, a card offers the lessons once ("Learn first" or "Just play"), as in the seed games.
- The last lesson leads into a first game against Easy, playing the tigers. Finishing is recorded for Bagh-Chal only; Tiger & Goat's tutorial is separate.
- **Fixed along the way (both tiger games):** a moving piece could land off its point when the lesson's result card appeared and shrank the board mid-move. Moves now follow the board's current layout to the end.

### Puzzles (built 2026-11-27)

**130 proven puzzles**, made by `tools/make_puzzles.gd --board=baghchal` from 250 computer games (16,127 positions checked). As with Tiger & Goat, every one is proven by exact search to have exactly one right first move, and the computer defends as well as it can.

| Kind | Count | Side |
|---|---|---|
| Only one move keeps every goat safe | 40 (25 of them while goats are still being placed) | Goats |
| Capture a goat in 2 moves, whatever the goats do | 40 | Tigers |
| Trap every tiger in 1 move | 25 | Goats |
| Trap every tiger in 2 moves, whatever the tigers do | 25 | Goats |

- In half the source games the goats looked two moves further ahead, so enough games reached trapping positions.
- A **Puzzles** card on the Bagh-Chal page, as on the seed games' pages: easiest first, with a solved count. Solved puzzles are remembered, and Next puzzle goes to the next unsolved one.
- Same puzzle screen as Tiger & Goat (tries, Start over, Show answer). Tiger & Goat's own puzzles stay in the daily puzzle.

### How it will be built

The Tiger & Goat rules, board drawing, computer and puzzle code all assume the 23-point board. They will take the board as data (points, lines, piece counts, start), with Tiger & Goat and Bagh-Chal as two boards. Everything else (screens, online, lessons, puzzles, daily) then works for both with little extra work.

---

## 31. Game 4: Four in a Row

Decided 2026-11-27. Four in a Row is the first square-grid game, so it also pays for the grid engine that Reversi, Checkers, Dots and Boxes and Hnefatafl will reuse (section 27). Generic name only: never "Connect Four", which is a trademark.

### The rules (standard)

- **Board:** an upright frame of **7 columns × 6 rows**.
- **Turns:** players take turns dropping one disc into a column that isn't full. It falls to the lowest empty space.
- **Win:** the first player to line up **four of their discs in a row**, across, up and down, or diagonally.
- **Draw:** all 42 spaces filled without four in a row.

**Hard truth: the game is solved.** In 1988 James D. Allen and Victor Allis each showed that the first player can force a win by starting in the middle column. Moving first is therefore a real advantage, and a perfect computer would be no fun. Both shape the decisions below.

### Decisions

| # | Decision | Date |
|---|---|---|
| D68 | **Game 4 is Four in a Row**, standard 7 × 6, four in a line wins, a full board is a draw. It is the first square-grid game (follows the order in section 27) | 2026-11-27 |
| D69 | **The player chooses who moves first.** Against the computer: Play first, Play second, or Coin toss (as on the tiger pages). Online: quick match and rooms let you pick first, second or either, as tigers and goats do; a rematch swaps who starts | 2026-11-27 |
| D70 | **A wooden stand in the meadow:** an upright wooden frame standing in the hill-and-meadow world, with **orange and cream discs** in the app's colours. Discs drop with a small bounce; the winning four are highlighted. Not the classic blue frame with red and yellow discs | 2026-11-27 |
| D71 | **Hard is strong but beatable:** it looks several moves ahead and rarely blunders, but a good player can win, especially moving first. No near-perfect level at launch. Levels are checked with a ladder, as for the other games | 2026-11-27 |

### Rules built (2026-11-27)

- **Grid engine, first part** (`games/grid/grid.gd`): cell numbering (row by row from the bottom left), the line and neighbour directions, and every straight run of a given length. The 7 × 6 board has 69 lines of four.
- **Four in a Row rules** (`games/fourinrow/four_rules.gd`): player 0 always moves first, a move is a column, and discs fall to the lowest space. Each player's discs are kept as a bitboard, so checking for four takes a few shifts. The rules also give every winning cell for highlighting, and save and load the position.
- **Random play** (5,000 games): first player 56%, second 44%, draws under 1%, about 21 moves a game. The rules check about 75,000 positions a second, enough for a computer that looks several moves ahead (G4.3).

### The board (built 2026-11-27)

| Start | Mid-game (glowing spaces show where each column's disc would land) |
|---|---|
| ![Four in a Row start](docs/game4/four_start.png) | ![Four in a Row mid-game](docs/game4/four_mid.png) |

| A disc falling | A win |
|---|---|
| ![Four in a Row disc falling](docs/game4/four_drop.png) | ![Four in a Row win](docs/game4/four_win.png) |

- **A wooden stand in the meadow (D70):** an upright plank frame with soft grain, standing on two wooden feet in a strip of grass. The meadow shows through the empty holes.
- **Discs:** orange for the player who moves first, cream for the other, each with a darker rim, a raised inner ring and a little shine.
- **Dropping:** tap anywhere in a column, on the frame or just above it. The disc falls from above the frame, a little faster the farther it falls, and settles with a small bounce. Tapping during the fall skips to where it lands.
- **Showing the game:** where your disc would land glows white, the last disc has a gold ring, and a win lights up the winning discs and joins them with a glowing line.
- Pictures made by `tools/shot_four.tscn`.

### The computer opponent (built 2026-11-27)

Same search as the other games (look-ahead with pruning and a position table), working directly on the rules' bitboards, so trying a move costs only a few number operations. Checked with `tools/four_ladder.gd`, which plays each pairing with sides swapped and two random opening moves, so evenly matched levels don't replay the same game.

**What it knows:**
- **Wins and blocks:** it takes a win on the board at every level, blocks a single threat, and knows that two threats at once can't both be blocked.
- **Never fills the space under the opponent's winning space**, which would hand them the win.
- **Centre first:** centre columns, and moves that make new threats, are tried first.
- **Scoring** beyond its look-ahead: threat spaces (with extra for rows that suit the player: rows 1, 3, 5 for whoever moved first), open lines of three and two, and discs in the centre column.

**Levels:**

| Level | Look-ahead | Time | Slips |
|---|---|---|---|
| Easy | 2 moves | 0.3 s | 35% of moves go to the 2nd or 3rd best, and can miss a block, as a beginner would |
| Medium | 4 moves | 0.7 s | 12% of moves go to the 2nd best, never one that loses at once |
| Hard | as far as 1.2 s allows (about 8 moves) | 1.2 s | none |

**Results** (computer against itself, sides swapped every game):

| Pairing | Games | Result |
|---|---|---|
| Medium vs Easy | 40 | Medium won 38, Easy 2 |
| Hard vs Medium | 20 | Hard won 17, Medium 2, 1 draw |
| Easy vs Easy | 40 | The first player won 29 |
| Medium vs Medium | 20 | The first player won 8, the second 9, 3 draws |
| Hard vs Hard | 20 | 4 won by the first player, 13 by the second, 3 draws |

- The ladder is clean: each level beats the one below.
- **Hard is strong but beatable (D71):** its look-ahead is about 8 moves and its judgement past that is a rule of thumb, so a player who builds threats deeper than that (especially on the right rows) can beat it. Whether it feels right for people is for the phone checks.
- **Tried and changed:** at first every level's slips skipped moves that lose at once. That made Easy always block a single threat, and Medium beat it only 14 of 20. Easy's slips are now careless again.
- Hard against Hard favouring the second player is the two random opening moves: a random first move is often a poor one.

### In the app (built 2026-11-27)

- **Home:** its own card below the seed games, with the wooden stand beside the name and a Play button; the "Four in a Row · Soon" tile is gone.
- **Game page:** against the computer (easy, medium, hard) or pass and play, then **Play: First / Second / Coin toss** (D69), with a note that orange moves first. In pass and play, Player 1 is orange and moves first. Lessons and puzzles have their own cards.
- **Play:** the opponent's panel on top, the frame, your panel below, each with its disc colour ("Orange · moves first" or "Cream · moves second"). A coin toss says who won it. Undo takes back your move and the computer's reply. The computer thinks on a worker thread on phones, and for at most 0.7 s in the browser.
- **Result:** after the winning four have glowed for a moment: who won (or a draw when the board fills), moves, wins and win streak. Play again keeps the same seat; a second button switches to moving first or second.
- **Record:** kept apart from the other games, with wins and losses moving first and moving second; shown on the profile. Wins against the computer also count towards the overall win streak.

### Online (built 2026-11-27)

- **The same server and screens as the other games.** A room plays "fourinrow"; the sides are "first" and "second", as in the seed games, but here you choose (D69): quick match offers Either, Move first or Move second; a room offers Random, I go first or I go second. A rematch swaps who moves first.
- **Quick match pairs Four in a Row players only.**
- **The server checks every move:** a full column, a column that doesn't exist, or a move out of turn is refused and the phone is put back in step. Games end with "four" (a line of four) or "full" (a draw).
- **Record:** online results go on Four in a Row's own record (not by seat, which is for games against the computer) and the overall online count.
- Checked live in the browser against a scripted player: room code, join, discs both ways, a win with the four lit up, the result card, and a rematch where the other player moved first.

### Lessons (built 2026-11-28)

Four hands-on lessons on the real frame, in the same style as the other games: one instruction, only the teaching move allowed (the space to look at is ringed in orange), then one line on what happened once the disc has landed. You always play orange, and it is always your move.

| # | Lesson | What you do |
|---|---|---|
| 1 | Drop a disc | Tap any column; the disc falls to the lowest empty space |
| 2 | Four in a row wins | Three along the bottom: drop at either end to make four |
| 3 | Block their three | Cream has three stacked: drop on top before they make four |
| 4 | Diagonals count | Finish a slanting four from the bottom corner |

- Every lesson is a real position: equal discs for each player with orange to move, and no stray threat from cream in the lessons where you make four (checked by the tests).
- Opened from **Learn to play** on the game page and **Try the tutorial** on the rules card. The **first time** you press Play, a card offers the lessons once ("Learn first" or "Just play").
- The last lesson leads into a first game against Easy, moving first.

### Puzzles (built 2026-11-28)

**130 proven puzzles**, made by `tools/make_four_puzzles.gd` from 600 computer games (9,101 positions checked, in about 75 seconds). Each one has exactly one right first move, proven by exact search on the bitboards, and **proven a second time** by a plain, slow solver on the game rules in the tests, so a mistake in the quick proofs would show up. The computer defends as well as it can.

| Kind | Count | Difficulty |
|---|---|---|
| Make four now (exactly one column does it) | 25 | Gentle |
| Only one move stops them forcing four, when they already threaten four | 15 | Easy |
| Only one move stops them forcing four within their next two moves | 30 | Medium |
| Make four within 2 moves, whatever they do | 35 | Medium |
| Make four within 3 moves, whatever they do | 25 | Tricky or Hard |

- You play the side to move: orange in 77 puzzles, cream in 53.
- A **Puzzles** card on the Four in a Row page, as on the other games' pages: easiest first, with a solved count. Solved puzzles are remembered, and Next puzzle goes to the next unsolved one.
- **Wrong moves explain themselves:** in a save, the computer plays the move that starts its forced four before the position resets. Show answer rings the space where the right disc lands.

### How it will be built

- **Grid engine:** a board of columns × rows, with cells, lines through them, and drawing of a frame and discs. Four in a Row is its first user; Reversi next.
- **Rules:** a small rules file in the house style (position, legal moves, apply, result, save and load), with the winning four reported so the board can highlight it.
- **Computer:** look-ahead search (centre columns first, remembered positions), with Easy, Medium and Hard set by look-ahead and occasional slips, tuned by a ladder.
- **In the app:** the "Four in a Row · Soon" card on the home screen becomes a real one. Game page with Play first / Play second / Coin toss; play, result, and its own record (wins, losses, draws, and how you did moving first and second).
- **Online:** the lobby already knows "first" and "second" from the seed games; Four in a Row adds side choice on top.
- **Lessons:** three or four (drop a disc, four in a row wins, block their three, diagonals count).
- **Puzzles:** proven by exact search, as for the other games: win in 1, 2 or 3 moves whatever the opponent does, and "only one move doesn't lose".

---

## 32. Game 5: Reversi

Decided 2026-11-28. Reversi is the second square-grid game, reusing the grid engine built for Four in a Row (section 31). Generic name only: never "Othello", which is a trademark.

### The rules (standard)

- **Board:** 8 × 8 squares. Two discs each start on the four centre squares, placed diagonally.
- **Moving:** place a disc so that it traps one or more straight lines of the opponent's discs (across, up and down, or diagonally) between it and another disc of yours. Every trapped disc in every direction flips to your colour. A move that traps nothing is not allowed.
- **Passing:** if you have no legal move, you pass. If neither player can move, the game ends.
- **Winning:** the player with more discs at the end wins; equal counts are a draw.

**Worth knowing:** the first-move edge is small. Perfect play on 8 × 8 has been reported to be a draw, so who starts matters far less than in Four in a Row. Computers have played Reversi far better than people for decades, so the levels need care to stay fun.

### Decisions

| # | Decision | Date |
|---|---|---|
| D72 | **Game 5 is Reversi**, standard 8 × 8 rules: flank to flip in all eight directions, pass when you can't move, most discs wins, equal is a draw | 2026-11-28 |
| D73 | **The player chooses who moves first**, as in Four in a Row (D69): Play first, Play second or Coin toss against the computer; first, second or either online, and a rematch swaps who starts. Orange always moves first | 2026-11-28 |
| D74 | **A wooden tray with grass-green squares** on the meadow, with the same orange and cream discs as Four in a Row; a flipped disc turns over with a little spin | 2026-11-28 |
| D75 | **Glowing dots show where you can play**, like the glowing points in the other games, and follow the hints setting in Settings. No flip-count preview | 2026-11-28 |

Hard stays **strong but beatable**, as decided for Four in a Row (D71): a near-perfect Reversi computer would crush most players.

### Puzzles (2026-11-28)

**130 proven puzzles**, made by `tools/make_reversi_puzzles.gd` from 400 computer games (22,087 positions checked, in about 2 minutes). Each one has exactly one right first move, proven by searching every line to the end of the game on the bitboards. For the "make them pass" puzzles and the shortest endings, the tests prove the answer a second time with a plain search on the game rules.

| Kind | Count | Difficulty |
|---|---|---|
| Make them pass: the only move that leaves them nowhere to play | 25 | Gentle |
| Win the ending, 4 to 6 empty squares | 30 | Easy |
| Win the ending, 7 or 8 empty squares | 30 | Medium |
| Win the ending, 9 or 10 empty squares | 25 | Tricky |
| Win the ending, 11 or 12 empty squares | 20 | Hard |

- You play the side to move: orange in 68 puzzles, cream in 62.
- **Endings are played to the last disc.** After your first move the computer defends as well as it can (searching to the end), passes happen by themselves, and every later move you make must keep the win. A move that throws the win away is explained and the position resets.
- A **Puzzles** card on the Reversi page, easiest first with a solved count; Show answer rings the right square. In the hardest puzzles a move is checked in under 0.05 s and the computer's defence takes under 0.5 s on a laptop.

Reversi is complete: rules, board, computer, app, online, lessons and puzzles.

### Lessons (2026-11-28)

**Five lessons on the real tray**, about two minutes in all (`games/reversi/tutorial/reversi_tutorial.gd`). You play orange; each lesson accepts only the moves that teach its point, then says what happened:

| Lesson | What you do | What it teaches |
|---|---|---|
| Trap to flip | Any opening move from the real start | A move must trap at least one disc, which flips |
| A whole line flips | Trap three cream discs in a row | Every disc in the trapped line turns over |
| Every direction at once | Play in the middle of a ring of cream | One disc can flip lines in all eight directions |
| Corners are safe | Take the corner | Corners can never be flipped back; corners, then edges, are strongest |
| No move? Pass | Either move | Cream then has nowhere to play and passes (shown on the board); the game ends when neither can move |

- A **Learn to play** card on the Reversi page and a **Try the tutorial** button on the rules card. The first time you press Play, the lessons are offered once. The last lesson leads into a first game against Easy, moving first.
- **Checked by tests:** every accepted move does what its lesson says (flips, a line of three or more, five or more directions, a corner, cream forced to pass), and the lessons play through by tapping.

### Online (2026-11-28)

- **A Play online card** on the Reversi page, the same as Four in a Row's: Find a player (Either / Move first / Move second) or invite a friend with a code (Random / I go first / I go second). A rematch swaps who moves first.
- **The server checks every move** with the same rules as the phone. A square that flips nothing, a move out of turn, or a pass while you have a move is refused, and the phone is put back in step.
- **Passing online:** a player with no move doesn't wait out the 45-second timer. The server plays the pass for them at once, and both phones show it ("You had no move and passed. Waiting for Ben…").
- The game ends on the disc count (reason "discs"), or by resigning, running out of time twice, or leaving, as in the other games. Online results go on the record by seat.

### In the app (2026-11-28)

- **Home:** a Reversi card under Four in a Row, with the tray a few moves in, the name and a Play button.
- **Game page** (`shell/screens/reversi_game_page.gd`): what it is, the rules card, against the computer (Easy, Medium, Hard) or pass and play, and the First / Second / Coin toss choice (D73). Lessons, puzzles and online get their cards when they are built (G5.5 to G5.7); the rules card has no tutorial button until then.
- **Playing** (`reversi_play_screen.gd`): each player's panel shows their live disc count beside a disc in their colour. A player with no move passes by themselves after a short pause, and the hint says why ("You have no move, so you pass"; "The computer had no move and passed"). Undo takes back your last move and everything after it. The computer thinks on its own thread, capped at 0.7 s in the browser.
- **Result** (`reversi_result_screen.gd`): who won, the final count ("Orange 40, cream 24"), "Neither player could move" when the board isn't full, and Play again / Move first or second. Your record is kept by seat, as for Four in a Row, and shown on the Profile.

### Computer built (2026-11-28)

- **The computer** (`games/reversi/ai/reversi_opponent.gd`): look-ahead search with alpha-beta pruning and a position table, working directly on the two bitboards with the eight shift directions written out by hand. It searches about 60,000 to 100,000 positions a second on a laptop, five to nine times the speed of the general rules.
- **How it judges a position:** corners; the squares next to an empty corner, which give it away; edges; how many moves each side has; discs next to empty squares (they hand the other side moves); and the disc count in the last 16 moves. It tries corners first and the squares next to corners last.
- **Easy** counts discs as a beginner does, looks one move ahead and slips 30% of the time; it knows nothing of corners. **Medium** looks 4 moves ahead with the full judgement, slips 8% of the time, and plays the last 8 moves perfectly. **Hard** looks 5 moves ahead, never slips, and plays the last 10 moves perfectly: strong but beatable (D71), since the middle game is still a rule of thumb.
- **Ladder** (`tools/reversi_ladder.gd`, 40 games a pairing, half moving first): Easy against a player who always flips the most: won 16, lost 21, drew 3. Medium beat Easy 40/40. Hard beat Medium 30/40 (8 lost, 2 drawn). The longest think was 0.3 s, well inside the browser's 0.7 s cap.
- **Checked by tests:** the quick move finder agrees with the rules in more than 1,000 positions, corners are taken and not given away, a pass is made when needed, and Hard's choices in the last moves match a plain search of every line.

### Board built (2026-11-28)

- **The board** (`games/reversi/board/reversi_board_view.gd`): a wooden tray lying in the meadow, with grass tufts and daisies around it. The 8 × 8 squares are grass green, every other one a shade darker like mown grass, with grooves between them and the four small marks inside the board. Orange and cream discs are the same as Four in a Row's.
- **Playing a move:** the new disc settles into its square, then the trapped discs turn over with a little spin (each narrows to its edge, lifts slightly and shows its other face), one after another outwards along each line. Reduce motion turns them all at once without the spin. Tapping while discs turn skips to the end.
- **Glowing dots** on the squares where the player to move may play, only when hints are on and it is the player's turn (D75). The last move has a gold ring. A pass changes nothing on the board; the play screen will say who passed (G5.4).
- **Pictures for approval:** `docs/game5/reversi_start.png`, `reversi_mid.png`, `reversi_flip.png` (discs caught turning), `reversi_end.png`.

### Rules built (2026-11-28)

- **Reversi rules** (`games/reversi/reversi_rules.gd`): squares numbered as the grid engine does (row × 8 + column, row 0 at the bottom); orange (player 0) moves first. Each player's discs are a 64-bit bitboard, and legal moves and flips are found by shifting in the eight directions. Every shift is masked, so the signed top bit never spreads and discs never wrap round an edge. A player without a legal move makes the move PASS. Saved as eight rows of text, so nothing relies on 64-bit numbers surviving JSON.
- **Checked against a plain version of the rules:** in more than 1,500 positions from random games, the bitboard moves and flips match a square-by-square implementation exactly. Separate tests cover all eight directions at once, the edges, the corner square that holds the sign bit, passing, and the end of the game.
- **Random play** (2,000 games): first player 45%, second 51%, draws 4%; about 60 moves a game, with frequent passes. The rules check about 11,000 positions a second (Four in a Row: 75,000), so the computer (G5.3) will search directly on the bitboards, as Four in a Row's does.

### How it will be built

- **Rules** on the grid engine: each player's discs as a 64-bit bitboard (8 × 8 fits exactly), with legal moves and flips found by shifting in the eight directions. GDScript integers are signed, so the shifts need masks to stop discs wrapping round the edges or the sign bit spreading.
- **Board:** the wooden tray and grass squares, discs that flip with a spin one after another along each line, legal-move dots, and the last move marked.
- **Computer:** look-ahead search with Reversi scoring (corners, edges, mobility, disc count late in the game), Easy, Medium and Hard, tuned by a ladder.
- **In the app, online, lessons, puzzles:** the same pattern as Four in a Row, including the first/second choice and records by seat.

---

## 33. Game 6: Checkers

Decided 2026-11-28. Checkers is the third square-grid game. It was chosen ahead of Ludo, which the roadmap had next, because Ludo needs a dice engine, visibly fair dice and 4-player online rooms, a bigger platform change best done as its own phase. Six of the 17 launch games are built (Tiger & Goat, Bagh-Chal, Mancala, Pallanguzhi, Four in a Row, Reversi).

### The rules

Both rule sets use an 8 × 8 board, pieces on the dark squares only, 12 each, moving diagonally.

| | English (American checkers) | International (8 × 8) |
|---|---|---|
| Men move | One square diagonally forward | One square diagonally forward |
| Men capture | Forward only | Forward and backward |
| Kings | Move and capture one square in any diagonal direction | "Fly": move any distance along a diagonal, and capture a piece at any distance, landing on any empty square beyond it |
| Becoming a king | Reaching the far row; the move ends there | Reaching the far row at the end of a move. A man that passes through the far row in the middle of a capture chain carries on as a man |
| Multi-jumps | Yes | Yes; a piece is removed only when the chain ends, and no piece can be jumped twice |

"International (8 × 8)" is the 8 × 8 game played in Russia, Brazil and much of Asia; the full international draughts of tournaments is played on 10 × 10. Its usual rule that you must take the most pieces doesn't apply here, because captures are optional (D77).

**Winning:** take all your opponent's pieces, or leave them with no move.

### Decisions

| # | Decision | Date |
|---|---|---|
| D76 | **Game 6 is Checkers, with both rule sets**: English (American checkers) and International (8 × 8), chosen per game | 2026-11-28 |
| D77 | **Captures are optional**, a house rule chosen on purpose. Once you make a capture, you must finish the chain: you keep jumping while you can, one tap per landing square | 2026-11-28 |
| D78 | **Classic red and black pieces** on a board of dark and light squares, in the meadow. Kings carry a small crown | 2026-11-28 |
| D79 | **The player chooses who moves first**, as in Four in a Row and Reversi: Play first, Play second or Coin toss against the computer; first, second or either online, and a rematch swaps. Black always moves first, in both rule sets | 2026-11-28 |
| D80 | **One Checkers card on home, with an English / International chip on the game page**, like the level chips. Records, puzzles, lessons and online matching are kept apart per rule set | 2026-11-28 |
| D81 | **Draws are automatic**: when the same position comes up for the third time with the same player to move, or after 50 moves in a row (25 each) with no capture and no man moved | 2026-11-28 |

D81 follows the usual tournament limits, made automatic so nobody has to claim a draw. Hard stays **strong but beatable** (D71).

**Worth knowing:** with optional captures there is no rule forcing a piece to take, so the computer can't set the classic "give one, take two" traps that rely on a forced capture. Lessons and puzzles will teach capturing as a choice instead: "find the move that wins two pieces".

### Puzzles (2026-11-30)

**80 proven puzzles for each rule set** (160 in all), made by `tools/make_checkers_puzzles.gd` from about 50 computer games per rule set (around 3.5 minutes each). A whole Checkers game is too deep to search to the end, so each puzzle sets a goal a few moves long, and the goal is proven against every possible defence; exactly one first move reaches it. For the one-move puzzles and a sample of the longer ones, the tests prove the answer a second time with a plain search on the game rules.

| Kind | Per rule set | Difficulty |
|---|---|---|
| Win a piece: after their reply you're still a piece up | 20 | Gentle |
| Win a piece within 2 moves, whatever they do | 20 | Easy |
| Win two pieces within 2 moves | 15 | Medium |
| Win the game within 2 moves (take every piece, or leave them no move) | 15 | Tricky |
| Win the game within 3 moves | 10 | Hard |

- A king counts as one piece. A puzzle is kept only as the easiest kind it fits: a "win in 3" is never already a win in 2.
- You play the side to move: Black in half the puzzles, Red in the other half, with the board turned round for Red. The computer answers with its toughest defence; in a "win a piece" puzzle you've solved it once it has replied to your last move and you're still ahead.
- A **Puzzles** card on the Checkers page shows the list for the rules the chip shows, with its own solved count; solved puzzles are remembered per rule set.

Checkers is complete: rules, board, computer, app, online, lessons and puzzles, in both rule sets.

### Lessons (2026-11-29)

**Five lessons for each rule set**, about two minutes each (`games/checkers/tutorial/checkers_tutorial.gd`). You play Black; each lesson accepts only moves of the kind it teaches, then says what happened:

| # | English | International |
|---|---|---|
| 1 | Move forward (any opening move) | Move forward |
| 2 | Jump to capture (captures are your choice) | Men jump backwards too |
| 3 | Keep jumping: take two in one move, tapping each landing | Keep jumping |
| 4 | Crown a king | Crown a king |
| 5 | Kings go both ways: a king captures backwards | Flying kings: take a piece from across the board |

- A **Learn to play** card on the Checkers page teaches the rules the chip shows; each rules card has its own **Try the tutorial** button. The first time you press Play on a rule set, its lessons are offered once (English and International are offered separately). The last lesson leads into a first game against Easy, moving first.
- **Checked by tests:** in every lesson the accepted moves are exactly the legal moves of the kind it teaches, there is always another move to refuse, crowning lessons really crown, and both sets play through by tapping.

### Online (2026-11-29)

- **A Play online card** on the Checkers page, for whichever rule set the chip shows: Find a player (Either / Move first / Move second) or invite a friend with a code (Random / I go first / I go second). **Each rule set is matched apart**: quick match never pairs an English player with an International one. A rematch swaps who moves first.
- **Moves travel as paths**, the list of squares the piece stands on, and the server checks each against the same rules as the phone. A move out of turn, a path that isn't legal, or a bare number is refused, and the phone is put back in step. A timed-out turn gets a random legal move, as in the other games.
- The game ends when a side has no pieces or no move, by repetition or 50 quiet moves (D81), or by resigning, running out of time twice, or leaving. Online results go on that rule set's record, by seat. When you play Red online the board is turned round, as against the computer.

### In the app (2026-11-28)

- **One Checkers card on home** (D80), under Reversi, with the board a few moves in and "English or International".
- **Game page** (`shell/screens/checkers_game_page.gd`): a **Rules** chip, English or International, remembered for next time; the about text follows the chip. Against the computer (Easy, Medium, Hard) or pass and play, and the First / Second / Coin toss choice (D79). Behind the chip each rule set is its own game in the records: "checkers" and "checkers_intl", so wins, puzzles, lessons and online matching stay apart. Each also has its own rules card.
- **Playing** (`checkers_play_screen.gd`): the rule set is named under the title; each player's panel shows the pieces they have left. When you play Red the board is turned round, so your pieces are always nearest you. Undo takes back your move and the computer's reply. The computer thinks on its own thread, capped at 0.7 s in the browser.
- **Result** (`checkers_result_screen.gd`): who won and how ("Every red piece has been taken", "Black has no move left", or the draw rule that ended it), the pieces left, and Play again / Move first or second.
- **Profile:** a Checkers card with your record in each rule set.

### Computer built (2026-11-28)

- **The computer** (`games/checkers/ai/checkers_opponent.gd`), for both rule sets: look-ahead search with alpha-beta pruning and a position table. It plays moves on one board in place and takes them back, with its own move finder (checked against the rules by the tests), at about 12,000 to 25,000 positions a second.
- **Captures are optional, so the end of the look-ahead is handled with care:** there the side to move may stop, or carry on capturing if that scores better (up to 8 captures in a row), so it doesn't stop counting in the middle of an exchange.
- **How it judges a position:** pieces (a man 100, an English king 160, an International flying king 300); men coming forward; men still guarding the back row; the four middle squares. When a side is ahead, its kings close in on the nearest enemy piece and it trades down, so won games get finished instead of shuffling. The draw rules are left to the game itself.
- **Easy** looks 1 move ahead (plus any captures that follow) and slips 40% of the time. **Medium** looks 4 moves ahead and slips 10%. **Hard** looks as far as 1.2 s allows (about 7 moves) and never slips.
- **Ladder** (`tools/checkers_ladder.gd`, half the games each side first):

| Pairing | English | International |
|---|---|---|
| Easy vs a player who always takes the most pieces (20 games) | 16 won, 3 lost, 1 drawn | 20 won |
| Medium vs Easy (20 games) | 18 won, 2 drawn | 19 won, 1 drawn |
| Hard vs Medium (12 games) | 9 won, 3 drawn | 12 won |

  The baseline player is weak in Checkers: away from captures it moves at random, which keeps handing pieces over, so Easy beats it far more often than a careful beginner would. Hard never lost to Medium. Both are for the phone checks: whether Easy is easy enough, and whether Hard is beatable.

### Board built (2026-11-28)

- **The board** (`games/checkers/board/checkers_board_view.gd`): a wooden frame lying in the meadow, with cream light squares and deep green dark squares. Green sets off both red and black pieces, where a classic dark brown would hide the black ones. The pieces are ridged red and black discs; kings carry a small gold crown, which pops on when a man is crowned (D78). Your own side is at the bottom: the board turns round when you play Red.
- **Choosing a move:** your pieces that can move glow (when hints are on). Tap one and it lifts, with its landing squares glowing; tap where it lands. In a capture chain, tap each landing square in turn: the piece follows and the pieces it has taken dim. Tapping the piece again puts it back; tapping another of your pieces picks that one instead.
- **Playing a move:** a step slides, a capture hops over each piece, which lifts away as the mover passes; a tap skips to the end. The last move's squares are tinted and its landing square ringed in gold.
- **Pictures for approval:** `docs/game6/checkers_start.png`, `checkers_pick.png` (a piece picked, its capture landing glowing), `checkers_hop.png` (caught mid-hop), `checkers_kings.png` (International kings, seen from Red's side).

### Rules built (2026-11-28)

- **Checkers rules** (`games/checkers/checkers_rules.gd`): both rule sets in one file, sharing one move finder. Only the 32 dark squares are used, numbered from the bottom left; Black (player 0) starts on the three bottom rows. A move is the list of squares the piece stands on, so a capture chain is one move, and when a chain can branch, each finished branch is its own move. Simple moves stay legal when a capture is available (D77).
- **Edge cases settled in code:** pieces taken in a chain stay on the board until it ends, so they block the way and can't be jumped twice (the usual international rule; in English play it almost never matters). The square the moving piece started from counts as empty during its own chain. A crowned man counts as a man moving, so crowning resets the 50-move draw count.
- **Checked against a plain version of the rules:** in more than 2,000 positions from random games in each rule set, the moves match a separate square-by-square implementation exactly. Separate tests cover backward captures, chains that branch and can't be stopped halfway, crowning in each rule set, flying kings, both ways to win, and both draws.
- **Random play** (1,000 games per rule set):

| Rule set | First player wins | Second wins | Draws | Moves a game |
|---|---|---|---|---|
| English | 22.5% | 24.4% | 53.1% (mostly kings shuffling until the 50-move limit) | 209 |
| International | 48.3% | 47.4% | 4.3% | 116 |

  Flying kings finish games quickly. The rules check about 4,000 positions a second (Reversi: 11,000), so the computer (G6.3) will have its own quick move finder, as Reversi's does.

### How it will be built

- **Rules** on the grid engine: the dark squares numbered 0 to 31, moves found square by square, with the two rule sets sharing one framework; a capture chain is one move (the list of squares landed on). Tests for every rule above in both sets, and a cross-check against a plain implementation.
- **Board:** the board in the meadow, red and black pieces that slide, hop over captured pieces (which then lift away) and gain a crown; glowing pieces that can move, and glowing landing squares once one is picked; the last move marked.
- **Computer:** look-ahead search with Checkers scoring (material, kings, advancement, the back row, the centre), Easy, Medium and Hard for each rule set, tuned by a ladder.
- **In the app, online, lessons, puzzles:** the same pattern as Reversi, each kept per rule set, including the first/second choice and records by seat.

---

## 34. Game 7: Ludo

Decided 2026-11-30. Ludo is the first game on the fourth engine, **track and dice** (section 27). It has the biggest audience of any game on the list, and the biggest risk still left: dice people trust, 2 to 4 players, and online rooms for more than two. Facing that now, with three engines built, is better than leaving it to last. Dayakattam, Pachisi, Snakes and Ladders and Paramapadham will reuse its dice engine and rooms. Seven of the 17 launch games are built.

### The rules (classic, as played in India)

- **Board:** a cross-shaped track of 52 squares round four coloured yards, with a home column of 5 squares and a home in the centre for each colour. Each player has four tokens in their yard.
- **Coming out:** roll a 6 to move a token from the yard onto your start square.
- **Moving:** move one token forward by the number rolled. If no token can move, the turn passes.
- **Extra rolls:** rolling a 6, capturing, or bringing a token home earns another roll. Three 6s in a row lose the turn, and the third 6 isn't played.
- **Capturing:** land exactly on a rival token and it goes back to its yard. Starred squares and every start square are safe: tokens there can't be captured.
- **Home:** a token goes round the track, up its own home column and into home, needing the exact roll to finish.
- **Winning:** the first player with every token home wins; the others play on for 2nd and 3rd place.

### Decisions

| # | Decision | Date |
|---|---|---|
| D82 | **Game 7 is Ludo, with the classic rules above** | 2026-11-30 |
| D83 | **Dice are truly random**: every roll is independent, and online the server rolls. A tap shows the roll history and how many 6s each player has had, so anyone can see it's fair | 2026-11-30 |
| D84 | **2 to 4 players; each seat is chosen**: You, a Player (pass and play), a Computer, or Empty. At least two seats must be filled | 2026-11-30 |
| D85 | **Online, the host sets each seat** to Friend, Computer or Empty, so 2, 3 or 4 people can play together. Quick match offers 2-player and 4-player games; if a 4-player match doesn't fill in time, you're asked whether to start with computers or empty seats | 2026-11-30 |
| D86 | **Classic red, green, yellow and blue** quarters on a wooden board in the meadow, rounded tokens, and a real-looking die that tumbles | 2026-11-30 |
| D87 | **Classic or Quick**, a chip on the game page: Classic needs all four tokens home; Quick plays two tokens each, about 10 minutes | 2026-11-30 |
| D88 | **Ludo puzzles: "you rolled a 4: which token?"** A position, a roll already shown, a goal in words, and exactly one token that reaches it, proven by the rules. Four levels: Capture, Escape, Capture safely, and Two rolls (a 6 and the next roll both shown) | 2026-11-30 |
| D89 | **"Out of reach" in puzzles** means on a star or a start square, or no rival token 1 to 6 squares behind: one roll's reach, easy to check by eye, as the lessons teach | 2026-11-30 |
| D90 | **About 100 Ludo puzzles** (about 25 per level) on a Puzzles card on the Ludo page, solved ones counted on the card like the other games; not in the daily puzzle | 2026-11-30 |

The computer stays **strong but beatable** (D71); with dice, luck decides more than in the other games, so the levels differ in how well they choose among the moves a roll allows.

**Settled in the plan, open to change:** turns go clockwise, and the first player is chosen at random for each game (shown with the dice). Online, when a player leaves a 3- or 4-player game, a computer takes over their tokens so the others can finish; in a 2-player game, leaving still counts as a loss.

**Puzzles need their own design:** with dice there's no single proven answer to "how do I win?", so a Ludo puzzle asks which token reaches a stated goal with the roll shown (D88–D90, decided 2026-11-30). A wrong token says why ("That lands 3 in front of Green, who could capture it") and you try again, on the same puzzle screen as the other games (tries, Start over, Show answer). Puzzles come from computer games, kept where exactly one token meets the goal, and the tests check every answer again.

### Puzzles built (2026-11-30)

**100 puzzles**, 25 for each goal, made by `tools/make_ludo_puzzles.gd` from 250 computer games (2, 3 or 4 players, mixed levels, random dice; 88,562 positions, every roll tried at each; about 3 minutes). Goals and checks in `games/ludo/puzzles/ludo_puzzles.gd`, screen `shell/screens/ludo_puzzle_screen.gd`.

- **A puzzle:** your colour turned to the bottom left, the die already showing the roll, the goal in words, and the D89 rule for out of reach under it. Tap a token. Easiest first: **Capture** (1–25), **Escape** (26–50: every token out of reach after your move), **Capture safely** (51–75: two or more captures on offer, one lands out of reach), **Two rolls** (76–100: a 6, then the second roll is shown after your first move, and you choose again).
- **Kept only when** exactly one token reaches the goal, at least three tokens can move, and they all stand on different squares (so there's no doubt which was meant). Each game gives at most one puzzle per goal, so they come from many different games. Escape puzzles start with a token really in danger; Capture safely needs at least two captures to choose between.
- **A wrong token says why**, from the position: "That lands on an empty square: nothing to capture.", "That Green token is on a safe square, so it can't be captured.", "That captures, but Green is 4 behind, so it could be captured straight back.", "Then Blue, 2 behind one of your tokens, could capture it." The move plays out, then the position resets for another try. Start over and Show answer (rings the right token) as in the other games.
- **Puzzles card** on the Ludo page: "100 puzzles, easiest first · N solved", opening the next unsolved one.
- **Fixed on the board:** when one token would land where another of yours stands, a tap on that square now means the token standing there (it used to be a tie, and the first token found won). This mattered in real games too.
- **Pictures:** `docs/game7/ludo_puzzle.png` (a Capture safely puzzle), `ludo_puzzle_wrong.png` (a wrong token and its reason), `ludo_puzzle_two.png` (a two-roll puzzle on its second roll).
- **Tests (7, plus 1 on the board):** the set (100, 25 per goal, easiest first, at least three choices on different squares), **every answer proven a second time** by a plain check that tries every rival token with every roll through the game rules (rather than counting squares), every wrong token having a reason, and the screen: solving and moving on, a wrong token's reason and the reset, a two-roll puzzle through its second roll, Show answer, and the page's card.

### Lessons (2026-11-30)

- **Five lessons on the real board** (`games/ludo/tutorial/ludo_tutorial.gd`, screen `shell/screens/ludo_tutorial_screen.gd`), about two minutes. You're Red against Yellow. Tap the die and it shows the number the lesson needs (the only place the die isn't random); then only the tokens that teach the point can move, with the square to land on ringed. Once the token lands, a card says what happened.
  1. **Roll a 6 to come out:** a 6 brings a token onto your start square, and earns another roll.
  2. **Move by the roll:** pick a token; it moves that many squares, clockwise.
  3. **Capture:** land on the Yellow token 3 squares ahead and it goes back to its yard, with another roll.
  4. **Stars are safe:** with Yellow right behind, move onto the star, where nobody can be captured.
  5. **Home with the exact roll:** the last token goes in with the exact number, and you finish 1st.
- The last lesson leads into a first game: you against one computer on Easy, Classic.
- **Ways in:** a **Learn to play** card on the Ludo page, **Try the tutorial** on the rules card, and the lessons offered once the first time someone taps Play.
- **Pictures:** `docs/game7/ludo_lesson.png` (the capture lesson after the roll) and `ludo_lesson_done.png` (after the capture).
- **Tests (6):** every lesson a live position with Red to roll and a roll of 1–6, the ringed squares where the accepted tokens land, each accepted move doing what its lesson teaches (and the star lesson's token really under threat), playing all five through by tapping into the first game, a lesson refusing the token that doesn't teach it, the first-play offer once, and the rules card's way in.

### Online screens (2026-11-30)

- **Play online** card on the Ludo page opens **Ludo online** (`shell/screens/ludo_online_screen.gd`): the connection, Classic or Quick (for both ways to play), then three cards.
  - **Find players:** 2 or 4 players.
  - **Invite friends:** a row per colour with You / Friend / Computer / Empty (one You; you can't leave yourself out), the computer's level when a seat is a computer, and Create a room. A room needs at least one Friend; a game with only computers is Play on the Ludo page. The choices are remembered.
  - **Join a friend:** the 5-letter code. A code typed on any game's online screen works: a Ludo room opens its own screen.
- **The room** (`ludo_room_screen.gd`): every colour's seat (who sits there, waiting for a friend, Computer or Empty).
  - **Private, as host:** the code with Copy invite, chips under each seat nobody sits in (Friend, Computer, Empty), and Start once no seat is open. The game also starts by itself when the last friend arrives.
  - **Private, as a friend:** "Waiting for the host".
  - **Quick match:** "Found 2 of 4 players". For 2 players the usual honest offer of the computer comes after 20 seconds (D5); a 4-player room still filling after 30 seconds offers **Start now** with computers in the open seats, or with them empty (only with two people or more).
  - If the host leaves before the start, "The host closed the room."
- **Playing online** (the Ludo play screen, `create_online`): your colour at the bottom left, the other people's names on their pads, Computer on the others. Tap the die and the server rolls; tap a token and it's sent. Everything that happens comes back from the server and is shown in order, one roll or move after another, so the computers' and the other people's turns can be followed; if they pile up (a slow phone), the animations are skipped to catch up. A roll that leaves one choice is played by the server. When it's your turn, the last 15 seconds count down in the hint line.
- **Notices:** a time-out ("your turn was played for you; next time a computer takes over" or "the game is lost" with two players), someone losing connection and coming back, and "Ben left. A computer plays Green now." Chat (the set phrases and faces) shows in a bubble by the sender's pad.
- **Leaving** asks first, says what happens (the other player wins, or a computer plays on for you), and counts as a loss. Running out of time twice in a bigger game says so and counts as a loss.
- **The result card online:** "You win!" or "You came 2nd", a line when a 2-player game ended early ("Ben left the game."), rolls, sixes and online wins, Home, Rules and **Rematch** (it starts when everyone still there says yes; a computer plays for anyone who left).
- **Records:** 1st place online is an online win; anything else is a loss.
- **Tests (3, with the real server and a second player):** a room you set up, a friend joining, your roll and move, the friend's roll and move shown here, chat, the friend leaving and a computer taking over, winning with the race played out, the record, rematch; a 4-player quick match started with computers; joining a friend's room as a guest and the host starting it.

### Online platform (2026-11-30)

- **Ludo rooms on the server** (`server/ludo_lobby.gd`, handed Ludo rooms by the lobby so the two-player games keep their own code). A room has a seat per colour: a person, a computer or empty.
- **Private rooms (D85):** the host picks the seats when making the room (You, Friend, Computer or Empty per colour) and can change any seat nobody sits in. Friends join with the code and take the open seats in colour order. The game starts when the last friend arrives, or when the host taps Start with no seat left open (changing a seat never starts it by surprise). If the host leaves before the start, the room closes; a friend leaving frees their seat.
- **Quick match (D85):** 2 players (red and yellow) or 4 (seated as they arrive), Classic and Quick matched apart. If a 4-player room doesn't fill, anyone waiting can start it with computers in the open seats, or with them empty when there are at least two people. Cancel takes you out of the room still filling.
- **Dice rolled by the server (D83):** the player to move sends "roll", the server rolls and tells everyone the number; then "move" with a token, checked against the rules. A roll or move out of turn gets the true position back. A roll that leaves one choice is played at once, as in the app.
- **Computers play on the server**, one step (roll, then move) every 1.2 seconds so everyone can follow, at the level the host chose (Medium in quick match). The server now checks four times a second instead of once.
- **Leaving:** in a 3- or 4-player game a computer takes over your tokens and the game goes on (the seat is marked as taken over); in a 2-player game the other player wins. Someone who has already finished can leave without changing anything. If no person is left, the room closes.
- **Time-outs** (45 seconds, D51): the first plays the turn for you (the roll, then a random token) and warns everyone; the second counts as leaving.
- **Disconnects:** your seat waits a minute for you to come back with your token; after that, the same as leaving.
- **The end:** once every person still in the room has finished, the computers' race is played out at once and everyone gets the places. **Rematch** starts when every person still there asks, with a computer for anyone who left and a new first player drawn.
- **Chat** goes to everyone else in the room, with the colour of who sent it.
- **Tests (15):** a room starting when the last friend joins and refusing others, the host setting seats and starting, the host closing a waiting room, quick match for 2 with lengths apart, quick match for 4 filled with computers or empty seats, the server's dice and turn checks, a single choice played at once, the computers' pace, time-outs, leaving a 2-player and a 4-player game, reconnecting and never returning, the computers' race played out, rematch, and a whole Quick game over the lobby.

### In the app (2026-11-30)

- **Home card** with the board a little way in (it replaces the "Ludo, coming soon" tile), and a **Ludo card on the profile**: the record against the computer and how often you came 1st, 2nd, 3rd and 4th.
- **Game page** (`shell/screens/ludo_game_page.gd`): a row per colour with You / Player / Computer / Empty (D84). Only one seat can be You; choosing it for another colour makes the old one a Player. Play needs at least two seats filled, at least one of them a person, and says what's missing otherwise. Then the computer's level (shown only when a seat is a computer) and Classic or Quick (D87), with a rough length. The seats, length and level are remembered. The default is you (Red) against one computer (Yellow), the quickest way in.
- **Play** (`ludo_play_screen.gd`): your colour is turned to the bottom left, and each pad carries its player's name. The first player is drawn at random and the hint says so. Tap the die (or its pad) to roll. Computers roll and move by themselves, with a short pause so their turns can be followed. When a roll leaves only one choice (one token, or tokens on the same square), it's played for you. The hint line says what happened to a roll that couldn't be used ("Green (Computer) rolled a 4: no move."). **Rolls** opens the roll history: how often each player rolled each number, 6s picked out (D83). The dice are a fresh random roll each time, nothing weighted.
- **Who counts as what:** You with only computers is a game against the computer; any Player seat makes it pass and play. Once every person has finished, the computers' race is played out at once, so nobody waits for places nobody is watching.
- **Result card:** the headline ("You win!", "You came 2nd", or the winning colour in pass and play), every player's place with a medal, numbers, and Play again with the same seats.
- **Records:** against the computer only 1st place counts as a win (and keeps the win streak); every place is kept for the profile.
- **Tests (9):** the home card and saved seats, the seat rules, your colour at the bottom and the die, the computer rolling and moving by itself, a move played for you, winning with the computers' race played out and the place recorded, pass and play, the roll history, the rules card and profile. Checked in the web build at phone size.

### Computer built (2026-11-30)

- **Ludo computer** (`games/ludo/ai/ludo_opponent.gd`). It only chooses which token to move; the game rolls. The levels differ in how well they choose:
  - **Easy** plays like a beginner: it takes a capture, brings a token out or reaches home when it sees one, otherwise moves any token, and 30% of the time just moves any token.
  - **Medium** scores the position after each move: how far each token has come, safe squares and home columns, the chance of being captured before its next turn (each rival token 1–6 squares behind is a one-in-six chance, 7–12 behind one in 36), the rivals' tokens, and a bonus for an extra roll. It slips 30% of the time, so it sits clearly between Easy and Hard.
  - **Hard** never slips and looks a roll ahead: for each move, every roll the next player could make and their best answer (or its own extra roll, played out). About 25 ms a move.
- **Ladder** (`tools/ludo_ladder.gd`; 2 players take opposite corners with the first player drawn at random; in 4-player games the first level plays one seat against three of the other, so equal levels would win 25%):

| Pairing | 2 players, Classic | 4 players, Classic (fair 25%) | 2 players, Quick |
|---|---|---|---|
| Easy vs random moves | 61.8% | 33.0% | 54.2% |
| Medium vs Easy | 80.0% | 60.5% | 60.8% |
| Hard vs Medium | 77.2% | 51.5% | 54.3% |

  Quick games have fewer choices, so luck counts for more. Four changes to Hard's scoring (more weight on danger, on safe squares, more or less on the rivals) each scored 50% ± 2% against the original over 800 games, so the scoring was kept as it is.
- **Tests (6):** a legal token at every level in random games, a free capture taken, Easy usually (not always) capturing, a threatened token running to a star, the danger guess, and Hard's speed.

### Board built (2026-11-30)

- **Ludo board** (`games/ludo/board/ludo_board_view.gd`, preview `LudoPreview`): a wooden board in the meadow painted with the classic 15-square cross. Red sits bottom left, then Green, Yellow and Blue clockwise; the board can be turned so any colour sits bottom left (for online seats), and play still goes clockwise. Start squares are painted in their colour with an arrow, the stars are marked, and an arrow shows where each colour turns off into its home column.
- **Pads and the die:** each playing colour has a pad above or below its corner. The die sits on the pad of the player to move and glows while it waits for a tap; tapping asks the screen for a roll, since dice stay outside the board and the rules (D83). The die tumbles for 0.7 seconds, then the roll is played. A roll that passes the turn stays on view for a moment before the die moves on.
- **Moving:** tokens that can move glow, with a dot where each would land (drawn on top, so a capture shows). Tap the token or its dot. Tokens hop square by square; a captured token waits for the mover to land, then slides back to its yard. Tokens sharing a square are drawn smaller, side by side.
- **Places:** a finished colour's yard shows its medal (1st, 2nd, 3rd); an empty seat's yard is faded and marked Empty.
- **Pictures** in `docs/game7/`: the start, the die mid-tumble, a move to choose (with a capture on offer), the hop, the capture sliding home, and Quick mode with three players and Green at the bottom.
- **Tests (10):** the track's 52 squares and the classic start and star squares, home columns, turning the board, the die and a roll that passes, coming out on a 6, tapping a landing dot, a capture's animation, tokens sharing a square, lesson limits and three 6s, and the preview.

### Rules built (2026-11-30)

- **Ludo rules** (`games/ludo/ludo_rules.gd`), the first game on the track-and-dice engine. A token's position counts from its own start: −1 in the yard, 0–50 on the shared 52-square track, 51–55 in its home column, 56 home. Colour c starts on track square 13 × c; the safe squares are the four starts and the four stars, 8 squares after each start.
- **No dice inside the rules:** a roll comes in as a number, so the server can roll online (D83) and the tests can pick rolls. Every roll is recorded with who rolled it, for the roll history.
- **Edge cases settled in code:** landing on a square sends every rival token on it back to its yard, and your own tokens may share a square (no blocking pairs). After a 6 you roll again even when no token could move. A player who finishes doesn't roll again; the others play on for the places, and the last player left takes last place.
- **Tests (12):** seats and turn order, coming out on a 6, extra rolls and three 6s, the track and safe squares, captures (several tokens at once), the exact roll home, places for 2, 3 and 4 players, Quick mode, the roll history, save and load, and 120 random games with mixed seats that all end with every place filled.
- **Random play** (500 games each, moves chosen at random):

| Game | First player wins | Rolls a game | Captures a game |
|---|---|---|---|
| 2 players, Classic | 52.6% | 173 | 2.7 |
| 4 players, Classic | 25.4% (any seat 23–26%) | 484 | 18.7 |
| 2 players, Quick | 53.2% | 86 | 0.7 |
| 4 players, Quick | 25.0% | 224 | 4.7 |

  Moving first barely matters, and Quick roughly halves a game, as D87 intended.

### How it will be built

- **Rules** on a new track engine: the 52-square loop, home columns, safe squares and turn order, with the dice kept apart from the rules so the server can roll online. Tests for every rule above, for 2, 3 and 4 players and Quick mode.
- **Board:** the wooden board, four quarters, tokens that hop square by square, captured tokens sliding back to their yard, the tumbling die, glowing tokens that can move.
- **Computer:** chooses among the moves a roll allows (capture, escape danger, reach safety, come out, race home), looking ahead at the other players' likely rolls on Medium and Hard; tuned by a ladder.
- **In the app:** the seat setup (You / Player / Computer / Empty for each colour), Classic / Quick, play, and a result with 1st to 4th places.
- **Online:** rooms for up to four in the lobby, the server rolling the dice, seats set by the host, quick match for 2 or 4 with the choice to fill.
- **Lessons and puzzles** as for the other games.

---

## 35. Game 8: Snakes and Ladders, with Paramapadham

Decided 2026-11-30. Snakes and Ladders is the second game on the track-and-dice engine. After Ludo it has the biggest audience on the list (families and children everywhere), and it reuses nearly everything Ludo built: the die and roll history, 2 to 4 seats, online rooms, computers filling seats. Paramapadham, the traditional Indian form (also called Moksha Patam, played in Tamil Nadu especially on Vaikunta Ekadasi), is its second board, as International is for Checkers. Ten of the 17 launch games will then be built (Snakes and Ladders and Paramapadham are two of them).

### The rules

- **Board:** squares numbered from 1, winding back and forth up the board. Ladders lift a token from their foot to their top; snakes take it from their head down to their tail. Tokens may share a square; nobody is captured.
- **A turn:** roll the die and move your token that many squares. If it stops at the foot of a ladder it climbs; at a snake's head it slides down.
- **Sixes (D93):** a 6 earns another roll; three 6s in a row end the turn, and the third isn't played (as in Ludo).
- **Starting (D94):** on the classic board everyone starts just off square 1 and moves on their first roll. On Paramapadham a token waits until it rolls a 1, then enters on square 1.
- **Finishing (D92):** the last square needs the exact number. A bigger roll goes to the end and back by the extra (4 away, a 6 lands 2 short), and a snake or ladder where it lands still counts.
- **Winning:** the first to reach the last square wins; the others play on for the places, as in Ludo.

### Decisions

| # | Decision | Date |
|---|---|---|
| D91 | **Game 8 is Snakes and Ladders, with Paramapadham as its second board**: one card, a Classic / Paramapadham chip on the game page, records kept per board | 2026-11-30 |
| D92 | **The last square needs the exact roll; too big a roll bounces back** by the extra, and the square it lands on still counts (snake or ladder) | 2026-11-30 |
| D93 | **A 6 earns another roll; three 6s in a row end the turn** (the third isn't played) | 2026-11-30 |
| D94 | **The classic board starts straight away; Paramapadham needs a 1 to begin** (its traditional rule) | 2026-11-30 |
| D95 | **Paramapadham uses the traditional 132 squares** (12 by 11) on the way to Vaikuntha, ladders named for virtues and snakes for vices, in our own art | 2026-11-30 |

**Settled in the plan, open to change:**
- **Seats as in Ludo** (D84): You, a Player, the Computer or Empty for each of up to four tokens; online, the host sets the seats and quick match offers 2 or 4 (D85); the server rolls; a roll history (D83).
- **No choices, so no levels and no puzzles.** The roll decides every move, so the computer only rolls for its seat (no Easy / Medium / Hard), and there's nothing for a puzzle to ask. This is the first game without them; Snakes and Ladders players want a light, social game. One short walkthrough lesson instead of five.
- **Our own layouts** on both boards: where the snakes and ladders go is designed here (not copied from any published board) and checked by simulation for a fair game length: about 40 turns for one token on the classic board (like a classic family board) and about 50 on Paramapadham, which makes about 6 and 8 minutes for four players to the end (the first plan guessed 15 to 25 minutes; Snakes and Ladders is quicker than that).
- **Records:** against the computer only 1st place counts as a win, every place is kept (as in Ludo), per board.
- **Virtue and vice names** on Paramapadham are short English words (Kindness, Truth, Patience… and Anger, Greed, Pride…), chosen with care when the board is drawn.

### Walkthrough (2026-11-30)

- **One short walkthrough on the real board** (`games/snakes/tutorial/snakes_tutorial.gd`, screen `shell/screens/snakes_tutorial_screen.gd`), under a minute, as planned (no choices in the game, so no five lessons). You're Red against Yellow on the classic board; tap the die and it shows the number the step needs (the only place the die isn't random), then a card says what happened.
  1. **Roll and move:** a 5 from off the board to square 5; the squares wind back and forth.
  2. **Ladders lift you up:** a 2 from square 1 lands on the ladder at 3, up to 22.
  3. **Snakes pull you down:** a 3 from 14 lands on the snake at 17, down to 6 ("it's all luck, so roll on").
  4. **Finish on the exact number:** a 3 from 97 reaches 100 and wins; the card adds that a 6 rolls again and Paramapadham begins with a 1.
- It leads into a first game against one computer on the classic board, and marks both boards' walkthrough done.
- **Ways in:** a **Learn to play** card on the page, **Try the tutorial** on both rules cards (Classic and Paramapadham), and the walkthrough offered once the first time someone taps Play (if neither board has been played).
- **Picture:** `docs/game8/snakes_lesson.png` (step 2 after the climb).
- **Tests (5):** each step's roll doing what it teaches, playing it through by tapping into the first game, a second tap not rolling for Yellow, the first-play offer once, and both rules cards' way in.

**Game 8 is complete:** Snakes and Ladders with Paramapadham, rules, board, app, online and walkthrough (no levels or puzzles, as decided). Ten of the 17 launch games are built (Snakes and Ladders and Paramapadham are two of them; the count first written here, eight, was wrong).

### Online screens (2026-11-30)

- **Ludo's online screens now serve both race games**, so Snakes and Ladders online looks and works the same: a **Play online** card on the Snakes and Ladders page opens **Snakes and Ladders online** (`ludo_online_screen.gd` with the game set), where the **Board** chip (Classic / Paramapadham) takes the place of Ludo's Classic / Quick and there is no computer level. Find players (2 or 4), invite friends with a seat per colour, or join with a code; the choices are remembered per game.
- **The room screen** (`ludo_room_screen.gd`) shows either game's room (seats, the host's chips and Start, "Found 2 of 4", the computer offer for 2 players, Start now with computers or empty seats for 4) and opens the right game when it starts. A code for a Snakes room typed on any game's online screen opens it. Copy invite names the game.
- **Playing online** (the Snakes play screen, `create_online`): your colour's pad says You, the others carry their names; tap the die and the server rolls. Every roll comes back from the server and is shown in order: the board plays the same move from the number and is then checked against the server's position. The hints say what each roll did, as offline; the last 15 seconds of your turn count down; notices for time-outs ("the die was rolled for you"), lost connections and a computer taking over; chat in a bubble by the sender's pad; leaving asks first.
- **The result card online:** your place, a line when a 2-player game ended early, rolls, sixes and online wins, and Rematch. Online results go on the board's own record.
- **Tests (3, with the real server and a second player):** a Paramapadham room you set up, the friend joining by code, your roll and the friend's shown here, chat, the friend leaving and the result with the record; a 4-player quick match on the classic board started with computers; joining a friend's Snakes room as a guest and the host starting it. Ludo's online screen tests still pass.

### Online platform (2026-11-30)

- **Snakes and Ladders rooms on Ludo's** (`server/race_lobby.gd`, renamed from `ludo_lobby.gd`): the race-game rooms now serve both games, so everything Ludo online has works the same way: rooms for up to four with the host setting each seat (Friend / Computer / Empty) and starting, friends joining by code, quick match for 2 or 4 with the choice to fill, the server rolling every die, computers rolling on the server every 1.2 seconds, a computer taking over for anyone who leaves a 3- or 4-player game (the other player wins a 2-player one), time-outs, reconnecting, the computers' race played out once the people have finished, rematch and chat.
- **What differs:** a room plays "snakes" with a board ("classic" or "paramapadham", sent as `board`) instead of Ludo's length; the server's roll is the whole move (the "rolled" message carries the move: where the count stopped, any climb or slide, a bounce, a finish), so there is no "move" message (one gets the true position back); a time-out just rolls for you.
- **Quick match** pairs the same game, board and number of players only: Snakes never meets Ludo, and the classic board never meets Paramapadham. The match key is now "game:players:variant" (the Ludo room screen reads the player count from it).
- **Tests (8):** a Paramapadham room starting on its board, the server's roll being the whole move, quick match kept apart by board and from Ludo, computers rolling at a steady pace, a time-out rolling for you and the second losing a 2-player game, a computer taking over a seat, the computers' race played out, and a whole game over the lobby with a rematch. Ludo's 15 room tests and the other games' 37 still pass.

### In the app (2026-11-30)

- **Home card** after Ludo ("Classic or Paramapadham"), and a **Snakes and Ladders card on the profile**: the record against the computer and the places, for each board.
- **Game page** (`shell/screens/snakes_game_page.gd`): the board chip (Classic / Paramapadham, D91) with each board's line ("100 squares · about 6 min", "132 squares to Vaikuntha · about 8 min") and a preview that follows the chip; then the seats as in Ludo (You / Player / Computer / Empty, one You, two seats and a person needed). No computer levels. The seats and board are remembered; the default is you (Red) against one computer (Yellow).
- **Play** (`snakes_play_screen.gd`): tap the die (or its pad); computers roll by themselves after a short pause. The hint says what every roll did: "You climbed to 22.", "Kindness! Yellow climbed to 27.", "Anger! Green slid down to 3.", "Too far: Blue bounced back to 98.", "You rolled a 3: a 1 is needed to begin.", "Three 6s in a row: …", and "… reached Vaikuntha!". Restart and **Rolls** (the roll history) as in Ludo. Once every person has finished, the computers' race is played out at once.
- **Result card:** the board's name, places with medals, numbers, Play again with the same seats and board.
- **Records per board** (`snakes` and `paramapadham`): against the computer only 1st counts as a win; every place is kept. Ludo's record now goes through the same `record_race_game`.
- **Pictures:** `docs/game8/snakes_app_page.png`, `snakes_app_play.png` (phone size).
- **Tests (8):** the home card and saved seats and board, the chip and seats starting the right game, tapping the die and the climbing hint, Paramapadham's virtue name and its wait for a 1, the computer rolling by itself, winning with the race played out and kept on Paramapadham's record only, pass and play, both rules cards and the profile.

### Board built (2026-11-30)

- **Snakes and Ladders board** (`games/snakes/board/snakes_board_view.gd`, preview `SnakesPreview`): the same wooden board in the meadow as Ludo, painted with numbered squares winding back and forth from the bottom left (cream and sand on the classic board, ivory and saffron on Paramapadham). Ladders are wooden; snakes curl down the board in five colours, with spots, a tapering tail, eyes and a forked tongue, the head on the square where they bite. The last square is gold: a star on the classic board, a lotus marked "Vaikuntha" on Paramapadham, whose ladders and snakes carry their virtue and vice names on small green and red labels.
- **Pads and die as in Ludo**, sized to match Ludo's on a board of the same width (this board's squares are bigger, so pads sized from them came out huge in the first pictures). The die sits on the pad of the player to move; a token not yet on the board waits at the other end of its pad (on Paramapadham until it rolls a 1).
- **A roll plays the whole move:** the die tumbles, then the token hops square by square (to the end and back on a bounce), climbs its ladder or slides down the snake's curving body. There's nothing to choose, so the die is the only thing to tap; a tap while something plays out skips to its end.
- **Pictures** in `docs/game8/`: the classic board, Paramapadham, a climb and a slide caught half-way.
- **Tests (9):** squares winding on both boards, the die as the only tap, a whole move hop by hop, a climb and a slide along the snake, a bounce to the end and back onto a snake, Paramapadham's wait on the pad and the entry on a 1, the finish, pads the size of Ludo's, and the preview.

### Rules built (2026-11-30)

- **Rules** (`games/snakes/snakes_rules.gd`) for both boards, on the same pattern as Ludo's: no dice inside (a roll comes in as a number, for the server and the tests), one token per colour, every roll recorded for the roll history. A roll returns what happened (the square the count stopped on, then any ladder or snake, a bounce, another roll, a finish), which the board drawing will animate.
- **Our own layouts**, checked by `tools/snakes_sim.gd` (4,000 games a row, random dice, 2.2 seconds a roll):

| Board | Ladders / snakes | One token alone: turns (median, 90%) | 4 players: to the winner / to the end |
|---|---|---|---|
| Classic, 100 | 9 / 9 | 40 (32, 73) | 3.5 min / 6 min |
| Paramapadham, 132 | 12 / 13 | 52 (46, 87) | 5 min / 8 min |

- **Tuning:** the first layouts were far too cruel at the top: with the bounce-back rule, snakes on 93, 95 and 98 (and a fall from 87 to 24) kept catching tokens near the end, so one token took 81 turns on average and hundreds at worst. The classic board now has a ladder from 80 to 96, gentler snakes from 87 and 93, and none on 95; Paramapadham keeps **Pride** on 131 (the famous fall at the very end, now to 108) but moved **Deceit** down to 100, shortened the falls above 100, and gained **Faith** (106 to 125).
- **Paramapadham's names:** ladders Kindness, Truth, Patience, Generosity, Devotion, Humility, Courage, Gratitude, Honesty, Wisdom, Faith, Peace; snakes Anger, Greed, Envy, Lies, Laziness, Cruelty, Selfishness, Theft, Gossip, Vanity, Hatred, Deceit, Pride.
- **Squares** wind back and forth from the bottom left (`cell_of`), 10 by 10 and 12 by 11.
- **Tests (12):** seats and turns, moving, ladders and snakes, a 6 rolling again and three 6s, the exact roll with a bounce onto a snake, Paramapadham's 1 (and a 6 while waiting), places, both layouts (no ladder or snake leading onto another, all inside the board, Paramapadham all named, no names repeated), the winding squares, saving, 120 random games that end with every place, and the game length kept in range if a layout is ever changed.

Sources looked at (no single authoritative rulebook; blogs and listings disagree on board size and finishing): [Wikipedia: Snakes and ladders](https://www.wikipedia.org/wiki/Shapludu), [Instructables: Paramapadham](https://www.instructables.com/id/Paramapadham-or-Pampu-thayam-or-Snakes-and-ladder/), [132 steps to Vaikuntha](https://sudhagee.com/2010/12/15/132-steps-to-vaikuntha/), [Hindu Blog: Vaikunta Ekadasi](https://www.hindu-blog.com/2025/12/playing-snakes-and-ladders-on-vaikunta.html?m=0), [gamerules.com](https://gamerules.com/rules/snakes-and-ladders/), [Yellow Mountain Imports](https://www.ymimports.com/pages/how-to-play-snakes-and-ladders).

### Plan (BUILD_PLAN.md, Game 8)

- **Rules** on the track-and-dice engine for both boards, with layouts designed and balanced by simulation.
- **Board drawing:** the winding grid, snakes and ladders in our own art, a token hopping square by square, climbing and sliding.
- **In the app:** home card, game page with the board chip and the seats, play, result, records.
- **Online:** Snakes and Ladders rooms on the Ludo room code, then its screens.
- **Lesson:** one short walkthrough.

---

## 36. Game 9: Dayakattam

Decided 2026-11-30. Dayakattam (also called Thayam or Dayakattai, after its stick dice) is Tamil Nadu's own race game, the third on the track-and-dice engine. It sits beside Tiger & Goat, Pallanguzhi and Paramapadham as one of the heritage games, and it reuses what Ludo and Snakes and Ladders built: the race-game rooms and online screens, seats, the roll history, and Ludo's computer as a starting point, since Dayakattam has real choices like Ludo. Eleven of the 17 launch games will then be built.

### The rules (as decided; regional versions differ)

- **Board:** a 7 by 7 grid. Each player's tokens enter on their start square in the middle of their side, go round the outer squares, then turn inward through the inner squares to the centre.
- **Dice (D97):** two long four-sided stick dice (dayakattai), each marked blank, 1, 2 and 3. A throw is their sum, or 12 when both show blank: so 1 to 6, or 12. The odds are uneven: 3 is the most common throw, 6 and 12 the rarest (1 in 16 each).
- **Entering (D98):** a 1 (the dayam) brings a token onto its start square; each token needs its own dayam. Four tokens each.
- **Capture first (D99):** a token can't turn into the inner squares until its player has captured at least one rival token; until then it keeps circling the outside.
- **Throw again (D100):** a throw of 1, 5, 6 or 12, or a capture, earns another throw.
- **Capturing:** land on rival tokens off the safe squares to send them back off the board. Safe squares are marked with crosses; tokens there can't be captured and may share the square.
- **Winning:** the first player with every token in the centre wins; the others play on for the places, as in Ludo.

### Decisions

| # | Decision | Date |
|---|---|---|
| D96 | **Game 9 is Dayakattam**, its own home card | 2026-11-30 |
| D97 | **Two stick dice**, each blank / 1 / 2 / 3; a throw is 1 to 6, or 12 for two blanks, with the real uneven odds; drawn as long brass sticks, and the roll history counts every throw | 2026-11-30 |
| D98 | **A 7 by 7 board, four tokens each; a 1 (dayam) brings each token in** | 2026-11-30 |
| D99 | **Capture before going in:** tokens circle the outer squares until their player has captured a rival token | 2026-11-30 |
| D100 | **Throw again on 1, 5, 6 and 12, and after a capture** | 2026-11-30 |

**Settled in G9.1, open to change** (the sources disagree; see the route picture, `docs/game9/dayakattam_route.svg`):
- **The route (48 steps):** one lap anticlockwise round the outer ring (24 squares) from your start; then in from the square just before your start to the middle ring, clockwise round it (16); then the inner ring, clockwise (8); then the centre. Every ring is shared, so tokens of every colour meet (and capture) on them. Ludii describes the same anticlockwise-then-clockwise route on its board.
- **Safe squares (8):** the four start squares (the middle of each side) and the four corners of the middle ring.
- **The finish:** the centre needs the exact throw (as Wikipedia describes).
- **Captures:** landing on rival tokens sends every one of them on that square off the board (as Ludii describes).
- **One throw moves one token** (some versions split a throw between tokens; not here at first).
- **No limit on throwing again** (an extra throw comes about 3 times in 8).
- **Seats as in Ludo** (You / Player / Computer / Empty, 2 to 4), online on the race-game rooms, computer levels adapted from Ludo's, lessons, and puzzles in Ludo's "which token?" form.

### Puzzles built (2026-12-01)

**100 puzzles** in Ludo's "which token?" form (D88), 25 for each goal, made by `tools/make_dayakattam_puzzles.gd` from 450 computer games (2, 3 or 4 players, mixed levels, real stick throws; 127,331 positions, every throw tried at each; about 7 minutes). Goals and checks in `games/dayakattam/puzzles/dayakattam_puzzles.gd`, screen `shell/screens/dayakattam_puzzle_screen.gd`, both derived from Ludo's.

- **Goals,** easiest first: **Capture** (1–25), **Escape** (26–50: every token out of reach after your move), **Capture safely** (51–75: two or more captures on offer, one lands out of reach), **Two throws** (76–100: a throw that earns another, 1, 5, 6 or 12, then the next throw shown after your first move).
- **Out of reach** for Dayakattam: on a crossed square, off the board or home, or where no rival token could land with one throw (1 to 6, or 12) along its own route, including a rival still circling the outside, who can't reach the inner rings.
- **Kept only when** exactly one token reaches the goal, at least three tokens can move, and they stand on different squares; each game gives at most one puzzle per goal. A wrong token says why ("That lands on an empty square: nothing to capture.", "That Green token is on a crossed square, so it can't be captured.", "That captures, but Green could throw a 4 and capture it straight back."). Start over and Show answer (ringing the token, or its start square while it waits) as in the other games; a **Puzzles card** on the Dayakattam page.
- **Pictures:** `docs/game9/dayakattam_puzzle.png`, `dayakattam_puzzle_wrong.png`, `dayakattam_puzzle_two.png`.
- **Tests (7):** the set, **every answer proven a second time** by a plain check that tries every rival token with every throw through the rules, every wrong token having a reason, solving and moving on, a wrong token's reason and the reset, a two-throw puzzle through its second throw, Show answer and the page's card.

**Game 9 is complete:** Dayakattam's rules, board with brass stick dice, computer, app, online, lessons and puzzles. Eleven of the 17 launch games are built (first written as nine, which was wrong).

### Lessons (2026-12-01)

- **Five lessons on the real board** (`games/dayakattam/tutorial/dayakattam_tutorial.gd`, screen `shell/screens/dayakattam_tutorial_screen.gd`, on Ludo's pattern), about two minutes. You're Red against Yellow; tap the sticks and they show the throw the lesson needs (the only place the throw isn't random), then only the tokens that teach the point can move, with the square to land on ringed.
  1. **Throw a 1 to begin:** a 1 brings a token onto your start square, and earns another throw; each token needs its own 1.
  2. **Capture:** land on the Yellow token 3 squares ahead and it goes back to its pad (the token on square 2 can't be chosen); crossed squares are safe.
  3. **No capture, no way in:** a token nearly round goes round the outside again, because you haven't captured yet.
  4. **A capture opens the way in:** with a capture made, the same throw takes it into the middle ring.
  5. **Home with the exact throw:** the last token goes into the centre with the exact number, and you finish 1st.
- The last lesson leads into a first game against one computer on Easy. **Ways in:** a Learn to play card on the page, Try the tutorial on the rules card, and the lessons offered once on first play.
- **Picture:** `docs/game9/dayakattam_lesson.png` (lesson 3 after the throw).
- **Tests (6):** every lesson a live position with Red to throw, the ringed squares where the accepted tokens land, each accepted move doing what its lesson teaches (and the capture square not safe), playing all five through by tapping into the first game, a lesson refusing the token that doesn't teach it, the first-play offer once, and the rules card's way in.

### Online (2026-12-01)

- **On the race-game rooms** (`server/race_lobby.gd`, now serving Ludo, Snakes and Ladders and Dayakattam): Dayakattam plays like Ludo there (a throw, then a token, checked by the server; a throw with one choice played at once; computers on the server at the room's level), with the server throwing the two sticks (the "rolled" message carries the sticks' faces and the throw). No variant: quick match pairs Dayakattam with Dayakattam, by number of players. Everything else is as in Ludo: host seats, quick match for 2 or 4 with the choice to fill, a computer taking over for anyone who leaves a 3- or 4-player game, time-outs, reconnecting, rematch, chat.
- **Screens:** a **Play online** card on the Dayakattam page opens the shared online page (no variant row; the computer level stays), the room screen and waiting screen open Dayakattam games, and the play screen's online mode shows the server's throws and moves in order (as Ludo's), with the first-capture note and the reminder online too, the countdown, notices, chat by the pads and leaving. The result card online offers Rematch. Online results go on Dayakattam's record.
- **Tests (6 server, 2 through the real server with a second player):** a room starting with its seats and no variant, the server's sticks and a checked move, quick match apart from Ludo, computers on the server, a computer taking over, a whole game over the lobby; a room set up through the screens with your throw and move reaching the server, chat, the friend leaving and the result with the record; joining a friend's room by code with your colour at the bottom. Ludo's and Snakes' online tests still pass.

### In the app (2026-12-01)

- **Home card** after Snakes and Ladders ("Throw the sticks, race and capture"), and a **Dayakattam card on the profile** (the record against the computer and the places).
- **Game page** (`shell/screens/dayakattam_game_page.gd`): seats as in Ludo (You / Player / Computer / Empty, one You, two seats and a person needed), the computer's level when a seat is a computer, and a rough length ("About 8 minutes" for two, 25 for four). The seats are remembered; the default is you (Red) against one computer (Yellow).
- **Play** (`dayakattam_play_screen.gd`), on Ludo's pattern: your colour starts at the bottom; tap the sticks (or their pad) to throw; computers throw and move by themselves; a throw with one choice is played for you. The hint says what happened to a throw that couldn't be used ("Green threw a 4: no move.", "A 12, but no token can move: … throws again."), says when a player's **first capture opens the way in** ("You captured: your tokens can now go in."), and **reminds** a person whose token is nearing the turn without a capture ("Capture a token first, or you'll go round again."). **Throws** opens the throw history: each value 1 to 6 and 12, with 6 and 12 picked out and the odds explained. Once only computers are left, their race is played out at once.
- **Result card:** places with medals, numbers (twelves thrown in pass and play), Play again with the same seats.
- **Records:** against the computer only 1st counts as a win; every place is kept (the race games share `record_race_game`).
- **Pictures:** `docs/game9/dayakattam_app_page.png`, `dayakattam_app_play.png` (phone size, after a first capture).
- **Tests (9):** the home card and saved seats, the seat setup, your colour at the bottom and throwing, the computer throwing and moving by itself, a move played for you, the reminder and the first-capture note, winning with the race played out and the place recorded, the throw history with 12, the rules card and the profile.

### Computer built (2026-12-01)

- **Dayakattam computer** (`games/dayakattam/ai/dayakattam_opponent.gd`), adapted from Ludo's. It only chooses which token to move; the game throws.
  - **Easy** plays like a beginner: a capture, else bringing a token in, else reaching home, else any token; 30% of the time any token at all.
  - **Medium** scores the position after each move: how far each token has come, reaching the middle and inner rings, home, safe squares, the chance of being captured before its next turn, **having captured** (until then nothing can go in, D99), and the rivals' tokens; an extra throw counts.
  - **Hard** never slips and looks a throw ahead, weighting every throw by the real stick odds (3 four times as likely as 6): the next player's best answer to each, or its own extra throw.
  - **The danger guess** follows each rival token along its own route (round the outside again while that rival has no capture), with the odds of each distance in one throw or after an extra throw (1, 5, 6, 12), walked once per position.
- **Ladder** (`tools/dayakattam_ladder.gd`, 200 games a pairing, as Ludo's):

| Pairing | 2 players (fair 50%) | 4 players (fair 25%) |
|---|---|---|
| Easy vs random moves | 65.5% | 45.5% |
| Medium vs Easy | 64.5% | 43.0% |
| Hard vs Medium | 65.0% | 42.5% |

  Each level clearly beats the one below, more so than in Ludo: capture-first and the uneven odds reward good choices.
- **Speed:** Hard takes about 60 ms a move on the development computer (Ludo's about 25); a computer's turn already pauses 0.4 s, but it's on the list for the phone check.
- **Tests (5):** a legal token at every level in random games, a free capture taken, Easy usually (not always) capturing, the danger guess along a rival's route (a rival still circling can't reach the middle ring), the odds, and Hard's speed with a long game's history.

### Board built (2026-11-30)

- **Dayakattam board** (`games/dayakattam/board/dayakattam_board_view.gd`, preview `DayakattamPreview`): the same wooden board in the meadow as Ludo, a 7 by 7 grid whose rings shade a little deeper towards the centre. Each start square is painted in its colour with a white arrow the way its tokens set off; the eight safe squares carry crosses (white on the start squares); a small arrow in each colour marks where its tokens turn in; the centre is gold with an eight-petal rosette. The board turns so your colour starts at the bottom.
- **Pads as in Ludo** (sized to match Ludo's on a board of the same width), the bottom colour bottom left and then clockwise. The two **brass stick dice** lie on the pad of the player to move, tumbling and flipping when thrown, each face showing one to three dots or a groove for blank, with the throw on a small badge beside them (so two blanks plainly read 12). Tokens not yet on the board wait in four spots at the pad's other end; tokens home gather in the centre, each colour on its own side.
- **Moves as in Ludo:** tokens that can move glow, with a dot where each would land; a tap on the token or its dot moves it (a token you can see wins over a dot on its square). A token hops square by square, and round the outside again while its player has no capture yet; a 1 brings a token from its pad onto its start square; captured tokens slide back to their pads. The API is Ludo's board's, so the screens and the computer can follow Ludo's.
- **Fixed after the first pictures:** a long name ran into the waiting tokens on its pad (the pads are a little wider and the name keeps clear), and the throw badge showed before anyone had thrown.
- **Pictures** in `docs/game9/`: the start, a move to choose (with a capture on offer), the sticks mid-throw, and a capture sliding back.
- **Tests (10):** turning the board, stick faces for every throw, tapping the sticks, a throw with no move passing (and a 12 throwing again), a 1 bringing a token from its pad, hops round the outside again while circling, tapping a landing dot, a capture sliding back to the pad, waiting and home tokens, pads the size of Ludo's, and the preview.

### Rules built (2026-11-30)

- **Rules** (`games/dayakattam/dayakattam_rules.gd`) on the same pattern as Ludo's (no dice inside: the screen or server throws the two sticks and passes the value in; `throw_value(a, b)` turns two sticks into a throw). Each colour's route is Red's turned round the board. Until a player has captured, a token on the outer ring wraps round it instead of going in (D99); one capture opens the way for all that player's tokens. The roll history counts each of the seven throws.
- **Simulated** with `tools/dayakattam_sim.gd` (1,000 games each, real stick odds, simple players that capture when they can): the odds come out as decided (3 about a quarter of throws, 6 and 12 about 1 in 16); every game ends; **2 players about 200 throws (about 8 minutes), 4 players about 620 (about 25 minutes, like Ludo Classic)**; the first capture comes after a median of 49 throws in 2-player games (74 in 4-player).
- **Tests (12):** seats, the stick odds (every one of the 16 ways), the route (all 49 squares once, one step at a time, each colour's start, the turn inward), entering on a 1 and each token needing its own, circling until a capture, a capture sending every rival on the square home and opening the way in, safe squares, throwing again on 1, 5, 6, 12 and captures, the exact throw home, a throw that earns another with no move, saving, and 60 random games that end.

Sources looked at (no single authoritative rulebook): [Wikipedia: Dayakattai](https://en.wikipedia.org/wiki/Dayakattai), [playonlinedicegames: Thayam](https://www.playonlinedicegames.com/thayam), [Instructables: Dayakattai](https://www.instructables.com/Dayakattai/), [Thaayam guide](https://amal-david.github.io/thaayam-guide/), [A bilingual guide to Thaayam](https://browse.games/game/a-bilingual-guide-to-thaayam-a-tamil-board-game), [Ludii](https://ludii.games/data.php?gameId=964), [SpyderSrini/thayam](https://github.com/SpyderSrini/thayam).

---

## 37. Game 10: Oware

Decided 2026-12-01. Oware is West Africa's great sowing game, played across Ghana, Nigeria, the Caribbean and beyond, and the third game on the pits-and-seeds engine (section 29), which was built with it in mind. It reuses Mancala's and Pallanguzhi's board drawing, computer, screens, online rooms and puzzle generator; the work is mostly its own rules. Twelve of the 17 launch games will then be built.

### The rules (Abapa, the standard form)

- **Board:** two rows of six pits, four seeds in each (48 in all). Each player owns the row nearest them; captured seeds go to a pile beside the board.
- **Sowing:** pick up all the seeds in one of your pits and sow them one by one into the following pits, anticlockwise. With 12 or more seeds, the pit you started from is skipped on each lap.
- **Capturing:** if the last seed lands in an opponent's pit and makes it 2 or 3, you take those seeds, and also the seeds of the pits just before it (in the opponent's row) while each holds 2 or 3.
- **Grand slam (D103):** a move that would capture all of the opponent's seeds may be played, but captures nothing.
- **Feeding:** if your opponent has no seeds, you must make a move that gives them some. If no move can, the game ends and you take the seeds left on your side.
- **Winning:** the first to capture more than half the seeds (25) wins; 24 each is a draw.
- **Stuck games (D104):** if the same position comes round again, each player takes the seeds on their own side and the game ends.

### Decisions

| # | Decision | Date |
|---|---|---|
| D101 | **Game 10 is Oware**, its own card beside Mancala and Pallanguzhi, on the pits-and-seeds engine | 2026-12-01 |
| D102 | **The standard (Abapa) rules above**: 2 by 6 pits, 4 seeds each, the starting pit skipped on a full lap, captures of 2s and 3s in a chain, feeding the opponent, 25 to win, 24 each a draw | 2026-12-01 |
| D103 | **A grand slam is allowed but captures nothing** | 2026-12-01 |
| D104 | **A repeated position ends the game**: each player takes the seeds on their own side | 2026-12-01 |

**Settled in the plan, open to change:** the same board and seeds as Mancala and Pallanguzhi (captured seeds in a pile beside each player, like Pallanguzhi); who moves first chosen as in the other seed games; Easy, Medium and Hard from the sowing computer, checked by a ladder; online on the seed games' rooms; four short lessons (sowing and the skipped pit, capturing 2s and 3s, a chain capture, feeding); puzzles proven as the other seed games' are.

### Puzzles built (2026-12-01): Oware complete (12 of 17)

- **110 puzzles** from 400 self-play games, made by the seed games' own generator and proven by the same functions: 60 "win the most seeds this turn", 25 "win with one move" and 25 "win in two moves, whatever your opponent does". Each has exactly one right first move.
- **Oware's own touches:** a "most" puzzle needs at least 3 seeds and a lead of 2 over the next best move (Mancala and Pallanguzhi keep 4 and 3), since Oware captures come in 2s and 3s. Its difficulty counts the pits the chain takes, since Oware has no extra turns. The spread runs 31 at one dot, 46 at two, 6 at three, 26 at four and 1 at five.
- **Repeats:** a puzzle position starts with only itself in the repeat history, in the generator and on the screen alike, so the proofs and the screen agree.
- **The others untouched:** the generator takes `--only=oware` and keeps the Mancala and Pallanguzhi puzzles exactly as they were, so their ids and players' solved lists don't move.
- **On the page:** the Puzzles card appears on its own once the game has puzzles ("110 puzzles, easiest first").
- **Pictures:** `docs/game10/oware_puzzle.png` (a full lap that takes three pits of 2) and `oware_puzzle_solved.png`.
- **Tests:** the seed puzzle tests now cover Oware (every puzzle proven again, and one of each kind solved on the screen against the computer's toughest defence), and the page test checks the Puzzles card.

### Lessons built (2026-12-01)

- **Four lessons on the real board** (`games/sowing/tutorial/sowing_tutorial.gd`, run by the seed games' lesson screen), each accepting only the pit that teaches it:
  1. **Sow, and skip your pit:** twelve seeds go all the way round and the starting pit stays empty.
  2. **Capture 2s and 3s:** the last seed makes 2 on their side and you take them.
  3. **Chain capture:** a 3 and the 2 before it, five seeds; the chain stops at a pit that isn't 2 or 3, or at your own side.
  4. **Feed your opponent:** their row is empty and only one pit reaches it; the done line says what happens when no move can feed, and that more than 24 wins.
- Each lesson position starts with only itself in Oware's repeat history, so no lesson can end on a repeat.
- **On the page:** Learn to play is back on Oware's page, the rules card has its Try the tutorial button, and the first game offers the lessons once, as in the other seed games.
- **Pictures:** `docs/game10/oware_lesson_skip.png`, `oware_lesson_chain.png`, `oware_lesson_chain_done.png`.
- **Tests (2 new, 2 widened, 2 updated):** every Oware lesson is a full 48-seed position whose move does what it says (pits checked too where the lesson is about where seeds go); all three seed games' lessons play through by tapping into a first game; on the real board the skipped pit stays empty and the chain lesson refuses another pit and lands 15 to 10; the first Oware game offers the lessons; the page and rules card tests now expect the lessons.

### Online built (2026-12-01)

- **Rooms:** the seed games' lobby takes "oware" (private rooms by code and quick match, which pairs Oware only with Oware). The server starts each room on Oware's own rules (`S.config_for(game)`, which also fixed the old two-way Kalah-or-Pallanguzhi choice) and checks every move, so a pit that can't feed an empty row is refused there too. The positions seen since the last capture travel with the state, so both phones and the server agree when a position comes round again.
- **Endings:** a game won by captures ends with reason "seeds", as in the other seed games. One that ends on a repeated position ends with "repeat", and one where no move can feed the empty row ends with "stuck"; in both each player keeps the seeds on their side. The phone turns those into the same result lines as offline ("The same position came round again…", "No move could give the empty row seeds…").
- **Screens:** Oware's page now shows Play online; it uses the seed games' online, waiting, play and result screens as they are (who starts is decided for you and swaps on a rematch). Lessons stay off the page until G10.6.
- **Tests (8 new):** an Oware room starts with four seeds in twelve pits and sends its history; quick match keeps Oware apart; the server refuses a pit that can't feed; a repeat ends with "repeat", a stuck game with "stuck" and a capture win with "seeds"; random games over the lobby all end; and a room through the real screens plays on the Oware board, with a stuck ending explained on the result and counted as a loss.

### In the app (2026-12-01)

- **Home:** a third seed card, Oware ("Capture 2s and 3s"), beside Mancala and Pallanguzhi; three across still read well at phone width.
- **Game page, play and result** are the seed games' own screens (`shell/screens/sowing_*`), so Oware gets Easy, Medium and Hard, pass and play, undo, restart and who-starts-takes-turns as they are. Until its lessons (G10.6) and online play (G10.5) are built, the page leaves those cards out, the rules card has no tutorial button, and the first game doesn't offer lessons (`"lessons"` and `"online"` false in `shell/games.gd`, flipped when each is built).
- **Rules card:** Sow (with the skipped pit), Capture (2s and 3s, and the pits before), Grand slam, Feed, Game end.
- **Hints:** after a grand slam, "Grand slam: taking every seed on a side isn't allowed, so nothing was captured."; when the other row is empty, "Their row is empty, so you must sow seeds into it." (in pass and play, with the player's name). Tapping to skip a move used to drop the grand slam before the screen heard of it; the board now reports a skipped move's grand slam, repeat and end-of-game sweep too.
- **Result:** when the game ends without enough captures, the result says why: "The same position came round again, so each player kept the seeds on their side." or "No move could give the empty row seeds, so each player kept the seeds on their side."
- **Records:** Oware has its own record (wins, losses, draws, pass-and-play games, who starts next) and a line under "Seed games" on the profile.
- **Pictures:** `docs/game10/oware_app_*.png` (home, page, feeding, grand slam, result after a repeat).
- **Tests (7 new app tests, 1 new board test):** the home card, the page without lessons and online (Mancala keeps both), the rules card, pass and play to the result, the grand slam hint after a skipped move, the feeding hint and a refused pit, and a repeat ending the game, explained on the result and counted as a loss; the board reports a skipped grand slam.

### Computer built (2026-12-01)

- **The sowing computer** (`games/sowing/ai/sowing_opponent.gd`) already searched with whatever rules the game carries, so it plays Oware's skipped pit, chains, grand slams, feeding and repeats as they are. Easy, Medium and Hard are the same as for Mancala and Pallanguzhi (depth 2 with frequent slips, depth 5 with a few, as deep as 1.2 seconds allows). Hard sees 8 moves ahead from the start.
- **Its own scoring:** in Kalah the seeds on your side are nearly yours, but in Oware they are also what the opponent captures, so they count for less: 10 points a seed instead of 25 (a won seed is 100). In depth-6 games, 10 beat 25 by 22 to 11 over 34 games; 15 broke even; counting them not at all lost 2 to 8. Mancala and Pallanguzhi keep their tuned scoring.
- **Ladder** (`tools/sowing_self_play.gd -- --game=oware`, 12 games each, sides and first move swapped): Easy 0, Medium 12; Medium 0, Hard 12; Hard against Hard 5 to 6 with 1 draw, the first player winning 5 of 12, so no first-move edge. `tools/sowing_stats.gd` also takes `--game=`: random games last about 100 moves, greedy ones 40, with about 5% draws.
- **Tests (3 new, in the sowing opponent tests):** taking the chain capture that wins, feeding an empty row at every level, and Oware's lighter count of seeds on your side; the legal-move and beats-a-random-player tests now cover Oware too.

### Board built (2026-12-01)

- **The same tray and seeds** as Mancala and Pallanguzhi (`games/sowing/board/sowing_board_view.gd`): six pits a side, and the captured seeds in a pile on the meadow beside each player's side of the tray, as in Pallanguzhi, with the count beside it. The board already sowed and captured from the rules' steps, so the skipped pit on a full lap and chain captures (one pit after another flying to the pile) needed nothing new.
- **Grand slam:** the move is sown as usual, then the pits it would have taken glow orange for a moment and fade; nothing moves. The board tells the screen (`grand`), so the play screen can say why nothing was captured.
- **A repeated position:** a short pause (`repeat`, for the screen to explain), then each side's seeds go to their owner's pile.
- **Feeding:** a pit that can't give an empty row any seeds says no when tapped, like an empty pit; only the pits that can feed glow.
- **Pictures:** `docs/game10` (the start, a game under way, seeds moving, a grand slam), from `tools/shot_sowing.tscn`, which now draws all three seed games.
- **Tests (6):** six pits with the piles beside the tray, a 12-seed lap settling with the starting pit empty, a chain capture flying both pits to the pile, a grand slam glowing on the right pits and taking nothing, a pit that can't feed refused, and a repeat ending with all 48 seeds in the piles. The 11 sowing board tests still pass.

### Rules built (2026-12-01)

- **On the sowing engine** (`games/sowing/sowing_rules.gd`, a third rule set `OWARE` beside Kalah and Pallanguzhi, chosen by id as before). Oware's move: sow anticlockwise, skipping the starting pit on a full lap; then capture the last pit and those just before it in the opponent's row while each holds 2 or 3, unless that would take every seed they have (a grand slam: a `grand` step, nothing captured). Feeding is part of the legal moves: when the opponent has no seeds, only moves that reach their row may be played. The end: more than half the seeds (25) wins, 24 each is a draw; a player to move with no legal move (no seeds, or none that can feed) ends the game, each side's seeds going to its owner; a position coming round again (a `repeat` step) ends it the same way (D104). Positions are remembered only since the last capture, since none from before a capture can come back.
- **Saving:** the remembered positions travel with the game (as text, since JSON numbers can't hold their 64-bit keys), so a resumed or online game still spots a repeat.
- **Tests (14):** the start, sowing, the skipped pit on a 12-seed lap, a chain capture, a chain stopping at a pit that isn't 2 or 3 and never entering your own row, no capture in your row or on other counts, a grand slam capturing nothing, feeding, an opponent who can't be fed (the mover takes their side), winning on 26, a repeated position ending the game, a capture clearing the remembered positions, saving with them, and 200 random games that end with all 48 seeds accounted for. The 15 Kalah and Pallanguzhi rules tests still pass.

### Plan (BUILD_PLAN.md, Game 10)

- **Rules** on the sowing engine, with tests (and the rule edge cases: the skipped pit, chains, the grand slam, feeding, repeats).
- **Board:** Oware's settings on the sowing board; pictures.
- **Computer:** the sowing computer with Oware's rules; ladder.
- **In the app**, **online**, **lessons**, **puzzles**, as for Mancala and Pallanguzhi.

---

## 38. Game 11: Nine Men's Morris

Decided 2026-12-03. Nine Men's Morris is one of the oldest board games still played, known across Europe as Mill and in India as Navakankari or Daadi. It is the first of the "popular" column left on the launch list, and it belongs to the points-and-lines family (section 27) with Tiger & Goat and Bagh-Chal: pieces placed on points, then moved along lines. Its rules are new (mills instead of jumps), so it gets its own rules file, but it reuses the way those games draw points, lines and pieces, place pieces before moving them, and run their screens and online rooms. Of the five games left it is the cheapest and best understood, and a strong computer for it is well known. Thirteen of the 17 launch games will then be built.

### The rules (the common modern form)

- **Board:** three squares one inside another, joined at the middle of each side: 24 points. Each player has nine pieces, light and dark.
- **Placing:** players take turns placing one piece on any empty point until all eighteen are on the board.
- **Moving:** then players take turns moving one piece along a line to the next empty point.
- **Mills:** three of your pieces in a row along a line is a mill. Each time you make one, by placing or by moving, you take one of your opponent's pieces off the board. You can't take a piece that's in a mill unless all their pieces are in mills. A piece taken is out of the game.
- **Flying (D106):** a player down to three pieces may move a piece to any empty point.
- **Two mills at once (D107):** one move that makes two mills still takes only one piece.
- **Winning:** a player wins when the opponent is down to two pieces, or can't move on their turn.
- **Draws (settled in the plan):** the same position for the third time with the same player to move, or 50 moves by each player without a piece taken.

### Decisions

| # | Decision | Date |
|---|---|---|
| D105 | **Game 11 is Nine Men's Morris**, its own card, in the points-and-lines family with Tiger & Goat and Bagh-Chal | 2026-12-03 |
| D106 | **A player with three pieces may fly** to any empty point | 2026-12-03 |
| D107 | **Two mills made by one move take one piece** | 2026-12-03 |
| D108 | **The common modern rules above**: 24 points, nine pieces each, placing then moving, mills take one piece, pieces in a mill safe unless all are, two pieces or no move loses | 2026-12-03 |

**Settled in the plan, open to change:**

- the draw rules above;
- who moves first chosen as in the other two-player games (you pick, or it alternates);
- Easy, Medium and Hard from a new search computer, checked by a ladder;
- online on the shared rooms, with first and second as the sides;
- five short lessons (placing, making a mill, taking a piece, moving, flying);
- puzzles of two kinds, each with one proven first move: make a mill now, and win within a few moves.

### Puzzles built: Nine Men's Morris is complete (2026-12-10)

- **90 puzzles, easiest first** (`games/morris/puzzles/morris_puzzle_data.gd`, made by `tools/make_morris_puzzles.gd`), from positions in varied computer games:
  - 25 gentle: win a stone, and after their reply you're still ahead (often a mill where only one stone is the right one to take);
  - 25 easy: win a stone within two moves (usually two threats at once, so they can only stop one);
  - 15 medium: win two stones within two moves;
  - 15 tricky: win the game within two moves;
  - 10 hard: win the game within three moves.
- **Each one proven** (`games/morris/puzzles/morris_puzzles.gd`): exactly one first move reaches the goal against every defence. The answer is the whole move, the stone taken included, so the right mill with the wrong stone taken is a wrong move. No puzzle can be won in one move. The proofs play on the computer's own board and cut lines that can't reach the goal (each move takes at most one stone; a player with stones still to place can't be blocked).
- **Win in three was the rare kind:** 300 games gave only 6, so a second run with other games (`--top-up=win3`) kept the first 86 and found the last four.
- **The puzzle screen** (`shell/screens/morris_puzzle_screen.gd`), as for Checkers:
  - you play the side to move, with your stones at the bottom;
  - the computer answers with its toughest defence, worked out on its own thread (up to about a second on the hardest), and stops looking once a reply leaves you a single good move;
  - a wrong move is explained and costs a try;
  - "Show answer" rings the points of the right move and says what they are;
  - Next puzzle goes to the next unsolved one.
- **Tests (6, `tests/test_morris_puzzles.gd`):**
  - the list is in order with the right numbers of each kind;
  - every puzzle has exactly one answer, and none wins in one;
  - a plain search on the game rules agrees for every one-move puzzle and a sample of the two-move ones;
  - the page card opens puzzle 1 and solving it moves on;
  - a wrong move costs a try, and Show answer rings the move;
  - a win in two is played out against the toughest defence.
- Pictures: `docs/game11/morris_puzzle*.png`.
- **Game 11 is complete:** rules, board, computer, the app, online, lessons and puzzles. Thirteen of the 17 launch games are built.

### Lessons built (2026-12-09)

- **Five lessons on the real board** (`games/morris/tutorial/morris_tutorial.gd`, run by `shell/screens/morris_tutorial_screen.gd`). You play light, and each lesson accepts only the moves that teach it:
  1. **Place your stones:** the empty board; place anywhere.
  2. **Make a mill:** two stones on the top line; place the third, then take a stone.
  3. **Mills keep stones safe:** dark has a mill on the top line; make yours on the bottom line, and only dark's loose stone can be taken.
  4. **Move along the lines:** all stones placed; slide a stone up to the corner to close the top line.
  5. **Fly with three:** down to three stones, fly the bottom corner stone up to close the top line.
- **A mill asks for its take:** when the move makes a mill, the card changes to "A mill! Now tap one of the dark stones ringed in red to take it"; putting the stone back brings the lesson's words back.
- **Ways in:** Learn to play on the game page, the first-play offer (once), and "Try the tutorial" on the rules card. The last lesson ends with "You're ready to play" and a first game against Easy, moving first.
- **Tests (6, `tests/test_morris_tutorial.gd`):**
  - every lesson is a live position with light to move, sensible stone counts, and rings only on points the lesson uses; the first is the real start;
  - every accepted move does what its lesson says (places, makes a mill, takes only the loose stone, slides one point, flies);
  - all five play through by tapping, each mill asking for its take, and lead into a game;
  - a lesson refuses other moves and stones in a mill;
  - the first-play offer comes once, and the rules card opens the lessons.
- Pictures: `docs/game11/morris_lesson*.png`.

### Online built (2026-12-05)

- **The lobby** (`server/lobby.gd`): Nine Men's Morris is its own game in the shared rooms, with "first" and "second" as the sides, as in Reversi. A rematch swaps who moves first. Quick match pairs Morris only with Morris.
- **Moves:** each move is one number holding where the stone came from (or a new stone), the point it goes to and the stone it takes, the same numbers the rules use. The server checks every move against the rules, so a move that makes a mill must name a stone to take, and only one that may be taken.
- **Endings:** the game ends with the rules' own reason ("pieces", "blocked", "repeat", "quiet"), and the phone's result gives the same line as offline, for example "Ben has no move." A time-out plays a random legal move, as in the other games.
- **On the phone:** Play online is on the game page; the online screen offers first, second or either; the waiting screen opens the Morris play screen, or the computer game if no one turns up.
- **Tests (9, `tests/test_online_morris.gd`, port 9203):**
  - a room starts empty with nine stones each and the chosen seats;
  - quick match pairs Morris only with Morris;
  - moves out of turn, onto a taken point, or a mill without a take are refused;
  - the three endings by pieces, blocking and a third repeat;
  - a time-out places a stone;
  - a room through the real screens: you move second, the friend's stone comes over, your tap reaches them, resign, the record, and a rematch where you move first;
  - an online win by blocking explains itself.

### In the app (2026-12-04)

- **Home card:** after Checkers, with the wooden board a few stones in beside the name and "Line up three, take a stone".
- **Game page** (`shell/screens/morris_game_page.gd`):
  - what it is, the rules card, and the play options as in Reversi: against the computer (Easy, Medium, Hard) or pass and play;
  - against the computer you play first, second or by coin toss; light always moves first;
  - the lessons, puzzles and online cards appear once G11.5 to G11.7 build them, and so does the "Try the tutorial" button on the rules card.
- **Play screen** (`shell/screens/morris_play_screen.gd`):
  - your panel at the bottom, the opponent's on top, each with the stones they have left; your row of stones to place is at the bottom too;
  - the hint follows the game: "Tap an empty point to place a stone", "Tap a glowing stone, then the point it moves to", and with three stones "Three stones left, so you can fly";
  - when your move makes a mill, the hint says "A mill! Tap one of the computer's stones to take it", and tapping your stone again puts it back;
  - when the other side takes one of yours, the hint starts "The computer made a mill and took a stone";
  - the computer thinks on its own thread, as in the other games; Undo takes back your last move and the computer's reply.
- **Result** (`shell/screens/morris_result_screen.gd`): who won and why in one line: down to two stones, no move, the same position a third time, or 50 moves each with no stone taken. Against the computer: play again, or switch to moving first or second.
- **Records:** wins and losses kept by seat, as for Reversi, with a Nine Men's Morris card on the profile.
- **Fix to the board:** while a placed stone waits for its take, the row beside the board no longer shows it as still to place.
- **Tests (9):** the home card and page; moving first and undo; moving second; the coin toss; a mill, putting the stone back, the take and the win in pass and play; the computer's capture told; a whole game against Easy recorded by seat; every ending's line; the rules card and the profile.
- Pictures: `docs/game11/morris_app_*.png`.

### Computer built (2026-12-04)

- **How it searches** (`games/morris/ai/morris_opponent.gd`): built like the other games' computers. It looks ahead move by move with alpha-beta pruning and remembers positions it has already scored. It plays whole moves (place or move, plus the stone taken) using the same move numbers as the rules, on its own board, and the tests check that it finds exactly the rules' moves.
- **Looking further after mills:** when the look-ahead stops, it keeps going while the side to move can make a mill, so it never misjudges a mill about to be made. Without this, Hard (about six moves deep) was no better than Medium: Hard won 4 and Medium 5, with 3 draws.
- **Scoring:**
  - stones left: 100 each;
  - mills standing: 25;
  - lines with two of a player's stones and the third point open: 18;
  - moves along the lines once placing is over: 4 each;
  - a stone that can't move: minus 8.
  - Matched three-move searches showed that moves along the lines matter (without them it lost 5–16); the other weights made no clear difference.
- **Two touches for people:**
  - A stone taken now counts 20 more than the same stone later, since the opponent would get a move to protect it, and people expect the computer to take.
  - The computer sees the game's earlier positions: a move that would repeat one for the third time counts as a draw, and when ahead it avoids repeating at all, so it presses on instead of shuffling into a draw. Repeat draws had been common in testing.
- **Levels:**
  - Easy looks one move ahead and slips often;
  - Medium looks three ahead and slips now and then;
  - Hard looks as far as it can in 1.2 seconds (five to six moves) and doesn't slip.
- **Ladder** (`tools/morris_ladder.gd`):
  - Easy beat a player that takes whenever it can 20–0.
  - Medium beat Easy 20–0.
  - Hard beat Medium 10–1 with 1 draw.
  - Medium sometimes boxes the opponent in before taking a stone it could take now, since taking leaves them three stones that fly; Hard takes at once.
- **Tests (7):**
  - its moves match the rules' in 300 positions, including flying;
  - every move is taken back exactly;
  - Hard takes a stone when it can make a mill;
  - Medium and Hard block a mill while placing;
  - every level finishes a won game;
  - Hard traps a player with one way out;
  - every level answers legally and in time, and with no move it answers none.

### Board built (2026-12-03)

- **The look** (`games/morris/board/morris_board_view.gd`): a square wooden board lying in the meadow, the same frame as Checkers, with a pale maple surface.
  - The three squares and the lines joining them are inlaid in dark wood, with a small hollow at each point.
  - The pieces are smooth river stones, light for the player who moves first and dark for the other.
- **Stones still to place** lie in a row beside each player's side of the board, yours at the bottom. Each one comes over from the row when placed, so you can always see how many are left.
- **Playing:**
  - While placing, tap an empty point.
  - Once all are placed, tap one of your stones, then where it goes. Movable stones glow, then their targets do; with three left, every empty point does.
  - Tap the picked stone to put it back, or tap another of yours to pick that one instead.
- **A mill:** the line glows warm gold and the stones you may take are ringed red; tap one to take it. A stone in a mill isn't ringed unless all theirs are in mills. Tapping your new stone takes the move back, since nothing is played until you choose what to take. The mill and its capture still go to the server or the computer as one move.
- **Animation:**
  - A placed stone arcs over from the row, a moved one slides along its line, and a flying one lifts and flies.
  - When a mill forms it glows for a moment, then the taken stone lifts away.
  - The last move is marked: a faint dot where it came from and a gold ring where it went.
  - Tapping during a move skips to its end, and a skipped move still reports its mill and capture.
- **Also:** `MorrisPreview` for the home card and game page; a picture tool (`tools/shot_morris.tscn`); pictures in `docs/game11` (the start, placing, choosing what to take, a mill taking a stone, a stone picked up, flying).
- **Tests (10):**
  - the points, the square shape and both rows;
  - placing by tap;
  - a mill waiting for its take, refusing a stone in a mill, then taking;
  - putting a placed stone back;
  - picking, putting back, switching and moving;
  - flying anywhere;
  - a move from elsewhere, and a skip reporting its mill and capture;
  - a lesson's limited moves;
  - the end;
  - the preview.

### Rules built (2026-12-03)

- **Its own file** (`games/morris/morris_rules.gd`): the 24 points numbered in reading order on a 7 × 7 grid, the 16 mills, and the 32 lines worked out from them.
- **A whole turn is one move:** where the piece comes from (or "none" when placing), where it goes, and the piece it takes (or none), packed into one number. A move that makes a mill is listed once for each piece it may take. Mill and capture can't come apart, and online a turn is one message.
- **What may be taken:** a piece in a mill is safe unless all the opponent's pieces are in mills. Two mills made at once still take one piece (D107). Moving a piece out of a mill and back makes a mill again. A piece that slides along the line it would complete makes no mill.
- **Flying (D106):** only once all nine are placed and three are left.
- **The end:** a player down to two pieces (on the board and in hand) loses, and so does one who can't move. A player still placing can't be blocked. The same position for the third time is a draw, and so are 50 moves each without a piece taken. Taking a piece clears both counts, since nothing from before can come back.
- **Saving:** the positions seen travel with the game as text, so a saved or online game still spots a repeat.
- **How games go:** random play lasts about 77 moves, and players who always take when they can about 41. Almost all of these games end with a player down to two pieces.
- **Tests (20):**
  - the start, the board's lines and mills, and the move numbers;
  - a mill by placing, the mill protection, two mills taking one, and moving along lines;
  - no moving while still placing, mills by moving and by moving back, and a slide along the line making no mill;
  - flying at three but not with pieces in hand;
  - losing on two pieces, losing when blocked, and never blocked while placing;
  - both draws, and a capture clearing their counts;
  - saving with the history, and 120 random games that all end with a reason.

### Plan (BUILD_PLAN.md, Game 11)

- **Rules** in their own file, with tests (and the edge cases: a mill made by placing, pieces in mills safe unless all are, two mills at once, flying, no move, the draws).
- **Board:** the three squares drawn the way the tiger games draw points and lines; pieces placed, moved, flown and taken; a mill lights up; pictures.
- **Computer:** a search with Easy, Medium and Hard; ladder.
- **In the app**, **online**, **lessons**, **puzzles**, as for the other two-player games.

## 39. Game 12: Dots and Boxes

Decided 2026-12-10. Dots and Boxes is the last of the "popular" column on the launch list, played on paper in schools everywhere. Its rules take a minute to learn, but it has real depth: near the end the board breaks into chains of boxes, and the player who controls who must open them wins. A strong computer for it is well understood (count the long chains; give away the last two boxes of a chain to keep control), and that same idea makes good lessons and puzzles. It needs a new board, dots joined by lines, but reuses the shell, the two-player screens, the computer's thread, the online rooms and the puzzle and lesson screens. Fourteen of the 17 launch games will then be built.

### The rules (the common form)

- **Board:** a grid of dots. Two sizes (D110): **3×3 boxes** (16 dots, 24 lines) for a quick game, and **5×5 boxes** (36 dots, 60 lines), the classic game. Both have an odd number of boxes, so there are no draws.
- **A move:** draw one line between two dots next to each other, across or down, where no line is yet.
- **Boxes:** a line that closes the fourth side of a box claims it, marked in your colour. A line can close two boxes at once.
- **Go again:** after claiming a box you must draw another line. Your turn ends with a line that claims nothing. Claiming boxes is never forced: you may draw elsewhere.
- **The end:** when every line is drawn. The player with more boxes wins.

### Decisions

| # | Decision | Date |
|---|---|---|
| D109 | **Game 12 is Dots and Boxes**, its own card, the last popular game | 2026-12-10 |
| D110 | **Two sizes, 3×3 and 5×5 boxes**, chosen on the game page as Checkers' rule sets are, each with its own records, computer levels and online rooms | 2026-12-10 |
| D111 | **Tap the gap to draw a line:** a tap anywhere near the gap between two dots draws it (the nearest undrawn line wins); with a mouse, the line under the pointer shows faintly first | 2026-12-10 |
| D112 | **The common rules above**: one line a move, a box goes to whoever closes it, closing a box means going again, most boxes wins | 2026-12-10 |

**Settled in the plan, open to change:**

- one line is one move, so a turn can be several moves; the computer, online play and the history all work line by line, and the turn stays with you while you close boxes;
- who moves first chosen as in the other two-player games (you pick, a coin toss, or it alternates);
- the look: squared paper on a wooden board in the meadow, dots as brass pins, each player's lines and boxes in their colour (light and dark, as the other games), a box closed with a small stamp;
- Easy, Medium and Hard, checked by a ladder:
  - Easy takes any box it can and otherwise draws at random, so it often gives boxes away;
  - Medium never draws a box's third side while a safe line is left, and takes every box offered;
  - Hard plays for the chains: it counts long chains to know whether it wants to open them or not, gives away the last two boxes of a chain when that keeps control, and searches to the end once few lines are left;
- online on the shared rooms, the two sizes as two room kinds;
- lessons (draw a line; close a box and go again; never draw the third side; chains; giving two boxes away to keep control);
- puzzles, each with exactly one best line proven by searching to the end of the game: take the most boxes from here (often by giving two away).

### Rules built (2026-12-10)

- **`games/dots/dots_rules.gd`** (class `DotsRules`), pure data like the other rules files.
- **Any board size from 1 to 9 boxes a side:** the app uses 3 and 5 (D110), the others are for tests and puzzles.
- **A move is the number of the line drawn.** Lines across come first, row by row, then lines down. Each line knows its one or two boxes, and each box its four lines, worked out once per size.
- **Each line remembers who drew it** and each box who closed it, so the board can colour them.
- **Playing a line** returns the boxes it closed. The player goes again when it closes any; otherwise the turn passes. A box goes to whoever draws its fourth side, whoever drew the others.
- **The game ends** when the last line is drawn; more boxes wins. An even board (only in tests) can be drawn.
- **Helpers for the computer and the hints:** `closes` (boxes a line would close) and `gives` (boxes a line would leave on three sides for the other player).
- **Saving** keeps the size, lines and boxes as text, the score, whose turn and the last line.
- **Tests (11, `tests/test_dots_rules.gd`):**
  - both sizes start empty, player 0 to move;
  - the numbering matches the picture in the file, every line joins two dots next to each other, only the edge lines have one box;
  - a line that closes nothing passes the turn, and can't be drawn twice;
  - closing a box claims it and you go again, even when the other player drew its first three sides;
  - one line closing two boxes;
  - `closes` and `gives`;
  - the end, the winner, and a draw on an even board;
  - saving and loading;
  - 80 random games on both sizes: each ends after every line, every box claimed, the last line always closing a box, never a draw.

### Board built (2026-12-10)

- **`games/dots/board/dots_board_view.gd`**, with `dots_preview.gd` for the home card and game page.
- **The look:** a sheet of squared paper on a wooden board in the meadow, a brass pin at every dot.
- **Red and blue ink, not light and dark:** light lines don't show on paper, so the players draw like two pens, red for the first player and blue for the second. A closed box is washed in its owner's ink and stamped: a round stamp for red, a diamond for blue, so the two differ by shape as well as colour.
- **Tap the gap (D111):** a tap means the nearest undrawn line within about half a box, so a tap anywhere inside a box draws its nearest open side. A tap right on a drawn line flashes it red and does nothing. With a mouse, the line under the pointer shows in pencil dashes first.
- **Moving pictures:** a line draws itself from dot to dot, then a box it closes fills in and its stamp lands. The last line drawn keeps a soft gold glow. A tap during a move skips to its end, which still reports the box.
- **For lessons and puzzles:** only some lines allowed, lines to draw glowing orange with dashes, boxes ringed in orange.
- **Both sizes** fill the same board, so the 3×3 board's boxes are larger.
- **Pictures** (`tools/shot_dots.tscn`): `docs/game12/dots_*.png`.
- **Tests (10, `tests/test_dots_board.gd`):**
  - the dots sit square inside the board on both sizes, big enough to tap;
  - which line a tap means, inside a box, on a drawn line and off the board;
  - a line passes the turn, sends the move and the position before it (for undo);
  - closing a box fills it after the line and you go again;
  - a drawn line says no;
  - a tap while it's not your turn does nothing;
  - a move from elsewhere plays out, and a skipped one still reports its box;
  - a lesson allows only its lines;
  - the pencil line under the pointer;
  - the last line ends the game.

### Computer built (2026-12-10)

- **`games/dots/ai/dots_opponent.gd`** (class `DotsOpponent`). It keeps its own copy of the board as one number, a bit for each line drawn, and only reads the game's state, so it can think on its own thread.
- **Easy** takes any box it can; otherwise it draws a safe line half the time and any line the rest, so it often gives boxes away.
- **Medium** takes every box it can, draws only safe lines while there are any, then gives away as few boxes as it can. It never gives anything back.
- **Hard** plays for the chains:
  - with 22 lines or fewer left, it searches every line to the end of the game. Only two moves are tried when boxes are on offer: take one, or at the last two of a chain (or the last four of a ring) give them back. Barker and Korf showed nothing else needs trying. With no safe lines left, only a few lines per chain are tried;
  - before that, offered a chain, it takes all but the last two and gives those back (a ring: all but four) when that makes the other player open the next chain to its profit;
  - with 16 safe lines or fewer left, it tries them all to make the other player run out first;
  - forced to open a chain, it opens the cheapest, and splits a chain of two down the middle so it can't be given back;
  - plain chains and rings are valued from their sizes; positions where one box joins three or four chains are searched.
- **Thinking time:** Hard has 1.5 seconds a move (0.7 in the browser); most moves take far less.
- **Two mistakes found by the ladder and fixed:**
  - the search let a ring of four be opened as if the other player had to take all four; they can give all four back instead. It thought opening the ring was worth +9 when it was worth -9, and lost a game 6-19;
  - an opened ring's two ends were counted as two separate offers.
- **Ladder** (`tools/dots_ladder.gd`, 40 games a pairing, half moving first):

| Pairing | 3x3 | 5x5 |
|---|---|---|
| Easy vs random | 40-0 | 40-0 |
| Medium vs Easy | 31-9 | 37-3 |
| Hard vs Medium | 38-2 | 40-0 |
| Hard (0.7 s) vs Medium, 20 games | 19-1 | 20-0 |

- **Tests (9, `tests/test_dots_opponent.gd`):**
  - every level draws a legal line on both sizes, and none once the game is over;
  - every level takes a box on offer;
  - Medium never gives a box while a safe line is left;
  - Hard gives back the last two of a chain, and a ring of four, to keep control;
  - Hard takes the last chain whole;
  - Hard opens the cheapest chain and splits a chain of two;
  - chains and rings are worth what the theory says;
  - Hard beats Medium within its time.

### Puzzles built: Dots and Boxes is complete (2026-12-10)

- **One goal, proven to the end:** "Take at least K of the N boxes left, whatever they do." K is the most the best defence allows, found by searching every line to the end of the game, so every line you draw must keep it in reach.
- **30 puzzles a board, easiest first** (`games/dots/puzzles/dots_puzzle_data.gd`, made by `tools/make_dots_puzzles.gd` from varied computer games). Each one has exactly one right first line, and a line a careful beginner would draw is wrong: a box on offer, a safe line, or the line giving away fewest boxes. Four themes, spread evenly on each board:
  - **give back** (8 each): taking every box on offer would leave you to open the next chain;
  - **the safe line** (8): only one safe line keeps the count of safe lines in your favour;
  - **sacrifice** (7): giving boxes away while a safe line is still there;
  - **open** (7): with no safe lines left, which chain to open, and where.
- **Difficulty** comes from how many lines are open, one step up for the quieter themes (the safe line, a sacrifice). 3 × 3 puzzles have 6 to 17 open lines, 5 × 5 ones 10 to 26.
- **The search** (`games/dots/puzzles/dots_puzzles.gd`) is the Hard computer's full search with no time limit. One table serves a whole puzzle, so later positions come back fast. Proving all 60 answers takes under 4 seconds.
- **The screen** (`shell/screens/dots_puzzle_screen.gd`):
  - your first line is checked against the proven answer, later ones by the search (by then there may be several right lines);
  - closing a box means drawing again, for you and for the computer, which defends with the line leaving you the fewest right answers;
  - searches run on a thread (in the browser, at once, with the defence cut at 1.5 seconds);
  - a wrong line says how many boxes their best play would hold you to, and the puzzle resets as a new try; "Show answer" makes the right line glow;
  - when solved, a line explains the theme. Next puzzle stays on the same board.
- **Tests (6, `tests/test_dots_puzzles.gd`):**
  - each board has 30, easiest first, in at least three themes;
  - every puzzle has exactly one answer, the right target and theme, and a tempting wrong line;
  - on the smaller 3 × 3 puzzles a plain search of every line agrees with the answer and the target;
  - the page card opens the first unsolved puzzle of its board;
  - a wrong line costs a try and says what it leaves;
  - puzzles of each theme play out to the end against the toughest defence.
- Pictures: `docs/game12/dots_puzzle_three.png`, `dots_puzzle_solved.png`, `dots_puzzle_five.png`.

### Lessons built (2026-12-10)

- **Five lessons** (`games/dots/tutorial/dots_tutorial.gd`, run by `shell/screens/dots_tutorial_screen.gd`), all on 3 × 3 boxes, you playing red:
  1. **Draw a line:** the empty board; any line. "Players take turns drawing one line."
  2. **Close a box:** the middle box has three sides; draw the glowing fourth, then, going again, a line that gives nothing away.
  3. **Never the third side:** the boxes with two sides are ringed; only the two safe lines are accepted.
  4. **Take the whole chain:** blue has opened the bottom chain; take all three, one line each, and win 5 to 4.
  5. **Give two away:** blue has opened a chain of three, and a chain of four is still closed. Take the first box only, then draw the far side of the last, leaving two boxes for blue. Blue then has to open the four: 6 to 3. Taking all three would lose 4 to 5.
- **A turn of several lines:** each lesson lists what each of your lines may be (a given line, any safe line, or any line). The card's text changes for the next line, and the lesson is over when your turn passes or the game ends.
- **Positions as pictures:** each position is written as a 7 × 7 picture of the board ("-" and "|" blue's lines, "=" and ":" red's, "R" and "B" closed boxes), so it can be read and checked at a glance.
- **Both boards:** the lessons count for 3 × 3 and 5 × 5. They are offered once, the first time you press Play on either board, and finishing them marks both done. The last lesson leads into a game against Easy, moving first, on the board you came from. Learn to play is on the game page, and Try the tutorial on the rules card.
- **Tests (6, `tests/test_dots_tutorial.gd`):**
  - every lesson is a live 3 × 3 position with red to move, closed boxes have four sides, and the score matches them;
  - each lesson teaches its point: the box goes again, only safe lines are accepted, every chain line closes a box and wins, and with perfect play afterwards giving two away wins by 3 while taking all loses by 1;
  - the lessons play through by tapping and lead into a game;
  - a lesson refuses lines that don't teach it;
  - the first play offers the lessons once for both boards;
  - the rules card opens the lessons.
- Pictures: `docs/game12/dots_lesson_box.png`, `dots_lesson_third.png`, `dots_lesson_two.png`, `dots_lesson_two_then.png`, `dots_lesson_two_done.png`.

### Online built (2026-12-10)

- **Two room kinds** (`server/lobby.gd`): "dots3" and "dots5" are separate games in the shared rooms, so quick match never pairs a 3 × 3 player with a 5 × 5 one. The sides are "first" (red) and "second" (blue); a rematch swaps them.
- **Moves:** a move is a line's number, the same number the rules use. The server checks each one. Closing a box keeps the turn, so the same player can send several lines in a row. Each line gets a fresh 45 seconds, and a time-out draws a random line, as in the other games.
- **Ending:** the game ends when the last line is drawn, with reason "boxes"; the result gives the same line as offline ("You took 5 boxes to 4.").
- **On the phone:**
  - Play online is on the game page. The online screen names the board ("Dots and Boxes 3 × 3 online") and offers first, second or either. The waiting screen opens the Dots play screen, or a computer game on that board if no one turns up. Joining by code plays the board of the friend's room.
  - The other player's lines are queued and drawn one after another, so a run of boxes reads line by line; your taps wait until their turn is drawn.
  - Your own lines show at once; the board is checked against the server's once all your lines have come back, so a quick second line after a box doesn't flicker.
  - When your turn comes back it says what they took ("Ben closed 2 boxes."). Each panel shows the seconds left, and there's chat, resign, and a rematch on the result.
- **Tests (8, `tests/test_online_dots.gd`, port 9204):**
  - each size starts its own empty board with the chosen seats;
  - quick match never pairs 3 × 3 with 5 × 5;
  - lines out of turn, already drawn, or off the board are refused, and closing a box keeps the turn;
  - the last line ends the game with reason "boxes";
  - a time-out draws a legal line;
  - a room through the real screens: you move second, the friend's lines come over, you close a box and go again, both your lines are confirmed, resign, the record, and a rematch where you move first;
  - their lines in a row are drawn one by one, and what they took is told;
  - an online win gives the boxes each side took.

### In the app (2026-12-10)

- **Two games in the list, one card.** Each board keeps its own record, so the app holds "dots3" (3 × 3 boxes) and "dots5" (5 × 5), like the two Checkers rule sets. The home card comes after Nine Men's Morris and opens the board you played last.
- **The page** (`shell/screens/dots_game_page.gd`): the board's picture, a **Board** choice of 3 × 3 or 5 × 5 boxes (the picture and the description change with it), then the computer at Easy, Medium or Hard, or pass and play, and who moves first (First, Second, Coin toss). Lessons, puzzles and online play are hidden until they are built.
- **Playing** (`shell/screens/dots_play_screen.gd`):
  - each player's panel shows their boxes and a closed box in their ink: red moves first, blue second;
  - the hint follows the game: "Tap between two dots to draw a line"; "A box! Draw another line" after closing one; with hints on, a box with three sides and the point where every line gives boxes away are pointed out;
  - when your turn comes back it says what the computer took ("The computer closed 3 boxes.");
  - the computer thinks on its own thread and keeps drawing while it closes boxes, with a short beat between lines so each one reads;
  - Undo takes back your last line and the computer's reply; Restart starts again.
- **The result** (`shell/screens/dots_result_screen.gd`): who won and the boxes each side took ("You took 6 boxes to 3."), then play again first or second. A game against the computer is recorded under its board and by who moved first.
- **Profile:** a Dots and Boxes card with wins and losses for each board.
- **Tests (9, `tests/test_dots_app.gd`):**
  - the home card opens the page, and the page remembers the board;
  - moving first you are red, and Undo takes back your line and the reply;
  - moving second on 5 × 5 the computer starts;
  - closing a box counts it and you go again;
  - the computer's boxes are told when your turn comes back;
  - pass and play names the player to move;
  - a game against the computer ends with the result, recorded under its own board;
  - each ending has its line;
  - the rules card and the profile.
- Pictures: `docs/game12/dots_app_home.png`, `dots_app_page.png`, `dots_app_play.png`, `dots_app_box.png`, `dots_app_result.png`.

### Plan (G12.1 to G12.7)

- **Rules** in their own file, with tests (the edge cases: one line closing two boxes, going again, the last line, both sizes).
- **Board:** the dots, lines and boxes; tap the gap; a line drawn, a box closed, chains made clear at the end; pictures.
- **Computer:** Easy, Medium and Hard as above; ladder.
- **In the app**, **online**, **lessons**, **puzzles**, as for the other two-player games.

## 40. Game 13: Fanorona

Decided 2026-12-10. Fanorona is Madagascar's national game, the first of the three "unique" launch games still to build. It plays on the points-and-lines engine that Tiger & Goat and Nine Men's Morris already use. Its capture is unlike anything in the app: a piece takes a whole line of enemy pieces by moving towards it (approach) or away from it (withdrawal), and can keep capturing in a chain. Games open with big exchanges and end in a careful hunt. It needs a new board drawing and new rules, but reuses the shell, the two-player screens, the computer's thread, the online rooms and the lesson and puzzle screens. Fifteen of the 17 launch games will then be built.

### The rules (Fanoron-Tsivy, the full game)

- **Board:** 5 rows of 9 points joined by lines across, down and, from every other point, diagonally (the "strong" points have diagonals; the "weak" ones don't). On a phone the board stands upright: 9 rows of 5.
- **Pieces:** 22 each, filling every point but the centre. The two back rows on each side are one colour; the middle row alternates, with the centre empty.
- **A move (paika):** one step along a line to the next empty point.
- **Capturing:**
  - **approach:** step towards an enemy piece, so that it sits on the next point along the same line. It is taken, with every enemy piece directly behind it on that line, up to a gap or a friendly piece;
  - **withdrawal:** step directly away from an enemy piece next to you. It is taken, with the unbroken line of enemy pieces behind it;
  - one move can't do both: when both are possible, the player chooses one (D115).
- **Capturing is compulsory:** if any capture is possible, a capturing move must be played.
- **Chains:** after a capture the same piece may capture again, as often as it can, and may stop whenever it likes. In one turn it may not land on a point it has already been on, and may not move twice running in the same direction.
- **Winning:** take all the other side's pieces, or leave them with no move.
- **Draws:** with best play the game is a draw (Schadd and others, 2008). The sources give no fixed draw rule, so the app uses the one Nine Men's Morris uses: a draw on the third repeat of a position, or after 50 moves each with no capture.

### Decisions

| # | Decision | Date |
|---|---|---|
| D113 | **Game 13 is Fanorona**, its own card, on the points-and-lines engine | 2026-12-10 |
| D114 | **The full 5×9 board only** (Fanoron-Tsivy), standing upright on a phone; no smaller board | 2026-12-10 |
| D115 | **Tap the row to take:** when one move can capture by approach or by withdrawal, both rows glow and you tap the one you want; nothing is chosen for you | 2026-12-10 |
| D116 | **The rules above:** captures compulsory, chains optional with the two chain limits, win by taking every piece or leaving no move | 2026-12-10 |

**Settled in the plan, open to change:**

- light moves first (the sources say White), and who moves first is chosen as in the other two-player games (you pick, a coin toss, or it alternates);
- the draw rule above (third repeat, or 50 moves each without a capture);
- checked in G13.1 against the drawing first moves the 2008 paper reports (d3 to e3 and f2 to e3, both by approach): the strong points are those whose column and row add to an even number, corners and centre included, and the middle row runs dark, light, dark, light, empty, dark, light, dark, light from a to i, with light on rows 1 and 2;
- tapping: tap a piece, then where it goes; pieces that must capture glow; while a chain can go on, the piece stays picked with its next captures glowing, and a "Done" button (or tapping the piece) ends the turn;
- the look: a carved board in the meadow, lines cut into the wood, light and dark stones as in Morris;
- Easy, Medium and Hard, checked by a ladder: Easy takes the biggest capture in sight; Medium looks a move ahead so it doesn't leave big rows to be taken; Hard searches deeper with a sense of which pieces are safe;
- online on the shared rooms, a step at a time as in Dots and Boxes, the turn staying with you while your chain goes on;
- lessons (a step; approach; withdrawal; choosing which row; a chain and its limits; capturing is compulsory) and puzzles (take the most pieces this turn, win within a few moves), each proven.

### Plan (G13.1 to G13.7)

- **Rules** in their own file, with tests (approach and withdrawal along straight and diagonal lines, a row stopped by a gap, both captures possible, chains and their two limits, compulsory capture, the end and the draws).
- **Board:** the upright 5×9 board, pieces, tapping a move and a chain, choosing the row; pictures.
- **Computer:** Easy, Medium and Hard; ladder.
- **In the app**, **online**, **lessons**, **puzzles**, as for the other two-player games.

### Puzzles built: Fanorona is complete (2026-12-21)

- **100 puzzles, easiest first** (`games/fanorona/puzzles/fanorona_puzzle_data.gd`, made by `tools/make_fanorona_puzzles.gd`), from positions in varied computer games:
  - 25 gentle, 25 easy and 20 medium: **take the most stones you can this turn**. The goal says how many there are to take, from 2 to 14. The chains grow from two or three steps to as many as eight, with more turns to choose from; in the medium ones, starting with the biggest row is a trap;
  - 20 tricky: **win the game within two turns**, whatever they do;
  - 10 hard: win within three turns.
- **The answer is a whole turn**, chain and all. In a "take" puzzle exactly one turn takes that many. In a "win" puzzle every winning first turn ends in the same position. None can be won at once, or sooner than it says.
- **Judged when your turn is over,** not step by step, so you can try a chain out and see what it comes to: "Not quite: that takes 4. There are 7 to take."
- **The puzzle screen** (`shell/screens/fanorona_puzzle_screen.gd`), as for Morris, with a Done button for ending a chain:
  - the hint line counts the stones taken so far;
  - the computer answers with its toughest defence, a step at a time, worked out on its own thread (two and a half seconds at most);
  - "Show answer" rings the turn one step at a time, and the row to take when a step could take either;
  - the closing card takes the place of the buttons, so the tall board keeps its size.
- **The generator** runs several searches side by side, each with its own seed, and joins what they find (12 runs of under a minute gave 375 candidates). A first version could pass off a win in two as a win in three; the tests caught it.
- **Tests (10, `tests/test_fanorona_puzzles.gd`):** every answer proven; a plain search on the game rules agrees on all 70 "take" puzzles and the smaller wins; the screen's tries, rings, Done, defence and leaving in mid-search. Proving all 100 takes under three seconds.
- Pictures: `docs/game13/fanorona_puzzle*.png`.
- **Game 13 is complete:** rules, board, computer, the app, online, lessons and puzzles. Fifteen of the 17 launch games are built; Hnefatafl and Pachisi are left.

### Lessons (2026-12-21)

- **Six lessons** on the real board (`games/fanorona/tutorial/fanorona_tutorial.gd`), one more than Morris, since Fanorona has more to learn:
  1. **Take a step:** along any line, slanting ones too, with nothing to capture.
  2. **Capture by moving closer** (approach): two stones taken; the one beyond the gap stays.
  3. **Capture by moving away** (withdrawal), along a slanting line.
  4. **Choose the row:** one step, two rows; tap the one you want. Either will do.
  5. **Keep capturing:** a chain of three steps, two moving closer and one moving away, taking five stones. The card says what to do at each step.
  6. **You must capture:** other stones could step, but only the one glowing gold may.
- **Plain words:** the lessons say "moving closer" and "moving away"; the rules card keeps the names approach and withdrawal.
- **The board keeps its size** through a lesson: the space for the card that says what happened is kept free under it, because the tall board has no room to spare.
- Offered once, on the first Play, and from the page and the rules card, as in the other games. The last lesson leads into a first game against Easy, moving first.
- Pictures: `docs/game13/fanorona_lesson*.png`. **Tests:** 7 in `tests/test_fanorona_tutorial.gd`.

### Connection notices, every online game (2026-12-21)

- **While you are off line,** a strip over the title says "Connection lost" with the time left to come back (a minute), and the board takes no taps. When the line is back it says "You're back". One shared piece, `shell/online_link.gd`, on all the online play screens.
- **Noticing it.** A phone that loses its network is often not told, so the app asks the server for a sign of life every four seconds. Twelve seconds of silence counts as a lost connection. An attempt to connect gives up after eight seconds and tries again.
- **Away for over a minute:** the game is lost, with its own reason, "away" ("You lost connection and didn't come back."). The server keeps the result for an hour, so you see it, and it goes on your record, when you are back. The same if the other player gave up meanwhile: you see your win. In a 3- or 4-player race game a card says a computer took over.
- **If the server was restarted,** a card says the game is gone and counts for neither side.
- **Leaving with no connection** is told to the server on the next connection, so you aren't pulled back into a game you left.
- **Waiting screens:** a search carries on; a room for a friend is made again, and the screen points out the new code; a guest sits down again in a race room. With a result on screen, the rematch button says why it can't be used.
- Pictures in `docs/connection`. **Tests (15, `tests/test_online_reconnect.gd`, port 9206),** dropping the line in all 16 online games.

### Online built (2026-12-21)

- **Rooms:** "fanorona" in `server/lobby.gd`, with the sides "first" (light) and "second" (dark); a rematch swaps them.
- **Moves:** a move is one step, or STOP to end a chain. The server checks each one, a compulsory capture included. The turn stays with a side while its chain goes on, and each step gets a fresh 45 seconds.
- **Time running out:** at the start of a turn a random legal step is played, as in the other games. In the middle of a chain the turn simply ends where it stands, and the player is told so. Either counts as a time-out, and the second loses the game.
- **Ending:** with the rules' reason (no stones left, no move, a third repeat, 50 quiet moves each).
- **On the phone:** Chat, Resign and Done under the board; the seconds left on the panel; the other player's steps queued and played out one by one ("Ben is capturing…", then "Ben took 2 stones."). Your own steps show at once and are checked against the server's position when they have all come back.
- **Reconnecting, fixed for every game.** The phone never tried again after losing its connection, so a dropped player always lost after a minute. It now tries every three seconds, and all the play screens take the position the server sends when you are back, so a move missed while away shows. With no server to reach, the online screen now says so instead of staying on "Connecting…".
- Pictures: `docs/game13/fanorona_online_page.png`, `fanorona_online_chain.png`.
- **Tests:** 12 in `tests/test_online_fanorona.gd` (port 9205), with a whole game played to its end over the server; 4 in `tests/test_online_reconnect.gd` (port 9206), dropping the line in all 16 online games.

### In the app (2026-12-20)

- **Home card** after Nine Men's Morris, with the board lying flat and a game a few exchanges in; its own page, rules card and profile card.
- **The page** works as for Morris: against the computer (Easy, Medium, Hard) or pass and play, and who moves first: you, the computer or a coin toss. Online, lessons and puzzles appear as they are built.
- **The play screen** shows each side's stones left, and a hint line that follows the game: you must capture; this step can take either row; capture again or tap Done; nothing to capture; and what the other side took in its whole turn ("The computer took 5 stones").
- **Done** sits beside Restart and Undo. It lights up only while a chain can be stopped. Tapping the stone does the same.
- **The computer** chooses its whole turn at once and plays it a step at a time, with a short beat before each.
- **Undo** goes back one step of yours, with everything after it, so you can change your mind in the middle of a chain.
- **The result** says why it ended (no stones left, no move, a third repeat, 50 moves each with nothing taken). Records are kept by seat.
- Pictures in `docs/game13` (fanorona_app_*). **Tests (13, `tests/test_fanorona_app.gd`).**

### Computer built (2026-12-16)

- **`games/fanorona/ai/fanorona_opponent.gd`** (class `FanoronaOpponent`), built like the Morris one: look-ahead with alpha-beta pruning, a position table, deeper each round until its time is up.
- **It thinks in whole turns.** Its own turn finder lists every way a turn can go: a plain step, or a capture and any chain after it, with each place the chain could stop. `choose_turn` gives the chosen turn as the steps to play one by one (ending with STOP when it cuts a chain short), so the play screen can show each step. It works from the start of a turn or from the middle of a chain.
- **At the end of its look-ahead** it doesn't stop while the side to move must capture: it follows the three biggest captures for up to two more turns.
- **Scoring:** 100 a stone, 3 for each stone on a strong point (eight lines instead of four), and, once 14 or fewer stones are left, the side ahead closing in on the other so a won ending doesn't stall. When ahead it marks down going back to a position already seen.
- **Levels:** Easy looks at its own turn and the forced captures after it, and 30% of the time takes one of its six best instead of the best; Medium looks two turns ahead (0.7 s at most) and slips 10% of the time; Hard looks as deep as 1.2 seconds allow (5.4 turns on average in the ladder).
- **A bug found by the tests:** a chain can end on a point where it took a stone earlier in the same turn; the search first put the stone down and then cleared the taken points, wiping it. Taken stones now go first. The first ladder ran with the bug (Hard only 15–4 against Medium).
- **Ladder** (`tools/fanorona_ladder.gd`, 20 games a pairing, half moving first): Easy 20–0 against random play and 18–2 against greedy (takes the most it can); Medium 19–1 against Easy; Hard 20–0 against Medium. Every game ended by taking all the stones.
- **Tests (7, `tests/test_fanorona_opponent.gd`):** the turn finder agrees with every way the rules allow (from 160 positions, some mid-chain); turns are taken back exactly; every level finishes a won game; the bigger capture when both cost the same; keeping away from a capture that gives three back; choosing in the middle of a chain; every level answers with a whole legal turn in time.

### Board built (2026-12-11)

- **`games/fanorona/board/fanorona_board_view.gd`** and a preview (`FanoronaPreview`) for the home card and the game page.
- **The look:** a carved board in a redder, darker wood than Morris, its lines cut into a light surface with a hollow at each point, and the same river stones (light and dark) as Morris. Pictures in `docs/game13`.
- **Upright or flat:** the board stands upright (9 rows of 5) when the space is taller than wide, as on a phone, and lies flat (5 rows of 9) when it is wider, as on a computer. Each side starts along a long edge, so upright your stones are on the left and theirs on the right; flat, yours are along the bottom. (Standing it upright, D114, puts the two sides left and right; there is no way to turn the real start so that they face top and bottom.)
- **Playing:** tap a stone, then the point it steps to. With hints on, the stones that can move are ringed, in gold when a capture is compulsory (only those that can capture). A picked stone shows its points as white dots and faintly rings the stones each step would take. Tapping it again puts it back; tapping another of yours picks that one.
- **Either way (D115):** the stone waits on its new point and both rows glow red; tap a stone in the row to take. Tapping the waiting stone puts it back.
- **Chains:** after a capture that can go on, the stone stays picked with its next steps showing. Tap one to go on, or tap the stone (or the play screen's Done button, which calls `stop()`) to end the turn. A gold trail joins the points the stone has been on this turn, which it may not land on again; the trail stays after the turn until the other side moves.
- **Moving:** a step slides along its line, and the stones taken lift away one after another, nearest first. Tapping while a move plays skips to its end, which still reports the capture for the sound.
- **Tests (11, `tests/test_fanorona_board.gd`):** upright and flat, and turned for the other side; only capturing stones may move and a step takes its row; choosing the row, and putting the stone back; picking another stone; a chain going on (not the same way twice) and its trail; ending a chain by tapping the stone or with Done; moves from elsewhere and skipping; a lesson limiting the moves; the end of the game; the preview.

### Rules built (2026-12-10)

- **`games/fanorona/fanorona_rules.gd`** (class `FanoronaRules`), pure data like the other rules files.
- **Points** are numbered row by row from a1, light's side at the bottom. A table built once gives the next point in each of eight directions along a line, with diagonals only from strong points.
- **A move is one step:** where it starts, the direction, and whether it is plain, an approach or a withdrawal, packed into one number. A step that can capture either way is two different moves, so the choice (D115) is the player's. A chain is several moves in one turn, as in Dots and Boxes, and a STOP move ends it early.
- **The checks:** a capture takes the unbroken row of enemy pieces, up to a gap or a friendly piece; if any capture is possible, plain steps aren't allowed; in a chain only that piece moves, never onto a point it has been on this turn (its start included), and never the same way twice running. A chain ends by itself when nothing more can be captured.
- **The end:** no pieces left or no move on your turn loses; the same position at the start of a turn for the third time, or 100 turns (50 each) with nothing captured, is a draw.
- **Saving** keeps the board, whose turn, and a chain in progress (its piece, the points it has been on and its last direction).
- **Tests (13, `tests/test_fanorona_rules.gd`):** the lines and diagonals; the start; the five opening moves, all into the centre, one of them either way; approach and withdrawal on straight and diagonal lines, stopped by a gap; compulsory capture; a chain going on, its two limits, and STOP; winning by pieces and by blocking; both draws; saving mid-chain; 40 random games that all end.

---

## 41. Game 14: Hnefatafl

Decided 2026-12-21. Hnefatafl ("king's table", often called Viking chess) is the board game of the Viking age, played across the North before chess arrived. It is the first game in the app with uneven armies on a square grid: a king and his few defenders in the middle try to break out, while twice as many attackers around them try to close in. Tiger & Goat players will know the feeling. Sixteen of the 17 launch games will then be built, with Pachisi the last.

The old rules were never fully written down, so every modern version is a reconstruction. We use two that were tested in tournaments. Sources: the Copenhagen rules and balance figures (aagenielsen.dk/copenhagen_rules.php, copenhagen_summary.php) and the World Tafl Federation's Brandubh sheet (linked from aagenielsen.dk/historical_hnefatafl_rules.php), read on 2026-12-21, start positions and diagrams included. The app explains the rules in its own words.

### Rules both boards share

- **Sides:** the king's side is light, with the king in the centre; the attackers are dark, twice as many as the defenders. **The attackers move first.**
- **Moving:** every piece, the king too, slides any number of empty squares along a row or column, like a rook. No jumping.
- **Special squares:** the four corners and the throne (the centre). Only the king may stop on them. Any piece may slide across the empty throne.
- **Capturing a piece:** sandwich it between two of yours, in a row or a column, not diagonally. One move can take several. Moving in between two enemy pieces is safe. The king helps to capture.
- **Hostile squares:** a corner counts as an enemy piece for both sides. So does the throne, except that it doesn't count against a defender while the king is on it. The board's edge never counts.
- **The king's side wins** when the king reaches a corner.
- **The attackers win** by capturing the king, or by closing an unbroken ring around him and every defender left (the edge can't be part of the ring).
- **No move:** a player who can't move loses.

### Where the boards differ

| | 11 × 11 (Copenhagen) | 7 × 7 (Brandubh) |
|---|---|---|
| Pieces | King and 12 defenders in a diamond; 24 attackers, six on each side | King and 4 defenders; 8 attackers, all in a cross |
| Capturing the king | Attackers on all four sides; on three sides when the fourth is the throne. Never on the edge | Like any other piece, between two attackers or an attacker and a corner; on the throne, all four sides. The empty throne never counts against him |
| Row on the edge (shieldwall) | Two or more pieces side by side on the edge are taken together when each has an enemy in front and both ends are closed (a corner can be one end). The move must close an end. The king isn't taken | Not used |
| Fort on the edge (exit fort) | The king's side also wins when the king is on the edge, can still move, and nothing the attackers do could break in | Not used |
| Measured balance | 130 king's-side wins per 100 attackers' wins | A lead for the king's side too: 136 per 100 on one page, +1.75 on another (the best of six set-ups tried) |

### Decisions

| # | Decision | Date |
|---|---|---|
| D117 | **Game 14 is Hnefatafl**, titled by its real name, with "Viking chess" in the line under it | 2026-12-21 |
| D118 | **Two boards on one card: 11 × 11 and 7 × 7**, chosen with a chip as in Dots and Boxes, each with its own record | 2026-12-21 |
| D119 | **11 × 11 uses the Copenhagen rules**, with the shieldwall, the exit fort and the ring | 2026-12-21 |

**Settled in the plan, open to change:**

- **7 × 7 follows the federation's sheet.** The site's general page says a king beside the throne needs three attackers on 7 × 7 as well; the sheet, and the tournaments that measured the balance, use two;
- **repeating:** the third time a position comes up, the king's side loses, on both boards. The sources say so for Copenhagen, and "almost always" for Brandubh. The app warns before the move that would do it;
- **draws:** the sources call a game that can't be ended a draw, without saying when. The app uses 50 moves each with nothing captured, as in Morris and Fanorona;
- **the exit fort is judged strictly:** the app ends the game only when no attacker could ever get in or take any piece of the fort. When in doubt, play goes on, and the king can still walk to a corner;
- **choosing a side:** Attackers, King's side or Coin toss, as with the tigers and goats; records are kept by side; an online rematch swaps sides, since the sides aren't equal;
- **which board first:** the page opens on 7 × 7 for someone new, and afterwards on the board last played;
- **tapping:** tap a piece, then the square it goes to; its squares show as dots. Squares on the 11 × 11 board are a little smaller than on 10 × 10 checkers, so a tap near a dot counts;
- **the look:** a carved wooden board with knotwork on the corners and the throne; pale and dark pieces with a crowned king, easy to tell apart without colour;
- **the computer:** Easy, Medium and Hard for both sides and both boards, each checked by its own ladder. 11 × 11 has over a hundred moves a turn, so Hard there will look less far ahead. It is the biggest risk in this game, so it is measured early;
- **lessons on 7 × 7 and 11 × 11:** moving, capturing, the special squares, the king's escape, capturing the king; then the row on the edge and the fort, on 11 × 11 only;
- **puzzles**, each proven: escape within a few moves, and capture the king within a few moves.

### Plan (G14.1 to G14.7)

- **G14.1 Rules** in one file for both boards, with tests: moves and special squares, sandwiches, both ways of capturing the king, shieldwall, ring, exit fort (the diagrams in the sources as test positions), repeating, no move, draws.
- **G14.2 Board:** both sizes, pieces, tapping, captures, the king's end; pictures.
- **G14.3 Computer:** three levels, both sides, both boards; ladder and time per move.
- **G14.4 In the app**, **G14.5 online**, **G14.6 lessons**, **G14.7 puzzles**, as for the other two-player games.

### G14.1 Rules (built 2026-12-21)

`game/games/hnefatafl/hnefatafl_rules.gd` holds the rules for both boards; a game knows its size and follows that board's rules.

- **How a ring is judged:** starting from every edge square without an attacker, the app walks in all four directions through anything that isn't an attacker. If it meets no one from the king's side, the ring is closed. So a ring can be joined at its corners, since nothing moves diagonally, and the king's side is never ringed while any of them stands on the edge or can still be reached from it.
- **How a fort is judged:** the king is on the edge with a square to move to, and the defenders round his squares can never be taken, even if attackers could appear on any square outside. A defender counts as cover for another only while it is safe itself.
- **A corner inside a fort is still hostile.** The first version missed this: a defender beside the corner can be taken against it, even with the corner square walled in. The random attack below found it.
- **Repeating:** a check warns the king's side before a move that repeats a position for the third time, or that lets the attackers do it with their next move.
- **Tests (24, `tests/test_hnefatafl_rules.gd`):** both starts; sliding and the special squares; sandwiches; corners and throne; the king taken on each board; the shieldwall, ring and fort diagrams from the sources; what isn't a fort; 40 forts attacked at random; no move; repeating and its warning; draws; saving; 80 random games that all end.
- **Wider checks, run once:** a second, separately written version of the capture rules agreed on 136,000 random moves and on 52,000 more built around rows on the edge (482 rows taken). 20,000 accepted forts were attacked at random and none fell.
- **Random play is no guide to balance:** on 11 × 11, 14 of 20 random games ran out in the 50-move draw. Real balance is measured with the computer in G14.3.

### G14.2 Board (built 2026-12-22)

`game/games/hnefatafl/board/hnefatafl_board_view.gd`, with `hnefatafl_preview.gd` for the home card and game page.

- **The look:** a carved wooden board in the meadow, the squares cut into a honey-coloured surface. The corners and the throne are a shade darker, with knotwork carved in them (four loops woven through a ring, and a second ring on the throne).
- **The pieces:** the attackers are dark stones, the king's side pale ones. The king is a larger pale piece with a gold crown, so he stands out by size and shape as well as colour.
- **The board never turns round:** it looks the same from both sides, with the attackers all round the edge.
- **Playing:** tap a piece, then its square. Pieces that can move glow when hints are on, and a picked piece shows dots where it can stop (a corner or the throne only for the king). Tap it again to put it back, or another of yours to swap. The last move's two squares are tinted and the piece ringed.
- **A tap near a dot counts:** a tap within three quarters of a square of a dot is taken as that dot, unless it lands on one of your own pieces. On the 11 × 11 board, a phone 540 points wide gives squares of about 44 points.
- **Moves play out:** the piece slides, then the pieces it took lift away. A tap skips to the end, and the capture is still told for its sound.
- **The end is marked by how it came:** a gold ring on the king in his corner or fort, with the fort's inside tinted gold; a red ring on a taken king and the attackers round him; a red ring on a ringed-in king.
- **Tests (11, `tests/test_hnefatafl_board.gd`):** both sizes fit and map taps back; picking and the squares shown; the king's special squares; a tap near a dot; refusals; a real tap event; captures lifting away; skipping; each ending marked; lessons limiting moves; the preview.
- Pictures: `docs/game14/hnefatafl_*.png` (both starts, a picked piece, a double capture mid-way, the king escaped, taken, in a fort and ringed in), from `tools/shot_hnefatafl.tscn`.

### G14.3 Computer (built 2026-12-22)

`game/games/hnefatafl/ai/hnefatafl_opponent.gd` plays either side on either board, built like the other games' computers: a look-ahead search with a position table, and levels that differ in how far they look, how long they think and how often they slip.

- **Its own fast board,** with the same moves and captures as the rules (sandwiches, corners and throne, the shieldwall, the king taken by each board's rule), each move undone exactly. A test checks it against the rules on over 3,000 moves on both boards.
- **What the search knows:** a game ends when the king reaches a corner, is taken, or a side can't move. A king's side to move with a clear line to a corner has won. One that can slide to an edge square with two corners open (a fork) has nearly won, since only one can be shut.
- **Checked with the rules at the first move:** every move that ends the game at once (a ring, a fort, a blocked side, a repeat) is seen. The king's side also never lets the attackers repeat a position a third time; a quick comparison with the positions already seen twice does this within the time.
- **Scoring:** pieces left (a defender is worth almost two attackers), the king's open and two-move ways to the corners, how freely he moves, how close he is to a corner, attackers beside him, and attackers on the squares that close off the corners.
- **Levels:** Easy looks one move ahead and slips three times in ten; Medium looks two ahead and slips one time in ten; Hard looks as far as it can in 1.5 seconds (4 moves on 7 × 7, 3 on 11 × 11) and never slips. A slip never picks a move already seen to lose.

**Ladder** (`tools/hnefatafl_ladder.gd`, each pairing playing both sides; Hard's time capped at 0.4 to 0.7 seconds to keep the runs short):

| Board | Easy vs random | Medium vs Easy | Hard vs Medium | Hard vs Hard |
|---|---|---|---|---|
| 7 × 7 | 12 of 12 | 12 of 12 | 9 of 12 | King's side 13 of 20 |
| 11 × 11 | 6 of 6 | 5 of 6 | 2 of 4 (1 draw, 1 loss) | King's side 7 of 8 (1 draw) |

- **7 × 7 is in good shape:** each level beats the one below, and Hard against Hard gives the king's side 65%, close to the 58% the tournaments measured.
- **11 × 11 has a weak point: the computer's attackers.** The king's side plays well at this depth, but the attackers have no long-term plan. They let a wing thin out or wander, and once a whole edge is empty the king forks two corners. Hard's attackers never beat Hard's king's side, and Medium's king's side once escaped them. Against a person: the computer is a fair king's side on 11 × 11, but a strong player taking the king's side will find its attackers easy. Two scoring changes (guarding the corners harder, hemming the king in) made no difference, so this needs a different approach rather than tuning.
- **Many 11 × 11 games between computers end in the 50-move draw** (no capture for 50 moves each), especially at shallow depth. Copenhagen itself has no such rule; whether to keep ours is worth deciding once people play.
- **Tests (6, `tests/test_hnefatafl_opponent.gd`):** its moves and captures agree with the rules and are undone exactly; it takes a win (escape, taking the king, a ring); the attackers block an open line; the king finds a fork; the king's side avoids a third repeat; every level answers legally and in time on both boards, for both sides, and with a browser's time cap.

### G14.4 In the app (built 2026-12-22)

Hnefatafl is now on the home screen, after Dots and Boxes, with the 11 × 11 board as its picture and "Viking chess: help the king escape" under the name.

- **The game page** (`shell/screens/hnefatafl_game_page.gd`) has the board chips 7 × 7 and 11 × 11 (D118). Someone new starts on 7 × 7; after that the page opens on the board last played. The text under the board changes with it: "known as Brandubh" for 7 × 7 and "with the Copenhagen rules" for 11 × 11.
- **Choosing a side:** against the computer you play as Attackers, King's side or Coin toss, as with the tigers and goats. In pass and play Player 1 attacks, since the attackers move first. Online, lessons and puzzles were added in G14.5 to G14.7.
- **The play screen** (`hnefatafl_play_screen.gd`) shows each side's panel with the pieces left (the king's side counts the king), the board, and a hint line. The hint says what each side is after, what the other side just took, and when the king has an open line to a corner: "The king has a clear way to a corner!" to his side, "Block his way!" to the attackers. The computer thinks on its own thread, as in the other games.
- **The repeat warning:** before a move by the king's side that could let a position come up a third time (which loses), the app asks "Repeat the position?", with "Choose again" as the main button. The piece stays picked up while it asks. The attackers are never asked, since the repeat doesn't cost them.
- **Undo** against the computer takes back your last move and its reply.
- **The result** says who won and why in one line, one for each ending: escaped, fort, king captured, ring, no move, third repeat, 50 moves with nothing captured. Against the computer you can play again on the same side or switch ("Play the king" or "Attack").
- **Records** are kept for each board, with wins and losses attacking and on the king's side. The profile has a Hnefatafl card with both boards and both sides.
- **Rules cards** are separate for each board: 11 × 11 has the shieldwall and the exit fort; 7 × 7 explains that the king is captured like any other piece except on his throne.
- **Tests (11, `tests/test_hnefatafl_app.gd`):** the card and page, the board remembered, the pictures being real games, both sides against the computer with undo, the coin toss, pass and play's hints, the repeat warning, the king escaping and the result, a full game recorded by side, every ending's line, and the rules cards and profile. Pictures: `docs/game14/hnefatafl_app_*.png`.

### G14.5 Online (built 2026-12-22)

Hnefatafl plays online on both boards, through the same server as the other games.

- **Each board is its own game on the server,** "hnefatafl7" and "hnefatafl11", so quick match never pairs a 7 × 7 player with an 11 × 11 one. The online page's title says which board.
- **Sides:** the server's "first" seat is the attackers, who always move first, and "second" the king's side. The online page names them: "Attackers" and "King's side" for finding a player, "I attack" and "I'm the king" for inviting a friend. A rematch swaps the sides, and the result card says so while it waits.
- **The server checks every move** with the same rules as the app, and ends the game with the rules' reason (escaped, fort, king, ring, blocked, repeat, quiet), or resign, timeout, left or away.
- **Running out of time:** as in the other games, the first time a move is played for you and you are warned, and the second time the game is lost. The move played for you never repeats a position a third time if any other move is possible, since that would lose for the king's side.
- **The repeat warning works online too:** the move is held on your phone and only sent once you choose "Move anyway".
- **On the phone:** the other player's moves slide across and their captures are told ("Ben took a piece."), with the time left on each turn, chat, resign, and the strip for a lost connection. Online results count in the board's record, but not in the wins and losses by side, which are kept against the computer only (as for the tigers and goats).
- **Tests:** 10 in `tests/test_online_hnefatafl.gd` (rooms on both boards, quick match, moves checked, the move played on a timeout, endings, a room through the screens with resign and rematch, a whole game over the server, the repeat warning, captures and timeouts told, a win on 11 × 11). The reconnect tests now cover both boards too.

### G14.6 Lessons (built 2026-12-22)

"Learn to play" on the game page, and "Try the tutorial" on the rules card, open lessons on the board chosen. Lesson data is in `games/hnefatafl/tutorial/hnefatafl_tutorial.gd`, and `shell/screens/hnefatafl_tutorial_screen.gd` runs it.

- **Five lessons on both boards:** sliding like a rook (from the starting position), capturing a defender, capturing against a corner (with the throne explained), the king's escape, and capturing the king. Each board's version follows its own rule: two attackers on 7 × 7, four sides on 11 × 11.
- **Two more on 11 × 11:** the shieldwall, where two defenders on the edge are taken at once, and the exit fort, where you close the last gap in the wall round the king.
- **Lessons for both sides:** some are played as the attackers and some as the king's side. The card shows a piece in the colour you play.
- **The escape lesson teaches the fork:** the king slides to an edge square with both corners open, the attackers block one (played for them after a moment, with "Now the attackers answer…"), and the king escapes through the other.
- **As in the other games,** each lesson accepts only the moves that teach it, and says what happened once the pieces settle. The last lesson leads into a first game against Easy on the king's side.
- **The lessons count for both boards,** so the first-play offer comes once, and finishing either board's lessons marks both done.
- **Tests (7, `tests/test_hnefatafl_tutorial.gd`):**
  - Every lesson is a live position for its side.
  - Each lesson's moves do what the lesson says: the capture, the corner, the escape through a true fork, the king taken, two taken by the shieldwall, and a fort that wasn't one before.
  - The lessons play through by tapping on both boards and lead into a game.
  - The other side's answer comes before the next step.
  - Moves that don't teach the lesson are refused.
  - The first-play offer comes once for both boards.
  - The rules card opens the lessons for its board.
- **Pictures:** `docs/game14/hnefatafl_lesson*.png`.

### G14.7 Puzzles (built 2026-12-22)

Each board has its own puzzle list on the game page, easiest first: **42 on 7 × 7** and **30 on 11 × 11**. You play the side to move: "Get the king out" for the king's side, "Capture the king" for the attackers, within one, two or three of your moves, whatever the other side does.

- **Every puzzle is proven:** exactly one first move wins, and nothing wins sooner. `games/hnefatafl/puzzles/hnefatafl_puzzles.gd` searches every reply, and counts every way the rules give a win: the corner, an exit fort or no move left for the attackers; the king taken, a ring or no move left for the king's side.
- **The kinds:**

  | | 7 × 7 | 11 × 11 |
  |---|---|---|
  | Get the king out in one (Gentle) | 6 | 8 |
  | Capture the king in one (Gentle) | 8 | 8 |
  | Get the king out within two (Easy) | 10 | 14 |
  | Capture the king within two (Medium) | 10 | — |
  | Get the king out within three (Tricky) | 8 | — |

- **Why 11 × 11 stops at two moves:** proving three moves there takes minutes, and a phone has to judge your second move and pick its reply in a second or two. Captures within two hardly ever come up on 11 × 11, where the king needs four attackers round him, and captures within three hardly ever come up on either board.
- **Where they come from:** `tools/make_hnefatafl_puzzles.gd` plays computer games with one side playing loosely, so the other gets chances, and tests each position. Positions where the king is pressed are rare in play, so for captures it also tries the same board with one or two attackers moved in close to the king. Puzzles where a piece already sits between two enemies are left out: that is legal (only a move captures), but it reads as a mistake.
- **Making the proofs quick:** the search plays moves on the computer opponent's fast board. To see whether the side to move wins at once, it only tries moves that could: for a ring, the square must cut the open ground in two (checked on its eight neighbours); for leaving the other side no move, the square must be near every piece of theirs that can still move. All the proofs together take about two seconds.
- **The puzzle screen** (`shell/screens/hnefatafl_puzzle_screen.gd`) works like the other games' puzzles. A wrong move is explained ("the king isn't out yet", "that doesn't take the king", or "they can hold out") and costs a try. The computer answers with the reply that leaves you the fewest winning moves. "Show answer" rings the piece and its square at each move.
- **Tests (13, `tests/test_hnefatafl_puzzles.gd`):**
  - Each board has its own list, easiest first, with both sides.
  - Every puzzle has exactly one right first move and no quicker win.
  - On the plain game rules: every one-move puzzle, and every two-move answer on 7 × 7 (two of those checked against every other first move too).
  - The quick search sees a ring closed away from the king, and an exit fort.
  - The page card opens the board's first unsolved puzzle, and each board keeps its own record.
  - A wrong move costs a try; a later move that lets them off is refused.
  - Show answer rings each right move.
  - Longer wins are played out against the toughest defence.
  - Leaving while the computer thinks is safe.
- **Pictures:** `docs/game14/hnefatafl_puzzle*.png`.

With this, Hnefatafl is complete: 16 of the 17 launch games are built, and Pachisi is the last.

---

## 42. Game 15: Pachisi

Decided 2026-12-22. Pachisi ("twenty-five", after its highest throw) is the cross-and-circle race game of India, played on an embroidered cloth with cowrie shells for dice. It is the ancestor of Ludo and of the trademarked games sold in the West, and the fifth game on the track-and-dice engine, after Ludo, Snakes and Ladders, Paramapadham and Dayakattam. What sets it apart is **partners**: four players in two teams, partners sitting opposite, a team winning only when both of them are home. It reuses the race-game rooms, seats, throw history, online screens and the Ludo and Dayakattam computers as a starting point. It is the last of the 17 launch games.

There is no single rulebook: sources agree on the board, the route and the shells, and differ on entering, captures and partners. Sources read on 2026-12-22: [Wikipedia: Pachisi](https://en.wikipedia.org/wiki/Pachisi) and [Board and Pieces: Pachisi](https://sites.google.com/site/boardandpieces/list-of-games/pachisi). The app explains the rules in its own words.

### The rules (as decided)

- **Board:** a cross of four arms around a large centre square, the **Charkoni**, where every piece starts and finishes. Each arm has three columns of eight squares.
- **Route (84 steps):** a piece comes out onto the first square of the middle column of its own arm, goes down it, then anticlockwise all the way round the outer columns of the four arms (68 squares), and back up its own middle column into the Charkoni. Reaching the Charkoni needs the exact throw.
- **Castles (12):** the square at the end of each middle column, and on every outer column the fourth square from its end. A piece on a castle can't be captured, and no piece may stop on a castle held by an opponent.
- **Shells (D122):** six cowries. Count the ones landing mouth up: none is 25, one is 10, two to six count as themselves. **A 6, 10 or 25 is a grace** and earns another throw. With fair shells, 3 comes up most often (31%), and 25 and 6 about 1 throw in 64 each.
- **Coming out (D123):** each player's first piece comes out with their first throw. After that, a grace can bring a piece out instead of moving one.
- **Moving:** one throw moves one piece. A throw can't be split.
- **Capturing:** landing on a square with rival pieces, off a castle, sends them all back to the Charkoni, and earns another throw. Your own pieces, and your partner's, may share a square.
- **Home:** the exact throw. No throw is 1, so a piece one step short goes home with any grace.
- **Partners (D121, D124):** in a Partners game, red and green play against yellow and black, partners sitting opposite. You move only your own pieces. A team wins when all eight of its pieces are home. A player whose pieces are all home stops throwing, and the partner plays on.
- **Alone (D121):** 2 to 4 players, each for themselves, as in Ludo; the others play on for the places.

### Decisions

| # | Decision | Date |
|---|---|---|
| D120 | **Game 15 is Pachisi**, its own home card, under its own name | 2026-12-22 |
| D121 | **Partners or Alone, chosen on the game page.** Partners: two teams of two opposite colours. With two people, each plays one team's two colours; empty seats are computers. Alone: 2 to 4 players, as in Ludo. Online, the two are matched apart | 2026-12-22 |
| D122 | **Six cowrie shells:** 25, 10, then 2 to 6 by the shells mouth up; a 6, 10 or 25 is a grace and earns another throw | 2026-12-22 |
| D123 | **First piece free, then graces:** each player's first piece comes out with their first throw; after that a grace brings a piece out | 2026-12-22 |
| D124 | **Own pieces only:** each throw moves one of your own pieces, never your partner's | 2026-12-22 |

**Settled in the plan, open to change** (tested by simulation in G15.1):

- **The first throw:** it counts the step out of the Charkoni, so the opening throw is never wasted;
- **a grace:** you choose either to move a piece by it or to bring a new piece out onto its first square; either way you throw again. No limit on throwing again;
- **passing:** both sources let a player decline to move, for example to wait on a castle for the exact throw home. The app offers **Pass** only when a move is possible but you'd rather not; a throw no piece can use passes by itself;
- **captures:** all rival pieces on the square are taken (Wikipedia's rule; the other source needs at least as many pieces to take a pile);
- **no blockades:** pieces of one side never stop others passing;
- **colours:** the traditional red and green against yellow and black, checked for clarity on the board in G15.2. Partners are also marked by their pads, so teams read without colour;
- **game length:** measured in G15.1 at about 17 minutes for Partners and 7 for two players alone, so there is no Quick option;
- **turns pass to the right,** anticlockwise, as the source says;
- **seats:** as in Ludo (You, Player, Computer, Empty). In Partners all four seats play, so an empty one is filled by a computer;
- **the look:** an embroidered cloth cross on the meadow, with cowrie shells tumbling onto the cloth and the throw shown beside them;
- **the computer:** Easy, Medium and Hard adapted from Ludo's and Dayakattam's, weighing the real shell odds. In Partners it plays for the team: it won't land where it leaves its partner's pieces open to no purpose, and it values capturing pieces that threaten its partner;
- **lessons:** the shells and graces, coming out, the route, castles, capturing, partners, and the exact throw home;
- **puzzles:** "which piece?", as in Ludo and Dayakattam, with goals such as capture, escape, capture safely, and in Partners, protecting your partner.

### Plan (G15.1 to G15.7)

- **G15.1 Rules** for both Partners and Alone, with tests: the route and castles, the shells and their odds, coming out, graces, captures, passing, teams and finishing; a simulation for game length and how often each throw helps.
- **G15.2 Board:** the cloth cross, pieces, pads that show teams, tumbling cowries, moves and captures; pictures.
- **G15.3 Computer:** three levels in both modes, team play in Partners; ladder for each mode.
- **G15.4 In the app:** home card, page with the Partners / Alone chip and seats, play screen, result (team or places), records and profile, rules card.
- **G15.5 Online** on the race-game rooms, both modes, matched apart; partners online.
- **G15.6 Lessons**, **G15.7 Puzzles**, as for the other race games.

### G15.1 Rules (built 2026-12-22)

The rules are in `games/pachisi/pachisi_rules.gd`, on Dayakattam's pattern: no shells inside, so the screen or the server throws and passes the value in (`shells_value(up)` turns the shells mouth up into a throw). Partners and Alone are one flag on the game.

- **The board** is a 19 by 19 grid: each arm three columns of eight, the Charkoni the 3 by 3 middle. Each colour's route is red's turned round the board. Red sits at the bottom, yellow on the left, green at the top, black on the right, so partners face each other.
- **The route** is 84 steps, the step out of the Charkoni included: 7 squares down your middle column, its end, the 68-square loop, the end again, 7 squares back up, home. From one arm to the next the loop cuts across the corner of the Charkoni. The two castle kinds check out against the sources: the ends of the middle columns are exactly 25 steps from the Charkoni going out and coming back.
- **Settled while building:**
  - **A grace takes a piece home from one step short.** No throw of six cowries is 1, so a piece on the last square could never finish. One source gives this rule: when a 1 is needed, any grace does. The first simulation found the problem: 99% of throws had no move.
  - **The first throw counts the step out of the Charkoni,** so a first throw of 3 puts the piece on the third square. A grace that brings a piece out puts it on the first square.
  - **Turns pass to the right,** anticlockwise, the way the pieces go (red, black, green, yellow), as the source says. Ludo and Dayakattam go the other way; the play screen will make whose turn it is plain.
  - **The pieces waiting in the Charkoni count as one choice,** since they all go to the same square.
- **Game length** (`tools/pachisi_sim.gd`, 200 games each, fair shells, simple players that capture when they can, bring a piece out on a grace while fewer than two are out, and keep away from rivals close behind):

| Game | Throws (mean) | About | Captures a game |
|---|---|---|---|
| Partners, 4 pieces each | 425 | 17 minutes | 4.3 |
| Alone, 2 players | 184 | 7 minutes | 0.8 |
| Alone, 4 players | 476 | 19 minutes | 7.8 |

  About 10% of throws can't be used. In Partners each team won about half the games. That is shorter than Ludo Classic for four (about 25 minutes), so **no Quick option is needed**; the rules still take fewer pieces, for lessons and tests.
- **Tests (15, `tests/test_pachisi_rules.gd`):** a new game in both modes, the shells and their odds, the route (84 steps, one square or one corner at a time, every colour round the same loop the same way), the 12 castles and the 25-step ones, the first throw and graces, a lost throw and a grace throwing again, a grace taking a piece home from one short, capturing a pile and throwing again (partners share squares, alone they don't), castles safe and closed to rivals, passing, turn order, partners winning together with a finished player skipped, places alone, saving, and random games that end.

### G15.2 Board (built 2026-12-23)

The board is `games/pachisi/board/pachisi_board_view.gd`, with the same API as the Ludo and Dayakattam boards so the screens can follow theirs.

- **The cloth cross** on the meadow: a maroon hem, linen squares stitched in gold, each colour's middle column tinted in its colour (faintly for an empty seat). An arrow on your first square shows where your pieces set off, and one just past the end of your column shows the way round. The twelve castles carry an embroidered cross in a ring of stitches. The Charkoni is maroon with a gold rosette. The board turns so your arm is at the bottom.
- **Pieces** are beehive-shaped pawns. Red, yellow, green and black (black has grey lights so it reads on the cloth). Pieces sharing a square sit together, as in Ludo.
- **Waiting pieces sit in the Charkoni**, a short row on the side of their own arm. Any of them can be tapped: they all stand for the one piece the rules bring out.
- **Pads fill the four corners** of the cross, each to the left of its arm (yours bottom left). A pad shows the player's name, the team's sign in Partners (a sun for red and green, a moon for yellow and black, so teams read without colour), the six cowries on the pad of the player to move with the throw in a badge, and the pieces that are home. A finished player gets a medal; in Partners both winners get "Won".
- **The cowries:** mouth up shows the toothed slit, mouth down the speckled back. Tapping your pad throws; the shells tumble, then settle into the throw (none up for 25, one for 10, otherwise as many as the throw).
- **Moving:** pieces that can move glow, with a dot where each would land; tap the piece or its dot. A piece hops square by square, and a long throw's hops speed up so no move takes more than 1.8 seconds. Captured pieces slide back to the Charkoni, and pass_move() declines a throw.
- **Unlike Ludo and Dayakattam,** whose pads sit above and below the board, the pads sit in the corners the cross leaves empty, so the board fills the width of a phone.
- **Colours checked:** red, yellow, green and black all read on the linen and on the maroon Charkoni, where waiting pieces sit on small linen spots. The pads' sun and moon mark the teams without colour.
- **Pictures:** `docs/game15/pachisi_start.png`, `pachisi_move.png`, `pachisi_throw.png`, `pachisi_capture.png` (from `tools/shot_pachisi.tscn`).
- **Tests (11, `tests/test_pachisi_board.gd`):** turning, the shells for every throw, tapping your pad, the first throw out of the Charkoni, a lost throw and a grace, a long throw's hops, a grace taking a piece home onto its pad, a capture sliding a pile back, passing, tapping a landing dot, where waiting pieces and pads sit, and the preview.

### G15.3 Computer (built 2026-12-23)

The computer is `games/pachisi/ai/pachisi_opponent.gd`, adapted from Dayakattam's and weighing the real shell odds.

- **Easy** plays like a beginner: it takes a capture, brings a piece out or takes one home when it sees one, otherwise moves any piece, and 30% of the time just moves any piece. It never passes.
- **Medium** scores the position after each move, and after passing: how far each piece has come, coming out, being back in its own column where no rival can reach it, home, castles, and the chance of being captured before its next turn. The rivals' pieces count against it, and an extra throw counts. A quarter of the time it slips and moves any piece.
- **Hard** also looks a throw ahead: every throw the next player might make, weighted by the shell odds, and their best answer to it (or its own extra throw).
- **Team play:** in Partners the partner's pieces count as its own and both rivals count against it. So it won't leave its partner's pieces open to no purpose, values capturing the pieces that threaten them, and a team win counts for both.
- **Passing:** Medium and Hard pass when every move is worse, mostly to wait on a castle rather than step in front of rivals. Declining costs a little, so it passes only for a reason. A Hard that never passed won only 44% against the normal Hard (98 games), so passing stays.
- **The danger guess** follows each rival's own route: a throw, or a grace and then the next throw. A piece still in the Charkoni needs a grace to come out first. Partners are no danger, and castles and a piece's own column are safe.
- **Tuning** (`tools/pachisi_ladder.gd`, Medium against Medium with one setting changed):
  - The castle bonus came down from 5 to 1.5. At 5, Hard waited on a castle even with no rival near, passing 35 to 50 times a game. At 1.5 it is as strong or slightly stronger in every mode and passes 8 to 15 times; at 0 it was weaker in Partners (38%).
  - Counting the team's slower player extra made no difference (45 to 57% over 360 games), so it is left out.
  - Weighing risk more was noise across modes.
- **Ladder** (final weights; Alone with 4, one seat against three of the other level, so 25% is even):

| Pairing | Alone, 2 | Alone, 4 | Partners |
|---|---|---|---|
| Easy vs random moves | 69% | 40% | 60% |
| Medium vs Easy | 84% | 70% | 94% |
| Hard vs Medium | 76% | 56% | 85% |

- **Speed:** Hard takes about 30 to 90 milliseconds a move here.
- **Tests (7, `tests/test_pachisi_opponent.gd`):** a legal piece or pass at every level in both modes, a free capture taken, Easy usually but not always capturing, staying on a castle with rivals close behind but moving on when none are near, the partner's pieces counting as its own, the danger guess, and Hard's speed.

### G15.4 In the app (built 2026-12-23)

- **Home card:** Pachisi after Dayakattam, with a Partners game a little way in on the cloth.
- **The game page:** the board, what Pachisi is, the rules card, and the game to set up.
  - **Partners or Alone** is a pair of chips (D121), remembered with the seats.
  - **Seats** are You, Player, Computer or Empty, as in Ludo. In Partners the fourth choice reads **Partner**: that colour is played by whoever plays its partner. So two people can each play a team's two colours, You alone can play both of yours, and a team with no player can't start.
  - The level applies to every computer, and the page gives the length: about 17 minutes for Partners, 7, 13 or 19 alone.
- **Playing:** the cloth with your arm at the bottom.
  - Tap your pad to throw. A one-line hint says what happened: a grace or a capture throwing again, a lost throw, the computer passing, and whose turn it is when You play two colours.
  - **Pass** sits between Restart and Throws, and works only when you have a throw to use.
  - A throw with only one choice is played for you, except from a castle on the loop, where you might rather wait and Pass.
  - The computer throws, moves and passes by itself. A computer on your team is called **Partner** on its pad.
  - Alone, once only computers are left, their places are played out at once. In Partners the game plays on quickly, since your team's result is still to come.
  - The throw history shows every value, with the graces in orange.
- **Result:** in Partners "Your team wins!" (or the team's name in pass and play), with both teams and who played each colour. Alone, the places as in Ludo. Play again keeps the seats, mode and level.
- **Records:** against the computer, Partners and Alone results are kept apart, with places alone as in Ludo; the profile shows both and the places.
- **Not yet (when built):** online (G15.5), lessons (G15.6) and puzzles (G15.7). The rules card offered no tutorial until the lessons came.
- **Pictures:** `docs/game15/pachisi_app_home.png`, `pachisi_app_page.png`, `pachisi_app_play.png`, `pachisi_app_result.png`.
- **Tests (11, `tests/test_pachisi_app.gd`):** the home card and saved seats and mode, Partners and Alone on the page, You playing both colours, your arm at the bottom and your pad throwing, the computer throwing and moving, the computer passing on a castle, a single choice played for you but not from a castle, Pass, a team win and an alone win recorded, the throw history, and the rules card and profile.

### G15.5 Online (built 2026-12-23)

Pachisi joins the race-game rooms (`server/race_lobby.gd`) beside Ludo, Snakes and Ladders and Dayakattam, with the same online page, room and waiting screens.

- **Partners or Alone** is chosen on the online page, as on the game page, and is sent as "mode". Quick match keeps the two apart, and apart from the other race games.
- **Partner seats online:** in Partners all four colours play. A seat left empty reads **Partner** and is played by whoever plays its partner, so two friends can each play a team. The room shows it as "Same player as Red". A team with no seat that plays can't be made: the page says so, and the server refuses the seat change.
- **Quick match in Partners:** with 2 players, one person sits on each team (Red and Yellow) and each plays both colours. With 4, people sit in the order they come, so the first two are on opposite teams. A 4-player room that doesn't fill can start with computers in the open seats or with them empty (Partner).
- **The server throws** the six cowries (D122), sending how many fell mouth up, and checks every move and **pass**: "pass" from the player to move, answered with "passed" to everyone (a grace still throws again). Computers throw, move and pass on the server. A throw with one choice is played at once, except from a castle on the loop, as offline.
- **Leaving:** in Partners, if nobody is left on your team, the other team wins and the result says who left. If a teammate is still here, a computer plays on for you. Alone, it works as in Ludo. Time-outs as in every race game: the first plays the turn for you, the second counts as leaving.
- **Once every person has finished:** Alone, the computers' places are played out at once. In Partners the computers race on quickly (a step every 0.3 seconds), since the team's result is still to come.
- **On the phone:** the play screen shows the server's throws, moves and passes in order, with Chat, Pass and Throws below the cloth. When you play two colours the hint says which ("Your turn with Green"). The result shows the team or the places, with Rematch. Online results count in the records like every online game.
- **Tests (13):**
  - `tests/test_online_pachisi.gd` (11): Partner seats and all four colours playing, Alone with only the seats taken, quick match kept apart, one person playing both colours, the cowries and a checked move, passing (and no passing in other games), computers passing on a castle and throwing, leaving with and without a teammate, the host's seat change refused, and whole games in both modes.
  - `tests/test_online_pachisi_ui.gd` (2): the page's online card, Partners and Alone with the Partner chip, a room with a Partner seat, your turn with your partner's colour, a throw and a pass through the server, the team result and record, and joining a friend's Alone room.

### G15.6 Lessons (built 2026-12-23)

- **Six lessons on the real cloth** (`games/pachisi/tutorial/pachisi_tutorial.gd`, screen `shell/screens/pachisi_tutorial_screen.gd`, on Dayakattam's pattern), about three minutes. You're Red in a Partners game, with Green as your partner against Yellow and Black. Tap your pad and the shells show the throw the lesson needs (the only place the throw isn't random); then only the pieces that teach the point can move, with the square to land on ringed.
  1. **Your first throw** brings your first piece out, that many squares down your arm. The lesson also says how the shells count.
  2. **Graces:** a 6, 10 or 25 brings out another piece and earns another throw.
  3. **Capture:** land on the Yellow piece 5 squares ahead and it goes back to the Charkoni, and you throw again. Your partner's pieces are never captured by yours.
  4. **Castles are safe:** with Black close behind, move onto the castle, where no one can capture you and no rival can stop.
  5. **Pass to wait:** safe on a castle with Black right behind, throw a 2 and tap Pass rather than step in front of them. The pieces stay still in this lesson; Pass is the move.
  6. **Home together:** Green is all home; take your last piece in with the exact throw, and Red and Green win.
- The last lesson leads into a first Partners game, with a computer partner against two computers on Easy. **Ways in:** a Learn to play card on the page, Try the tutorial on the rules card, and the lessons offered once on first play.
- **Picture:** `docs/game15/pachisi_lesson.png` (lesson 5 after the throw, with Pass lit).
- **Tests (6, `tests/test_pachisi_tutorial.gd`):** every lesson a live Partners position with Red to throw and the ringed squares where the accepted pieces land, each lesson's move (or pass) doing what it teaches, playing all six through by tapping into the first game, a lesson refusing the piece that doesn't teach it, the first-play offer once, and the rules card's way in.

### G15.7 Puzzles (built 2026-12-23)

**100 puzzles** in Ludo's "which token?" form (D88), 25 for each goal. They were made by `tools/make_pachisi_puzzles.gd` from 280 computer games: Partners, or Alone with 2 to 4 players, mixed levels and real cowrie throws. That was about 130,000 positions with every throw tried at each, run as four parts at once (about 7 minutes) and then joined. Goals and checks are in `games/pachisi/puzzles/pachisi_puzzles.gd`, the screen in `shell/screens/pachisi_puzzle_screen.gd`, both derived from Dayakattam's.

- **Pass is a choice.** In Pachisi you may decline a throw, so every puzzle offers Pass beside the pieces, and a puzzle is kept only if exactly one choice, Pass included, reaches the goal.
- **Goals,** easiest first:
  - **Capture** (1–25).
  - **Escape** (26–50): every piece of yours out of reach after your choice. Eight of these are answered by **Pass**: nothing of yours is in reach now, and every move would put a piece in reach.
  - **Capture safely** (51–75): two or more captures on offer, and one lands out of reach.
  - **Two throws** (76–100): a grace (6, 10 or 25), then the next throw shown after your first choice.
- **Out of reach** for Pachisi: on a castle, in your own column, in the Charkoni or home, or where no rival piece could land with one throw along its own route. That includes a rival's first throw bringing a piece out as far as the throw, less one. In Partners your partner's pieces are never a threat, and about half the puzzles are Partners games.
- **Kept only when** exactly one choice reaches the goal, at least three pieces can move, and they stand on different squares. Each game gives at most one puzzle per goal (Escape: one answered by a piece and one by Pass).
- **A wrong choice says why,** for example:
  - "That captures, but Green could throw a 3 and capture it straight back."
  - "Passing captures nothing."
  - "That's your partner's piece: partners never capture each other."
- **On the screen:** Start over, and Show answer, which rings the right piece's square or says to pass. Otherwise as in the other games.
- **Pictures:** `docs/game15/pachisi_puzzle.png`, `pachisi_puzzle_wrong.png`, `pachisi_puzzle_pass.png`.
- **Tests (8, `tests/test_pachisi_puzzles.gd`):**
  - The set: 100 puzzles, 3 to 8 answered by Pass, both ways of playing.
  - **Every answer proven a second time** by a plain check that plays each rival's every throw through the rules, Pass included.
  - Every wrong choice having a reason.
  - On the screen: solving and moving on, a wrong piece's reason and the reset, Pass as the answer and as a wrong choice, a two-throw puzzle through its second throw, and Show answer for a piece and for Pass.
  - The page's Puzzles card.

**Game 15 is complete:** Pachisi's rules, cloth board with cowries, computer, app, online, lessons and puzzles. **All 17 launch games are built.**

---

## 43. First phone test: touch and smoothness

2026-12-23. The first install of all 17 games on a real phone (version 0.1.0) showed two faults: scrolling opened whatever was under the finger, and nothing felt smooth. Both are fixed in 0.1.1.

- **Taps.** Cards, tabs and switches acted on any finger lift, and kept the drag to themselves, so a page only scrolled from the gaps between them.
  - `shell/widgets/touch_scroll.gd` is now the scroll on every page: a drag may start anywhere, past about 8 dp it becomes a scroll, and what was under the finger is let go untapped. The page follows the finger, glides after a flick, and a touch stops the glide.
  - `Ui.is_tap` counts a tap only when the finger comes up on the same control, near where it went down.
- **Previews.** The Play tab drew every game's board from scratch on every frame, up to 4,500 draw calls. `games/still_view.gd` draws each preview once and keeps the picture: about 60 to 110 draw calls.
- **Boards in play.** Boards redraw on every frame while hints pulse or a piece moves.
  - `games/board_back.gd` keeps the part that never moves as a picture. Each board draws it in `_draw_back()` and lists what it depends on in `BACK` and `BACK_STATE`; **a new board, or a new value used in `_draw_back()`, must be listed there**.
  - `games/round.gd` draws smooth discs, rings and arcs from ready-made pictures. Use `Round.disc` and `Round.arc` in boards instead of `draw_circle` and `draw_arc`.
  - Redraw time on the laptop: Snakes 57 to 3 ms, Fanorona 30 to 7, Pachisi 28 to 8, Hnefatafl 24 to 6, Ludo 24 to 4.
- **Looks** were compared with the old version, picture by picture, for all 13 boards and the Play tab: only faint edge differences.
- **The phone build** is now a release build, signed with the local test key so that it updates the installed app. The real signing key is still to come (6.1, 6.2).
- **Tests (12, `tests/test_touch.gd`):** simulated fingers and real touch events, and the pictures.
- **Checked on the phone** by you the same day: smooth, and all games fine.

---

## 44. The Play tab, reworked

2026-12-23. You asked for a homepage that is easier to understand. With 16 game cards it had become one long list with four card shapes, the same Play button on every card, and nothing to say which games are quick, use dice or suit a beginner. The look (section 24) stays; the structure is new.

| # | Decision | Date |
|---|---|---|
| D125 | **The Play tab answers "what shall I play?"**: Start here or Jump back in, the daily puzzle, then every game as the same tile in a group named for what you do in it, with filters. | 2026-12-23 |

- **Start here** (a new player): Tiger & Goat, with Learn to play and Play.
- **Jump back in** (everyone else): the last three games opened, kept as `recent` in the save. For players from before this, their most played games.
- **Groups and filters:** Quick (Quick to learn), Dice (Roll and race), Hunt (Hunt and escape), Capture (Take the pieces), Seeds (Sow the seeds).
- **Each tile** has the board, the name, what you do in a few plain words, players and minutes. The whole tile opens the game's page.
- **Gone:** the "More, soon" card, now that all the launch games are here.
- **A new game** needs a line in `GAMES`, a place in `GROUPS`, and its page and board in `open_game` and `_art` (`shell/screens/home_screen.gd`).
- On phones the scroll bar no longer takes room beside the cards.
- **Pictures:** `docs/home/`. **Tests (7, `tests/test_home.gd`).**

---

## 45. Release 1: audit and plan

2026-12-23. All 17 launch games are built and checked on your phone, so this looks at what stands between the app and Google Play. The steps, R.1 to R.14, are in [BUILD_PLAN.md section 11](BUILD_PLAN.md#11-release-1-from-finished-games-to-google-play).

| # | Decision | Date |
|---|---|---|
| D126 | **Release 1 has everything online**: friends by code and finding a player, in every game. Replaces D4's order. You were offered an offline first release (less work, no server cost) and chose this. | 2026-12-23 |
| D127 | **The brand name comes first**: a new shortlist, checked, then you pick. | 2026-12-23 |
| D128 | *(My proposal, stands unless you object)* **Out of release 1:** board themes, progress backup, friends list, opponent ladder and replay. Their "Soon" rows go, so nothing in the app is unfinished. | 2026-12-23 |

### What the audit found

| Finding | Why it matters | Step |
|---|---|---|
| The Android app has no internet permission | Online play can't work on any phone, even on your Wi-Fi. It was only ever tested in browsers and on this computer. | R.2 |
| Pages don't allow for camera cut-outs or system bars | On some phones the top line can sit under the camera | R.2 |
| Small grey text has a contrast of 4.0 to 4.2; the usual bar is 4.5 | Hard to read outdoors or for older eyes | R.2 |
| Credits don't show the full licences | Godot's MIT licence asks for its text to be included | R.2 |
| Computer and pass-and-play games aren't saved while they run | Android often closes apps in the background, and the game is lost | R.3 |
| No test loads an older save | An update could lose someone's progress | R.3 |
| No way to block or report | Google Play asks for both where players see each other's content; ours is their names | R.5 |
| The server has no limits per address and drops every game when restarted | One bad visitor could disturb everyone | R.6 |
| The connection isn't encrypted and has no public address | Needed for browsers on https and for privacy | R.7 |
| The app ID is a placeholder, and builds are signed with a test key | Both are permanent or hard to change after the first upload. **The store version won't update the test app on your phone:** remove the test app first, which clears its progress. | R.1, R.10 |

Already fine: the app targets Android 16 (level 36), its libraries fit phones with 16 KB memory pages, it is 28 MB, and its only permission is vibration.

### Google Play's rules, checked 2026-12-23

- **Testing:** new personal accounts need a closed test with at least 12 testers who stay in for 14 days in a row before going public; the review after that usually takes up to 7 days ([Google](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)).
- **Android level:** new apps must target Android 16, level 36 ([Google](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en)). We do.
- **Players' content:** report and block in the app, and terms agreed before taking part ([Google](https://support.google.com/googleplay/android-developer/answer/9876937?hl=en)).
- **Privacy:** a policy at a public web address and in the app, plus the data safety form ([Google](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en)).
- **Account:** a one-time fee and your legal name and address; Google may ask for identification, and personal accounts confirm they have an Android phone ([Google](https://support.google.com/googleplay/android-developer/answer/13628312?hl=en)).
- **App bundle:** Godot needs its Gradle build to make one ([Android](https://developer.android.com/games/engines/godot/godot-export)).
- **Not confirmed:** the exact fee (this document's $25 is from memory), the server's price today, and whether player names alone count as players' content. The plan assumes they do.

---

## Change log

- **2026-11-14** — Document created from the first discussion.
- **2026-11-14** — Three rounds of questions answered. Added decisions D1–D9, the answers table, and section 16 (timeline, tensions, new ideas). Marked Aadupuli as the first game.
- **2026-11-15** — Added section 17 (Aadupuli rules, sources, decisions D10–D13, start modes). Corrected the earlier claim that the game is easily solved: the published "draw" result is for Bagh-Chal, not the 23-point board.
- **2026-11-15** — Confirmed the coin toss decides sides (D14).
- **2026-11-15** — Tech stack decided: Godot for the game, Godot on a rented machine for the server, plain website with the game embedded (D15–D18). Section 11 rewritten with trade-offs, a one-week trial and a project layout.
- **2026-11-15** — Added section 18: release 1 scope (core, stretch in cut order, out), 16-week timeline, weekly rhythm and success targets (D19–D22).
- **2026-11-15** — Added section 19: one app for many games (D23), game-led store title (D24), brand shortlist with a week 11 deadline, and the competition found on the stores.
- **2026-11-16** — Added section 20: your proposed shift to a global multiplayer games platform, my assessment, a recommended route, and the earlier decisions it would change (awaiting confirmation).
- **2026-11-16** — Direction confirmed. Added decisions D25–D33, section 21 (reworked plan: positioning, roadmap, shell, release 1 changes) and a "Current plan at a glance" summary at the top. D2 replaced by D26; D24 refined by D32.
- **2026-11-16** — Build plan written as a separate file, BUILD_PLAN.md, covering the trial week and release 1.
- **2026-11-16** — Board verified against your picture (saved in docs/). Added D34: start with this board, more boards or piece counts later if needed.
- **2026-11-16** — Fixed tiger start confirmed (D35): top point plus the two centre points of the first row.
- **2026-11-16** — Development tools installed (docs/SETUP.md); repository pushed to GitHub (public, your choice).
- **2026-11-16** — Added section 22, visual design direction (D36–D39), with a starting palette, type candidates and a theme plan.
- **2026-11-25** — Added section 23: global focus, English only (D40), name Tiger & Goat (D41), Fredoka and Figtree (D42), Plato-like play screen (D43). D7 and D30 replaced. Open question: one game or platform.
- **2026-11-25** — D44: Tiger & Goat is the first game's name; the platform brand stays open (needed by week 11).
- **2026-11-25** — Added section 24: "Hill and meadow" chosen as the default look (D45), with palette, pieces and updated theme plan.
- **2026-12-23** — Added section 45: audit and plan for release 1 (D126–D128): everything online, name first, 14 steps in BUILD_PLAN.md section 11.
- **2026-12-23** — Added section 44: the Play tab reworked (D125): Start here or Jump back in, games grouped by what you do, filters, one kind of tile.
- **2026-12-23** — Added section 43: the first phone test. Scrolling no longer taps, pages glide, and boards and previews are kept as pictures so they run smoothly.
- **2026-12-23** — Section 42: Pachisi puzzles (G15.7): 100, four goals, Pass a choice in every puzzle and the answer in eight, every answer proven twice. Pachisi is complete, and with it all 17 launch games.
- **2026-12-23** — Section 42: Pachisi lessons (G15.6): six on the real cloth in Partners, including passing to wait on a castle; offered once on first play; 6 tests.
- **2026-12-23** — Section 42: Pachisi online (G15.5): Partners and Alone matched apart, Partner seats played by their partner's player, passing through the server, a team losing when its only person leaves; 13 tests.
- **2026-12-23** — Section 42: Pachisi in the app (G15.4): home card, a page with Partners / Alone and a Partner seat, play with Pass, results and records; 11 tests.
- **2026-12-23** — Section 42: Pachisi computer (G15.3): three levels in both modes, team play in Partners, passing to wait on castles, the castle bonus tuned down; 7 tests.
- **2026-12-23** — Section 42: Pachisi board (G15.2): the cloth cross, waiting pieces in the Charkoni, pads in the corners with team signs, tumbling cowries; 11 tests.
- **2026-12-22** — Section 42: Pachisi rules (G15.1): both modes; a grace takes a piece home from one step short (no throw is 1); turns pass to the right; games measured at about 17 minutes for Partners, so no Quick option; 15 tests.
- **2026-12-22** — Added section 42: Game 15 is Pachisi (D120–D124): Partners or Alone chosen on the page, six cowries, first piece free and then graces, own pieces only; G15.1 to G15.7 planned.
- **2026-12-22** — Section 41: Hnefatafl puzzles (G14.7): 42 on 7 × 7 and 30 on 11 × 11, escapes and captures within one to three moves, each with one proven first move; Hnefatafl complete; 13 tests.
- **2026-12-22** — Section 41: Hnefatafl lessons (G14.6): five on both boards and two more on 11 × 11 (shieldwall, exit fort), for either side, the escape lesson teaching the fork with the attackers' answer played for them; pictures; 7 tests.
- **2026-12-22** — Section 41: Hnefatafl online (G14.5): both boards matched apart, attackers as the first seat, sides swapped on a rematch, a timed-out move never a third repeat, the repeat warning held on the phone; 10 tests.
- **2026-12-22** — Section 41: Hnefatafl in the app (G14.4): card, page with the board and side choices, play screen with the king's way to a corner told, a warning before a third repeat, result, records by board and side; pictures; 11 tests.
- **2026-12-22** — Section 41: Hnefatafl computer (G14.3): Easy, Medium and Hard for both sides and boards; ladders; 7 × 7 well balanced, the 11 × 11 attackers weak; 6 tests.
- **2026-12-22** — Section 41: Hnefatafl board (G14.2): the carved board with knotwork on the special squares, crowned king, taps near a dot counting, endings marked; pictures; 11 tests.
- **2026-12-21** — Section 41: Hnefatafl rules built for both boards (G14.1), with how rings and forts are judged; 24 tests, and captures checked against a second version.
- **2026-12-21** — Added section 41: Game 14 is Hnefatafl (D117–D119): 11 × 11 with the Copenhagen rules and 7 × 7 Brandubh on one card, the real name with "Viking chess" under it; G14.1 to G14.7 planned.
- **2026-12-21** — Section 40: Fanorona puzzles (G13.7): 100, each proven (70 take the most this turn, 20 win in two, 10 win in three), a whole turn judged once it is over; pictures; 10 tests; Game 13 complete (15 of 17).
- **2026-12-21** — Section 40: Fanorona lessons (G13.6): six on the real board (a step, moving closer, moving away, choosing the row, a chain of three, compulsory capture), offered once on first play; pictures; 7 tests.
- **2026-12-21** — Section 40: connection notices in every online game: a "Connection lost" strip with the time left, "You're back", results missed while away kept and shown, waiting screens that carry on; a silent line is noticed in twelve seconds; 11 more tests.
- **2026-12-21** — Section 40: Fanorona online (G13.5): a step at a time, the turn kept through a chain, Done to stop, time running out in a chain ends the turn; 12 tests. Reconnecting after a lost connection fixed for every online game; 4 tests.
- **2026-12-20** — Section 40: Fanorona in the app (G13.4): card, page, play screen with a Done button that lights up during a chain, the computer's turn played step by step, undo a step at a time, result and records by seat; pictures; 13 tests.
- **2026-12-16** — Section 40: Fanorona computer built (G13.3): whole turns, chains included, played step by step; follows forced captures at the end of its look-ahead; ladder Easy 18–2 greedy, Medium 19–1 Easy, Hard 20–0 Medium; 7 tests.
- **2026-12-11** — Section 40: Fanorona board built (G13.2): upright on a phone with your stones on the left, flat on a wide screen; gold rings when a capture is compulsory; tap the row when a step can take either way; a chain keeps the stone picked with a gold trail and a Done to stop; pictures; 11 tests.
- **2026-12-10** — Section 40: Fanorona rules built (G13.1): a step is one move, a chain several in one turn; diagonals and the middle row settled from the paper's drawing first moves; 13 tests.
- **2026-12-10** — Added section 40: Game 13 is Fanorona (D113–D116): the full 5×9 board standing upright, tap the row to take when a move can capture either way, the standard rules (captures compulsory, chains optional with two limits), draws as in Morris; G13.1 to G13.7 planned.
- **2026-12-10** — Section 39: Dots and Boxes puzzles (30 a board, each proven to the end with one right first line; four themes); Game 12 complete.
- **2026-12-10** — Section 39: Dots and Boxes lessons (a line, a box and go again, never the third side, a whole chain, giving two away; offered once for both boards; 6 tests).
- **2026-12-10** — Section 39: Dots and Boxes online ("dots3" and "dots5" rooms, closing a box keeps the turn, the other player's lines drawn one by one, reason "boxes"; 8 tests).
- **2026-12-10** — Section 39: Dots and Boxes in the app (home card, the page with the board size, play with each side's boxes, the computer's boxes told, the result, records by board and seat, profile; 9 tests).
- **2026-12-10** — Section 39: Dots and Boxes computer built (Hard keeps control by giving back the last two boxes, searches the endgame; ladder Hard vs Medium 38-2 and 40-0; 9 tests).
- **2026-12-10** — Section 39: Dots and Boxes board built (squared paper and brass pins, red and blue ink, round and diamond stamps, tap the gap; 10 tests).
- **2026-12-10** — Section 39: Dots and Boxes rules built (any size, a line as one move, closing a box goes again, most boxes wins; 11 tests).
- **2026-12-10** — Section 39: Game 12 is Dots and Boxes (D109–D112): 3×3 and 5×5 boxes, tap the gap to draw a line, the common rules (close a box and go again, most boxes wins).
- **2026-12-10** — Section 38: Nine Men's Morris puzzles (90, each proven; the whole move including the take is the answer); Game 11 complete.
- **2026-12-09** — Section 38: Nine Men's Morris lessons (placing, a mill, safe stones, moving, flying; a mill asks for its take; 6 tests).
- **2026-12-05** — Section 38: Nine Men's Morris online (lobby rooms with first and second, moves checked including the take, the rules' endings; 9 tests).
- **2026-12-04** — Section 38: Nine Men's Morris in the app (home card, page, play with hints for placing, mills, taking and flying, result with why it ended, records by seat; 9 tests).
- **2026-12-04** — Section 38: Nine Men's Morris computer built (look-ahead that follows mills, the game's history to avoid shuffling; ladder Easy 20–0 greedy, Medium 20–0 Easy, Hard 10–1–1 Medium; 7 tests).
- **2026-12-03** — Section 38: Nine Men's Morris board built (wooden board with inlaid lines, river stones, rows of stones to place, mills glowing and the stones to take ringed; 10 tests).
- **2026-12-03** — Section 38: Nine Men's Morris rules built (a whole turn as one move, mills and what they may take, flying, both losses and both draws; 20 tests).
- **2026-12-03** — Section 38: Game 11 is Nine Men's Morris (D105–D108): the common modern rules, flying at three pieces, one piece for two mills made at once.
- **2026-12-01** — Section 37: Oware puzzles built (110, proven; the others' puzzles kept as they were). Oware is complete (12 of 17).
- **2026-12-01** — Section 37: Oware lessons (four on the real board: the skipped pit, 2s and 3s, a chain, feeding; offered once on first play; 2 new tests).
- **2026-12-01** — Section 37: Oware online (lobby rooms on Oware's rules, reasons "repeat" and "stuck" explained on the result, Play online on the page; 8 tests).
- **2026-12-01** — Section 37: Oware in the app (home card, page without lessons and online for now, grand slam and feeding hints, the result explaining a repeat or a stuck game, records; 8 tests).
- **2026-12-01** — Section 37: Oware computer built (its own lighter count of seeds on your side; ladder Easy 0–12 Medium, Medium 0–12 Hard; 3 tests).
- **2026-12-01** — Section 37: Oware board built (piles beside the tray, the grand slam glowing on the pits it would take, a pause on a repeat; 6 tests, pictures in docs/game10).
- **2026-12-01** — Section 37: Oware rules built on the sowing engine (skipped pit, chain captures, grand slam, feeding, repeats; 14 tests).
- **2026-12-01** — Section 37: Game 10 is Oware (D101–D104): standard rules, a grand slam captures nothing, a repeated position ends the game. Counts of games built corrected in sections 35 and 36 (ten and eleven, not eight and nine).
- **2026-12-01** — Section 36: Dayakattam puzzles built (100, four goals, every answer proven twice). Dayakattam is complete (11 of 17).
- **2026-12-01** — Section 36: Dayakattam lessons (five on the real board, including circling until a capture; offered once on first play; 6 tests).
- **2026-12-01** — Section 36: Dayakattam online on the race-game rooms and screens (server sticks, checked moves, Rematch; 8 tests).
- **2026-12-01** — Section 36: Dayakattam in the app (home and profile cards, seats and level, hints for the first capture and the reminder, throw history, places; 9 tests).
- **2026-12-01** — Section 36: Dayakattam computer built (Easy, Medium, Hard adapted from Ludo's; ladder clean, each level about 65% against the one below in 2-player games; 5 tests).
- **2026-11-30** — Section 36: Dayakattam board built (7 by 7 rings, crossed safe squares, brass stick dice, pads as in Ludo; 10 tests).
- **2026-11-30** — Section 36: Dayakattam rules built; route, safe squares, finish and captures settled (route picture); about 8 minutes for 2, 25 for 4; 12 tests.
- **2026-11-30** — Section 36: Game 9 is Dayakattam (D96–D100): two stick dice with throws 1 to 6 and 12, a 7 by 7 board, four tokens, a 1 to enter, capture before going in, throw again on 1, 5, 6, 12 and captures.
- **2026-11-30** — Section 35: Snakes and Ladders walkthrough (four steps, offered once on first play; 5 tests). Game 8 is complete.
- **2026-11-30** — Section 35: Snakes and Ladders online screens (Ludo's online and room screens serve both games; online play shows the server's rolls in order; result with Rematch; 3 tests).
- **2026-11-30** — Section 35: Snakes and Ladders online platform on Ludo's rooms (now race-game rooms; quick match by board; the roll is the whole move; 8 tests).
- **2026-11-30** — Section 35: Snakes and Ladders in the app (home and profile cards, board chip and seats, hints that name each climb and slide, records per board; 8 tests).
- **2026-11-30** — Section 35: Snakes and Ladders board built for both boards (winding squares, ladders, curling snakes, Paramapadham's names, pads and die as in Ludo; 9 tests).
- **2026-11-30** — Section 35: Snakes and Ladders rules built for both boards, our own layouts balanced by simulation (about 40 and 52 turns for one token); 12 tests.
- **2026-11-30** — Section 35: Game 8 is Snakes and Ladders with Paramapadham (D91–D95): one card with a board chip, exact roll with bounce back, a 6 rolls again, Paramapadham starts on a 1 and has 132 squares; no levels or puzzles.
- **2026-11-30** — Section 34: Ludo puzzles built (100, four goals, every answer proven twice). Ludo is complete.
- **2026-11-30** — Section 34: Ludo puzzles decided (D88–D90): which token reaches the goal with the roll shown; four levels; out of reach means 1 to 6 behind; about 100 on the Ludo page.
- **2026-11-30** — Section 34: Ludo lessons (five on the real board, offered once on first play; 6 tests).
- **2026-11-30** — Section 34: Ludo online screens (online page, room with seats, play with the server's dice, result and rematch; 3 tests).
- **2026-11-30** — Section 34: Ludo online platform (rooms with host-set seats, quick match for 2 or 4, server dice, computers taking over; 15 tests).
- **2026-11-30** — Section 34: Ludo in the app (seat setup, Classic / Quick, roll history, places; 9 tests).
- **2026-11-30** — Section 34: Ludo computer built (Easy, Medium, Hard; ladder in 2- and 4-player games; 6 tests).
- **2026-11-30** — Section 34: Ludo board drawn (pads, tumbling die, hopping tokens, board turned for any colour; 10 tests).
- **2026-11-30** — Section 34: Ludo rules built on the track-and-dice engine (12 tests).
- **2026-11-30** — Section 34: Game 7 is Ludo (D82–D87): classic rules, truly random dice with a roll history, each seat chosen (You, Player, Computer or Empty), host-set seats online, classic four colours, Classic or Quick.
- **2026-11-30** — Section 33: Checkers puzzles (80 proven per rule set: win pieces within 1 or 2 moves, win the game within 2 or 3). Checkers is complete.
- **2026-11-29** — Section 33: Checkers lessons (five per rule set, offered once each on first play).
- **2026-11-29** — Section 33: Checkers online (each rule set matched apart, moves sent as paths and checked by the server, rematch swaps who starts).
- **2026-11-29** — Section 33: Checkers in the app (one card, a rules chip, records kept per rule set, the board turned round for Red).
- **2026-11-28** — Section 33: Checkers computer built for both rule sets (Medium beat Easy 37/40, Hard beat Medium 21/24 with 3 draws).
- **2026-11-28** — Section 33: Checkers board drawn (cream and green squares, red and black pieces with crowns, tap-through capture chains, the board turned round for Red).
- **2026-11-28** — Section 33: Checkers rules built for both rule sets (11 tests, checked against plain rules).
- **2026-11-28** — Section 33: Game 6 is Checkers (D76–D81): English and International rules chosen per game, optional captures with chains finished, red and black pieces, the player chooses who moves first, automatic draws.
- **2026-11-28** — Section 32: Reversi puzzles (130 proven: make them pass, and endings of 4 to 12 empty squares played to the end). Reversi is complete.
- **2026-11-28** — Section 32: Reversi lessons (five on the real tray: flipping, lines, every direction, corners, passing).
- **2026-11-28** — Section 32: Reversi online (seat choice, server-checked moves, passes played by the server at once, rematch swaps who starts).
- **2026-11-28** — Section 32: Reversi in the app (home card, game page with first/second choice, live disc counts, automatic passes, result, record by seat).
- **2026-11-28** — Section 32: Reversi computer built (Easy counts discs like a beginner; Hard looks 5 ahead and plays the last 10 moves perfectly; Hard beat Medium 30/40).
- **2026-11-28** — Section 32: Reversi board drawn (wooden tray, grass squares, discs that turn over along each line, glowing dots).
- **2026-11-28** — Section 32: Reversi rules built on bitboards (10 tests, checked against plain rules).
- **2026-11-28** — Section 32: Game 5 is Reversi (D72–D75): standard 8 × 8 rules, the player chooses who moves first, wooden tray with grass squares, glowing dots for legal moves.
- **2026-11-28** — Section 31: Four in a Row puzzles (130 proven twice, from the game page). Four in a Row is complete.
- **2026-11-28** — Section 31: Four in a Row lessons (four, offered once on first play).
- **2026-11-27** — Section 31: Four in a Row online (rooms and quick match with seat choice, rematch swaps who moves first).
- **2026-11-27** — Section 31: Four in a Row in the app (home card, game page with first/second choice, play, result, own record).
- **2026-11-27** — Section 31: Four in a Row computer opponent (three levels, ladder clean).
- **2026-11-27** — Section 31: Four in a Row board drawn (wooden stand, orange and cream discs, drop and win animations).
- **2026-11-27** — Section 31: Four in a Row rules and the first part of the grid engine built (14 tests).
- **2026-11-27** — Section 31: Game 4 is Four in a Row (D68–D71): standard 7 × 6, the player chooses who moves first, wooden stand with orange and cream discs, Hard strong but beatable.
- **2026-11-27** — Section 30: Bagh-Chal puzzles (130 proven, from the game page). Bagh-Chal is complete.
- **2026-11-27** — Section 30: Bagh-Chal lessons (five, offered once on first play); a moving piece now lands on its point if the board resizes mid-move.
- **2026-11-27** — Section 30: Bagh-Chal online (rooms, quick match, rematch, own record).
- **2026-11-27** — Section 30: Bagh-Chal in the app (home card, game page, play against the computer or pass and play, own record).
- **2026-11-27** — Section 30: Bagh-Chal computer opponent (captures past the horizon, goats look one move further); ladder clean, easy and medium even, hard 70% tigers.
- **2026-11-27** — Section 30: Bagh-Chal board drawn (peaks, prayer flags, square plateau).
- **2026-11-27** — Section 30: Bagh-Chal rules built on the shared tiger engine (board as data); self-play shows every game ends; goat play needs its own scoring.
- **2026-11-27** — Added section 30: Bagh-Chal rules from sources; decided D65–D67 (own card, traditional no-repeat, Himalayan touch).
- **2026-11-27** — Section 29: 220 proven puzzles for the seed games (most seeds this turn, win in 1, win in 2); game 2 complete.
- **2026-11-27** — Section 29: lessons for Mancala and Pallanguzhi (four each), offered once on first play.
- **2026-11-27** — Section 29: Mancala and Pallanguzhi online: rooms and quick match know their game; first and second sides swap on rematch.
- **2026-11-27** — Section 29: Mancala and Pallanguzhi are playable in the app (home cards, game page, play, result, records).
- **2026-11-27** — D63 revised: Pallanguzhi pasu goes to the pit's owner; forced win gone, ladder clean.
- **2026-11-27** — Section 29: computer opponent built; found a 7-move forced first-player win in Pallanguzhi as ruled; variants compared, decision pending.
- **2026-11-27** — Section 29: the sowing board is built (wooden tray, pebble seeds, counts, seed-by-seed animation, tap to skip).
- **2026-11-27** — Section 29: pits-and-seeds rules built and checked by self-play; first player alternates in both games.
- **2026-11-27** — Added section 29: Mancala and Pallanguzhi rules from sources, D61–D64, and the plan for the pits-and-seeds engine.
- **2026-11-27** — Polish pass: eight sounds, last-move trail, full-width meadow, pick-up bounce, stuck-piece hint, branded start screen.
- **2026-11-27** — Daily puzzle built: 194 proven puzzles (find the only safe move, capture in two, trap in one or two), streaks, practice, copy-to-share.
- **2026-11-27** — Tutorial built: five hands-on lessons, offered on first launch and from the game page, How to play card and Settings.
- **2026-11-26** — Added section 28: self-play results, 5 captures kept, 40-move holding-out rule, summit spacing, launch with 17 games (D10, D58–D60).
- **2026-11-26** — Added section 27: next games and the four engines (D55–D57). End-of-game popup added to Tiger & Goat.
- **2026-11-26** — Added section 26: online play built (rooms, codes, quick match, chat, timer, reconnect); D50–D54; Hostinger answer.
- **2026-11-26** — Added section 25: Plato-style app structure and screen map (D46–D49); phase 1 begins in `game/`.

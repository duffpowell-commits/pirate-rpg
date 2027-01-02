# Pirate RPG / Codex blind build handoff
- Locked owner scope: https://docs.google.com/document/d/1ojwuA6GhUVXPX2jZg-xv6hRmFCsS229vzAiMkJXuk2g/edit. Common base `c8df80c5a41dbf9abd6c1eaf4ee74cf06669c841`; starter `112b66ecc537306b810a1895f0b094a7e30fb983`. Built on `codex/pirate-full`; #1 merged to `main` on Dec 24, 2026 as `b0597a9`, the first public test build. The companion entry remains unread; don't compare before eligible scope and both labels.
- M0 frozen foundation: `1461e9723b2e0bb18e667f9056691c031503cca5`; [exact CI](https://github.com/duffpowell-commits/pirate-rpg/actions/runs/49824853875). Test/Android/Web passed and no publication ran. Existing studio signer validated locally on the private original artifact (APK `33eb30de1bc6302c0287aa85df05c3861534a59c40c5862cae8ac28d45534fed`; inner Web ZIP `100c0b7402821863f7e6aab7deb8d649171b7394c0fca68779316bbf1f871843`). These are M0 packages, not the latest voyage. Studio signing reuses the pinned existing key only and uses SDK 36.0.0 for certificate verification; do not revert to unpinned SDK output or any fallback. No key-generation workflow or encrypted key was imported into this repo.
- M1 source: thin first route from creation through Tinwake Cut and the deck of the Oar Tax. Five origins, seven selectable class names, six stats; rules and drawn UI share one voyage state machine. Roll once with exact 2d6 odds and shown coin cost, then choose a live sword duel, claim a charter, step onto the deck and answer the Fleet. Chart displays 12 saved design coordinates; only Tinwake Cut is a playable island. A wanted poster shows five rank thresholds; one draft ending and credits are playable, no crew roster yet. Touch stick uses independent pointer tracking. Keep template labs for fixture tests only.
- Tests: `tools/test.sh` exercises the original 22 checks plus 20 creator-to-credits seeds (all seven classes, exact roll across reload) and odds boundary checks. `tools/autoplay.sh` retains the template’s drawn smoke then runs `tools/pirate_autoplay.sh`, which drives normal title, UI, touch stick, dice and a sword fight; restarts the app process at a deck checkpoint and finishes the route from Continue. The state machine bot is not a playtime estimate.
- Counts: 1/12 walkable islands (11 chart-only); 0/8 recruited crew; 5/5 represented origins with different stats and opening memories (faction treatment not yet implemented); 0/3 hull upgrades, 0/6 upgrade rooms; 0/10 hunts, 0/4 monsters, 0/3 curses; 1/6 endings. Placeholder port, sailor, marker and deck load as data-selected scenes. Template assets stand in until owner-approved art; the cameo hook is inactive. No measured human runtime or mobile frame-time claim.
- Protected scope after M0: no rules/workflow/permissions/signing/license changes in M1. Read native engine warnings separately from regressions; physical Android play and browser play of the latest artifact remain independent checks.
- Next M2: real swing/parry/dodge, seven distinct weapons and three tricks each, enemy cadence alternatives, talk/sneak/climb/fight checks and single crew bonus. Run the required 10,000 seeded rolls for every check type against exact displayed probabilities; record a drawn sword sequence for every class. Keep the no-matchup gate until M3. No merge, no publication, no spend.

### M2 follow-up
See [Swordplay and dice](M2-SWORDPLAY.md). The same thin voyage has seven editable sword kits, three visible single-use tricks per class, two enemy styles, parry/dodge/counter and actual roll tradeoffs. Tern is a dock spotter only and does not count as a crew story. M3 next: expand the Nearwater islands into actual distinct places and choices, first recruited crew arcs, played tutorial, and first sea/treasure/monster play. The M1 or M0 APK is not the M2 candidate.

### M3 follow-up
[Nearwater](M3-NEARWATER.md) is an optional chapter off the first ship deck. It adds four actually walkable harbours, real steering and direct broadsides, a cutter, surfaced wake monster, three recruit stories, feared/loved decisions, brace upgrade, and clue-led treasure. Scope is still shallow vs the full campaign. Next M4: distinct ship types and sizes, real crippling/sink/rob/board, boarding duel and room upgrades, authored storms, curses, other monsters and treasure. Do not treat M3 as a completed comparison or start reviewing the rival's entry just because this draft has a review label.

### M4 follow-up
[Open-sea fights and living ship](M4-SHIP-AND-SEA.md) includes owned hulls, six walkable upgraded interiors, real boarding on the opponent's deck, additional nautical enemies, distinct storms and cures, and charted caches. This is not the campaign finish. Keep both the title-resume path and currency on the ship separate from its once-only transfer to the deck ledger. M5 needs eight walkable islands plus the remaining five crew stories and loss routes, island/crew consequences, rival crossings and navy hunters. Update the existing private draft pin after checking that its branch still equals the previous approved head.

### M5 follow-up
[The Three Waters](M5-THREE-WATERS.md) adds eight physical original shores on the existing open chart, the next navy/rival checkpoints, all eight crew stories with departure and one shore-mate mechanic, and the remaining six shoreline caches. The last watch is a checkpoint, not the war or finished credits. Start from the exact M5 tree for the real M6 navy finale; the thin M1 replay remains test-only acceptance evidence, and no prototype APK is handed to Duff.

### M6 follow-up
[The Last Watch](M6-LAST-WATCH.md) is the actual Navy ending path off finished Skelffin. There are three mechanical war resolutions, six distinct final stories derived from the real reputation, eight saved mate fates, and 35 original class opportunities with shown honest checks. Main gameplay no longer reaches the M1 demonstration credits; that remains explicitly labeled test evidence only. M7 still needs true creator-to-credits proof on 20 seeds plus each class, validated data swapping, and one same-head private Android/Web delivery. Never claim phone hardware results or a 20-hour human runtime from local software.

### M7 candidate
[Candidate and review guide](M7-CANDIDATE.md). The true route now has 20 fresh cases and an additional run from the normal creator for each class. Five origins alter spoken treatment and real shore odds. Model, texture, icon, portrait, sound, and text swaps are tested through game slots. Verify and use only the exact Android/Web artifacts and recorded timings in the existing private draft's pin. Do not call this an independently tested phone build or report 20 hours. Do not open or judge the other entry until both exact labels are eligible.

### Six review fixes (Claude, Dec 23, 2026)
Branch `claude/salt-six-fixes` off `bf944e9`, draft PR into `codex/pirate-full`. Read [the six fixes](SIX-FIXES.md)
for what changed, the choices made, what is still open and what was not checked. Codex reviews the change, then Vig
plays the exact build. Rule files, workflows, signing and art are untouched. Sea saves are version 6; versions 1 to 5
still load. After touching duel, sea, crew, ending or layout code, run `python3 tools/pirate_mutants.py`.

### The locked look (Claude, Dec 24, 2026)
The finished carved pieces are in: the captain, Commodore Slate, your deck, Tinwake Cut and the last pier, then faces
for Iven Chalk, Sada Lean, Tern Low, Berrit Rook and Pell Stave. Read
[the art guide](ART_SALT.md) for where each plays, the stand-ins, and how to rebuild. Rules, odds, story, names and
saves are untouched. After touching a fight, run `test_salt_sword_work_follows_the_rules`.

Dec 29: the second batch is in too (class outfits, ships, open sea, four beasts, eleven shores), and the five heads were
carved again from the portraits. Then the rest: six ship rooms, ten more heads, the title ship, the ring you stand in, both
charts, and every menu and button. Nothing a player sees is a plain shape any more. Buttons also stand further apart, and
the sea and shore menus are two columns.

Dec 30: what was still stiff now moves. Fifteen heads change expression, blink and talk; the four monsters swim, rear, snap, flinch and
sink on their own bones, all from baked clips (the Ravel warns by its wake alone and breaks the surface biting); ten coat cuts instead of two; the studio mark on the title has no black square. Pictures only: no rule,
number, word or save changed. Not done: the captain and Commodore Slate still swap whole heads instead of easing between them.

Dec 30, fight animation pass (Duff: "Do a combat animation review ... fix as needed, add them where needed"): each class has its own
three cuts and a move for each of its three tricks, each rival their own blows; a set guard blocks; hits are felt when the blade lands;
the beaten fall, then ashore they get up and walk back (on a deck they stay down till the scene changes); planted boots hold their spot; guns smoke, shot flies and splashes, hulls rock and ships go
down. Damage, timing, odds, words and saves are unchanged. Setting off is a step and the Ravel stops saying "wait" once it is up. Only new waits: 2 to 3 s to watch a boarding or the last duel end, half a
second before a stopped ship's card, 2.4 s to watch a ship sink, yours or one you chose to sink. The first duel's ending holds nothing up.

Dec 31: a lost boarding is told on the choice card, not half hidden behind it. The six ship rooms were graded on `8fd669a0`: all six are
finished (carved, opened from SHIPYARD, walked, bought, kept in the save). `test_salt_every_ship_room_does_what_it_says` now holds
each to its button's promise; only the bilge pump had a check before.

After every app build, CI runs `tools/test_export_menu.sh` on the finished APK: it starts the app's own files on the same
kind of engine and tries three fingers, five version taps and F1 on the title. None may open the testers' menu.

### Easier to play (Claude, Dec 29, 2026)
Duff: "salt needs those bigger buttons and a better translation for each action and why, the narration needs to be spoken
plainer and there should be a compass pointing to quest objectives". Rules, odds, rewards, art and saves are untouched.
- **Buttons:** `scripts/pirate/big.gd`. 84 canvas units is the shortest (48 dp on Duff's phone); each says what it does, with
  a line under it for why. The gold one moves the story on. Seldom-used buttons moved into MENU. All duels share `duel_pad`.
- **Compass:** `scripts/pirate/compass.gd`, aimed by `_shore_goal` and `_sea_goal` in `nearwater.gd`. Optional digs stay a
  riddle unless the "clue" class skill is won; the Three Pennies dig is needed for the story, so the compass leads to it.
- **Words:** all in `assets/pirate.json` and the rules files. Every change, side by side: [PLAIN-WORDS](PLAIN-WORDS.md).
  "Guard" used to mean both health and blocking. Now health is health and guard is only blocking.
- **Joined with the art pass (#16):** its painted planks, boards and 30-unit gaps are kept; `big.gd` paints the gold button.
- **Checks:** the drawn region test sails and walks by the compass alone (`PIRATE COMPASS PASS`).

### Three sets of controls, one look (Claude, Jan 1, 2027)
Duff: "combat buttons should probably have its own round surface UI ... more intuitive for the player between combat, sailing
combat, and talk and bartering ... They should all match theme, but have their own intuitive UI". Rules, odds, words and saves untouched.
- **Sword fights** (`scripts/pirate/round.gd`, laid out by `SafeFrame.duel_pad`): round buttons in an arc, ATTACK in the corner. The one the
  rules want is lit gold (`test_salt_the_lit_button_is_the_right_one`); the rim fills as a move comes back. Hearts at the top (`score.gd`).
- **Ship fights** (`scripts/pirate/helm.gd`): your ship from above, the enemy where they are, a wedge each side where the guns bear, and a round
  gun either side. It is in the `compass` group and replaces the compass while the fight is on. Planks at the top instead of hearts.
- **Talking** (`scripts/pirate/talk.gd`, opened by `_conversation`): along the bottom, face and name left, answers right. Dolle, Linch and Soss
  have no portrait yet, so they get a name only. Spoken lines at the top carry the speaker's face too.
- **Bartering** (`scripts/pirate/deal.gd`): what you risk, the dice, what you could get, and a bar for the chance. Same table for the result.
- **Art:** `tools/salt/rounds.py` paints every new piece with the boards' own brush.
- **A stopped ship** (`_capture_card`): the same bottom sheet, with a picture over each way it can go. At HUGE text they stack without pictures.
- **Stats explained** (`scripts/pirate/gifts.gd`): the two creator pages work out what each number, class and hometown does from the rules'
  own data. `test_salt_the_stats_do_what_the_first_screens_say` checks all 210 combinations against the real dice. Change a trick, a class
  skill or a port's guest and the page follows by itself.

### B82 private counter and HUD checkpoint (Codex, Jan 2, 2027)

Base `c1049cedb447f6fb162b13264eea75f2188086f6`. Keep the reviewer lane separate. This is a local candidate.

- Quay, boarding and the Commodore use the same return cut. Roll on DODGE NOW while in the rival's reach. After the heavy blow misses, the ATTACK disc says “counter”. One tap closes a short gap and uses the normal weapon, reach, cooldown and first opening slot. The default is one point above the existing riposte. DEV MENU → TUNE → RETURN CUT adjusts bonus damage, distance and speed. Standing clear, a trick and a parry do not earn this boost.
- Input for the extra step is transient. Loading a fight keeps B82's opening, riposte, cooldowns and health without replaying an input. No save format, campaign, ship balance, geometry or clip assets changed.
- Clip contact drives the impact, short hold, hit caption and recovery. The sea and duel controls use the existing painted boards, rope ring and round states, with the built-in face weighted for short headings. At sea the goal sits above steering help. The compass sits under MAP and MENU.
- Added headless rules and touch tests, plus checks in the drawn class and region runs. Updated six stale text matches in the mutation harness to exercise the same checks against B82.
- Rendered acceptance still required. Compare the same save on B82 and this tree with Compatibility, both art tiers, at 1280×720 and 1560×720. Check high contrast, large text, notches, passive and active LAND, gun bearings, all three duel routes and a miss, block, counter and last blow in motion. Run the full unmodified `tools/autoplay.sh` before any push. No release, phone result or independent sign-off is implied.

#### Private correction after review of 4bf7334

- Narrow Cut and an immediate ATTACK now keep separate contacts on the real slash and thrust. The figure numbers clip starts, queues follow-ups and consumes each contact once. A defensive interruption settles committed feedback without retiming the new clip. A warning keeps its pose and caption. All three routes record each input before another can arrive on the same frame.
- The quay checks reach after the rival moves, including the first visible warning. Damage, cooldowns, class rules, save data, assets and HUD are unchanged from the reviewed checkpoint.
- The headless tests cover open and blocked cuts, warning, roll, parry, finish, two same-frame controls and the first warning tap. The file-limit child uses its own data directory so its 1 KiB limit cannot truncate parent telemetry. The headless runner stops test voices and allows audio cleanup before exit.
- Keep this checkpoint private for independent re-review. Rendered autoplay and device acceptance remain open.

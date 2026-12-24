# M7: private candidate through the true credits

> Dec 23, 2026: duels, sea fights, bounty, reputation and crew changed after review. Where this page differs, [the six fixes](SIX-FIXES.md) wins.

This is the Codex entry, built only from the locked owner brief and the common studio template. No other entry was inspected. The current comparison is about the quality of the game, not the time it took to build.

## Playable route

Invent a captain at Tinwake Cut, learn to read two visible dice and a sword telegraph, win a charter, and steer through the three regions of the Salt Lattice. The island ports are real places, not map selections: moor, walk to each mark, act on what somebody said, and decide who gets protected or paid. Walk and fit out the ship, fight from its deck, follow treasure leads, and bring one fitting mate ashore. Starting backgrounds affect a named group's reaction and the actual offered odds. Your class unlocks five additional physical encounters. At Skelffin the three Last Watch plans require witnesses, hands-on channel work, or a live final swordfight. The war result and how often you favored control versus consent resolve one of six endings and eight crew fates before the real credits.

| Floor | Built and counted |
|---|---|
| Walkable islands / regions | 12 / 12; three regions |
| Named crew | 8 / 8; their three-part shore arc, recruitment, leaning, bonus, and possible departure |
| Origins / stats | 5 / 5; six stats, different opening memories, five different factions with actual odds effects |
| Classes | Seven, each with a separate weapon feel, three tricks, and five owned moments (35 total) |
| Hulls / upgradeable rooms | 3 / 3 and 6 / 6, respectively |
| Hunts | 10 / 10: one chapter clue and cache, three sea jobs, six shoreline leads |
| Sea monsters / curses | 4 / 4 and 3 / 3 |
| Endings | 6 / 6 distinct authored outcomes; all eight crew fates are accounted for |
| Story and dialogue | 143 distinct story/dialogue/narration entries counted from the catalog's campaign opening, origin memories, port encounters, crew fates, class moments, faction reactions, war routes, and ending lines. Excludes eight title/name labels, the two test-only charter ending lines, UI, item labels, and duplicate lines. No voiceover. |

**Human playtime estimate: roughly 1–3 hours, not measured.** The short end reflects a direct trip through the spine. The long end allows for learning, missed rolls, exploring rooms, and taking optional crew/class/hunt routes. There is no evidence that this build offers 20 hours of worthwhile play. Docking and encounter structures repeat; some optional rewards share the same systems; placeholder art and terse scenes are intentional. The largest remaining gap to the design target is meaningful story and play between milestones rather than extra waits.

## Evidence

- `tools/test.sh`: 39/39. In addition to the thin charter regression, 20 distinct fresh seeds plus an explicit new run for each of the seven classes go from ordinary creator, shown dice and first real duel through 12 moorings and shore encounters, a physical upgrade and actual dig, legally earned Last Watch, and the true `three_waters_actual_navy_credits` marker. Across the 27 runs all five origins and all six endings occur. The runner travels through the same rule methods as the controller; it uses no fixtures, forced phases, or seeded save injection.
- Honest dice: each shown talk, sneak, climb and fight profile was tested on 10,000 outcomes with and without a mate. Checks are two six-sided dice plus a visible stat and at most one mate, inclusive at the target. The bot is not a measure of human runtime.
- Offer/asset tests check a changed faction reaction against exact dice pairs, cold origin save restoration, and one actual catalog swap for each model, illustration/texture, icon, portrait, sound, and line. Original placeholders use engine-form geometry and original geometric SVGs. New audio hooks reuse the studio's documented free placeholder clips in [SOURCES](../assets/audio/SOURCES.md); there is no new music, paid art, fox model, or borrowed setting.
- Rendered evidence uses engine controls at a real 1280×720 viewport: creator, displayed talk odds, all seven live sword kits, sailing and broadside/boarding, a real treasure dig, cold return, and all three actual Navy resolutions. The heaviest measured scene was the active steel duel. On the local software renderer Normal measured 92.3 ms median / 114.3 ms p95 (47 frames); Low measured 28.0 ms / 31.5 ms (55 frames). Both reached the same actual ending and credits; the original 8.0 ms code-only starter gate passed at 1.7 ms, 167 draw calls, and 244k triangles. These are **not** physical phone timings. Exact build source, certificate, package and archive hashes belong to the matching private run's draft pin.

## Review order

1. On Android, new captain → walk to the quay marks → shown odds → live duel. Try thumb stick plus parry, and check that the tutorial still tells you what to do if you miss.
2. Try continuous 3D sailing, port and starboard, then physically board through a boarding choice. Compare Low and Normal during an encounter. Check one cold Continue on a ship and one on a later island.
3. Try a class encounter and a different origin's faction parley. Confirm that neither the displayed assistance nor the shown cost changes after committing.
4. At Skelffin, choose a plan without looking at the instructions above. Confirm the route feels different, the crew faces you actually met get actual consequences, and the credits are earned.
5. Check the quality gap honestly: where does an invented island, a crew relationship, or a fought ship feel worth remembering? Focus the next authored pass there before adding more locations.

No merge, public upload, signing change, paid assets, or rival-branch access.

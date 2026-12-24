# The locked look, in the game

Duff locked the look on Dec 21, 2026 ("Lock it in") and on Dec 24 asked for the finished pieces in the
game ("get the art and assets you made into the game please"). A world carved out of old timber and
bone, left out in the weather. No outlines, no ink, no lanterns as decoration.

## What is carved and where it plays
| Piece | Where |
|---|---|
| The captain (Navigator kit, cutlass, horn, three faces) | the player, everywhere |
| Commodore Ness Slate (cane, cup, sneer and laugh) | the last fight |
| Storm deck, rails, ribs, mast, cannons, giant wave | your deck and every boarding fight |
| Frost harbour: three houses, bone gate, quay, boat, barrels, crates, cliffs | Tinwake Cut |
| Quay, gate, posts, cannons, wave | the pier of the Last Watch |
| Painted sky and sea | every carved place; the sky also covers the older shores |

The sea bull is carved too. No such creature is in the game, so it stays out until Duff says otherwise.

## Stand-ins, on purpose
People with no model of their own wear finished pieces in other mixes: `looks` in `assets/pirate.json`.
Navy hands get the commodore's coat with a plain face, townsfolk and rival crews get the captain's coat
in brown or rust with the hat off. Blue coats stay with the player and bone white stays with the navy.
Six class weapons, the other eleven shores, the hulls at sea and the six rooms are still plain shapes,
painted by `shaders/salt/salt_plain.gdshader` so they sit in the same light.

## How it fits together
- `scripts/salt/figure.gd`: a person. Scenes move and turn the node; it picks the clips itself.
- `scripts/salt/duel.gd`: reads the duel clock and asks for sword work. It never changes a rule. Also
  the fight camera, which swings just far enough that neither fighter hides the other.
- `scripts/salt/place.gd`, `weather.gd`, `look.gd`: a place, its sun, sky and sea, and which set to load.
- Two sets, one per build: `assets/salt/hi` ships in the Android app and `lo` in the browser build. The
  `exclude_filter` lines in `export_presets.cfg` leave the other one out; CI runs `tools/test_export_sets.py` on
  both finished builds. The browser, and LOW graphics on a phone, run no light or shadow pass.
- LOW on a phone paints the full set the cheap way and lets models go simple sooner (`Quality.LOD`), but it still
  holds the full set's pictures. Not yet tried on an older phone.
- Motion is the shared skeleton's real clips (Quaternius UAL 1 + 2, CC0), copied into `assets/salt/clips.res`
  by `tools/salt/make_clips.gd`. Coat tails, hair and scarf are spring bones.
- Every picture imports as Basis (`compress/mode=4`), so it stays squeezed in video memory: about 46 MB for
  the whole full set, 19 MB for the light one. A test holds the line.
- `port_walk` and `deck_walk` in `assets/pirate.json` keep you on the planks, in chapter one and
  when you sail back to Tinwake Cut. Spans, spawns, marks and
  every fight number are what they were, and old saves open.

## Rebuild
Sculpts are baked files in the studio folder (`pirate-rpg/styles/models/salt-hi-lo-models.tgz`), about
110 MB, so they are not in this repo. Unpack them, then (numpy and pillow only):
```sh
SALT_MODELS=/path/to/unpacked/ SALT_OUT=/tmp/salt python3 tools/salt/rig.py hi lo     # people
SALT_MODELS=/path/to/unpacked/ SALT_OUT=/tmp/salt python3 tools/salt/place.py hi      # places, then again with lo
```
Copy the `.glb` and `.png` files into `assets/salt/<set>/` and import. Pictures with lit windows must keep
`process/fix_alpha_border=false`, or the paint under them is lost.

## Weight (drawn at 1560x720 on a computer, shadows included)
| Place | Before | Full | Light (browser) |
|---|---|---|---|
| Tinwake Cut | 361k triangles, 376 draws | 229k, 61 | 74k, 44 |
| Your deck | 361k, 333 | 224k, 65 | 76k, 47 |
| Commodore Slate | 392k, 334 | 231k, 73 | 65k, 53 |

Not yet run on a real phone.

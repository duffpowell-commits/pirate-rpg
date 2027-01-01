# The locked look, in the game

Duff locked the look on Dec 21, 2026 ("Lock it in") and on Dec 24 asked for the finished pieces in the
game ("get the art and assets you made into the game please"). A world carved out of old timber and
bone, left out in the weather. No outlines, no ink, no lanterns as decoration.

## What is carved and where it plays
| Piece | Where |
|---|---|
| The captain (Navigator kit, cutlass, horn, three faces) | the player, everywhere |
| The other six classes: a weapon, a hat and an outfit each, over the captain | the player, once a class is picked |
| Commodore Ness Slate (cane, cup, sneer and laugh) | the last fight |
| All eight crew (Iven, Sada, Tern, Eda, Pip, Hali, Lav, Moss), each with a head carved from their portrait | wherever they stand |
| Dolle, Linch and Soss, who have no portrait, each with a head of their own | their own shores |
| The bounty captain, carved from the portrait, and one plain face for the hands of the Fleet | their fights |
| Berrit Rook and Pell Stave, each with a head carved from their portrait | the quay duel and every fight with them |
| Storm deck, rails, ribs, mast, cannons, giant wave | your deck and every boarding fight |
| Frost harbour: three houses, bone gate, quay, boat, barrels, crates, cliffs | Tinwake Cut |
| Quay, gate, posts, cannons, wave | the pier of the Last Watch |
| The Oar Tax Cutter, the Limebank Ketch, the Copper Packet and the navy's cutter | at sea |
| Brine Ravel, the Chalkback Drake, the Hingewake Coil and the Wicker Beacon | the four hunts |
| Open water with waves, wakes and foam | between the ports (`scripts/salt/open_sea.gd`) |
| Eleven shores: 26 landmarks, the harbour's houses and goods again, frozen ground and a broken edge | every landing past Tinwake Cut (`assets/isles.json`) |
| Six ship rooms in one cut hull, and the thing you buy for each | below deck |
| The Copper Packet on open water | the title |
| A ring of dyed rope held by whale teeth | wherever you should stand |
| Commodore Ness Slate on rust red (Duff's pick, Jan 1, 2027) | the phone's home screen: `assets/launcher/`, a front, a back and a one-colour version |
| Boards, planks, both charts, the compass and the walking stick | every menu and button |
| Painted sky and sea | every carved place |

The sea bull is carved too. No such creature is in the game, so it stays out until Duff says otherwise.

## Stand-ins, on purpose
People with no model of their own wear finished pieces in other mixes: `looks` in `assets/pirate.json`.
The portraits are canon (Duff, Dec 29, 2026): a head follows its portrait, in human proportion, never the other way round.
Coats come in ten cuts: the captain's (long for the player, short for Pip), the navy's, and eight in `tools/salt/rig.py` COATS
(greatcoat, oilskin, smock, jerkin, parka, shawl, the hands' short jacket, Pell's boat cloak). A look borrows one, leaves its kit's own
coat off and dyes it (`tint.cut`); they are carved pale for that. The long blue coat stays the player's and bone white stays
the navy's (`test_salt_coats_have_different_cuts`). The class weapons in `scripts/pirate/weapon.gd` are plain shapes, but nobody sees
them: every class carries its carved one, and these only stand in if a class loses its outfit.

## How it fits together
- `scripts/salt/figure.gd`: a person. Scenes move and turn the node; it picks the clips itself.
- `scripts/salt/duel.gd`: reads the duel clock and asks for sword work. It never changes a rule. Also
  the fight camera, which swings just far enough that neither fighter hides the other.
- `scripts/salt/place.gd`, `weather.gd`, `look.gd`: a place, its sun, sky and sea, and which set to load.
- `scripts/salt/isle.gd`: lays out an island from loose pieces. `assets/isles.json` says what stands where, so a new
  shore is a few lines and no new art. A test keeps every mark clear.
  A dig clue names a thing on the shore, so a small carved piece stands at each dig and its landmark lines up with it.
  Move one and `test_salt_dig_clues_point_at_the_cache` says so.
- Two sets: `assets/salt/hi` (Android) and `lo` (browser). Each build carries only its own; `export_presets.cfg`
  leaves the other out. The browser and LOW graphics run no light or shadow pass (`Look.light()`), and LOW lets
  models go simple sooner (`Quality.LOD`). CI opens both finished builds and counts what is inside (`tools/test_export_art.sh`).
- Faces: `tools/salt/faces.py` gives each of the fifteen heads seven shapes (jaw, smile, grit, brows up, down and worried, blink) on
  the skin it was carved with; `faces.json` holds where its lips and lids run. `figure.gd` mixes them (`FEEL`), blinks, and talks when
  someone it knows stands near (`attend`). The captain and the commodore still swap whole heads.
- Monsters: `tools/salt/beasts.py` puts bones in the four, `tools/salt/make_beast_clips.gd` animates them into real clips
  (`assets/salt/beast_clips.res`: swim, rise, rear, snap, hurt, sink) and `scripts/salt/beast.gd` plays those. The sea fight only
  calls `drive`, `hurt` and `sink`; the rules never hear back. Drake, Coil and Beacon rear back in sight before a blow. The Brine
  Ravel can't be seen or hit while its blow is on the way: its warning is the pale wake, and it comes up biting.
- Fights: `scripts/salt/figure.gd` holds every move as a piece of a real clip (`MOVES`, with the second it touches; `BLOWS` for a
  rival's wind-ups). Which class uses which is data: `fight_moves` and `rival_moves` in `assets/pirate.json`. `scripts/salt/duel.gd`
  reads the rules' clock and lets every reaction wait for the blade that causes it (`lands_in`, `soon`). When the rules end a fight it
  is saved at once; `close` then plays the ending: down, up again, a salute. `_plant` keeps boots where they stand. A change here
  must pass `test_salt_moves_never_touch_the_rules`.
- Sea fights: `scripts/salt/gunnery.gd` draws the smoke, shot, splinters, rocking hulls and sinkings; `scripts/salt/puff.gd` is the
  one kind of burst (solid lumps, no see-through, fewer on LOW).
- Motion is the shared skeleton's real clips (Quaternius UAL 1 + 2, CC0), copied into `assets/salt/clips.res`
  by `tools/salt/make_clips.gd`. Coat tails, hair and scarf are spring bones.
- Every picture imports as Basis (`compress/mode=4`), so it stays squeezed in video memory. `Look.piece` keeps
  the last pieces used open, up to 48 MB of pictures. A test walks the whole set through it.
- `port_walk` and `deck_walk` in `assets/pirate.json` keep you on the planks, in chapter one and
  when you sail back to Tinwake Cut. Spans, spawns, marks and
  every fight number are what they were, and old saves open.
- `scripts/salt/board.gd` draws every panel and button from the pictures in `assets/salt/ui`, painted by
  `tools/salt/boards.py`. High contrast swaps them for plain black and white. The sea chart paints a low island where the
  game writes each name, so run it again if `islands` in `assets/pirate.json` moves.
- The charts have no drawn outlines, borders or grid: land, compass and hem are raised pieces, and light gives them their edges
  (`docs/renders/locked-look/charts_phone_high_low.jpg`).
- Buttons on the play screens stay `SafeFrame.APART` (30 units) from each other, and rows on a card at least 20 (Duff, Dec 29, 2026:
  they were too close together), at every text size.
  `test_salt_controls_reach_the_edges_of_a_wide_phone` and `test_salt_buttons_on_cards_have_room` measure it.
- `class_gear` in `assets/pirate.json` says what each class puts on and which of the captain's pieces it leaves off.

## Rebuild
Sculpts are baked files in the studio folder (`pirate-rpg/styles/models/salt-hi-lo-models.tgz` and
`salt-five-heads.tgz` (Dec 29, unpacked over the older faces), `salt-rooms-and-ten-heads.tgz` (Dec 29), `salt-eight-coats.tgz` (Dec 30), `salt-six-classes.tgz`, `salt-ships.tgz`, `salt-beasts.tgz` and `salt-islands.tgz`), about 150 MB, so they are not in this repo. Unpack them, then (numpy and pillow only):
```sh
SALT_MODELS=/path/to/unpacked/ SALT_OUT=/tmp/salt python3 tools/salt/rig.py hi lo     # people
SALT_MODELS=/path/to/unpacked/ SALT_OUT=/tmp/salt python3 tools/salt/place.py hi      # places, then again with lo
SALT_MODELS=/path/to/unpacked/ SALT_OUT=/tmp/salt python3 tools/salt/isles.py hi      # island pieces, then again with lo
SALT_MODELS=/path/to/unpacked/ SALT_OUT=/tmp/salt python3 tools/salt/rooms.py hi      # rooms and the ring, then again with lo
SALT_MODELS=/path/to/unpacked/ SALT_OUT=/tmp/salt python3 tools/salt/beasts.py hi     # monsters, then again with lo
python3 tools/salt/boards.py assets/salt/ui            # menus (needs scipy too)
python3 tools/salt/studio_mark.py                      # the approved studio mark without its black square (scipy)
```
Copy the `.glb` and `.png` files into `assets/salt/<set>/` and import. Pictures with lit windows must keep
`process/fix_alpha_border=false`, or the paint under them is lost.

## Weight (drawn at 1560x720 on a computer, shadows included)
| Place | Before | Full | Light |
|---|---|---|---|
| Tinwake Cut | 361k triangles, 376 draws | 229k, 61 | 74k, 44 |
| Your deck | 361k, 333 | 224k, 65 | 76k, 47 |
| Commodore Slate | 392k, 334 | 231k, 73 | 65k, 53 |

LOW on a phone draws the full set with the light paint and a higher LOD threshold: about 100k triangles at Tinwake Cut.

Not yet run on a real phone.

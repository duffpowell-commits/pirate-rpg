# The six review fixes (Dec 23, 2026)

Claude's fixes for the six must-fix items in the review of `bf944e9` (PR #1, comment 7957230862),
taken over from Codex on Vig's work order (7999865097). Placeholder art is untouched. Every number
below lives in `assets/pirate.json`; the text is draft until the writing lane sees it.

## What a player notices
1. **Your name and your price matter.** At three steps either way the ports call you loved or feared.
   Loved: easier talk and climbing checks, prices one silver lower, navy ships one plate weaker, rival
   ships one plate stronger. Feared: the reverse, and robbing a ship pays two silver more. A bounty past
   what a hunter was sent for adds up to three plates, faster volleys and a tougher captain. A bigger
   bounty also opens the three bigger sea jobs, which pay more, and recruits who sign on once your
   poster is known add one more to their rolls. Deck, sea and log show the same bounty.
   **Mates** argue when your name has moved four steps against them since they signed on, and leave at
   eight. You can hear each one out once, which buys four more steps. The four who value firm control
   don't just leave: they take up to three silver and add 30 to your bounty.
2. **Endings.** The words scroll; READ THE FINAL CREDITS and SAVE AND TITLE stay put under them at
   every text size, SMALL to HUGE. Other cards scroll too if big text outgrows the screen.
3. **Back and pause.** Android Back shuts the open card, or pauses. It never closes the game. The first
   duel pauses when the app loses focus. A crippled ship's choice pauses too, and comes back after.
   While paused, nothing under the card can act.
4. **Wide phones.** Buttons are pinned to their own edge, cards are centred, and notches are kept clear
   (`scripts/pirate/safe_frame.gd`, `card.gd`). At LARGE and HUGE a longer button moves its neighbour
   along instead of covering it.
5. **Fights.** A rival's set guard blocks every cut. The right answer to the warning opens them for two
   cuts: Rook is parried, Stave is dodged, bounty captains and the Commodore mix both. Tricks open them
   too. At sea every foe sails, closes or hangs back; guns reach 22 m both ways; the volley lands where
   you were heading, so turn or brake. A ship at rest loses two planks instead of one.
6. **Tests.** 28 new rule tests. `python3 tools/pirate_mutants.py` breaks the game 40 ways, the review's
   six first, and each break must turn its own named test red. `run_tests.gd -- --only=test_name` runs one.

## Choices Claude made that Duff may want to change
- Kind mates leave a feared captain and hard mates leave a loved one, after a warning.
- The deck price at the start of the sea is 130, not 660, so the ranks climb with the story.
- Losing a sea fight no longer makes you more feared.
- Mashing CUT now always loses a duel. A lost duel still only sends you back to try again.
- The Crown Ledger's hint now matches its rule (close in, but not under 8 m).

## After Codex's review of `9c11b0b` (Dec 23)
Codex found three gaps (PR #4, comment 8004970622), all real:
- An old deck save lost bounty at its next step (330 fell to 130). A price now only goes up, and sea saves
  from versions 1 and 2, which kept no price, get back what their finished chapters earned. Tested on saves
  written by the old builds themselves (`tests/saves/`).
- Back did nothing at a crippled ship, and the finale's CUT still worked while paused. A second look found that
  CHART, WANTED, TITLE and SEA JOBS could still act behind a card if something other than a finger set them off.
  Now no on-screen button does, under the pause card or any other.
- Vig played the duel and never landed a parry. The fight buttons only went off when the thumb lifted, which
  spent part of a 0.6 second warning. Swing, cut, parry, dodge and both broadsides now go off as it lands.
- Playing it in a browser showed the caption bar lying across PARRY each time a rival wound up, at every text
  size, and the big warning printed over the status text. Captions now sit between the stick and the buttons,
  and the warning sits under the text.
- The ending test stopped at LARGE while claiming the biggest size. There are four sizes, and HUGE was never
  tried. It now runs all four, all six endings and both canvases, with a finger on the glass.
  Doing that at HUGE also turned up buttons covering their neighbours at sea, in port and in the duel.

## Checked and not checked
- Checked: rule tests, all drawn runs, whole voyages by touch at a 19.5:9 canvas for all seven classes,
  HUGE text included. Duels and sea fights against careless and half-careful bots.
- **Notch: only pretended.** The tests give the layout a made-up notch. Nobody has seen what a real phone reports.
- Not checked: a real phone, an iPhone, sound by ear, real frame rates.

## Left alone on purpose (from the same review, not blocking)
- The first dock's banner can cover the camera.
- Spare Lantern's two choices may read backwards; one for the writers.
- Mate fates share two templates.
- **Length:** the story is still about 15 to 20 minutes, or 30 to 45 with everything (an estimate, not a
  playtest), against a 20-hour target. These fixes change how it plays, not how much there is.

## After Vig's play of fe4f995 (passed, Dec 23)

- The marks beside a chosen origin and class drew as empty boxes in a browser. Every mark in the game is now one
  its own font can draw, and a test reads all the scripts and words for any that isn't.
- At HUGE text SIGN AND WALK was cut off by the card. It and BACK TO TITLE now stay under the choices.
- The phone icon and the browser tab said Pirate RPG, the working name. They say Salt & Articles now. The package id
  and the save folder keep their old names on purpose, so nothing already installed or saved is lost.

## After a fresh read of the whole game, before main (Dec 23)

A reviewer who hadn't seen the earlier notes read all of it at `61e4fbe`. No crash and no dead end, but:

- **Saves could be lost.** On a full disk the game said "saved" and the voyage was gone; Codex fixed that in `48ed26b`.
  A kill at the wrong moment could leave only a temp file nobody looked for. That file is now found and used.
- **A damaged save, or one from a newer version, was written over without a word.** The game now stops on a card that
  says so. BACK TO TITLE changes nothing, and starting again moves the old file aside.
- NEW GAME asks before it ends a voyage. RETURN TO DECK asks before it takes the ship purse ashore.
- The update offer and the dev menu no longer open over a duel. The dev menu takes five fingers there, not three.
- A harbour that won't have you says why. The deck's chart marks every harbour you've walked, and uses the sea's names.
- Ship cards say what they pay, the two watch ships pay the 5 and 8 they were always meant to, a mend can't cost
  guard, and two class moments that did nothing now pay silver.
- The build video showed the starter template's test character. It now shows a Salt duel and a ship fight.
- A save that fails now says so on screen, once a minute at most.

Codex then found three gaps in that save work at `33c4f74`, and tracing them turned up a fourth. All closed:

- **CONTINUE checks the deck save before it goes to sea or to the last watch.** A newer version's save used to get past
  the title, and the way back to the deck wrote over it. The sea also refuses to write over a voyage it can't read.
- **A save recovered after a kill gets its real name back before the next save,** so a failed save can't cost it.
- **Setting files aside never replaces earlier ones** (`.kept`, `.kept2`, `.kept3`), and if a file can't be moved the
  game says so and starts nothing.
- **Starting the deck again keeps the sea and the last watch too.** They used to be wiped by the next new pirate.

## After the first public build (Dec 24)

- **The phone app was named "Salt package/name=".** The build step's `sed` read the "&" in the new name as an
  instruction. It is escaped now, and the build stops if the finished app's name isn't the game's name.
- **Settings > Credits carries Godot's license,** and OTHER LICENSES names every part inside the engine with its
  license, read from the engine itself. The last credits no longer call the game private.
- **A swipe that starts on a button now scrolls Settings.** It didn't, so CREDITS was nearly out of reach on a phone.

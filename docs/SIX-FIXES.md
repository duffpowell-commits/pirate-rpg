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
   every text size. Other cards scroll too if big text outgrows the screen.
3. **Back and pause.** Android Back shuts the open card, or pauses. It never closes the game. The first
   duel pauses when the app loses focus.
4. **Wide phones.** Buttons are pinned to their own edge, cards are centred, and notches are kept clear
   (`scripts/pirate/safe_frame.gd`, `card.gd`).
5. **Fights.** A rival's set guard blocks every cut. The right answer to the warning opens them for two
   cuts: Rook is parried, Stave is dodged, bounty captains and the Commodore mix both. Tricks open them
   too. At sea every foe sails, closes or hangs back; guns reach 22 m both ways; the volley lands where
   you were heading, so turn or brake. A ship at rest loses two planks instead of one.
6. **Tests.** 13 new rule tests. `python3 tools/pirate_mutants.py` breaks the game 20 ways, the review's
   six first, and every break must turn a test red.

## Choices Claude made that Duff may want to change
- Kind mates leave a feared captain and hard mates leave a loved one, after a warning.
- The deck price at the start of the sea is 130, not 660, so the ranks climb with the story.
- Losing a sea fight no longer makes you more feared.
- Mashing CUT now always loses a duel. A lost duel still only sends you back to try again.
- The Crown Ledger's hint now matches its rule (close in, but not under 8 m).

## Checked and not checked
- Checked: rule tests, all drawn runs, whole voyages by touch at a 19.5:9 canvas for all seven classes,
  largest text included. Duels and sea fights against careless and half-careful bots.
- Not checked: a real phone, an iPhone, sound by ear, real frame rates.

## Left alone on purpose (from the same review, not blocking)
- The first dock's banner can cover the camera.
- Save safety: the good save is deleted just before the new one is renamed, a newer-version sea save is
  overwritten, and NEW GAME replaces a voyage without asking.
- Spare Lantern's two choices may read backwards; one for the writers.
- The deck's CHART still says "Uncharted in this milestone". Mate fates share two templates.
- **Length:** the story is still about 15 to 20 minutes, or 30 to 45 with everything (an estimate, not a
  playtest), against a 20-hour target. These fixes change how it plays, not how much there is.

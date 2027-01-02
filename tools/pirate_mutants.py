#!/usr/bin/env python3
"""Break the game on purpose and make sure the rule tests notice.

Usage: python3 tools/pirate_mutants.py [jobs]     (default 4 at once; needs godot on PATH)
Each break is planted in its own throwaway copy of the working tree, never in the tree itself.
Last line is "PIRATE MUTANTS PASS (n caught)" or "PIRATE MUTANTS FAIL". Not part of tools/test.sh:
run it after touching the duel, sea, crew, ending or layout code, or their tests.
Why: Claude's review of bf944e9 planted the first six and all 40 tests still passed.
"""
import concurrent.futures, os, re, shutil, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = "scripts/pirate/"
# name, the test that must go red, file, find (must appear exactly once), put
BREAKS = [
    ("a distant dodge earns a counter", "test_salt_counter_needs_a_real_dodge", S + "voyage.gd", 'and _gap < float(rival_profile()["reach"])', ""),
    ("a counter gains no extra damage", "test_salt_counter_needs_a_real_dodge", S + "voyage.gd", ' + bonus\n\t\triposte = false', '\n\t\triposte = false'),
    ("a cut lands on press", "test_salt_blade_contact_has_weight", "scripts/salt/figure.gd", "if _t >= _touch and _contacts.has(_move_id):", "if _contacts.has(_move_id):"),
    # The review's six.
    ("shore dice secretly 2 harder", "test_salt_every_kind_of_check_rolls_what_it_shows", S + "nearwater_rules.gd", 'var passed:=total>=int(shown["target"])', 'var passed:=total>=int(shown["target"])+2'),
    ("class-moment dice secretly at -3", "test_salt_every_kind_of_check_rolls_what_it_shows", S + "nearwater_rules.gd", "var result:=Voyage.sample_check(shown,salt)", 'var rigged:=shown.duplicate(); rigged["bonus"]=int(shown["bonus"])-3\n\tvar result:=Voyage.sample_check(rigged,salt)'),
    ("sword hits on you do nothing", "test_salt_blows_and_volleys_do_damage_both_ways", S + "voyage.gd", "vigour = maxi(0,vigour-1)\n\t\tif", "vigour = maxi(0,vigour)\n\t\tif"),
    ("enemy volleys do nothing", "test_salt_blows_and_volleys_do_damage_both_ways", S + "nearwater_rules.gd", "hull=maxi(0,hull-planks)", "hull=maxi(0,hull)"),
    ("DOCK does nothing", "test_salt_dock_and_cut_buttons_work_in_the_real_scenes", S + "nearwater.gd", "func _dock() -> void:\n", "func _dock() -> void:\n\treturn\n"),
    ("CUT cannot hurt the Commodore", "test_salt_dock_and_cut_buttons_work_in_the_real_scenes", S + "finale.gd", "\tstory.strike(facing.length())\n", ""),
    # One or more for each of the other fixes.
    ("ports and foes ignore your name", "test_salt_name_changes_ports_prices_and_foes", S + "nearwater_rules.gd", 'func standing() -> String:\n', 'func standing() -> String:\n\treturn ""\n'),
    ("bounty brings no tougher hunters", "test_salt_bounty_brings_hunters_jobs_and_recruits", S + "nearwater_rules.gd", "\treturn steps\n", "\treturn 0\n"),
    ("bounty brings no better recruits", "test_salt_bounty_brings_hunters_jobs_and_recruits", S + "nearwater_rules.gd", '+int(favours.has(who+"::seasoned"))', ""),
    ("mates never react", "test_salt_mates_argue_leave_and_turn", S + "nearwater_rules.gd", "func crew_react() -> void:\n", "func crew_react() -> void:\n\treturn\n"),
    ("the sea forgets the deck's bounty", "test_salt_bounty_is_one_number", S + "nearwater_rules.gd", "\tbounty=maxi(bounty,posted)\n", "\tpass\n"),
    ("ending buttons scroll away with the text", "test_salt_endings_reachable_at_every_text_size", S + "finale.gd", 'paper.foot.add_child(Big.button("SAVE AND QUIT"', 'sheet.add_child(Big.button("SAVE AND QUIT"'),
    ("Back closes the game", "test_salt_back_and_focus_pause_the_first_duel", "project.godot", "config/quit_on_go_back=false\n", ""),
    ("the first duel runs on without you", "test_salt_back_and_focus_pause_the_first_duel", S + "spine.gd", "func _hold() -> void:\n", "func _hold() -> void:\n\treturn\n"),
    ("controls laid out for 1280 wide", "test_salt_controls_reach_the_edges_of_a_wide_phone", S + "safe_frame.gd", "var right := at.x >= SHEET.x*0.5", "var right := false"),
    ("the notch is ignored", "test_salt_controls_reach_the_edges_of_a_wide_phone", S + "safe_frame.gd", "\toffset_right = -clear.z\n", "\toffset_right = 0.0\n"),
    ("cuts go through a set guard", "test_salt_mashing_cut_never_wins_a_duel", S + "voyage.gd", "\t\tif not rival_open():\n", "\t\tif false:\n"),
    ("any answer opens any rival", "test_salt_rivals_ask_for_different_answers", S + "voyage.gd", 'elif slipped and wanted == "dodge":', "elif slipped:"),
    ("enemy ships are parked", "test_salt_blows_and_volleys_do_damage_both_ways", S + "nearwater_rules.gd", "\t_foe_sails(elapsed)\n", ""),
    ("resting in a fight is free", "test_salt_no_safe_standoff_at_sea", S + "nearwater_rules.gd", 'var planks:=int(rules["rest_planks"]) if absf(speed)<float(rules["rest_speed"]) else 1', "var planks:=0 if absf(speed)<float(rules[\"rest_speed\"]) else 1"),
    # From Codex's review of 9c11b0b.
    ("an old deck save loses its price", "test_salt_real_old_saves_keep_what_was_earned", S + "voyage.gd", "\tbounty = maxi(bounty,price)\n", "\tbounty = price\n"),
    ("an old sea save loses its chapters' price", "test_salt_real_old_saves_keep_what_was_earned", S + "nearwater_rules.gd", "\t\tif stories[int(chapter)]>=3: bounty=", "\t\tif false: bounty="),
    ("a volley in the air is lost on save", "test_salt_a_volley_in_the_air_survives_a_save", S + "nearwater_rules.gd", '\tvolley_live=bool(raw.get("volley_live",false))\n', "\tvolley_live=false\n"),
    ("Back does nothing at a crippled ship", "test_salt_back_at_a_crippled_ship_pauses", S + "nearwater.gd", "func _pause_help() -> void:\n", 'func _pause_help() -> void:\n\tif logbook.capture!="" and not logbook.boarding: return\n'),
    ("CUT works while the finale is paused", "test_salt_paused_means_paused", S + "finale.gd", "func _strike() -> void:\n\tif _held(): return\n", "func _strike() -> void:\n"),
    ("guns fire while the sea is paused", "test_salt_paused_means_paused", S + "nearwater.gd", "func _fire(side:String) -> void:\n\tif _held(): return\n", "func _fire(side:String) -> void:\n"),
    ("TITLE leaves from behind the pause card", "test_salt_paused_means_paused", S + "spine.gd", "\tif not _held(): _leave()\n", "\t_leave()\n"),
    ("SEA JOBS works behind an open card", "test_salt_paused_means_paused", S + "nearwater.gd", "func _jobs() -> void:\n\tif _held(): return\n", "func _jobs() -> void:\n\tif pause: return\n"),
    ("a parry waits for the thumb to lift", "test_salt_fight_buttons_answer_the_thumb_landing", S + "safe_frame.gd", "\ton_touch([attack,parry,dodge])\n", ""),
    ("the guns wait for the thumb to lift", "test_salt_fight_buttons_answer_the_thumb_landing", S + "nearwater.gd", "\t\tcanvas.on_touch([port_fire,starboard_fire])\n", ""),
    ("the warning prints over the words", "test_salt_warnings_and_captions_cover_nothing", S + "safe_frame.gd", "_shout.offset_top = under", "_shout.offset_top = 182.0"),
    ("captions lie across PARRY", "test_salt_warnings_and_captions_cover_nothing", S + "safe_frame.gd", "subs.keep_between(global_position.x+left,global_position.x+right)", "pass"),
    ("a short write counts as saved", "test_full_disk_preserves_save", "scripts/save_game.gd", " or FileAccess.get_file_as_bytes(tmp) != bytes:", ":"),
    ("a save caught between two names is lost", "test_salt_a_save_survives_a_kill", "scripts/save_game.gd", 'for file in [path, path + ".tmp"]:\n\t\tvar found', 'for file in [path]:\n\t\tvar found'),
    ("a recovered save is spent on the next one", "test_salt_a_recovered_save_is_not_spent_on_the_next_one", "scripts/save_game.gd", "\tif _parse(path).is_empty() and not _parse(tmp).is_empty():\n", "\tif false:\n"),
    ("setting aside twice loses the first", "test_salt_setting_aside_never_loses_a_file", "scripts/save_game.gd", "\t\tend = \".kept%d\" % n\n", "\t\tend = \".kept\"\n\t\tbreak\n"),
    ("a move that fails counts as done", "test_salt_setting_aside_never_loses_a_file", "scripts/save_game.gd", "\t\t\t\treturn false\n\t\t\tmoved", "\t\t\t\treturn true\n\t\t\tmoved"),
    ("a failed move leaves the set split", "test_salt_setting_aside_never_loses_a_file", "scripts/save_game.gd", "for pair in moved: DirAccess", "for pair in []: DirAccess"),
    ("CONTINUE skips the voyage check", "test_salt_continue_checks_the_voyage_before_going_to_sea", "scripts/title.gd", "\t\tif not Voyage.Rules.opens(state): state = {}\n", ""),
    ("the sea writes over a voyage it can't read", "test_salt_continue_checks_the_voyage_before_going_to_sea", S + "nearwater.gd", "\tif Voyage.opens(before):\n", "\tif not before.is_empty():\n"),
    ("starting the deck again throws the sea away", "test_salt_continue_checks_the_voyage_before_going_to_sea", S + "stuck_save.gd", "WHOLE if path == WHOLE[0] else [path]", "[path]"),
    ("the credits forget Godot's license", "test_salt_the_licenses_come_with_the_game", "scripts/settings_sheet.gd", "\tcol.add_child(_print(Engine.get_license_text()))\n", ""),
    ("the licenses push DONE off the screen", "test_salt_the_licenses_come_with_the_game", "scripts/settings_sheet.gd", "size.y - 370, 250, 600)", "size.y, 270, 900)"),
    ("buttons stop a swipe through Settings", "test_salt_a_swipe_reaches_the_end_of_settings", "scripts/settings_sheet.gd", "b.mouse_filter = Control.MOUSE_FILTER_PASS", "pass"),
    ("a swipe presses the button it starts on", "test_salt_a_swipe_reaches_the_end_of_settings", "scripts/settings_sheet.gd", "b.mouse_filter = Control.MOUSE_FILTER_PASS", "b.mouse_filter = Control.MOUSE_FILTER_PASS; b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS"),
    ("the licenses stop scrolling", "test_salt_the_licenses_come_with_the_game", "scripts/settings_sheet.gd", "\tbox.add_child(scroll)\n\tvar col := VBoxContainer.new()\n\tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL\n\tcol.add_theme_constant_override(\"separation\", UI.GAP)\n\tscroll.add_child(col)\n\treturn col", "\tbox.add_child(scroll)\n\tscroll.mouse_filter = Control.MOUSE_FILTER_IGNORE\n\tvar col := VBoxContainer.new()\n\tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL\n\tcol.add_theme_constant_override(\"separation\", UI.GAP)\n\tscroll.add_child(col)\n\treturn col"),
    ("an unreadable sea is started over", "test_salt_a_voyage_it_cannot_read_is_never_replaced", S + "nearwater.gd", "\tif StuckSave.caught(self,SAVE,raw,took): return\n", ""),
    ("NEW GAME ends a voyage without asking", "test_salt_new_game_asks_before_ending_a_voyage", S + "spine.gd", "if not has_save(): _sign(); return", "_sign(); return"),
    ("the ending fits every size but HUGE", "test_salt_endings_reachable_at_every_text_size", S + "finale.gd", 'paper.foot.add_child(Big.button("SAVE AND QUIT"', '(sheet if int(get_node("/root/Settings").get_value("text_size"))==3 else paper.foot).add_child(Big.button("SAVE AND QUIT"'),
    ("big buttons cover their neighbours", "test_salt_controls_reach_the_edges_of_a_wide_phone", S + "safe_frame.gd", "right = other.position.x-APART", "pass"),
    ("the frame keeps thrown-away buttons", "test_salt_controls_reach_the_edges_of_a_wide_phone", S + "safe_frame.gd", "return is_instance_valid(node) and not node.is_queued_for_deletion() and node.get_parent() == self", "return true"),
    ("something invisible covers the ending's buttons", "test_salt_endings_reachable_at_every_text_size", S + "finale.gd", "\tvar paper:=_paper(Vector2(954,620))\n", "\tvar paper:=_paper(Vector2(954,620))\n\toverlay.shade(Color(0,0,0,0))\n"),
]


def run(case):
    name, test, path, find, put = case
    box = tempfile.mkdtemp(prefix="mutant_")
    try:
        copy = os.path.join(box, "game")
        shutil.copytree(ROOT, copy, ignore=shutil.ignore_patterns(".git", "docs", "build", "node_modules", "marketing"))
        target = os.path.join(copy, path)
        text = open(target, encoding="utf-8").read()
        if text.count(find) != 1:
            return name, False, "the line to break is there %d times, not once" % text.count(find)
        open(target, "w", encoding="utf-8").write(text.replace(find, put))
        env = dict(os.environ, XDG_DATA_HOME=os.path.join(box, "data"))
        out = subprocess.run(["godot", "--headless", "--path", copy, "--script", "tests/run_tests.gd", "--", "--only=" + test],
                             env=env, capture_output=True, text=True, timeout=240)
        log = out.stdout + out.stderr
        if re.search(r"Parse Error|SCRIPT ERROR: Compile", log):
            return name, False, "the break does not compile, so it proves nothing"
        red = re.findall(r"^FAIL (\w+)", log, re.M)
        return name, test in red and "FAILED" in log, ", ".join(red) or "%s stayed green" % test
    finally:
        shutil.rmtree(box, ignore_errors=True)


def main():
    jobs = int(sys.argv[1]) if len(sys.argv) > 1 else 4
    missed = 0
    with concurrent.futures.ThreadPoolExecutor(jobs) as pool:
        for name, caught, why in pool.map(run, BREAKS):
            missed += not caught
            print("%s  %s  ->  %s" % ("caught" if caught else "MISSED", name, why), flush=True)
    print("PIRATE MUTANTS FAIL (%d missed)" % missed if missed else "PIRATE MUTANTS PASS (%d caught)" % len(BREAKS))
    sys.exit(1 if missed else 0)


main()

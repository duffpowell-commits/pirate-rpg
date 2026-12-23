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
# name, file, find (must appear exactly once), put
BREAKS = [
    # The review's six.
    ("shore dice secretly 2 harder", S + "nearwater_rules.gd", 'var passed:=total>=int(shown["target"])', 'var passed:=total>=int(shown["target"])+2'),
    ("class-moment dice secretly at -3", S + "nearwater_rules.gd", "var result:=Voyage.sample_check(shown,salt)", 'var rigged:=shown.duplicate(); rigged["bonus"]=int(shown["bonus"])-3\n\tvar result:=Voyage.sample_check(rigged,salt)'),
    ("sword hits on you do nothing", S + "voyage.gd", "vigour = maxi(0,vigour-1)\n\t\tif", "vigour = maxi(0,vigour)\n\t\tif"),
    ("enemy volleys do nothing", S + "nearwater_rules.gd", "hull=maxi(0,hull-planks)", "hull=maxi(0,hull)"),
    ("DOCK does nothing", S + "nearwater.gd", "func _dock() -> void:\n", "func _dock() -> void:\n\treturn\n"),
    ("CUT cannot hurt the Commodore", S + "finale.gd", "\tstory.strike(facing.length())\n", ""),
    # One or more for each of the other fixes.
    ("ports and foes ignore your name", S + "nearwater_rules.gd", 'func standing() -> String:\n', 'func standing() -> String:\n\treturn ""\n'),
    ("bounty brings no tougher hunters", S + "nearwater_rules.gd", "\treturn steps\n", "\treturn 0\n"),
    ("bounty brings no better recruits", S + "nearwater_rules.gd", '+int(favours.has(who+"::seasoned"))', ""),
    ("mates never react", S + "nearwater_rules.gd", "func crew_react() -> void:\n", "func crew_react() -> void:\n\treturn\n"),
    ("the sea forgets the deck's bounty", S + "nearwater_rules.gd", "\tbounty=maxi(bounty,posted)\n", "\tpass\n"),
    ("ending buttons scroll away with the text", S + "finale.gd", 'paper.foot.add_child(UI.button("SAVE AND TITLE"', 'sheet.add_child(UI.button("SAVE AND TITLE"'),
    ("Back closes the game", "project.godot", "config/quit_on_go_back=false\n", ""),
    ("the first duel runs on without you", S + "spine.gd", "func _hold() -> void:\n", "func _hold() -> void:\n\treturn\n"),
    ("controls laid out for 1280 wide", S + "safe_frame.gd", "var right := at.x >= SHEET.x*0.5", "var right := false"),
    ("the notch is ignored", S + "safe_frame.gd", "\toffset_right = -clear.z\n", "\toffset_right = 0.0\n"),
    ("cuts go through a set guard", S + "voyage.gd", "\t\tif not rival_open():\n", "\t\tif false:\n"),
    ("any answer opens any rival", S + "voyage.gd", 'elif slipped and wanted == "dodge":', "elif slipped:"),
    ("enemy ships are parked", S + "nearwater_rules.gd", "\t_foe_sails(elapsed)\n", ""),
    ("resting in a fight is free", S + "nearwater_rules.gd", 'var planks:=int(rules["rest_planks"]) if absf(speed)<float(rules["rest_speed"]) else 1', "var planks:=0 if absf(speed)<float(rules[\"rest_speed\"]) else 1"),
]


def run(case):
    name, path, find, put = case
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
        out = subprocess.run(["godot", "--headless", "--path", copy, "--script", "tests/run_tests.gd"],
                             env=env, capture_output=True, text=True, timeout=240)
        log = out.stdout + out.stderr
        if re.search(r"Parse Error|SCRIPT ERROR: Compile", log):
            return name, False, "the break does not compile, so it proves nothing"
        red = re.findall(r"^FAIL (\w+)", log, re.M)
        return name, bool(red) and "FAILED" in log, ", ".join(red) or "no test failed"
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

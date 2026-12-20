#!/bin/sh
# New process for the second leg; persisted saves are the only connection.
set -eu
shots=${1:-$(pwd)/docs/renders/pirate-m1}
data=$(mktemp -d)
trap 'rm -rf "$data"' EXIT
mkdir -p "$shots"
shots=$(cd "$shots" && pwd)
# Fresh title-only save directory for both orientations; keep the campaign save untouched.
for dimensions in 844x390 390x844; do
	title_data=$(mktemp -d)
	LOG=$(mktemp)
	if ! XDG_DATA_HOME="$title_data" timeout 60 xvfb-run -a -s "-screen 0 1280x900x24" godot --path . \
		--rendering-driver opengl3 --resolution "$dimensions" --script tests/salt_title_phone.gd \
		-- --shots="$shots" >"$LOG" 2>&1; then
		cat "$LOG"; rm -rf "$title_data"; rm -f "$LOG"; exit 1
	fi
	if grep -qE 'SCRIPT ERROR|TITLE PHONE FAIL' "$LOG" || ! grep -E '^TITLE PHONE PASS' "$LOG"; then
		cat "$LOG"; rm -rf "$title_data"; rm -f "$LOG"; exit 1
	fi
	rm -rf "$title_data"; rm -f "$LOG"
done
run() {
	LOG=$(mktemp)
	if ! XDG_DATA_HOME="$data" timeout 180 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . \
		--rendering-driver opengl3 --resolution 1280x720 --script tests/pirate_drawn_spine.gd \
		-- --pirate-thin-proof --shots="$shots" "$1" >"$LOG" 2>&1; then
		cat "$LOG"; rm -f "$LOG"; return 1
	fi
	grep -E "^PIRATE (DRAWN|STARTER COACH)" "$LOG" || { cat "$LOG"; rm -f "$LOG"; return 1; }
	if grep -qE 'SCRIPT ERROR|PIRATE DRAWN FAIL|Condition "child->data.parent != this"' "$LOG"; then
		cat "$LOG"; rm -f "$LOG"; return 1
	fi
	rm -f "$LOG"
}
run --checkpoint-only
run --resume-proof
echo "PIRATE VOYAGE DRAWN PASS (cold process resumed through credits)"

LOG=$(mktemp)
if ! XDG_DATA_HOME="$data" timeout 215 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . \
	--rendering-driver opengl3 --resolution 1280x720 --script tests/pirate_drawn_classes.gd \
	-- --shots="$shots" >"$LOG" 2>&1; then
	cat "$LOG"; rm -f "$LOG"; exit 1
fi
if grep -qE 'SCRIPT ERROR|PIRATE DRAWN FAIL|Condition "child->data.parent != this"' "$LOG"; then
	cat "$LOG"; rm -f "$LOG"; exit 1
fi
grep -E '^PIRATE (CLASS DRAWN|SEVEN CLASSES DRAWN)' "$LOG" || { cat "$LOG"; rm -f "$LOG"; exit 1; }
rm -f "$LOG"

# Draw both ocean encounters and all four ports; then re-open the region in a fresh process.
for voyage_arg in --region-new --region-resume; do
	LOG=$(mktemp)
	if ! XDG_DATA_HOME="$data" timeout 270 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . \
		--rendering-driver opengl3 --resolution 1280x720 --script tests/pirate_drawn_region.gd \
		-- --shots="$shots" "$voyage_arg" >"$LOG" 2>&1; then
		cat "$LOG"; rm -f "$LOG"; exit 1
	fi
	if grep -qE 'SCRIPT ERROR|PIRATE DRAWN FAIL|Condition "child->data.parent != this"' "$LOG"; then
		cat "$LOG"; rm -f "$LOG"; exit 1
	fi
	grep -E '^PIRATE NEARWATER (DRAWN|COLD)' "$LOG" || { cat "$LOG"; rm -f "$LOG"; exit 1; }
	rm -f "$LOG"
done
# Boarding and physical room upgrades, followed by a cold process resume.
for voyage_arg in --ship-new --ship-cold; do
	LOG=$(mktemp)
	if ! XDG_DATA_HOME="$data" timeout 270 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . \
		--rendering-driver opengl3 --resolution 1280x720 --script tests/pirate_drawn_ship.gd \
		-- --shots="$shots" "$voyage_arg" >"$LOG" 2>&1; then
		cat "$LOG"; rm -f "$LOG"; exit 1
	fi
	if grep -qE 'SCRIPT ERROR|PIRATE DRAWN FAIL|Condition "child->data.parent != this"' "$LOG"; then
		cat "$LOG"; rm -f "$LOG"; exit 1
	fi
	grep -E '^PIRATE SHIP (DRAWN|COLD)' "$LOG" || { cat "$LOG"; rm -f "$LOG"; exit 1; }
	rm -f "$LOG"
done

# Play one genuine arrival and all the physical story interactions in each new region.
for voyage_arg in --far-sound --morrow-reaches; do
	LOG=$(mktemp)
	if ! XDG_DATA_HOME="$data" timeout 285 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . \
		--rendering-driver opengl3 --resolution 1280x720 --script tests/pirate_drawn_far.gd \
		-- --shots="$shots" "$voyage_arg" >"$LOG" 2>&1; then
		cat "$LOG"; rm -f "$LOG"; exit 1
	fi
	if grep -qE 'SCRIPT ERROR|PIRATE DRAWN FAIL|Condition "child->data.parent != this"' "$LOG"; then
		cat "$LOG"; rm -f "$LOG"; exit 1
	fi
	grep -E '^PIRATE FAR DRAWN PASS' "$LOG" || { cat "$LOG"; rm -f "$LOG"; exit 1; }
	rm -f "$LOG"
done

# Use normally visible controls after a legal full-world checkpoint. True campaign seeds are separate.
for voyage_arg in --war=words --war=water --war=steel; do
	LOG=$(mktemp)
	if ! XDG_DATA_HOME="$data" timeout 265 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . \
		--rendering-driver opengl3 --resolution 1280x720 --script tests/pirate_drawn_finale.gd \
		-- --shots="$shots" "$voyage_arg" >"$LOG" 2>&1; then
		cat "$LOG"; rm -f "$LOG"; exit 1
	fi
	if grep -qE 'SCRIPT ERROR|PIRATE DRAWN FAIL|Condition "child->data.parent != this"' "$LOG"; then
		cat "$LOG"; rm -f "$LOG"; exit 1
	fi
	grep -E '^PIRATE NAVY (DRAWN|PERF|TOUCH)' "$LOG" || { cat "$LOG"; rm -f "$LOG"; exit 1; }
	rm -f "$LOG"
done

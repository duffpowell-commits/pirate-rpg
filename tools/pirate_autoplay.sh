#!/bin/sh
# New process for the second leg; persisted saves are the only connection.
set -eu
shots=${1:-$(pwd)/docs/renders/pirate-m1}
data=$(mktemp -d)
trap 'rm -rf "$data"' EXIT
mkdir -p "$shots"
shots=$(cd "$shots" && pwd)
run() {
	LOG=$(mktemp)
	if ! XDG_DATA_HOME="$data" timeout 180 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . \
		--rendering-driver opengl3 --resolution 1280x720 --script tests/pirate_drawn_spine.gd \
		-- --shots="$shots" "$1" >"$LOG" 2>&1; then
		cat "$LOG"; rm -f "$LOG"; return 1
	fi
	grep -E "^PIRATE DRAWN" "$LOG" || { cat "$LOG"; rm -f "$LOG"; return 1; }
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

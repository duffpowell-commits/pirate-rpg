#!/bin/sh
# Opens a finished build and counts the locked look inside it: every file of the set it should carry
# is there and loads, and nothing of the other set is.
# Usage: tools/test_export_art.sh <game.apk | index.pck> <hi | lo>
# The build's own files run untouched; tests/export_art_probe.gd reads them from outside. It compares
# with this checkout, so run it on the commit the build came from. Needs unzip and zip for an APK.
set -eu
BUILD=$1; WANT=$2
case $WANT in hi|lo) ;; *) echo "EXPORT ART FAIL: say hi or lo"; exit 1;; esac
test -f "$BUILD" || { echo "EXPORT ART FAIL: no build at $BUILD"; exit 1; }
REPO=$(cd "$(dirname "$0")/.." && pwd)
DIR=$(mktemp -d); LOG=$(mktemp)
trap 'rm -rf "$DIR" "$LOG"' EXIT
case $BUILD in
	*.apk)
		unzip -q "$BUILD" 'assets/*' -d "$DIR"
		(cd "$DIR/assets" && zip -q -0 -r ../pack.zip .)
		PACK=$DIR/pack.zip;;
	*) PACK=$(cd "$(dirname "$BUILD")" && pwd)/$(basename "$BUILD");;
esac
cd "$DIR"          # not the checkout, or the engine could find a missing file there
XDG_DATA_HOME="$DIR/data" timeout 120 godot --headless --main-pack "$PACK" --script "$REPO/tests/export_art_probe.gd" \
	-- "$REPO" "$WANT" > "$LOG" 2>&1 || true
grep -E "^(ok|FAIL|EXPORT ART)" "$LOG" || cat "$LOG"
grep -q "^EXPORT ART PASS" "$LOG" && ! grep -qE "^FAIL|SCRIPT ERROR" "$LOG" || { grep -E -A3 "SCRIPT ERROR|not found" "$LOG" | head -20; echo "the art in this build is not what it should be"; exit 1; }

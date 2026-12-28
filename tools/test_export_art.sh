#!/bin/sh
# Opens a finished build and counts the locked look inside it: every file of the set it should carry
# is there and loads, and nothing of the other set is.
# Usage: tools/test_export_art.sh <game.apk | index.pck> <hi | lo>
# The build's own files run untouched; tests/export_art_probe.gd reads them from outside. It compares
# with this checkout, so run it on the commit the build came from. Needs unzip and zip for an APK.
# It first tries itself on stand-in engines that go wrong, so it can't wave a broken run through.
set -eu
BUILD=$1; WANT=$2
case $WANT in hi|lo) ;; *) echo "EXPORT ART FAIL: say hi or lo"; exit 1;; esac
test -f "$BUILD" || { echo "EXPORT ART FAIL: no build at $BUILD"; exit 1; }
REPO=$(cd "$(dirname "$0")/.." && pwd)
DIR=$(mktemp -d); LOG=$(mktemp)
trap 'rm -rf "$DIR" "$LOG"' EXIT

# Runs an engine and says whether to believe it: it must end well by itself, its last word must be the
# pass line, and nothing before that may be a failure.
probe() {    # <seconds> <engine and its arguments...>
	limit=$1; shift; code=0
	XDG_DATA_HOME="$DIR/data" timeout "$limit" "$@" > "$LOG" 2>&1 || code=$?
	[ "$code" -eq 0 ] || { echo "the engine ended with $code"; return 1; }
	[ "$(grep -E '^(ok|FAIL|EXPORT ART)' "$LOG" | tail -1)" = "EXPORT ART PASS" ] || { echo "no pass line at the end"; return 1; }
	if grep -qE "^FAIL|SCRIPT ERROR" "$LOG"; then echo "a failure before the pass line"; return 1; fi
}

stand_in() {    # <what it does wrong, or nothing> <should pass: yes or no> <script>
	printf '#!/bin/sh\n%s\n' "$3" > "$DIR/engine"; chmod +x "$DIR/engine"
	if probe 2 "$DIR/engine" > /dev/null; then got=yes; else got=no; fi
	[ "$got" = "$2" ] || { echo "EXPORT ART FAIL: this check is blind to an engine that $1"; exit 1; }
}
stand_in "does nothing wrong" yes 'echo "ok   fine"; echo "EXPORT ART PASS"'
stand_in "passes, then crashes" no 'echo "EXPORT ART PASS"; exit 1'
stand_in "passes, then is killed" no 'echo "EXPORT ART PASS"; kill -9 $$'
stand_in "passes, then hangs" no 'echo "EXPORT ART PASS"; exec sleep 20'
stand_in "never gives a verdict" no 'echo "ok   fine"'
stand_in "fails a check and still says pass" no 'echo "FAIL one is missing"; echo "EXPORT ART PASS"'
stand_in "hits a script error" no 'echo "SCRIPT ERROR: no"; echo "EXPORT ART PASS"'
stand_in "goes on to fail" no 'echo "EXPORT ART PASS"; echo "EXPORT ART FAIL: 1"'
echo "ok   the check itself catches seven kinds of broken run"

case $BUILD in
	*.apk)
		unzip -q "$BUILD" 'assets/*' -d "$DIR"
		(cd "$DIR/assets" && zip -q -0 -r ../pack.zip .)
		PACK=$DIR/pack.zip;;
	*) PACK=$(cd "$(dirname "$BUILD")" && pwd)/$(basename "$BUILD");;
esac
cd "$DIR"          # not the checkout, or the engine could find a missing file there
why=$(probe 120 godot --headless --main-pack "$PACK" --script "$REPO/tests/export_art_probe.gd" -- "$REPO" "$WANT") && good=yes || good=no
grep -E "^(ok|FAIL|EXPORT ART)" "$LOG" || cat "$LOG"
[ "$good" = yes ] || { grep -E -A3 "SCRIPT ERROR|not found" "$LOG" | head -20; echo "the art in this build is not what it should be: $why"; exit 1; }

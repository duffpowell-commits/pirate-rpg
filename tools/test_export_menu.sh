#!/bin/sh
# Starts a finished build and checks no way in opens the testers' menu.
# Usage: tools/test_export_menu.sh <game.apk> [engine]
# The app's own files, untouched, run on Godot's Linux export engine of the same kind (the public
# phone app is a debug export, which is how the menu once got out). tests/export_menu_probe.gd is
# added from outside through override.cfg; nothing inside the build changes.
# Needs xvfb-run, unzip and the export templates (CI's android job has all three).
set -eu
APK=$1
VERSION=$(godot --version | sed -E 's/^([0-9]+(\.[0-9]+)+\.[a-z]+[0-9]*)\..*/\1/')
ENGINE=${2:-$HOME/.local/share/godot/export_templates/$VERSION/linux_debug.x86_64}
test -f "$ENGINE" || { echo "EXPORT MENU FAIL: no export engine at $ENGINE"; exit 1; }
PROBE=$(cd "$(dirname "$0")/../tests" && pwd)/export_menu_probe.gd
DIR=$(mktemp -d); DATA=$(mktemp -d); LOG=$(mktemp)
trap 'rm -rf "$DIR" "$DATA" "$LOG"' EXIT
unzip -q "$APK" 'assets/*' -d "$DIR"
test -f "$DIR/assets/project.binary" || { echo "EXPORT MENU FAIL: no game inside $APK"; exit 1; }
cp "$ENGINE" "$DIR/assets/salt.x86_64" && chmod +x "$DIR/assets/salt.x86_64"
printf '[autoload]\nExportMenuProbe="*%s"\n' "$PROBE" > "$DIR/assets/override.cfg"
cd "$DIR/assets"
XDG_DATA_HOME="$DATA" timeout 150 xvfb-run -a -s "-screen 0 1280x720x24" ./salt.x86_64 \
	--rendering-driver opengl3 --resolution 1280x720 -- --debug-export > "$LOG" 2>&1 || true
grep -E "^(ok|FAIL|EXPORT MENU)" "$LOG" || cat "$LOG"
grep -q "^EXPORT MENU PASS" "$LOG" && ! grep -qE "^FAIL|SCRIPT ERROR" "$LOG" || { grep -A3 "SCRIPT ERROR" "$LOG" | head -20; echo "a testers' menu check failed"; exit 1; }

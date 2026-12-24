#!/bin/sh
# Plays the whole flow with the autoplay bot and saves screenshots to docs/renders/, plus a 15 s landscape (16:9)
# gameplay clip (gameplay.mp4 in the same folder; needs ffmpeg, which CI has).
# Usage: tools/autoplay.sh [shots_dir]   (needs godot + xvfb-run; CI runs this on every push)
set -e
SHOTS=${1:-$(pwd)/docs/renders}
XDG=$(mktemp -d)
CLIP=$(mktemp -d)
XDG_DATA_HOME=$XDG timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . \
  --rendering-driver opengl3 --resolution 1280x720 -- --autoplay --shots="$SHOTS" --clip="$CLIP" 2>&1 | tee autoplay.log
rm -rf "$XDG"
if command -v ffmpeg >/dev/null && [ -f "$CLIP/fps.txt" ]; then
  ffmpeg -loglevel error -y -framerate "$(cat "$CLIP/fps.txt")" -i "$CLIP/f%04d.jpg" \
    -vf "fps=30,scale=1280:720:flags=lanczos,setsar=1" -c:v libx264 -pix_fmt yuv420p -crf 26 -movflags +faststart "$SHOTS/gameplay.mp4" \
    && echo "CLIP VIDEO $SHOTS/gameplay.mp4"
fi
rm -rf "$CLIP"
grep -q "^AUTOPLAY PASS" autoplay.log && ! grep -qE "^FAIL|^AUTOPLAY FAIL|SCRIPT ERROR" autoplay.log || { echo "autoplay failed"; exit 1; }

# Keep the starter's engine fixtures, then drive the real campaign as a new player.
tools/pirate_autoplay.sh "$SHOTS/pirate-m1"

# The build video shows Salt, not the starter's test character (which the first run above still checks).
if command -v ffmpeg >/dev/null; then
  REEL=$(mktemp -d)
  XDG_DATA_HOME="$REEL" timeout 280 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
    --resolution 1280x720 --fixed-fps 30 --write-movie "$REEL/salt.avi" --script tests/salt_clip.gd >"$REEL/log" 2>&1 || true
  if ! grep -q "^SALT CLIP PASS" "$REEL/log" || grep -q "SCRIPT ERROR" "$REEL/log"; then cat "$REEL/log"; rm -rf "$REEL"; echo "clip failed"; exit 1; fi
  ffmpeg -loglevel error -y -i "$REEL/salt.avi" -an -c:v libx264 -pix_fmt yuv420p -crf 26 -movflags +faststart "$SHOTS/gameplay.mp4"
  grep "^SALT CLIP PASS" "$REEL/log"
  rm -rf "$REEL"
fi

# cap.sh <repo> <prefix> <tier> <moments>
D=$(mktemp -d); cd $1; XDG_DATA_HOME=$D timeout 110 xvfb-run -a -s "-screen 0 1600x800x24" godot --path . --rendering-driver opengl3 --resolution 1560x720 --script /home/user/art/cap.gd -- /home/user/art/shots $2 $3 $4 2>&1 | grep -E "^OK|^battle|SCRIPT|res:|ERROR.*(shader|Shader)|at: .*gd" | head -20; rm -rf $D

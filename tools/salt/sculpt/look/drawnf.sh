# drawn.sh <name> <script> <args...>
N=$1; S=$2; shift 2; cd /home/user/salt-faces; D=${DATA:-$(mktemp -d)}; mkdir -p /tmp/dr/$N; A=$(date +%s)
XDG_DATA_HOME=$D timeout 290 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script tests/$S -- --shots=/tmp/dr/$N "$@" > /tmp/dr/$N.log 2>&1; R=$?
echo "$N exit $R $(( $(date +%s)-A ))s"; grep -E "^PIRATE|DRAWN FAIL|SCRIPT ERROR" /tmp/dr/$N.log | sort | uniq -c | head -12

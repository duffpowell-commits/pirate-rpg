# bash all6.sh hi|lo <scale: 1 = final size, 4 = quick look>     every piece at its own budget
t=$1; d=${2:-1}; b(){ f=$1; r=$2; shift 2; for x in "$@"; do echo "$f $((r/d)) $x"; done; }
if [ $t = hi ]; then L=$(b .42 2048 hero villain beast; b .48 1024 head headc head_shout head_hurt headc_laugh; b .5 2048 rails6 props6 harb quayp; b 1 2048 deck6 quay6; b .16 2048 wave6; b .6 1024 cliffs)
else L=$(b .17 1024 hero villain; b .28 1024 beast; b .17 512 head headc head_shout head_hurt headc_laugh; b .19 1024 rails6 props6 harb quayp; b .5 1024 deck6 quay6; b .05 1024 wave6; b .2 512 cliffs); fi
export NUMBA_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 LODTAG=$t; s=$(date +%s)
echo "$L" | xargs -P4 -L1 sh -c 'LOWF=$0 LOWRES=$1 timeout 1500 python3 p6.py $2 $1 > ../out/log_${LODTAG}_$2 2>&1 || echo FAIL $2; grep -h "DONE\|Error" ../out/log_${LODTAG}_$2'
echo ALL $t $(($(date +%s)-s))s

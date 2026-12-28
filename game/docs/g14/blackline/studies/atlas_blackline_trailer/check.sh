# bash check.sh [rules] [only,prefixes] : builds the groups with clear.gd in 9 parts at once and measures them with the Rust checker
cd "$(dirname "$0")"; W="$(cygpath -m "$PWD")"; N=9; rm -f groups_*.bin groups_*.log
for i in $(seq 0 $((N-1))); do Godot_v4.7.2-stable_win64_console.exe --headless --quit-after 2 --path ../G13_Dev/wt/game -s "$W/clear.gd" -- "$W/groups_$i.bin" $i $N $2 > groups_$i.log 2>&1 & done; wait
for i in $(seq 0 $((N-1))); do if ! grep -q "CLEAR OK" groups_$i.log || grep -q "ERROR" groups_$i.log; then echo "PART $i FAILED"; grep -E "ERROR|\.gd:|at:" groups_$i.log | head -12; exit 1; fi; done
cat groups_*.bin > groups.bin; rm -f groups_*.bin groups_*.log; echo "built $SECONDS s"
clear/target/release/clear.exe groups.bin "${1:-rules.txt}"; echo "done $SECONDS s"

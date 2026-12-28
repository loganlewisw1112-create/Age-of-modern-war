# bash lifevid.sh <clip>... : full videos (both passes) and the clip page
for c in "$@"; do python -I big2.py $c 0 2>&1 | tail -3 && python -I big2.py $c 1 2>&1 | tail -3; done
python -I gallery.py

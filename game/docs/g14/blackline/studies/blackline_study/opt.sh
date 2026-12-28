cd "$(dirname "$0")"
for p in low aim; do echo "x3_${p}_%.png --k=3 --ss=5 --rows=0,1,7 --pose=$p"; echo "d2_${p}_%.png --k=2.6 --ss=5 --rows=0,1,7 --pose=$p"; done | xargs -P 4 -L 1 bash -c 'bash go.sh "$@" < /dev/null' _

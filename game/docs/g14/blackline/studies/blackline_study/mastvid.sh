# MW=3 bash mastvid.sh <clip>... : Mastodon clips, both passes with MW workers (the other session keeps the rest), then the clip page
set -o pipefail
for c in "$@"; do python -I mastbig.py $c 0 2>&1 | tail -3 || exit 1; python -I mastbig.py $c 1 2>&1 | tail -3 || exit 1; done

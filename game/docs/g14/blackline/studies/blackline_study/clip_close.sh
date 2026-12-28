# clip.sh <clip> : renders all frames of a clip, 6 jobs at a time. Close-up side view at 100 frames a second (gives real slow motion),
# close-up front view and all 8 directions at 3x sprite detail at 25 frames a second.
cd "$(dirname "$0")"; C=$1; mkdir -p out/$C; export TMO=560
{ for i in $(seq 0 20 220); do echo "$C/side_&.png --clip=$C --step=0.01 --from=$i --to=$((i+20)) --rows=7 --k=9 --ss=1 --px=0.40"; done
  for i in 0 20 40; do echo "$C/front_&.png --clip=$C --from=$i --to=$((i+20)) --rows=0 --k=9 --ss=1 --px=0.45"; done
} | xargs -P 6 -L 1 bash -c 'bash go.sh "$@" < /dev/null' _

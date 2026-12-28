# clip.sh <clip> : renders all frames of a 3.2 s clip, 6 jobs at a time. Side close-up at 50 frames a second (real slow motion),
# front close-up and all 8 directions at 3x sprite detail at 25 frames a second.
cd "$(dirname "$0")"; C=$1; mkdir -p out/$C; export TMO=560
{ for i in $(seq 0 20 140); do echo "$C/side_&.png --clip=$C --step=0.02 --from=$i --to=$((i+20)) --rows=7 --k=9 --ss=1 --px=0.40"; done
  for i in 0 20 40 60; do echo "$C/front_&.png --clip=$C --from=$i --to=$((i+20)) --rows=0 --k=9 --ss=1 --px=0.45"; done
  for r in 0 1 2 3 4 5 6 7; do for i in 0 20 40 60; do echo "$C/s%_&.png --clip=$C --from=$i --to=$((i+20)) --rows=$r --k=3 --ss=6"; done; done
} | xargs -P 6 -L 1 bash -c 'bash go.sh "$@" < /dev/null' _

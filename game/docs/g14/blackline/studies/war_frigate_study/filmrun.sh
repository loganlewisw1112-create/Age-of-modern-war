# bash filmrun.sh <story> <threads> <shot> ...   every shot in full size, packed to video as soon as it is done
cd "/c/Users/logan/Downloads/Age of Modern War/war_frigate_study"; s=$1; th=$2; shift 2
for n in "$@"; do
  py -3.13 -I film.py $s $n w=1920 h=1080 ss=2 threads=$th | cut -c1-200
  ffmpeg -v error -y -framerate 24 -i "out/film/${s}_$n/%04d.png" -c:v libx264 -crf 13 -preset fast -pix_fmt yuv420p "out/film/${s}_$n.mp4" && ls out/film/${s}_$n | wc -l && rm -f out/film/${s}_$n/0*.png
done; echo DONE $s

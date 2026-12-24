# renders every still, 6 at a time (about a minute)
cd "$(dirname "$0")"
{ for p in low aim; do
  for r in 0,1 2,3 4,5 6,7; do echo "f_${p}_%.png --k=11 --ss=1 --rows=$r --pose=$p"; done
  echo "x1_${p}_%.png --k=1 --ss=6 --pose=$p"; echo "x2_${p}_%.png --k=2 --ss=6 --pose=$p"
  for r in 0,1,2,3 4,5,6,7; do echo "x3_${p}_%.png --k=3 --ss=6 --rows=$r --pose=$p"; done; done
  echo "big_low_%.png --k=30 --ss=1 --rows=0 --pose=low"; echo "big_aim_%.png --k=30 --ss=1 --rows=7 --pose=aim"
  echo "enf1_%.png --k=1 --ss=6 --rows=0 --unit=enforcer --fig=$(pwd -W | sed 's/ /~/g')/out/fig.png"; echo "enf11_%.png --k=11 --ss=1 --rows=0 --unit=enforcer"
} | xargs -P 6 -L 1 bash -c 'a=("${@//\~/ }"); bash go.sh "${a[@]}" < /dev/null' _

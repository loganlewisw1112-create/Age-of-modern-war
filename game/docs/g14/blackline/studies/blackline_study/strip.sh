#!/bin/bash
# strip.sh <clip> : 12 frames of each view -> out/sl_side.png, out/sl_front.png, and a copy under 30 MB -> out/send/<clip>.mp4
C=$1; V=final/video/${C}_side.mp4; W=final/video/${C}_closeup.mp4; mkdir -p out/send
R=$(python -I -c "print(12/float('$(ffprobe -v error -show_entries format=duration -of csv=p=0 $V)'))")
ffmpeg -v error -y -i $V -vf "fps=$R,scale=620:-1,tile=3x4" -frames:v 1 out/sl_side.png &
ffmpeg -v error -y -i $W -vf "fps=$R,crop=iw:ih/2:0:ih/2,scale=620:-1,tile=3x4" -frames:v 1 out/sl_front.png &
if [ $(stat -c %s $W) -gt 29000000 ]; then ffmpeg -v error -y -i $W -c:v libx264 -crf 24 -preset veryfast -threads 4 -pix_fmt yuv420p -movflags +faststart out/send/$C.mp4 & else cp $W out/send/$C.mp4; fi
wait; ls -la out/send/$C.mp4 | awk '{print $5,$9}'; tail -1 out/shipworker.log

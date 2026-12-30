#!/bin/bash
# From the repo root, render the guides once and composite both appearances.
set -eu
out=../scratch/v3
mkdir -p "$out"
blender -b -t 4 -P design/v3/studio.py -- app
for lift in chest leg row ham shoulder curl crunch lat incline hip dip fly calf; do
  cp "$out/${lift}12.png" "GymLog/Resources/$lift.png"
  for mode in dark light; do
    bg=0x23252B
    suffix=""
    if [[ $mode == light ]]; then bg=0xF0F1F3; suffix=Light; fi
    ffmpeg -y -loglevel error -framerate 12 -i "$out/$lift%02d.png" \
      -filter_complex "color=c=$bg:s=480x480:r=12[bg];[bg][0:v]overlay=shortest=1,hqdn3d=6:5:5:4,bilateral=sigmaS=2.5:sigmaR=0.21,split[a][b];[b]trim=start_frame=1:end_frame=18,reverse,setpts=PTS-STARTPTS[c];[a][c]concat=n=2:v=1:a=0,fps=12[v]" \
      -map '[v]' -c:v libx264 -threads 3 -pix_fmt yuv420p -crf 16 -movflags +faststart "GymLog/Resources/$lift$suffix.mp4"
  done
done

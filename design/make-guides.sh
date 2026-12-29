#!/bin/bash
set -eu
mkdir -p ../scratch/poses
blender -b -t 4 -P design/guides.py -- $(seq 0 18) > ../scratch/guideslog 2>&1
for name in leg row ham shoulder curl crunch lat incline hip dip fly calf; do
 ffmpeg -loglevel error -y -framerate 12 -i "../scratch/poses/$name%02d.png" -filter_complex '[0:v]format=yuv444p,hqdn3d=8:6:6:6,bilateral=sigmaS=2:sigmaR=0.1,eq=contrast=1.1:brightness=0.02:saturation=1.16,split[a][b];[b]trim=start_frame=1:end_frame=18,reverse,setpts=PTS-STARTPTS[c];[a][c]concat=n=2:v=1:a=0,fps=12[v]' -map '[v]' -c:v libx264 -pix_fmt yuv420p -crf 17 -movflags +faststart "GymLog/Resources/$name.mp4"
 ffmpeg -loglevel error -y -ss 0.75 -i "GymLog/Resources/$name.mp4" -frames:v 1 "GymLog/Resources/$name.png"
done

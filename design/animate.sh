#!/bin/bash
set -eu
mkdir -p ../../scratch/frames
blender -b -t 4 -P press.py -- $(seq 0 36) > ../../scratch/renderlog 2>&1
ffmpeg -loglevel error -y -framerate 24 -i ../../scratch/frames/%03d.png -vf 'format=yuv444p,hqdn3d=6:5:5:5,bilateral=sigmaS=2:sigmaR=0.075,eq=contrast=1.1:brightness=0.02:saturation=1.2,scale=540:540' -c:v libx264 -crf 14 -pix_fmt yuv420p ../../scratch/half.mp4
ffmpeg -loglevel error -y -i ../../scratch/half.mp4 -filter_complex '[0:v]split[a][b];[b]trim=start_frame=1:end_frame=36,reverse,setpts=PTS-STARTPTS[c];[a][c]concat=n=2:v=1:a=0[v]' -map '[v]' -c:v libx264 -pix_fmt yuv420p -crf 16 -movflags +faststart Chest-press.mp4
ffmpeg -loglevel error -y -i Chest-press.mp4 -frames:v 1 -ss 0.58 demo.png
ffmpeg -loglevel error -y -i Chest-press.mp4 -filter_complex 'fps=18,scale=378:378:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse=dither=bayer:bayer_scale=3' -loop 0 Chest-press.gif

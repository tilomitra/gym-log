#!/bin/bash
# Run from the repository root. Use --encode-only to reuse the 1200px renders.
set -eu
out=../scratch/v3/app
resources=GymLog/Resources
mkdir -p "$out" "$resources/Thumbnails"
encode_only=false
if [[ ${1:-} == --encode-only ]]; then encode_only=true; shift; fi
if [[ $# -eq 0 ]]; then set -- chest leg row ham shoulder curl crunch lat incline hip dip fly calf hack rdl extension bench lateral hammer squat deadlift barbench bentrow chestrow overhead split stretchfold stretchquad stretchsquat stretchhip stretchdog stretchcat stretchthread stretchbutterfly stretchwide stretchfour stretchchild; fi
if ! $encode_only; then blender -b -t 4 -P design/v3/studio.py -- app "$@"; fi
for lift in "$@"; do
  for i in 0{0..9} 1{0..8}; do test -s "$out/$lift$i.png"; done
  # Resample premultiplied colors to avoid dark edges around the transparent rig.
  ffmpeg -y -loglevel error -filter_threads 2 -i "$out/${lift}12.png" \
    -vf 'format=gbrap,premultiply=inplace=1,scale=192:192:flags=lanczos,unpremultiply=inplace=1,format=rgba' \
    -frames:v 1 -threads 2 "$out/$lift-thumb.png"
  # Finish each encode before replacing bundled media.
  for mode in dark light; do
    bg=0x23252B
    suffix=""
    if [[ $mode == light ]]; then bg=0xF0F1F3; suffix=Light; fi
    # Denoise during rendering so neither moving edges nor fine details get blurred here.
    ffmpeg -y -loglevel error -filter_complex_threads 2 -threads 2 -framerate 12 -i "$out/$lift%02d.png" \
      -filter_complex "color=c=$bg:s=1200x1200:r=12[bg];[bg][0:v]overlay=shortest=1:format=rgb,format=yuv420p,split[a][b];[b]trim=start_frame=1:end_frame=18,reverse,setpts=PTS-STARTPTS[c];[a][c]concat=n=2:v=1:a=0,fps=12[v]" \
      -map '[v]' -c:v libx264 -threads 3 -pix_fmt yuv420p -crf 15 -movflags +faststart "$out/$lift$suffix.mp4"
  done
  mv "$out/$lift.mp4" "$out/${lift}Light.mp4" "$resources/"
  cp "$out/${lift}12.png" "$resources/$lift.png"
  mv "$out/$lift-thumb.png" "$resources/Thumbnails/$lift.png"
done

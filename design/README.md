# Gym Log design study • Carbon

The Carbon files contain the revised dark design. The original files without the Carbon suffix are preserved for comparison. The review files use fictional data and cover the iPhone design only. Open Gym-Log-Carbon.pdf in a reader that supports internal links. Start on Full Body A, tap Start workout and use Log set three times. How to opens a static view of the exercise. On set three, the steppers demonstrate one change in either direction. View progress opens the sample chart. The other routines are previews. The mockup does not save workouts or run a live timer.

Gym-Log-Carbon.gif shows a short loop in the set view and a second loop in the guide. Chest-press.mp4 is the separate 3D exercise study. The movement is illustrative and machine geometry will vary.

## Reproduce the design

Run from this directory with Blender 4.3, FFmpeg, Python 3, ReportLab and PyMuPDF. Fonts are Inter and Barlow Condensed from Google Fonts. The first run downloads the TTFs to the ignored .fonts folder. Temporary frames are written to ../../scratch.

```sh
blender -b -P cover.py
bash animate.sh
python mockup.py --motion
ffmpeg -loglevel error -y -i Gym-Log-Carbon.mp4 -filter_complex 'fps=12,split[a][b];[a]palettegen[p];[b][p]paletteuse=dither=bayer:bayer_scale=4' -loop 0 Gym-Log-Carbon.gif
```

To rebuild only the PDF and static PNG with the included cover and demo frame, run `mkdir -p ../../scratch && python mockup.py`.

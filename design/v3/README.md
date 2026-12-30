# Gym Log design review

Open Gym-Log-Prototype.pdf in a viewer that supports internal links. The sun or moon on Train switches themes. Start Full Body A, log two sets and skip each rest. Increase the third set to 95 lb, log it, skip rest, then tap Finish to preview the sample recap and progress views. The four PNG boards show the key screens side by side. Gym-Log-Motion.mp4 shows the chest press animation and transition to rest.

The PDF uses linked sample screens. Weight and rep adjustments cover a small range, and changes do not persist across the whole session. Timers, playback, and the final workout totals are illustrative. No SwiftUI views or stored workout data are changed.

## Rebuild

Run from this folder with Blender, Python with ReportLab and PyMuPDF, and FFmpeg with libx264. The first run downloads fonts from Google Fonts. Intermediate renders go to a scratch directory beside the repository.

```sh
blender -b -t 4 -P studio.py -- still
blender -b -t 4 -P studio.py -- loop
blender -b -t 4 -P award.py
python draw.py
python motion.py
```

The PDF build checks link destinations and walks the sample flow in both themes.

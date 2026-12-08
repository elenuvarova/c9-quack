# Programmer duck sketch probe

Status: PixelLab was not available to Junie in this session, so no candidate images or contact sheet have been generated. Do not treat this brief as evidence that an image exists.

## Prompt for PixelLab

Create eight separate pixel-art concept sprites of the same small rubber duck programmer. Each file must be exactly 32×32 pixels, RGBA with a transparent background, with the whole character inside the canvas and at least one transparent pixel of margin. Show the duck in side view, facing right, with a readable yellow duck head, orange beak, dark glasses, and a hoodie. Keep the silhouette bold and legible at native size, use a small restrained palette, and avoid gradients, anti-aliasing, shadows, text, interface elements, logos, and references to existing characters or brands. These are rough sketches for a grey-box game prototype, not final art.

Keep the pose, view, and character identity consistent across the eight options. Vary only the hoodie silhouette and colour, glasses shape, hood details, and deadpan expression. Export them as separate files named `duck-01.png` through `duck-08.png` in this directory; do not combine them into a single sprite sheet.

## Build and review the sheet

After the eight files exist, create a 4-column nearest-neighbour contact sheet:

```sh
godot --headless --path . -s tools/contact_sheet.gd -- docs/img/probe-2/sheet.png 4 4 docs/img/probe-2/duck-01.png docs/img/probe-2/duck-02.png docs/img/probe-2/duck-03.png docs/img/probe-2/duck-04.png docs/img/probe-2/duck-05.png docs/img/probe-2/duck-06.png docs/img/probe-2/duck-07.png docs/img/probe-2/duck-08.png
```

Open `docs/img/probe-2/sheet.png` for Elena to review. After she chooses a sketch, copy only that PNG to `assets/sprites/sketch/duck.png`; the game loads it if present and keeps drawing the current shapes if it is absent. Mark the selected image as a temporary sketch in `assets/ASSETS.md`, not as final art.

## How to get the files

Either connect PixelLab to Junie, or run the prompt through Claude in Air and place the eight exported PNGs in this directory. Do not reuse credentials from another tool or account.
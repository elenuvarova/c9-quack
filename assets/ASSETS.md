# Assets

Code in this repository is MIT-licensed (see `/LICENSE`). Art and audio in `assets/` are listed here with their source and licence.

Sprites: a concept is drawn in Higgsfield, converted to pixel art and animated in PixelLab, then the background is cut out and a 1 px light rim is added by a small script. Both services allow commercial use of outputs and forbid using them to train AI models.

| File | Source | Licence |
|---|---|---|
| `assets/sprites/duck-idle.png` | Higgsfield concept (job 91d39a0d) → PixelLab `image_to_pixelart` 64×64 (job 5de01e60); background cut out, 1 px light rim added by script | Generated for this project on Elena's paid plans. Higgsfield ToU §4.4 and PixelLab ToS: outputs may be used commercially, not to train AI models. Approved by Elena as final art on 8 Dec 2026 |
| `assets/sprites/duck-walk.png` | `duck-idle` animated in PixelLab `animate_image_pixminimax`, 8 frames (job 2dc6d7c2); rim added | Same as above |
| `assets/sprites/duck-quack.png` | `duck-idle` animated in PixelLab `animate_image`, 8 frames (job 182e9c6b); rim added | Same as above |
| `assets/sprites/beetle-{s,m,l}.png`, `squiggle-{s,m,l}.png`, `semicolon-{s,m,l}.png` | Higgsfield concepts (jobs c23a8784, 907d80d2, 0c141610) → PixelLab `image_to_pixelart` at three sizes; m and l animated with `animate_image_pixminimax`, 4 frames (jobs 1837c422, 206160ab, 2fd25ac3, f861cef9, 01579a55, d28c97c0); background cut out, rim added | Same as above |
| `assets/sprites/cursor.png` | Higgsfield concept (job b03eaa84) → PixelLab `image_to_pixelart` 40×40 (job fa492778), animated 4 frames (job b3168022); rim added | Same as above |
| `assets/sprites/life.png` | Higgsfield duck concept → PixelLab `image_to_pixelart` 20×20 (job ba2fa7a7); rim added; hoodie recoloured to the duck's purple (`#762e7f`) on 9 Dec 2026 so it reads at a distance | Same as above |
| `assets/fonts/monogram.ttf` | datagoblin, https://datagoblin.itch.io/monogram (v1.1.0, downloaded from the author's page 8 Dec 2026) | CC0 1.0 (public domain), as stated on the author's page |
| `assets/fonts/PressStart2P-Regular.ttf` | CodeMan38, Press Start 2P (file from google/fonts `ofl/pressstart2p`) | SIL OFL 1.1, Reserved Font Name "Press Start 2P"; licence in `assets/fonts/PressStart2P-OFL.txt` |
| `assets/sprites/duck-eat.png`, `duck-hurt.png` | `duck-idle` animated in PixelLab `animate_image`, 8 frames each (jobs 3cecb352, 9b53657a); rim added | Same as `duck-idle.png` |
| `assets/sprites/null-{s,m,l}.png` | Higgsfield concept (job 56283838) → PixelLab `image_to_pixelart` at three sizes (jobs 4190139a, 1ded6803, 610ce7eb); rim added | Same as `duck-idle.png` |
| `assets/sprites/feature.png` | Higgsfield concept (job 5e73195a) → PixelLab `image_to_pixelart` 32×32 (job 003fc866), animated 4 frames (job 6d8b4cf7); rim added | Same as `duck-idle.png` |
| `assets/sprites/bubble.png` | Higgsfield concept (job 790b3809) → PixelLab `image_to_pixelart` 98×48 (job 2103e9a5); rim added; the game draws "Got a min?" on it | Same as `duck-idle.png` |
| `assets/audio/sfx/*.wav` (15 effects: quack_small, quack_big, squeak, charge, knock, eat, feature, hurt, warning, notification, build_passed, build_failed, workday_over, blip, confirm) | PixelLab `create_sound_effect`, 8 Dec 2026; leading and trailing silence trimmed, levels evened, mono 22.05 kHz by script | Generated for this project on Elena's PixelLab plan; commercial use allowed, not for training AI models. Part of the PixelLab final-asset decision of 8 Dec 2026 |
| `assets/audio/sfx/combo.wav` | Four rising notes computed by `tools/make_combo_sound.py`, 23 Dec 2026 | Made for this project; no outside source |
| `assets/audio/music/gameplay.mp3` | PixelLab `create_music`, "Quack gameplay theme" take 1 of 2 (song 66441163), made seamless with `make_music_loop` (song b1806326): 168 s, loop 45.627–123.707 s | Same as the 15 PixelLab effects above |
| `assets/brand/splash.png` | Boot splash of the desktop builds: the web loading screen (`web/shell.src.html`) in its still mode `?sim&still=splash`, rendered at 1920×1080 in headless Chromium; uses the duck sprite and the two fonts above | Made for this project from the assets above; same terms as those assets |
| `assets/brand/icon.png` | App icon and web favicon: `duck-idle` on a dark squircle with code bars and the green build line, from `web/icon.src.html`, rendered at 1024×1024 | Same as above |

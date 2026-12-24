#!/usr/bin/env bash
# Films one video take: HeroBot plays seed <seed>, fast-forwarded in silence to
# <first frame>, then the game saves <frames> frames at 60 fps, 1920×1080, as
# lossless PNGs, and take.wav holds its sound effects (no music: the video
# carries one music track of its own).
#
# The game draws and saves its own frames (--grab) with its window minimised:
# macOS stops drawing a covered window, so Godot's movie writer would repeat
# stale frames unless the window sat on top of everything. The sound is mixed
# afterwards from the effects the game logged, with the same pitch and volume.
#
# Find seeds and frames first with tools/find_takes.gd.
# Usage: tools/record_take.sh <seed> <first frame> <frames> <out dir> [extra game args]
# Example: tools/record_take.sh 15 3120 600 "$HOME/Movies/Quack video/footage/combo"
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"
SEED="${1:?seed}"; FIRST="${2:?first frame}"; FRAMES="${3:?frames}"; OUT="${4:?out dir}"
shift 4
# A retake replaces the folder, so it has to be one this script made (or a new or empty one):
# a mistyped path must not cost anybody their files.
MARK=".quack-take"
if [ -e "$OUT" ] && [ ! -f "$OUT/$MARK" ] && { [ ! -d "$OUT" ] || [ -n "$(ls -A "$OUT")" ]; }; then
	echo "$OUT is not empty and was not made by record_take.sh: give a new folder, or delete it yourself" >&2
	exit 1
fi
rm -rf "$OUT"
mkdir -p "$OUT"
touch "$OUT/$MARK"
"$GODOT" --path . --resolution 1920x1080 --fixed-fps 60 --disable-vsync --quit-after "$FRAMES" \
	-- --take="$SEED:$FIRST" --no-music --grab="$OUT" "$@" 2>&1 \
	| grep -E "SCRIPT ERROR|^ERROR" | grep -v "resources still in use" || true
python3 tools/mix_take_sound.py "$OUT" "$FRAMES"
echo "$(ls "$OUT" | grep -c '\.png$') frames and take.wav in $OUT"

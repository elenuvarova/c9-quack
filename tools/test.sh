#!/usr/bin/env bash
# Run the GdUnit4 test suite headless. Usage: tools/test.sh [res://tests/path]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"
TARGET="${1:-res://tests}"
# First run after a fresh clone: build the class cache so class_name lookups resolve.
if [ ! -f .godot/global_script_class_cache.cfg ]; then
	"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
fi
"$GODOT" --headless --path . -s -d res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a "$TARGET" -c --ignoreHeadlessMode

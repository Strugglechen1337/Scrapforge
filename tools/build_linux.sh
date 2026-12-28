#!/usr/bin/env bash
set -euo pipefail

GODOT="${1:-godot}"
OUT_DIR="${2:-build/linux}"

"$GODOT" --headless --editor --path . --quit || "$GODOT" --headless --editor --path . --quit
mkdir -p "$OUT_DIR"
"$GODOT" --headless --path . --export-release 'Linux/X11' "$PWD/$OUT_DIR/Scrapforge.x86_64"
chmod +x "$OUT_DIR/Scrapforge.x86_64"
(cd "$OUT_DIR" && zip -q ../Scrapforge-linux-x86_64.zip ./*)
echo "Linux build created: $(dirname "$OUT_DIR")/Scrapforge-linux-x86_64.zip"

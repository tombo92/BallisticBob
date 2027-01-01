#!/usr/bin/env bash
# Export the Web build into ../web/ the way the homeserver serves it.
#
#   godot/tools/export_web.sh [path/to/godot]
#
# The engine is a slim Godot 4.8 web template with 3D rendering
# (engine/web_nothreads_release.zip, the profile is engine/engine_profile.py;
# it is the same build PhysicsGame uses for its 3D chapters).
# conquest.wasm is stored only compressed (.br and .gz, the homeserver
# picks what the browser accepts); conquest.js and conquest.pck also get a
# .br copy. Needs Python with the brotli package (pip install brotli).
set -euo pipefail

GODOT="${1:-${GODOT:-godot}}"
python3 -c "import brotli" 2>/dev/null || { echo "pip install brotli" >&2; exit 1; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$HERE/../web"

TPL="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.8.stable"
mkdir -p "$TPL"
rm -rf "$OUT"
mkdir -p "$OUT"
cp "$HERE/../engine/web_nothreads_release.zip" "$TPL/web_nothreads_release.zip"
echo 4.8.stable > "$TPL/version.txt"
"$GODOT" --headless --path "$HERE" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$HERE" --export-release Web "$OUT/conquest.html"
# The page is ours (page/shell.html, no inline script); what it loads beside
# the engine lies next to it.
cp "$HERE/page/boot.js" "$OUT/conquest.boot.js"
cp "$HERE/page/music.js" "$OUT/conquest.music.js"
cp "$HERE/page/board.js" "$OUT/conquest.board.js"
cp "$HERE/page/loading.jpg" "$OUT/conquest.loading.jpg"
python3 - "$OUT" <<'PY'
import gzip, sys
from pathlib import Path

import brotli

out = Path(sys.argv[1])
for name in ("conquest.wasm", "conquest.js", "conquest.pck"):
    src = out / name
    data = src.read_bytes()
    (out / (name + ".br")).write_bytes(brotli.compress(data, quality=11))
    if name == "conquest.wasm":
        with gzip.GzipFile(out / (name + ".gz"), "wb", compresslevel=9, mtime=0) as f:
            f.write(data)
        src.unlink()
PY
# Music is not part of the project (godot/music/ has a .gdignore): the game
# fetches it from next to the page after the first tap.
for f in "$HERE"/music/*.ogg; do
	cp "$f" "$OUT/music_$(basename "$f")"
done
# Nor is the opening film as a video (tools/film/), fetched when it is shown.
cp "$HERE"/films/film_*.mp4 "$HERE"/films/film_*.webm "$OUT/"
# Godot writes these even with the PWA off; the homeserver does not serve them.
rm -f "$OUT"/conquest.manifest.json "$OUT"/conquest.service.worker.js "$OUT"/conquest.offline.html

echo "Web build written to $OUT"
ls -la "$OUT"

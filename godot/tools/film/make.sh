#!/usr/bin/env bash
# Films the opening (scenes/opening.gd) and writes godot/films/film_opening.mp4
# and .webm, which phones play instead of drawing it (scenes/film_video.gd).
# Run it again whenever a shot before Opening.REST changes. No GPU needed;
# about a quarter of an hour on four cores.
#
#   godot/tools/film/make.sh [path/to/godot]      needs xvfb-run and ffmpeg
set -euo pipefail

GODOT="${1:-${GODOT:-godot}}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# A copy, because the size of a recording is a project setting. As wide as a
# phone; wider or narrower screens cut the sides, as they do when it is live.
cp -r "$HERE" "$WORK/godot"
sed -i -e 's/^window\/size\/viewport_width=.*/window\/size\/viewport_width=1560/' \
	-e 's/^anti_aliasing\/quality\/msaa_3d=.*/anti_aliasing\/quality\/msaa_3d=2/' "$WORK/godot/project.godot"
"$GODOT" --headless --path "$WORK/godot" --import >/dev/null 2>&1 || true
xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --path "$WORK/godot" \
	--write-movie "$WORK/film.avi" --fixed-fps 120 -s tools/film/record.gd

# Two pictures into one: 60 a second, with the blur a camera has.
BLUR="tmix=frames=2,fps=60"
mkdir -p "$HERE/films"
for pass in 1 2; do
	ffmpeg -v error -y -r 120 -i "$WORK/film.avi" -an -vf "$BLUR" -c:v libx264 -profile:v high -preset slow \
		-b:v 1500k -maxrate 3500k -bufsize 4000k -g 120 -pix_fmt yuv420p -pass $pass -passlogfile "$WORK/x264" \
		-movflags +faststart "$HERE/films/film_opening.mp4"
	ffmpeg -v error -y -r 120 -i "$WORK/film.avi" -an -vf "$BLUR" -c:v libvpx-vp9 -b:v 1200k -g 120 -row-mt 1 \
		-deadline good -cpu-used 3 -pix_fmt yuv420p -pass $pass -passlogfile "$WORK/vp9" \
		"$HERE/films/film_opening.webm"
done
ls -la "$HERE/films"

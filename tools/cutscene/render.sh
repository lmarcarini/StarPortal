#!/usr/bin/env bash
# Makes video/opening.ogv. See README.md. Usage: render.sh WORK_DIR
set -euo pipefail
WORK="$(mkdir -p "$1" && cd "$1" && pwd)"
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
export REPO
P="${PYTHON:-python3}"
mkdir -p "$WORK/mine" "$WORK/hall"
shot() { "$P" "$HERE/shots.py" "$1" 1280 720 8 "$WORK/mine" "$2"; }

shot dig "[5*j+2 for j in range(53) if 5*j+2<264]"
# frames 1000 to 1005 are the camera at rest with that many lamps dead
shot reveal "list(range(1000,1006))+list(range(0,116,6))"
shot find "list(range(0,34,2))+list(range(34,58))+list(range(60,144,4))+[143]"
shot marks "list(range(0,120,4))+[119]"
shot tunnel "list(range(0,132,2))"
if [ ! -f "$WORK/hall/hall_0155.png" ]; then
	HALL_OUT="$WORK/hall" xvfb-run -a -s "-screen 0 1280x720x24" "${GODOT_BIN:-godot}" --path "$REPO" \
		--rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 \
		res://tools/cutscene/hall_film.tscn
fi
"$P" "$HERE/score.py" "$WORK/score.wav"
"$P" "$HERE/film.py" "$WORK/mine" "$WORK/hall" "$WORK/film.mkv"
ffmpeg -y -loglevel error -i "$WORK/film.mkv" -i "$WORK/score.wav" -c:v libtheora -q:v 7 -g 24 \
	-pix_fmt yuv420p -c:a libvorbis -q:a 6 "$REPO/video/opening.ogv"

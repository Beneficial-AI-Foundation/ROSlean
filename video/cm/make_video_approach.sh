#!/usr/bin/env bash
# The collision monitor video with the approach zone: the run with the stop
# and the slowdown zone (web/data.js), a dissolve, the run with the approach
# zone (web/data_approach.js), and the end card. Writes OUT and the poster
# OUT with .jpg.
#   video/cm/make_video_approach.sh OUT.mp4 [WORKERS] [hold]
# With `hold` the video ends on the end card instead of fading to black.
# Both data files must exist (build_data.py; see video/README.md). Needs node
# with playwright (and the fonts), and ffmpeg, as make_video.sh.
set -e
here=$(cd "$(dirname "$0")" && pwd)
out=$1 workers=${2:-4} hold=${3:+&hold}
page="$here/web/generated.html"
DISSOLVE=0.8   # s; story.js leaves this much at the end of the first part
tmp=$(mktemp -d "${TMPDIR:-/tmp}/roslean-video.XXXXXX")
draw() {  # QUERY DIR: every frame of the page, by $workers processes
  local total step i
  total=$(node "$here/../render.mjs" "$page?$1" --count)
  step=$(( (total + workers - 1) / workers ))
  for ((i = 0; i < workers; i++)); do
    node "$here/../render.mjs" "$page?$1" "$2" $((i * step)) $(((i + 1) * step)) > /dev/null &
  done
  wait
  [ "$(ls "$2" | wc -l)" -eq "$total" ] || { echo "missing frames in $2" >&2; exit 1; }
  echo "$total"
}
first=$(draw "part=first" "$tmp/first")
last=$(draw "data=data_approach.js&part=last$hold" "$tmp/last")
offset=$(awk -v n="$first" -v d="$DISSOLVE" 'BEGIN { printf "%.4f", n / 30 - d }')
ffmpeg -y -loglevel error -framerate 30 -i "$tmp/first/%05d.png" -framerate 30 -i "$tmp/last/%05d.png" \
  -filter_complex "[0:v][1:v]xfade=transition=fade:duration=$DISSOLVE:offset=$offset,format=yuv420p[v]" \
  -map "[v]" -c:v libx264 -preset slow -crf 20 -movflags +faststart "$out"
# The poster: the approach zone at work, 2.5 s after it first slows the robot.
frame=$(printf '%05d' "$(sed -n 's/.*"slow":\([0-9.]*\).*/\1/p' "$here/web/data_approach.js" | awk '{ printf "%d", ($1 + 2.5) * 30 }')")
ffmpeg -y -loglevel error -i "$tmp/last/$frame.png" -vf scale=1280:-1 -q:v 3 "${out%.mp4}.jpg"
rm -r "$tmp"
echo "wrote $out and ${out%.mp4}.jpg ($first + $last frames, dissolve $DISSOLVE s)"

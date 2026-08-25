#!/bin/zsh
# Records a Courtside demo from the booted simulator and produces
# docs/demo.mp4 plus an inline-README-friendly docs/demo.gif.
#
# Usage: scripts/record-demo.sh [speed] [seconds]
#   speed    playback multiplier passed to the app (default 8)
#   seconds  how long to record (default 55 — a full game at 8×)
#
# Requires: a booted simulator with the app installed; ffmpeg for the GIF.
set -euo pipefail

SPEED="${1:-8}"
# Generous window: simulator timers throttle when its window is hidden, so
# game length varies run to run. The GIF is trimmed by content below, so a
# long static tail after FINAL costs nothing.
SECONDS_TO_RECORD="${2:-115}"
BUNDLE_ID="com.eugenemammie.Courtside"
DOCS_DIR="$(dirname "$0")/../docs"
MP4="$DOCS_DIR/demo.mp4"
GIF="$DOCS_DIR/demo.gif"

mkdir -p "$DOCS_DIR"

xcrun simctl terminate booted "$BUNDLE_ID" 2>/dev/null || true
# The card reads best on the dark canvas; keep demo assets consistent.
xcrun simctl ui booted appearance dark
# Foreground the Simulator so macOS doesn't throttle its timers mid-game.
open -a Simulator

# Launch first and let the display settle — starting the recorder while the
# app is appearing trips SimRenderServer (error 2). Default (HEVC) codec for
# the same reason; ffmpeg transcodes to h264 below for the shareable mp4.
SIMCTL_CHILD_COURTSIDE_SPEED="$SPEED" xcrun simctl launch booted "$BUNDLE_ID"
sleep 2

# Record to a temp path: the simulator's render service can't write inside
# TCC-protected folders (Desktop/Documents) and fails with error 2 there.
RAW="$(mktemp -d)/demo-raw.mp4"

RECORD_PID=""
for attempt in 1 2 3; do
  xcrun simctl io booted recordVideo --force "$RAW" &
  RECORD_PID=$!
  sleep 2
  if kill -0 "$RECORD_PID" 2>/dev/null; then
    break
  fi
  echo "recordVideo attempt $attempt failed; retrying"
  RECORD_PID=""
done
[[ -n "$RECORD_PID" ]] || { echo "recordVideo failed after 3 attempts"; exit 1 }

sleep "$SECONDS_TO_RECORD"
kill -INT "$RECORD_PID"
wait "$RECORD_PID" 2>/dev/null || true
mv "$RAW" "$MP4"
echo "Recorded $MP4"

if command -v ffmpeg >/dev/null; then
  # Shareable h264 mp4 (HEVC plays poorly outside Apple platforms).
  ffmpeg -y -i "$MP4" -c:v libx264 -pix_fmt yuv420p -movflags +faststart \
    "${MP4%.mp4}-h264.mp4" 2>/dev/null && mv "${MP4%.mp4}-h264.mp4" "$MP4"

  # Trim to the closing stretch by content: the first sustained freeze is
  # the FINAL card, so end the GIF just after it regardless of how much
  # static tail the recording carries.
  GIF_TAIL="${GIF_TAIL:-20}"
  FREEZE_START=$(ffmpeg -i "$MP4" -vf "freezedetect=n=-60dB:d=1.5" -an -f null - 2>&1 |
    sed -n 's/.*freeze_start: \([0-9.]*\).*/\1/p' | tail -1)
  if [[ -n "$FREEZE_START" ]]; then
    GIF_START=$(( FREEZE_START > GIF_TAIL ? FREEZE_START - GIF_TAIL : 0 ))
    ffmpeg -y -ss "$GIF_START" -t $(( GIF_TAIL + 3 )) -i "$MP4" \
      -vf "fps=12,scale=360:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse" \
      -loop 0 "$GIF" 2>/dev/null
    echo "Wrote $GIF (ending at freeze ${FREEZE_START}s)"
  else
    ffmpeg -y -sseof "-$GIF_TAIL" -i "$MP4" \
      -vf "fps=12,scale=360:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse" \
      -loop 0 "$GIF" 2>/dev/null
    echo "Wrote $GIF (no freeze found; last ${GIF_TAIL}s)"
  fi
else
  echo "ffmpeg not found — skipped GIF; README references docs/demo.gif"
fi

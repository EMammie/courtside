#!/bin/zsh
# Records a Courtside demo from the booted simulator and produces
# docs/demo.mp4 plus an inline-README-friendly docs/demo.gif.
#
# Usage: scripts/record-demo.sh [speed] [seconds]
#   speed    playback multiplier passed to the app (default 8)
#   seconds  how long to record (default 115 — a full game at 8×, with
#            headroom for simulator timer throttling)
#
# Requires: a booted simulator with the app installed; ffmpeg for the GIF.
set -euo pipefail

SPEED="${1:-8}"
# Generous window: simulator timers throttle when its window is hidden, so
# game length varies run to run. The GIF is trimmed by content below, so a
# long static tail after FINAL costs nothing.
SECONDS_TO_RECORD="${2:-115}"
# Derived in project.yml (bundleIdPrefix + target name); override the env
# var if either is renamed.
BUNDLE_ID="${BUNDLE_ID:-com.eugenemammie.Courtside}"
DOCS_DIR="$(dirname "$0")/../docs"
MP4="$DOCS_DIR/demo.mp4"
GIF="$DOCS_DIR/demo.gif"

mkdir -p "$DOCS_DIR"

# Clean up on every exit path: stop a still-running recorder, restore the
# simulator's appearance, and drop the temp recording directory.
ORIGINAL_APPEARANCE="$(xcrun simctl ui booted appearance 2>/dev/null || echo light)"
RAW_DIR="$(mktemp -d)"
RECORD_PID=""
cleanup() {
  if [[ -n "$RECORD_PID" ]] && kill -0 "$RECORD_PID" 2>/dev/null; then
    kill -INT "$RECORD_PID" 2>/dev/null || true
    wait "$RECORD_PID" 2>/dev/null || true
  fi
  xcrun simctl ui booted appearance "$ORIGINAL_APPEARANCE" 2>/dev/null || true
  rm -rf "$RAW_DIR"
}
trap cleanup EXIT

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
RAW="$RAW_DIR/demo-raw.mp4"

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
# The recorder may have died mid-window (disk full, simulator shutdown);
# only signal it if it is still alive, and keep whatever it managed to write.
if kill -0 "$RECORD_PID" 2>/dev/null; then
  kill -INT "$RECORD_PID"
else
  echo "warning: recordVideo exited before the window ended; recording may be short"
fi
wait "$RECORD_PID" 2>/dev/null || true
RECORD_PID=""
[[ -s "$RAW" ]] || { echo "recordVideo produced no output"; exit 1 }
mv "$RAW" "$MP4"
echo "Recorded $MP4"

if command -v ffmpeg >/dev/null; then
  # Shareable h264 mp4 (HEVC plays poorly outside Apple platforms).
  H264="${MP4%.mp4}-h264.mp4"
  if ffmpeg -y -i "$MP4" -c:v libx264 -pix_fmt yuv420p -movflags +faststart \
       "$H264" 2>/dev/null; then
    mv "$H264" "$MP4"
  else
    rm -f "$H264"
    echo "warning: h264 transcode failed — $MP4 is still HEVC and may not play off-Apple"
  fi

  # Trim to the closing stretch by content: the last sustained freeze onset
  # is the FINAL card settling (earlier pauses are shorter than the static
  # tail), so end the GIF just after it regardless of how long that tail is.
  GIF_TAIL="${GIF_TAIL:-20}"
  FREEZE_START=$(ffmpeg -i "$MP4" -vf "freezedetect=n=-60dB:d=1.5" -an -f null - 2>&1 |
    sed -n 's/.*freeze_start: \([0-9.]*\).*/\1/p' | tail -1 || true)
  if [[ -n "$FREEZE_START" ]]; then
    GIF_START=$(( FREEZE_START > GIF_TAIL ? FREEZE_START - GIF_TAIL : 0 ))
    ffmpeg -y -ss "$GIF_START" -t $(( GIF_TAIL + 3 )) -i "$MP4" \
      -vf "fps=12,scale=360:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse" \
      -loop 0 "$GIF" 2>/dev/null
    echo "Wrote $GIF (ending at freeze ${FREEZE_START}s)"
  else
    echo "warning: no freeze detected (or freezedetect unavailable); using the last ${GIF_TAIL}s"
    ffmpeg -y -sseof "-$GIF_TAIL" -i "$MP4" \
      -vf "fps=12,scale=360:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse" \
      -loop 0 "$GIF" 2>/dev/null
    echo "Wrote $GIF (last ${GIF_TAIL}s)"
  fi
else
  echo "ffmpeg not found — skipped GIF; README references docs/demo.gif"
fi

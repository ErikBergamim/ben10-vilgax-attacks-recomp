#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/scripts/activate_local_build_env.sh"

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <recomp|xenia> <output.csv> [extra options]" >&2
  exit 2
fi

BUILD="$1"
CSV_PATH="$2"
shift 2
VSYNC="${BEN10_VSYNC:-true}"
case "$VSYNC" in
  true|false) ;;
  *)
    echo "BEN10_VSYNC deve ser 'true' ou 'false'." >&2
    exit 2
    ;;
esac
CSV_DIR="$(dirname "$CSV_PATH")"
mkdir -p "$CSV_DIR"
export BEN10_FRAME_METRICS_CSV="$(realpath -m "$CSV_PATH")"
export BEN10_FRAME_METRICS_DELAY_MS="${BEN10_FRAME_METRICS_DELAY_MS:-30000}"
export BEN10_FRAME_METRICS_DURATION_MS="${BEN10_FRAME_METRICS_DURATION_MS:-60000}"
export SDL_AUDIODRIVER="${SDL_AUDIODRIVER:-pulseaudio}"

case "$BUILD" in
  recomp)
    GAME="$ROOT/recomp/out/build/linux-amd64/Release/ben10_vilgax_attacks"
    GAME_ROOT="$ROOT/private"
    if [[ ! -x "$GAME" ]]; then
      echo "Recompilation Release executable not found: $GAME" >&2
      echo "Build it with: cmake --build --preset linux-amd64-release --parallel 8" >&2
      exit 1
    fi
    if [[ ! -f "$GAME_ROOT/l_titl/l_titl.xbx" || ! -f "$GAME_ROOT/global/snd_xbx/mainmus.fsb" ]]; then
      echo "Extracted game files are incomplete at: $GAME_ROOT" >&2
      exit 1
    fi
    exec "$GAME" \
      "--title.game_root=$GAME_ROOT" \
      --gpu.driver=vulkan \
      "--gpu.vsync=$VSYNC" \
      --gpu.resolution_scale_x=1 \
      --gpu.resolution_scale_y=1 \
      --gpu.xenos.allow_invalid_fetch_constants=true \
      --ui.fullscreen=false \
      --ui.window_width=1280 \
      --ui.window_height=720 \
      "$@"
    ;;
  xenia)
    XENIA="$ROOT/toolchain/xenia/build/bin/Linux/Release/xenia"
    XEX="$ROOT/private/default.xex"
    if [[ ! -x "$XENIA" ]]; then
      echo "Xenia Release executable not found: $XENIA" >&2
      exit 1
    fi
    if [[ ! -f "$XEX" ]]; then
      echo "XEX not found: $XEX" >&2
      exit 1
    fi
    exec "$XENIA" \
      --fullscreen=false \
      --vsync=true \
      --gpu_allow_invalid_fetch_constants=true \
      "$@" \
      "$XEX"
    ;;
  *)
    echo "Build desconhecido: $BUILD (use 'recomp' ou 'xenia')." >&2
    exit 2
    ;;
esac

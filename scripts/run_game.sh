#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GAME="${BEN10_GAME_EXECUTABLE:-$ROOT/recomp/out/build/linux-amd64/Debug/ben10_vilgax_attacks}"
GAME_ROOT="$ROOT/private"
source "$ROOT/scripts/activate_local_build_env.sh"

# The executable links against the SDK's shared runtime. Keep the launcher
# self-contained so it works from a fresh terminal, not only from the shell
# that built the SDK.
SDK_LIB="$ROOT/toolchain/ReXGlue/out/install/linux-amd64/lib"
if [[ -d "$SDK_LIB" ]]; then
  export LD_LIBRARY_PATH="$SDK_LIB${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi

# PipeWire's native SDL backend caused slow/garbled title audio on this host.
# Prefer its PulseAudio compatibility route, while allowing an explicit override.
export SDL_AUDIODRIVER="${SDL_AUDIODRIVER:-pulseaudio}"

if [[ ! -x "$GAME" ]]; then
  echo "Error: game executable not found: $GAME" >&2
  if [[ -n "${BEN10_GAME_EXECUTABLE:-}" ]]; then
    echo "Check the path set in BEN10_GAME_EXECUTABLE." >&2
  else
    echo "Build it with: $ROOT/scripts/build_game.sh" >&2
  fi
  exit 1
fi

if [[ ! -d "$GAME_ROOT" || ! -f "$GAME_ROOT/l_titl/l_titl.xbx" || ! -f "$GAME_ROOT/global/snd_xbx/mainmus.fsb" ]]; then
  echo "Error: extracted game files are incomplete at: $GAME_ROOT" >&2
  echo "Extract files from your Xbox 360 game copy into private/ and try again." >&2
  echo "Expected files include private/l_titl/l_titl.xbx and private/global/snd_xbx/mainmus.fsb." >&2
  exit 1
fi

if ! command -v ldd >/dev/null 2>&1; then
  echo "Error: 'ldd' is unavailable for checking the executable's libraries." >&2
  exit 1
fi
MISSING_LIBS="$(ldd "$GAME" 2>/dev/null | sed -n 's/.*=> not found.*/&/p')"
if [[ -n "$MISSING_LIBS" ]]; then
  echo "Error: shared libraries required by the recompilation are missing:" >&2
  echo "$MISSING_LIBS" >&2
  echo "Rebuild the SDK with: $ROOT/scripts/build_sdk.sh" >&2
  exit 1
fi

RENDERER_ARGS=()
case "${BEN10_NATIVE_RENDERER:-0}" in
  1|true|TRUE|yes|YES) RENDERER_ARGS+=("--native_x_renderer=true") ;;
esac
case "${BEN10_NATIVE_RENDERER_TRACE:-0}" in
  1|true|TRUE|yes|YES) RENDERER_ARGS+=("--native_x_renderer_trace=true") ;;
esac
case "${BEN10_NATIVE_RENDERER_VERIFY:-0}" in
  1|true|TRUE|yes|YES) RENDERER_ARGS+=("--native_x_renderer_verify=true") ;;
esac

exec "$GAME" \
  "--game_data_root=$GAME_ROOT" \
  "--gpu_allow_invalid_fetch_constants=true" \
  "${RENDERER_ARGS[@]}" \
  "$@"

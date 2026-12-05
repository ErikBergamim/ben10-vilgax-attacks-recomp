#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GAME="${BEN10_GAME_EXECUTABLE:-$ROOT/recomp/out/build/linux-amd64/Debug/ben10_vilgax_attacks}"
GAME_ROOT="$ROOT/private"
source "$ROOT/scripts/activate_local_build_env.sh"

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

exec "$GAME" \
  "--title.game_root=$GAME_ROOT" \
  "--gpu.xenos.allow_invalid_fetch_constants=true" \
  "$@"

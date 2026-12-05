#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
XENIA_EXE="$ROOT/.tools/xenia-windows/release/xenia.exe"
GAME_XEX="$ROOT/private/default.xex"
WINE_BIN="${WINE_BIN:-wine}"
WINEPREFIX="${WINEPREFIX:-$HOME/.local/share/wineprefixes/ben10-xenia}"
export WINEPREFIX

if ! command -v "$WINE_BIN" >/dev/null 2>&1; then
  echo "Wine not found. Install/configure Wine and try again." >&2
  exit 1
fi
if ! command -v winepath >/dev/null 2>&1; then
  echo "winepath not found; check your Wine installation." >&2
  exit 1
fi
if [[ ! -f "$XENIA_EXE" ]]; then
  echo "Official Windows build of Xenia not found: $XENIA_EXE" >&2
  exit 1
fi
if [[ ! -f "$GAME_XEX" ]]; then
  echo "Game XEX not found: $GAME_XEX" >&2
  exit 1
fi

if [[ ! -f "$WINEPREFIX/system.reg" ]]; then
  mkdir -p "$(dirname "$WINEPREFIX")"
  WINEARCH=win64 "$WINE_BIN" wineboot -u
fi

GAME_WIN="$(winepath -w "$GAME_XEX")"
WINE_DIAGNOSTICS="${WINE_DIAGNOSTICS:-/tmp/ben10-xenia-wine-runtime.log}"
exec "$WINE_BIN" "$XENIA_EXE" \
  --gpu=vulkan \
  --fullscreen=false \
  --vsync=true \
  --gpu_allow_invalid_fetch_constants=true \
  --log_level=0 \
  --log_to_stdout=false \
  --log_file=/tmp/ben10-xenia-wine.log \
  "$GAME_WIN" >>"$WINE_DIAGNOSTICS" 2>&1

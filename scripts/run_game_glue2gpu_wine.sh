#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GAME="${BEN10_WINDOWS_GAME_EXECUTABLE:-$ROOT/recomp/out/build/win-amd64-glue2gpu/ben10_vilgax_attacks.exe}"
GAME_ROOT="$ROOT/private"
PREFIX="${WINEPREFIX:-$ROOT/out/wine-vkd3d}"
VKD3D_DIR="${VKD3D_PROTON_DIR:-$ROOT/.tools/vkd3d-proton/vkd3d-proton-3.2}"
DXVK_DIR="${DXVK_DIR:-$ROOT/.tools/dxvk/dxvk-3.2}"

if ! command -v wine >/dev/null 2>&1; then
  echo "Wine is required. Install Wine 64-bit before using this launcher." >&2
  exit 1
fi
if [[ ! -f "$GAME" ]]; then
  echo "Windows executable not found: $GAME" >&2
  echo "Build it with scripts/build_glue2gpu_windows.sh (on Windows/clang-cl)." >&2
  exit 1
fi
PLUGIN_DIR="$(dirname "$GAME")"
if [[ ! -f "$PLUGIN_DIR/rexgpu-regpu.dll" && ! -f "$PLUGIN_DIR/librexgpu-regpu.dll" ]]; then
  echo "Glue2GPU plugin (rexgpu-regpu.dll/librexgpu-regpu.dll) is not next to the Windows executable." >&2
  exit 1
fi
cp -f "$DXVK_DIR/x64/dxgi.dll" "$PLUGIN_DIR/dxgi.dll"
cp -f "$VKD3D_DIR/x64/d3d12.dll" "$PLUGIN_DIR/d3d12.dll"
cp -f "$VKD3D_DIR/x64/d3d12core.dll" "$PLUGIN_DIR/d3d12core.dll"
if [[ ! -f "$VKD3D_DIR/x64/d3d12.dll" || ! -f "$VKD3D_DIR/x64/d3d12core.dll" ]]; then
  echo "VKD3D-Proton x64/d3d12.dll and x64/d3d12core.dll were not found in: $VKD3D_DIR" >&2
  exit 1
fi
if [[ ! -f "$DXVK_DIR/x64/dxgi.dll" ]]; then
  echo "DXVK x64/dxgi.dll not found in: $DXVK_DIR" >&2
  exit 1
fi

mkdir -p "$PREFIX"
export WINEPREFIX="$PREFIX"
export WINEARCH=win64
export WINEDLLOVERRIDES="d3d12=n,b;d3d12core=n,b;dxgi=n,b;d3dcompiler_47=n,b"
export WINEDLLPATH="$VKD3D_DIR/x64:$DXVK_DIR/x64:$PLUGIN_DIR${WINEDLLPATH:+:$WINEDLLPATH}"
export VKD3D_CONFIG="${VKD3D_CONFIG:-}"
export VKD3D_DEBUG="${VKD3D_DEBUG:-warn}"
export VKD3D_VULKAN_DEVICE="${VKD3D_VULKAN_DEVICE:-0}"
export VKD3D_FILTER_DEVICE_NAME="${VKD3D_FILTER_DEVICE_NAME:-NVIDIA GeForce RTX 3070}"
export VKD3D_FEATURE_LEVEL="${VKD3D_FEATURE_LEVEL:-12_0}"
# Prefer the real discrete adapter; this machine also exposes llvmpipe and
# VKD3D otherwise may pick it first, which cannot advertise D3D feature 12_0.
if [[ -z "${VK_ICD_FILENAMES:-}" && -f /etc/vulkan/icd.d/nvidia_icd.json ]]; then
  export VK_ICD_FILENAMES=/etc/vulkan/icd.d/nvidia_icd.json
fi
export SDL_VIDEO_WINDOW_POS="${SDL_VIDEO_WINDOW_POS:-1920,640}"

if [[ ! -f "$PREFIX/system.reg" ]]; then
  wineboot -u >/dev/null
fi

GAME_ROOT_WIN="$(winepath -w "$GAME_ROOT")"
exec wine "$GAME" \
  "--game_data_root=$GAME_ROOT_WIN" \
  "--gpu_plugin=regpu" \
  "--gpu_backend=d3d12" \
  "--fullscreen=false" \
  "--monitor=3" \
  "--window_width=${BEN10_WINDOW_WIDTH:-960}" \
  "--window_height=${BEN10_WINDOW_HEIGHT:-540}" \
  "$@"

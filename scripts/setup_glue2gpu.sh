#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
THIRDPARTY="$ROOT/thirdparty"
GLUE="$THIRDPARTY/Glue2GPU"
REGPU="$THIRDPARTY/ReGPU"

mkdir -p "$THIRDPARTY"

if [[ ! -d "$GLUE/.git" ]]; then
  git clone --depth 1 https://github.com/zer0ducksgiven/Glue2GPU.git "$GLUE"
else
  git -C "$GLUE" fetch --depth 1 origin master
  git -C "$GLUE" checkout --detach FETCH_HEAD
fi

if [[ ! -d "$REGPU/.git" ]]; then
  git clone --depth 1 --branch rexglue-driver \
    https://github.com/zer0ducksgiven/ReGPU.git "$REGPU"
else
  git -C "$REGPU" fetch --depth 1 origin rexglue-driver
  git -C "$REGPU" checkout --detach FETCH_HEAD
fi

printf '\nGlue2GPU: %s\nReGPU:    %s\n' \
  "$(git -C "$GLUE" rev-parse --short HEAD)" \
  "$(git -C "$REGPU" rev-parse --short HEAD)"
printf '%s\n' "The plugin is Windows/D3D12-only; use scripts/build_glue2gpu_windows.sh."

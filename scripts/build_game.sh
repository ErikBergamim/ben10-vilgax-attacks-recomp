#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$ROOT/recomp"
SDK_INSTALL="$ROOT/toolchain/ReXGlue/out/install/linux-amd64"
source "$ROOT/scripts/activate_local_build_env.sh"

if [[ ! -f "$PROJECT/CMakeLists.txt" ]]; then
  echo "Project not initialized. Run ./scripts/init_recomp.sh first." >&2
  exit 1
fi
if [[ ! -d "$SDK_INSTALL" ]]; then
  echo "SDK not installed. Run ./scripts/build_sdk.sh first." >&2
  exit 1
fi
if [[ ! -f "$PROJECT/generated/default/sources.cmake" ]]; then
  "$ROOT/scripts/generate_recomp.sh"
fi

cd "$PROJECT"
cmake --preset linux-amd64 -DCMAKE_PREFIX_PATH="$SDK_INSTALL"
cmake --build --preset linux-amd64-debug --parallel "$(nproc)"

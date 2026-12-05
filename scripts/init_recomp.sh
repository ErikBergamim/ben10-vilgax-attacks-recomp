#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SDK_BIN="$ROOT/toolchain/ReXGlue/out/install/linux-amd64/bin"
PROJECT="$ROOT/recomp"
XEX="$ROOT/private/default.xex"
source "$ROOT/scripts/activate_local_build_env.sh"

if [[ ! -x "$SDK_BIN/rexglue" ]]; then
  echo "ReXGlue is not installed. Run ./scripts/build_sdk.sh first." >&2
  exit 1
fi
if [[ ! -f "$XEX" ]]; then
  echo "Place the XEX from your game copy at: $XEX" >&2
  exit 1
fi
if [[ -e "$PROJECT/CMakeLists.txt" ]]; then
  echo "Project already initialized at $PROJECT; refusing to overwrite its files." >&2
  exit 1
fi

mkdir -p "$PROJECT"
ln -sfn ../private "$PROJECT/assets"
cd "$PROJECT"
PATH="$SDK_BIN:$PATH" "$SDK_BIN/rexglue" init \
  --project-name ben10_vilgax_attacks \
  --xex-path ./assets/default.xex \
  --project-root .

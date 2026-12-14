#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SDK_BIN="$ROOT/toolchain/ReXGlue/out/install/linux-amd64/bin"
PROJECT="$ROOT/recomp"
MANIFEST="$PROJECT/ben10_vilgax_attacks_manifest.toml"
source "$ROOT/scripts/activate_local_build_env.sh"

if [[ ! -x "$SDK_BIN/rexglue" ]]; then
  echo "ReXGlue is not installed. Run ./scripts/build_sdk.sh first." >&2
  exit 1
fi
if [[ ! -f "$ROOT/private/default.xex" ]]; then
  echo "Place the XEX from your game copy at: $ROOT/private/default.xex" >&2
  exit 1
fi

cd "$PROJECT"
"$SDK_BIN/rexglue" codegen "$MANIFEST"

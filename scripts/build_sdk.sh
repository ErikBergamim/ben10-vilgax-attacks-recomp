#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SDK="$ROOT/toolchain/ReXGlue"
source "$ROOT/scripts/activate_local_build_env.sh"

python3 "$ROOT/scripts/check_environment.py"
git -C "$SDK" submodule update --init --recursive
cd "$SDK"
cmake --preset linux-amd64
cmake --build "$SDK/out/build/linux-amd64" --config Release --target install --parallel "${BUILD_JOBS:-4}"

echo "SDK installed at: $SDK/out/install/linux-amd64"
echo "CLI: $SDK/out/install/linux-amd64/bin/rexglue"

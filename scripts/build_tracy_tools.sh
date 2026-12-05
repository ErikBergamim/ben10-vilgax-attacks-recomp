#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TRACY_SOURCE="$ROOT/toolchain/ReXGlue/thirdparty/tracy"
TOOLS="$ROOT/.tools"
source "$ROOT/scripts/activate_local_build_env.sh"

mkdir -p "$TOOLS/bin" "$TOOLS/cpm-cache"

for tool in capture csvexport; do
  build_dir="$TOOLS/build/tracy-$tool"
  cmake -S "$TRACY_SOURCE/$tool" -B "$build_dir" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DNO_ISA_EXTENSIONS=ON \
    -DCPM_SOURCE_CACHE="$TOOLS/cpm-cache"
  cmake --build "$build_dir" --parallel "${BUILD_JOBS:-4}"
  install -m 755 "$build_dir/tracy-$tool" "$TOOLS/bin/tracy-$tool"
done

echo "Ferramentas Tracy instaladas em: $TOOLS/bin"

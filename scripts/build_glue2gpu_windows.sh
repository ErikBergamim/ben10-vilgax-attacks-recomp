#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$ROOT/recomp"
SDK_INSTALL="${BEN10_WINDOWS_SDK_INSTALL:-$ROOT/toolchain/ReXGlue/out/install/win-amd64}"
GLUE="${BEN10_GLUE2GPU_SOURCE_DIR:-$ROOT/thirdparty/Glue2GPU}"
REGPU="${BEN10_REGPU_SOURCE_DIR:-$ROOT/thirdparty/ReGPU}"
FFX="${BEN10_FFX_DIR:-$ROOT/.tools/FidelityFX-SDK/Kits/FidelityFX}"
DIRECTXMATH="${BEN10_DIRECTXMATH_DIR:-$ROOT/.tools/DirectXMath/Inc}"
if [[ -x "$ROOT/.tools/dxc/bin/dxc" && -z "${REGPU_FXC:-}" ]]; then
  export REGPU_FXC="$ROOT/.tools/dxc/bin/dxc"
fi
BUILD="${BEN10_WINDOWS_BUILD_DIR:-$PROJECT/out/build/win-amd64-glue2gpu}"

if [[ ! -f "$GLUE/plugin/CMakeLists.txt" || ! -f "$REGPU/CMakeLists.txt" ]]; then
  echo "Glue2GPU/ReGPU are missing. Run $ROOT/scripts/setup_glue2gpu.sh first." >&2
  exit 1
fi
if command -v clang-cl >/dev/null 2>&1; then
  cmake -S "$PROJECT" -B "$BUILD" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_COMPILER=clang-cl \
    -DCMAKE_CXX_COMPILER=clang-cl \
    -DCMAKE_PREFIX_PATH="$SDK_INSTALL" \
    -DBEN10_ENABLE_GLUE2GPU=ON \
    -DBEN10_GLUE2GPU_SOURCE_DIR="$GLUE" \
    -DBEN10_REGPU_SOURCE_DIR="$REGPU" \
    -DREGPU_GUEST_ABI=rexglue \
    -DREGPU_REXGLUE_DIR="$SDK_INSTALL" \
    -DREGPU_FFX="$FFX" \
    -DREGPU_DIRECTXMATH="$DIRECTXMATH"
else
  # Linux hosts can use the bundled Clang 20 + MinGW headers/import libs.
  # This is a real PE/D3D12 build; Wine/VKD3D-Proton is only the test host.
  MINGW_ROOT="${BEN10_MINGW_ROOT:-$ROOT/.tools/mingw}"
  SYSROOT="$MINGW_ROOT/usr/x86_64-w64-mingw32"
  CLANG="$ROOT/.tools/bin/clang"
  CLANGXX="$ROOT/.tools/bin/clang++"
  GCC_LIB="$MINGW_ROOT/usr/lib/gcc/x86_64-w64-mingw32/14-posix"
  if [[ ! -x "$CLANG" || ! -x "$CLANGXX" || ! -f "$SYSROOT/include/windows.h" ]]; then
    echo "Nem clang-cl nem o toolchain MinGW local estão disponíveis." >&2
    echo "Execute scripts/setup_glue2gpu.sh e instale/prepare o toolchain local." >&2
    exit 1
  fi
  CXX_FLAGS="--gcc-toolchain=$MINGW_ROOT/usr -fms-extensions -femulated-tls -isystem $GCC_LIB/include/c++ -isystem $GCC_LIB/include/c++/x86_64-w64-mingw32 -isystem $GCC_LIB/include/c++/backward -DHAVE_LIBC_MSVCRT=0"
  LINK_FLAGS="-L$GCC_LIB -L$SYSROOT/lib"
  cmake -S "$PROJECT" -B "$BUILD" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_SYSTEM_NAME=Windows \
    -DCMAKE_SYSTEM_PROCESSOR=x86_64 \
    -DCMAKE_C_COMPILER="$CLANG" \
    -DCMAKE_CXX_COMPILER="$CLANGXX" \
    -DCMAKE_C_COMPILER_TARGET=x86_64-w64-mingw32 \
    -DCMAKE_CXX_COMPILER_TARGET=x86_64-w64-mingw32 \
    -DCMAKE_SYSROOT="$SYSROOT" \
    -DCMAKE_FIND_ROOT_PATH="$SYSROOT" \
    -DCMAKE_RC_COMPILER="$MINGW_ROOT/usr/bin/x86_64-w64-mingw32-windres" \
    -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY \
    -DCMAKE_C_FLAGS="--gcc-toolchain=$MINGW_ROOT/usr -fms-extensions -femulated-tls -DHAVE_LIBC_MSVCRT=0" \
    -DCMAKE_CXX_FLAGS="$CXX_FLAGS" \
    -DCMAKE_EXE_LINKER_FLAGS="$LINK_FLAGS" \
    -DCMAKE_SHARED_LINKER_FLAGS="$LINK_FLAGS" \
    -DCMAKE_PREFIX_PATH="$SDK_INSTALL" \
    -DBEN10_ENABLE_GLUE2GPU=ON \
    -DBEN10_GLUE2GPU_SOURCE_DIR="$GLUE" \
    -DBEN10_REGPU_SOURCE_DIR="$REGPU" \
    -DREGPU_GUEST_ABI=rexglue \
    -DREGPU_REXGLUE_DIR="$SDK_INSTALL" \
    -DREGPU_FFX="$FFX" \
    -DREGPU_DIRECTXMATH="$DIRECTXMATH"
fi
cmake --build "$BUILD" --parallel "${BUILD_JOBS:-4}"
if [[ -f "$BUILD/librexgpu-regpu.dll" && ! -f "$BUILD/rexgpu-regpu.dll" ]]; then
  cp -f "$BUILD/librexgpu-regpu.dll" "$BUILD/rexgpu-regpu.dll"
fi

# The MinGW runtime is part of the local PE toolchain, not Wine.  Stage its
# three DLLs beside the executable so the same directory runs on a clean Wine
# prefix and on Windows.
if [[ -z "${BEN10_SKIP_MINGW_RUNTIME:-}" && -d "${MINGW_ROOT:-}" ]]; then
  cp -f "$MINGW_ROOT/usr/lib/gcc/x86_64-w64-mingw32/14-posix/libgcc_s_seh-1.dll" "$BUILD/"
  cp -f "$MINGW_ROOT/usr/lib/gcc/x86_64-w64-mingw32/14-posix/libstdc++-6.dll" "$BUILD/"
  cp -f "$MINGW_ROOT/usr/x86_64-w64-mingw32/lib/libwinpthread-1.dll" "$BUILD/"
fi

echo "Windows Glue2GPU build: $BUILD/ben10_vilgax_attacks.exe"

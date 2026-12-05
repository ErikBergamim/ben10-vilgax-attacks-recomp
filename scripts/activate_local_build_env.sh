#!/usr/bin/env bash
# Source this file from a project script to use the workspace-local toolchain.
WORKSPACE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOOLS_ROOT="$WORKSPACE_ROOT/.tools"

export PATH="$TOOLS_ROOT/bin:$PATH"
export PKG_CONFIG_SYSROOT_DIR="$TOOLS_ROOT/sysroot"
export PKG_CONFIG_PATH="$TOOLS_ROOT/sysroot/usr/lib/x86_64-linux-gnu/pkgconfig:$TOOLS_ROOT/sysroot/usr/share/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
export CMAKE_PREFIX_PATH="$TOOLS_ROOT/sysroot/usr${CMAKE_PREFIX_PATH:+:$CMAKE_PREFIX_PATH}"
export CMAKE_INCLUDE_PATH="$TOOLS_ROOT/sysroot/usr/include${CMAKE_INCLUDE_PATH:+:$CMAKE_INCLUDE_PATH}"
export CMAKE_LIBRARY_PATH="$TOOLS_ROOT/sysroot/usr/lib/x86_64-linux-gnu${CMAKE_LIBRARY_PATH:+:$CMAKE_LIBRARY_PATH}"
export LIBRARY_PATH="$TOOLS_ROOT/sysroot/usr/lib/x86_64-linux-gnu:$TOOLS_ROOT/llvm20/usr/lib/x86_64-linux-gnu${LIBRARY_PATH:+:$LIBRARY_PATH}"
export LD_LIBRARY_PATH="$TOOLS_ROOT/sysroot/usr/lib/x86_64-linux-gnu:$TOOLS_ROOT/llvm20/usr/lib/x86_64-linux-gnu:$TOOLS_ROOT/debian/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

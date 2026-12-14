# ben10_vilgax_attacks - ReXGlue Recompiled Project
#
# The SDK package provides rexglue_project and the rexglue_setup_* functions.

cmake_minimum_required(VERSION 3.25)
project(ben10_vilgax_attacks LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Glue2GPU is an optional Windows/D3D12 path.  The normal Linux build keeps
# the existing Vulkan renderer; enabling this option adds the ReGPU-backed
# plugin and stages it next to the Windows executable.  It is deliberately
# opt-in so a missing Windows SDK or ReGPU checkout cannot break the working
# Linux build.
option(BEN10_ENABLE_GLUE2GPU "Build and stage the Glue2GPU/ReGPU D3D12 plugin" OFF)
option(BEN10_ENABLE_NATIVE_X_RENDERER "Build the legacy NativeXRenderer path when present" ON)
if(NOT EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/../native_x_renderer/CMakeLists.txt")
  set(BEN10_ENABLE_NATIVE_X_RENDERER OFF CACHE BOOL
      "NativeXRenderer source tree is not present" FORCE)
endif()
set(BEN10_GLUE2GPU_SOURCE_DIR
    "${CMAKE_CURRENT_SOURCE_DIR}/../thirdparty/Glue2GPU"
    CACHE PATH "Glue2GPU checkout containing plugin/CMakeLists.txt")
set(BEN10_REGPU_SOURCE_DIR
    "${CMAKE_CURRENT_SOURCE_DIR}/../thirdparty/ReGPU"
    CACHE PATH "ReGPU checkout on the rexglue-driver branch")

if(BEN10_ENABLE_GLUE2GPU)
  if(NOT WIN32)
    message(FATAL_ERROR
            "BEN10_ENABLE_GLUE2GPU requires a Windows/clang-cl build. "
            "Run scripts/build_glue2gpu_windows.sh and test the resulting "
            "binary through Wine/VKD3D-Proton on Linux.")
  endif()
  if(NOT EXISTS "${BEN10_GLUE2GPU_SOURCE_DIR}/plugin/CMakeLists.txt")
    message(FATAL_ERROR
            "Glue2GPU was not found at ${BEN10_GLUE2GPU_SOURCE_DIR}. "
            "Run scripts/setup_glue2gpu.sh first.")
  endif()
  if(NOT EXISTS "${BEN10_REGPU_SOURCE_DIR}/CMakeLists.txt")
    message(FATAL_ERROR
            "ReGPU was not found at ${BEN10_REGPU_SOURCE_DIR}. "
            "Run scripts/setup_glue2gpu.sh first.")
  endif()

  # The plugin's CMake defaults to a ReIGlue checkout.  Point it at this
  # project's SDK so the ABI and runtime are exactly the ones used by the game.
  set(GLUE2GPU_REXGLUE "${CMAKE_CURRENT_SOURCE_DIR}/../toolchain/ReXGlue"
      CACHE PATH "ReXGlue source tree used by Glue2GPU")
  set(GLUE2GPU_REGPU "${BEN10_REGPU_SOURCE_DIR}" CACHE PATH
      "ReGPU checkout used by Glue2GPU")
  add_subdirectory("${BEN10_GLUE2GPU_SOURCE_DIR}/plugin" glue2gpu EXCLUDE_FROM_ALL)
endif()

find_package(rexglue CONFIG REQUIRED)

if(TARGET rex::runtime)
  set(BEN10_REX_RUNTIME_TARGET rex::runtime)
else()
  set(BEN10_REX_RUNTIME_TARGET rex::sdk)
endif()

foreach(_target IN ITEMS SPIRV glslang MachineIndependent GenericCodeGen OSDependent OGLCompiler)
  if (TARGET rex::${_target} AND NOT TARGET glslang::${_target})
    add_library(glslang::${_target} ALIAS rex::${_target})
  endif()
endforeach()

# NativeXRenderer links the main glslang archive by its historical unscoped
# name.  The ReXGlue package exports it as rex::glslang; provide a real target
# alias so CMake carries the imported archive path instead of emitting a bare
# "-lglslang" (which is not on the linker's default search path).
if (TARGET rex::glslang AND NOT TARGET glslang)
  add_library(glslang ALIAS rex::glslang)
endif()

include("${CMAKE_CURRENT_SOURCE_DIR}/generated/default/sources.cmake")
add_custom_target(ben10_vilgax_attacks_codegen
  COMMAND $<TARGET_FILE:rex::rexglue> codegen
          "${CMAKE_CURRENT_SOURCE_DIR}/ben10_vilgax_attacks_manifest.toml"
  WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
  COMMENT "Generating Ben 10 recompiled sources"
  VERBATIM)

if(BEN10_ENABLE_NATIVE_X_RENDERER AND NOT BEN10_ENABLE_GLUE2GPU)
  # NativeXRenderer is the Linux/Vulkan bring-up path.  Glue2GPU supplies the
  # Windows/D3D12 renderer instead, so do not pull Diligent/Vulkan into that
  # target (this also keeps the two renderer implementations independent).
  set(NATIVE_X_RENDERER_DILIGENT_DIR
      "${CMAKE_CURRENT_SOURCE_DIR}/../native_x_renderer/thirdparty/diligent-core"
      CACHE PATH "DiligentCore source tree used by NativeXRenderer")
  set(REXSDK_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../toolchain/ReXGlue"
      CACHE PATH "ReXGlue SDK source tree used by NativeXRenderer")
  include_directories("${NATIVE_X_RENDERER_DILIGENT_DIR}/Graphics/SuperResolution/interface")
  add_subdirectory("${CMAKE_CURRENT_SOURCE_DIR}/../native_x_renderer"
                   native_x_renderer EXCLUDE_FROM_ALL)
endif()

# Host sources. src/main.cpp stays on the executable.
set(BEN10VILGAXATTACKS_HOST_SOURCES
    src/ben10_vilgax_attacks_hooks.cpp)
if(BEN10_ENABLE_NATIVE_X_RENDERER AND NOT BEN10_ENABLE_GLUE2GPU)
  list(APPEND BEN10VILGAXATTACKS_HOST_SOURCES
       src/native/ben10_native_x_renderer_hooks.cpp
       src/native/ben10_native_x_renderer_profile.cpp)
endif()

# OBJECT and never STATIC, an archive drops the REX_EXPORT symbols.
add_library(ben10_vilgax_attacks_common OBJECT ${BEN10VILGAXATTACKS_HOST_SOURCES})
rexglue_apply_target_settings(ben10_vilgax_attacks_common)
target_include_directories(ben10_vilgax_attacks_common PRIVATE
                           "${CMAKE_CURRENT_SOURCE_DIR}"
                           "${CMAKE_CURRENT_SOURCE_DIR}/src"
                           "${CMAKE_CURRENT_SOURCE_DIR}/generated/default"
                           src/native)
if(BEN10_ENABLE_NATIVE_X_RENDERER AND NOT BEN10_ENABLE_GLUE2GPU)
  target_include_directories(ben10_vilgax_attacks_common PRIVATE
                             "${CMAKE_CURRENT_SOURCE_DIR}/../native_x_renderer/include")
endif()
target_link_libraries(ben10_vilgax_attacks_common PRIVATE ${BEN10_REX_RUNTIME_TARGET})

add_executable(ben10_vilgax_attacks src/main.cpp)
if(MINGW)
  set_target_properties(ben10_vilgax_attacks PROPERTIES WIN32_EXECUTABLE OFF)
endif()

target_sources(ben10_vilgax_attacks PRIVATE ${GENERATED_SOURCES})
target_include_directories(ben10_vilgax_attacks PRIVATE
                           "${CMAKE_CURRENT_SOURCE_DIR}"
                           "${CMAKE_CURRENT_SOURCE_DIR}/src"
                           "${CMAKE_CURRENT_SOURCE_DIR}/generated/default")
target_link_libraries(ben10_vilgax_attacks PRIVATE ben10_vilgax_attacks_common
                       ${BEN10_REX_RUNTIME_TARGET})
if(BEN10_ENABLE_GLUE2GPU)
  target_compile_definitions(ben10_vilgax_attacks PRIVATE BEN10_USE_GLUE2GPU=1)
  if(MINGW)
    target_link_libraries(ben10_vilgax_attacks PRIVATE winpthread)
  endif()
elseif(BEN10_ENABLE_NATIVE_X_RENDERER)
  target_link_libraries(ben10_vilgax_attacks PRIVATE native_x_renderer::native_x_renderer)
  target_compile_definitions(ben10_vilgax_attacks PRIVATE BEN10_USE_NATIVE_X_RENDERER=1)
endif()
rexglue_apply_target_settings(ben10_vilgax_attacks)
if(MINGW)
  # XDK/kernel imports are intentionally weak and filled by ReXGlue at
  # runtime; GNU ld still diagnoses their address-table references unless the
  # PE link is told to leave those weak imports unresolved.
  target_link_options(ben10_vilgax_attacks PRIVATE
                      -municode
                      -Wl,--unresolved-symbols=ignore-in-object-files)
endif()
rexglue_configure_target(ben10_vilgax_attacks)

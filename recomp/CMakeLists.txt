# ben10_vilgax_attacks - ReXGlue Recompiled Project
#
# The SDK package provides rexglue_project and the rexglue_setup_* functions.

cmake_minimum_required(VERSION 3.25)
project(ben10_vilgax_attacks LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

if (REXSDK_DIR)
  add_subdirectory("${REXSDK_DIR}" rexglue-sdk)
else ()
  find_package(rexglue 0.12.0 REQUIRED CONFIG)
endif ()
rexglue_project(ben10_vilgax_attacks OUTPUT_DIR generated/default)

# Host sources. src/main.cpp stays on the executable.
set(BEN10VILGAXATTACKS_HOST_SOURCES src/ben10_vilgax_attacks_hooks.cpp)

# OBJECT and never STATIC, an archive drops the REX_EXPORT symbols.
add_library(ben10_vilgax_attacks_common OBJECT ${BEN10VILGAXATTACKS_HOST_SOURCES})
rexglue_setup_host_library(ben10_vilgax_attacks_common)

if (WIN32)
  add_executable(ben10_vilgax_attacks WIN32 src/main.cpp)
else ()
  add_executable(ben10_vilgax_attacks src/main.cpp)
endif ()

rexglue_setup_target(ben10_vilgax_attacks)
target_link_libraries(ben10_vilgax_attacks PRIVATE ben10_vilgax_attacks_common rex::gpu)

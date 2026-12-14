# Ben 10: Alien Force – Vilgax Attacks Recomp

An experimental static recompilation of the Xbox 360 version of *Ben 10: Alien Force – Vilgax Attacks* for Linux, using [ReXGlue](https://github.com/rexglue/rexglue-sdk). This repository contains development scripts and documentation. To generate and run the game, each user must provide files from their own copy locally; game files are not distributed here.

> Fan project. Not affiliated with Cartoon Network, Warner Bros., or the original developers. Ben 10 and related properties belong to their respective owners.

## Project status

The SDK was built locally, code generation for the title completed, and the C++ executable was compiled. On one Linux system, the game opened, audio and controller input were confirmed, and a short gameplay session worked. This does not mean the game is complete or that every level works. The validated path is Linux x86-64 with ReXGlue's Vulkan renderer.

**In progress:** longer campaign validation, scenes, saves, compatibility, and performance. A complete native scene renderer has not been implemented; scene geometry is still drawn by Xenos emulation. Two experimental rendering alternatives are in development: the Windows/D3D12 path through Glue2GPU + ReGPU ([GLUE2GPU.md](docs/GLUE2GPU.md)) and an optional NativeXRenderer target that requires a local `native_x_renderer/` source tree, which is not distributed here. Neither alternative replaces the validated Vulkan path yet.

See [PC validation](docs/PC_VALIDATION.md), the [roadmap](docs/ROADMAP.md), and the [technical plan](docs/PROJECT_PLAN.md) for details and known limitations.

## Requirements and game files

- Linux x86-64; the current workflow uses ReXGlue's Linux AMD64 preset.
- For the optional Windows/D3D12 path: Windows 10/11, LLVM/clang-cl, CMake 3.25 or newer, Ninja, the Windows SDK, and `d3dcompiler_47.dll` (see [GLUE2GPU.md](docs/GLUE2GPU.md)).
- Git with submodule support, Python 3, CMake 3.25 or newer, Ninja, and Clang/Clang++ 20.
- SDL3/Vulkan development libraries and the windowing/audio dependencies required by ReXGlue.
- A copy of the game and its extracted files, supplied by the user under `private/`.

ReXGlue is experimental; its tools, APIs, and compatibility may change. Local compiler and library setup varies by Linux distribution.

## Setup

Clone the repository with its SDK submodule:

```sh
git clone --recurse-submodules https://github.com/ErikBergamim/ben10-vilgax-attacks-recomp.git
cd ben10-vilgax-attacks-recomp
```

Install local tools and dependencies, then build the SDK:

```sh
./scripts/install_local_tools.sh
./scripts/install_local_dev_deps.sh
./scripts/build_sdk.sh
```

Extract files from your own game copy into `private/` (including `default.xex` and the data folders). Generate the recompiled sources from the manifest, then build and run:

```sh
./scripts/generate_recomp.sh
./scripts/build_game.sh
./scripts/run_game.sh
```

`build_game.sh` runs the generation step automatically when `recomp/generated/` is missing.

### D3D12 alternative (Glue2GPU)

There is also an experimental Windows/D3D12 path based on Glue2GPU + ReGPU,
testable on Linux through Wine with VKD3D-Proton. It is optional and does not
replace the default Vulkan build. See [docs/GLUE2GPU.md](docs/GLUE2GPU.md) to
prepare, build, and start the correct executable.

### Windows installation

For end users, there is a portable installer in `installer/`. It accepts the
dump's `.xex`, optionally a folder with the extracted data, and creates a
`Play-Ben10.cmd` launcher with a choice between ReXGlue Vulkan and Glue2GPU
D3D12. See [docs/INSTALL_WINDOWS.md](docs/INSTALL_WINDOWS.md). The dump is
still supplied by the user and is never included in the repository.

The launcher checks that the extracted files, executable, and shared libraries are available. Choose a window mode with:

```sh
./scripts/run_game.sh --ui.fullscreen=false --ui.window_width=1280 --ui.window_height=720
./scripts/run_game.sh --ui.fullscreen=true
```

## Repository layout

```text
docs/                 project status, validation, and technical notes
installer/            Windows installer and launcher scripts
private/              local game files; ignored by Git
recomp/               CMake configuration and project startup code
scripts/              setup, build, run, and helper tools
toolchain/ReXGlue/    ReXGlue SDK fork included as a submodule
```

Generated code, build outputs, captures, profiling data, and local game files are ignored by Git.

## Use of AI

AI tools are used to assist with development and documentation. The project is still in progress; reported results and known limitations are documented in the validation notes and roadmap.

## License

The project's own code is released under the MIT License; see [LICENSE](LICENSE). The ReXGlue SDK submodule and other third-party components keep their own licenses. Game files and trademarks belong to their respective owners and are not included here.

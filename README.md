# Ben 10: Alien Force – Vilgax Attacks Recomp

An experimental static recompilation of the Xbox 360 version of *Ben 10: Alien Force – Vilgax Attacks* for Linux, using [ReXGlue](https://github.com/rexglue/rexglue-sdk). This repository contains development scripts and documentation. To generate and run the game, each user must provide files from their own copy locally; game files are not distributed here.

> Fan project. Not affiliated with Cartoon Network, Warner Bros., or the original developers. Ben 10 and related properties belong to their respective owners.

## Project status

The SDK was built locally, code generation for the title completed, and the C++ executable was compiled. On one Linux system, the game opened, audio and controller input were confirmed, and a short gameplay session worked. This does not mean the game is complete or that every level works.

**In progress:** longer campaign validation, scenes, saves, compatibility, and performance. A complete native renderer has not been implemented. The SDK fork currently contains an experimental Vulkan hook that can draw a test triangle; game scene geometry is not rendered natively yet.

See [PC validation](docs/PC_VALIDATION.md), the [roadmap](docs/ROADMAP.md), and the [technical plan](docs/PROJECT_PLAN.md) for details and known limitations.

## Requirements and game files

- Linux x86-64; the current workflow uses ReXGlue's Linux AMD64 preset.
- Git with submodule support, Python 3, CMake 3.25 or newer, Ninja, and Clang/Clang++ 20.
- SDL3/Vulkan development libraries and the windowing/audio dependencies required by ReXGlue.
- A copy of the game and its extracted files, supplied by the user under `private/`.

ReXGlue is experimental; its tools, APIs, and compatibility may change. Local compiler and library setup varies by Linux distribution.

## Setup

Clone the repository with its SDK submodule:

```sh
git clone --recurse-submodules <REPOSITORY_URL>
cd ben10-vilgax-attacks-recomp
```

Install local tools and dependencies, then build the SDK:

```sh
./scripts/install_local_tools.sh
./scripts/install_local_dev_deps.sh
./scripts/build_sdk.sh
```

Extract files from your own game copy into `private/` (including `default.xex` and the data folders). Then initialize, build, and run the project:

```sh
./scripts/init_recomp.sh
./scripts/build_game.sh
./scripts/run_game.sh
```

### Alternativa D3D12 (Glue2GPU)

Há também um caminho experimental Windows/D3D12 baseado em Glue2GPU + ReGPU,
testável no Linux pelo Wine com VKD3D-Proton. Ele é opcional e não substitui o
build Vulkan padrão. Veja [docs/GLUE2GPU.md](docs/GLUE2GPU.md) para preparar,
compilar e iniciar o executável correto.

### Instalação no Windows

Para usuários finais, há um instalador portátil em `installer/`. Ele aceita o
`.xex` do dump, opcionalmente uma pasta com os dados extraídos, e cria um
`Play-Ben10.cmd` com seleção entre ReXGlue Vulkan e Glue2GPU D3D12. Consulte
[docs/INSTALL_WINDOWS.md](docs/INSTALL_WINDOWS.md). O dump continua sendo
fornecido pelo usuário e nunca é incluído no repositório.

The launcher checks that the extracted files, executable, and shared libraries are available. Choose a window mode with:

```sh
./scripts/run_game.sh --ui.fullscreen=false --ui.window_width=1280 --ui.window_height=720
./scripts/run_game.sh --ui.fullscreen=true
```

## Repository layout

```text
docs/                 project status, validation, and technical notes
private/              local game files; ignored by Git
recomp/               CMake configuration and project startup code
scripts/              setup, build, run, and helper tools
toolchain/ReXGlue/    upstream SDK included as a submodule
```

Generated code, build outputs, captures, profiling data, and local game files are ignored by Git.

## Use of AI

AI tools are used to assist with development and documentation. The project is still in progress; reported results and known limitations are documented in the validation notes and roadmap.

## License

This repository does not yet specify a license for its own code. The ReXGlue SDK has its own license in the submodule. Game files and trademarks belong to their respective owners and are not included here.

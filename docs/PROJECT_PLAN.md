# ReXGlue project plan — Xbox 360

## Linux build requirements

The SDK's Linux preset requires CMake 3.25+, Clang/Clang++ 20+, Ninja, Git, and Python 3. Run `scripts/install_local_tools.sh` to place CMake, Ninja, and Clang 20 in `.tools/` without system-wide installation. The script downloads CMake and Ninja packages from Debian 13 and Clang 20 from the official apt.llvm.org repository.

The build also needs development packages for GTK 3, X11/XCB, XScreenSaver, Wayland, XKB, libdecor, ALSA, PulseAudio, and PipeWire. Common Debian/Ubuntu package names include `libgtk-3-dev`, `libx11-xcb-dev`, `libxss-dev`, `libwayland-dev`, `libwayland-bin`, `wayland-protocols`, `libxkbcommon-dev`, `libdecor-0-dev`, `libasound2-dev`, `libpulse-dev`, and `libpipewire-0.3-dev`.

ReXGlue supports Linux and lists Ubuntu 24.04+ as its reference environment. This workspace was set up locally with CMake 3.31.6, Ninja 1.12.1, Clang 20.1.8, and development libraries under `.tools/`, without global installation. The Linux SDK configuration completes with SDL3 and Vulkan enabled. `scripts/activate_local_build_env.sh` prepares paths for builds.

## Project progress

1. **Done locally:** a USA/Europe copy was extracted under `private/`. The XEX reported Title ID `445007F1`, Media ID `0EF8DB5B`, and version `0.0.0.1`. Game files are not versioned.
2. **Pending:** run the original in Xenia and record a reference route through boot, menus, a level, audio, and save/load.
3. **Done:** `scripts/build_sdk.sh` built and installed the SDK under `toolchain/ReXGlue/out/install/linux-amd64`.
4. **Done locally:** `scripts/init_recomp.sh` created the local `recomp/assets` link to `private/` and generated the title manifest and CMake project.
5. **Done locally:** `scripts/build_game.sh` completed code generation and compiled a 76 MB Debug executable.
6. **Partially verified:** `scripts/run_game.sh` opens a window and selects Vulkan on an RTX 3070. Startup logs include filesystem messages (`ShaderDumpxe:\\CompareBackEnds`), an unimplemented `XFileSectorInformation` call, and an unknown XMA register. These messages and in-game state still need investigation; they do not establish full compatibility.
7. **Next:** document region, revision, title update, compatibility, and limitations without versioning the executable or game data.

## XEX analysis in Ghidra

- Ghidra 12.2 runs with JDK 25. Xenon360 extension 0.8.3 matches that version and adds an XEX loader plus the `PowerPC:BE:64:Xenon-VMX128-32addr` language.
- A first manual import as **Raw Binary** (`PowerPC:BE:32`) did not decode instructions. ReXGlue was used to decode a 9,306,112-byte PE. Since Ghidra's standard PE loader did not accept Xbox 360 format, a flat image mapped by RVA was also generated as an alternative.
- Preferred import: a separate Ghidra project loaded directly from `private/default.xex` using the **Xenon360 XEX** loader and `PowerPC:BE:64:Xenon-VMX128-32addr`.
- The loader reported a retail key, valid integrity signatures/hash, 17 sections, 365 resolved import records, and entry point `0x8241aff8` (base `0x82000000`).
- Automatic analysis completed after resuming with a longer limit (115 s). Some analysis/decompilation warnings remain, and 124,500 synthetic bytes appear at the end of `.reloc`; interpret that region cautiously.
- Checked on 2026-12-04: Ghidra CodeBrowser had `Ben10_Xenon360:/default.xex` open and the `.rep` repository contained the program database. In that state, a 0-byte `.gpr` did not indicate data loss. The GUI held an active lock, so do not run headless analysis on that project while it is open.
- Next: map graphics functions in PPC code and correlate them with recompiled functions and video imports.

## Open limitations

- ReXGlue is experimental; its behavior and API may change.
- Initial code generation completed successfully and produced C++ for this XEX revision.
- ReXGlue provides kernel, filesystem, graphics, audio, and input runtimes, but that does not guarantee full compatibility with this title. Codegen errors, title-specific imports, and rendering behavior may need per-game work.
- The executable compiled and opens a window, but progress in the game still needs verification. Filesystem messages, `XFileSectorInformation`, and XMA behavior may require title-specific hooks or fixes.

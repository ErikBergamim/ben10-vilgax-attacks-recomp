# Roadmap — Ben 10: Alien Force — Vilgax Attacks

## Goal

Evolve the recompilation toward a game-specific native renderer while keeping the emulated version available for comparison and fallback during migration.

## 1. Stabilize what already starts

- Confirm audio in menus, effects, cutscenes, and levels. SDL through PulseAudio is the current default because the direct PipeWire route produced slow audio.
- Review the experimental 22,050 Hz override for XMA sample-rate ID 0 and keep it only if testing confirms it is needed.
- Check cold starts, controls, scene transitions, and return to the menu.
- Investigate filesystem messages and `XFileSectorInformation` only when they cause observable failures.

**Complete when:** menus, audio, controls, and at least one level work across repeated launches without regressions.

## 2. Complete a playable run

- Play through levels, transformations, combat, and cutscenes; record blockers with a short description and reproduction steps.
- Check save/load and resume behavior where available.
- Fix blockers that prevent progress first, then address localized visual or audio issues.

**Complete when:** a full playthrough is possible, with remaining limitations documented.

## 3. Polish the PC experience

- Validate resolution, window/fullscreen behavior, window focus, keyboard/controller input, and audio output.
- Keep a simple launch command and clear messages for missing game files or dependencies.
- Establish a Release baseline for this recompilation and compare changes in the same scene and conditions.
- Profile CPU and GPU separately; optimize only measured bottlenecks.

**Complete when:** another person can start and play using the project instructions without unexpected manual setup.

## 4. Native renderer — new focus

Work proceeds alongside game validation. Migration is incremental: recompiled game logic remains in ReXGlue; a native scene renderer reads game structures and draws through the same presentation path; the Xenos renderer remains available for comparison and fallback.

- **M0:** map a scene, camera, meshes, materials, resources, and XEX hooks.
- **M1:** integrate a native Vulkan RHI and presenter output, with an Emulated/Native switch and safe fallback.
- **M2:** render a short first 3D scene with basic geometry and textures.
- **M3:** port animated characters, materials, lighting, effects, and more scenes.
- **M4:** measure visual parity and performance; skip Xenos passes only after confirming the scene does not depend on their results.

Technical details, criteria, and risks are in [Native renderer](NATIVE_RENDERER.md).

## Scope principle

The first milestone does not promise to replace the entire Xbox 360 GPU. It aims to demonstrate one playable native-rendered scene, with fallback for screens and systems not yet ported. The project will call the renderer complete only after menu, video, effects, and gameplay coverage is documented and validated.

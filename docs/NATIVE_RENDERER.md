# Native renderer — Ben 10: Vilgax Attacks

## Goal

Gradually replace Xenos GPU emulation with a game-specific native renderer while keeping PPC recompilation and ReXGlue's game systems. The first target is one playable 3D scene; menus, videos, and scenes not yet ported may continue through the emulated renderer.

## What “native” means here

The current renderer interprets Xbox 360 GPU commands and reproduces them in Vulkan. A native renderer must understand game-level structures—camera, meshes, materials, textures, lighting, and transforms—and draw them directly with Vulkan. Switching to another graphics API or copying the framebuffer does not remove Xenos emulation.

Skate 3 is a useful architectural reference: it captures scene data with hooks in game functions, has a title-specific scene renderer, uses a shared Vulkan/D3D12 RHI, and falls back to emulation for screens that are not covered. Its layouts, shaders, and models are specific to Skate 3 and cannot be linked directly into this project.

## Current project state

- PPC code is recompiled to C++, and the game runs through ReXGlue.
- Graphics output still goes through `IXenosGraphicsDriver` and the SDK's Xenos command processor.
- The local SDK fork adds a provisional boundary in `rex/gpu/native_guest_output.h`. Vulkan can call an application callback while updating the output image; the current smoke test clears the output and draws a triangle with a native Vulkan pipeline. The title does not yet collect camera, object, mesh, or material state.
- The local game dump contains `.xbx` assets, `default.xex`, FSB audio, and WMV videos. Scene formats and renderer contracts need to be identified before choosing a loading strategy. These files are local and are not part of the public repository.

## Proposed architecture

1. **Keep both paths.** Add an Emulated/Native mode with a safe fallback. Keep the emulated renderer available for comparison and screens that are not implemented.
2. **Integrate with SDK presentation.** Reuse ReXGlue's device, queue, output image, and Vulkan synchronization. Do not create a competing window or device.
3. **Capture scenes in game hooks.** Read validated PPC addresses for the camera, visible objects, transforms, resources, and animation state. Copy data into owned snapshots; do not keep guest pointers between frames.
4. **Decode assets.** Map `.xbx`, textures, buffers, skeletons, and materials to host formats and build a cache with clear invalidation rules.
5. **Port in slices.** Start with static geometry and one scene's camera, then add animated characters, materials, lighting, shadows, and effects.
6. **Compare and expand coverage.** Switch between both paths on the same frame, record differences, and keep incomplete menus, FMVs, and scenes on fallback.

## Milestones

### M0 — Reconnaissance and captures

- Inventory shaders, draws, textures, and resources in a selected scene.
- Identify PPC functions that submit scenes and the camera/mesh objects.
- Save deterministic captures from Xenia and ReXGlue for reference.
- Document formats and addresses with evidence rather than assumptions.

#### EID 1926 — character mesh

Capture `private/captures/bellwood_gameplay_5469.rdc`, frame 5469, shows EID 1926 in an indexed draw of 19,338 indices with Triangle List topology. The Xenia-translated vertex shader reads guest memory through the `xe_shared_memory` storage buffer; there are no traditional vertex attributes in `VTX`.

The `xe_uniform_fetch_constants` block is 768 bytes and appears in SPIR-V as `uint4[48]`. The last entry, vector 47, contains vertex fetches 94 and 95: `xy` is fetch 94 and `zw` is fetch 95. This follows Xenos' grouping of three vertex fetches of two DWORDs per six-DWORD group ([Xenia `xe_gpu_fetch_group_t`](https://github.com/xenia-project/xenia/blob/master/src/xenia/gpu/xenos.h)).

- **Fetch 95 — per-vertex data:** guest address `0x1F6004A0`; the shader computes `base + vertexIndex * 13` DWORDs, a 52-byte stride. It reads attributes in DWORDs 0–10, four normalized byte weights in DWORD 11, and four byte indices in DWORD 12.
- **Fetch 94 — transform palette:** guest address `0x18457D0C`. The four indices from fetch 95 select 16-DWORD (64-byte) records. The shader combines the selected transforms with the four weights, evidence of per-vertex skinning.
- Both use endian mode 2. The address was decoded from the first fetch DWORD (`dword >> 2`), as shown by the shader.

Fragment shader module 13511 lists three 2D images bound in set 3 (indices 0, 2, and 4): resources 17805, 17802, and 17804, all 512×512 BC1_UNORM. In the order confirmed in Texture Viewer, 17805 is a normal map, 17802 a grayscale mask, and 17804 the color texture. The fragment shader samples the X channel of image 17802, puts the scalar in `r2.w`, multiplies it by the lighting factor, and accumulates it into per-pixel lighting. The mask therefore affects this draw's final color. Shader inspection cannot determine whether the material uses it as a specular mask or for another lighting term.

Sampler slots 0, 1, and 3 use sampler 5978: repeat in U/V, ClampEdge in W, linear min/mag filtering, point mip filtering, and LOD 0–0.25. The corresponding signed variants have no bound resource.

This draw provides a concrete starting slice: skinned geometry, stride, guest addresses, transform palette, and material bindings. The exact meaning of remaining attributes, the camera, and the contents/use of each texture remain unknown.

#### First Vulkan capture

1. Open RenderDoc.
2. In **File → Launch Application**, start the game ELF directly, not `run_game.sh`; RenderDoc needs to inject into the graphics process.
   - Executable: `recomp/out/build/linux-amd64/Release/ben10_vilgax_attacks` in the local repository checkout.
   - Working directory: the repository checkout root.
   - Arguments: `--title.game_root=private --gpu.xenos.allow_invalid_fetch_constants=true --gpu.driver=vulkan --gpu.vsync=true --gpu.resolution_scale_x=1 --gpu.resolution_scale_y=1 --ui.fullscreen=false --ui.window_width=1280 --ui.window_height=720`
   - Environment: `SDL_AUDIODRIVER=pulseaudio`
3. Enter Bellwood and stop in an open area after the level has loaded. Wait one second without moving Ben, then press **F12** once.
4. Save the `.rdc` file as `private/captures/bellwood-frame-01.rdc` (`private/` is local and ignored by Git).
5. In Event Browser, find the draws that write the final image. Open a 3D draw in Mesh Viewer and record vertex format/stride, indices, shaders, bound textures, and render-target resolution. Repeat for a scenery object and Ben.

The `run_game.sh` launcher prepares the environment and adds the first two game arguments. Starting the ELF directly removes the shell layer. Its relative RUNPATH (`$ORIGIN` and `$ORIGIN/../lib`) loads build libraries without the launcher's `LD_LIBRARY_PATH`. Do not pass `BEN10_GAME_EXECUTABLE=...` as a game argument; that variable belongs in the environment when using the launcher.

If a capture attempt fails, close the game and RenderDoc processes it started before retrying. On Linux, each RenderDoc target needs a free control port; suspended old launchers can occupy the entire port range and cause a generic connection error.

A capture shows **what** the GPU received; it does not reveal the game's high-level structures by itself. Camera and objects will require correlating buffers/draws with guest-memory snapshots and hooks in PPC functions. RenderDoc can attach to a process started through **Launch Application** and save the next frame with F12, as described in the [official capture guide](https://github.com/baldurk/renderdoc/blob/v1.x/docs/getting_started/quick_start.rst).

**Deliverable:** a minimal map of the scene, resources, and hook points. Draw 1926 is a skinned character and remains a later target; start with a simple static draw from a Bellwood capture.

### M1 — Native infrastructure and mode control

- Define the SDK's minimum RHI: resources, views, pipelines, commands, upload, and rendering to the presenter's output image.
- Integrate Vulkan first, since it is the backend used on this Linux system.
- Add a cvar/hotkey to switch between Emulated and Native modes and show the active path.
- If initialization or rendering fails, fall back to the emulated renderer without closing the game.

**Deliverable:** a simple native image can be presented and toggled with the emulated screen; the game does not yet use the native scene.

#### Initial integration work

The current ReXGlue SDK does not expose the `native_rhi` available in the Skate 3 fork. A provisional boundary was added in `rex/gpu/native_guest_output.h`: Vulkan can call an application callback when updating the output image. `BEN10_NATIVE_CLEAR_TEST=1` enables a dark test background with an orange triangle drawn by a native Vulkan pipeline; without the variable, the callback yields the frame to Xenos. The user confirmed the triangle appears. This verifies shader and pipeline creation, draw submission, and output-image layout transitions.

The Bellwood capture contains 535 draw calls (383 indexed) across 49 graphics pipelines. The small indexed draws are not automatically easy native targets: their Vulkan pipelines have no vertex attributes, because the translated Xenos shaders fetch data from shared guest memory. Draw EID 1926 is known to use skinning and is therefore not the first target. Next, identify one visibly static draw, map its Xenos fetch constants and guest-memory ranges, and convert that one draw to an application-owned vertex/index format. Do not infer that a low index count means static geometry.

To collect the unique draw/fetch combinations while playing, run:

```sh
BEN10_NATIVE_DUMP_DRAWS=1 ./scripts/run_game.sh 2>&1 | tee private/native-draws.log
```

The diagnostic prints each distinct vertex-shader hash, primitive/count combination, fetch sizes, and decoded vertex format/stride once. It is disabled in ordinary runs.

The first log yielded a promising non-skinned candidate: shader `0xE6365C91D503E5B4`, fetch slot 95, a 24-byte vertex stride (`float3` position, `float2` UV, packed 8-bit color), and a Quad List draw of 36 vertices (9 quads). This is only a candidate; its object identity and transform still need to be determined. To save the first matching vertex stream (864 bytes, raw Xbox endian layout) for inspection, run:

```sh
BEN10_NATIVE_DUMP_DRAWS=1 \
BEN10_NATIVE_DUMP_VERTEX="$PWD/private/native-candidate-vertices.bin" \
./scripts/run_game.sh 2>&1 | tee private/native-candidate.log
```

Play until Bellwood geometry is visible, then close the game. The log reports the captured guest address, byte count, and endian mode. The dump is diagnostic input, not a ready-to-render native mesh; decode endian and identify its transform/material before replacing the draw.

### M2 — First 3D scene

- Select a short, repeatable scene, such as an area in the first level.
- Capture its camera and static meshes.
- Draw basic geometry and textures through the native path.
- Keep characters, transparency, and effects on the emulated path until each has adequate coverage.

**Deliverable:** a visible slice of the scene rendered natively, with explicit fallback for the rest.

### M3 — Characters and materials

- Port skinning, bone hierarchies, animation, materials, and lighting.
- Implement combat effects, particles, transparency, and post-processing in order of visual impact.
- Validate transitions between gameplay, menus, FMVs, and level loads.

### M4 — Expand coverage and performance

- Measure visual quality, CPU/GPU time, p95/p99, and power use.
- Reduce or skip Xenos work only when the native renderer covers the corresponding content and game systems do not depend on its output.
- State actual scene coverage; one level does not make a complete renderer.

## Comparison criteria

- Same scene, resolution, and scale; warm up before capture.
- Emulated/Native switching is available during the session.
- Paired screenshots and p50/p95/p99 frame-time metrics.
- No regressions in audio, controls, logic, collision, or game progress.
- Document each known visual difference as an option or limitation.

## Technical risks

- Symbols, layouts, and hook targets must be verified for this dump's XEX revision.
- `.xbx` may require tools and inspection of proprietary data structures before the first mesh can be rendered.
- Some Xenos passes may produce results that the game reads back; skipping them too early may break gameplay, not only graphics.
- A new RHI API changes the ReXGlue submodule. Keep current changes and integrate in small, reviewable steps.

## Technical references

- [Skate3Recomp — native renderer documentation](https://github.com/mchughalex/skate3recomp#native-renderer)
- [Skate 3 native scene capture and orchestration](https://github.com/mchughalex/skate3recomp/blob/main/src/skate3_native_render.cpp)
- [Skate 3 scene shader](https://github.com/mchughalex/skate3recomp/blob/main/src/native/shaders/scene.hlsl)
- Skate 3 SDK fork consulted as a reference: `.tools/skate-rexglue-reference/`.

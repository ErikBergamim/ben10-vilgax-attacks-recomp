# Performance benchmarking

Compare versions of this recompilation against each other, not against Xenia. For each change, capture before and after using the same Release build, scene, resolution, graphics settings, and duration:

```bash
./scripts/run_benchmark_build.sh recomp /tmp/ben10-baseline.csv
# After changing the project, rebuild in Release:
cmake --build recomp/out/build/linux-amd64 --config Release --parallel "$(nproc)"
./scripts/run_benchmark_build.sh recomp /tmp/ben10-after.csv
python3 scripts/compare_frame_metrics.py /tmp/ben10-baseline.csv /tmp/ben10-after.csv
```

If the SDK/ReXGlue changed, install its updated Release build first:

```bash
cmake --build toolchain/ReXGlue/out/build/linux-amd64 --config Release --target install --parallel 4
cmake --build recomp/out/build/linux-amd64 --config Release --parallel "$(nproc)"
```

The runner uses Vulkan, VSync, 1× scaling, and requests a 1280×720 window. Check the actual swapchain size in the log, especially after resizing, and keep it consistent across captures. By default, the runner discards the first 30 seconds and measures for 60 seconds. Set `BEN10_FRAME_METRICS_DELAY_MS` if reaching the selected scene takes longer:

```bash
BEN10_FRAME_METRICS_DELAY_MS=120000 ./scripts/run_benchmark_build.sh recomp /tmp/ben10-baseline.csv
```

To measure FPS without the VSync limit, use `BEN10_VSYNC=false`; the default is `true`. Keep the VSync setting identical across captures.

Use a save/checkpoint and a stable playable scene. Capture each version at least three times using the same route, then compare the medians. Do not interact during the measurement window and keep overlays closed. The CSV records frame intervals at the `XE_SWAP` marker. No valid rows means the capture failed; it does not mean the game ran at zero FPS.

The comparison script reports average FPS, median frame time, p95, p99, maximum, and the share of frames slower than twice the capture's median. These metrics highlight relative stutter but do not isolate CPU from GPU time or identify a specific function. Use Tracy with a profiling build for that, then validate optimizations with another Release capture under the same conditions.

## Profiling PPC functions

A RelWithDebInfo build with Tracy creates a zone for each PPC function. The zones live in profiling-only wrappers, leaving required tail calls in the recompiled function bodies unchanged. Keep this build separate from Release:

```bash
source scripts/activate_local_build_env.sh
cmake -S recomp -B recomp/out/build/linux-amd64-profile \
  -G "Ninja Multi-Config" \
  -DCMAKE_C_COMPILER=clang-20 \
  -DCMAKE_CXX_COMPILER=clang++-20 \
  -DREXSDK_DIR="$PWD/toolchain/ReXGlue" \
  -DREXGLUE_ENABLE_TRACY=ON \
  -DREXGLUE_ENABLE_PERF_COUNTERS=ON
cmake --build recomp/out/build/linux-amd64-profile \
  --config RelWithDebInfo --target ben10_vilgax_attacks --parallel 4
```

Start Tracy and the executable from this build to capture a scene:

```bash
BEN10_GAME_EXECUTABLE="$PWD/recomp/out/build/linux-amd64-profile/RelWithDebInfo/ben10_vilgax_attacks" \
  ./scripts/run_game.sh
```

You can also capture without opening the Tracy GUI and export per-zone CPU statistics. Build the tools once, leave the profiling build in the desired scene, and capture from another terminal:

```bash
./scripts/build_tracy_tools.sh
./scripts/capture_tracy_profile.sh /tmp/ben10-scene.tracy 60
```

The capture script connects to the local client, records for 60 seconds, and limits its memory use to 10% of RAM. The adjacent CSV contains self time, count, maximum, and truncated mean for each zone. Use a new filename for every capture; output files are created with access restricted to the local user.

Use this build to locate per-function costs, not as a performance benchmark. Recompiled code depends on the codegen executable, so changing the SDK also regenerates generated sources.

Press F3 during gameplay to open the diagnostic overlay. It shows FPS and average frame time plus p50, p95, and p99 in a rolling one-second window. Close it before benchmarking so the UI does not add work to the measurement.

## Conditions for reliable results

- Build and run Release for every capture being compared.
- Keep resolution, VSync, scale, scene, save, and shader-cache state the same.
- Warm up the game for the same amount of time before each measurement; do not compare startup or shader compilation with warmed-up gameplay.
- Close Xenia, viewers, screen recording, and performance overlays during captures.
- Keep CSVs under distinct names; do not overwrite the previous baseline.

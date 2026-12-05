# Linux PC validation

## Checks completed

| Area | Check | Result |
|---|---|---|
| Window | `--ui.fullscreen=false --ui.window_width=1280 --ui.window_height=720` | Opened with a 1280×720 swapchain. |
| Fullscreen | Default launch | Opened at 1920×1080 in earlier runs. |
| Controller | SDL3 initialization | Log confirmed a controller connected to user 0. |
| Audio | SDL3 through PipeWire's PulseAudio interface | The user confirmed menu and effects returned to normal speed. |
| Short gameplay | User tested in a window and reported normal operation | No perceived control, focus, or audio issues during the test. |
| Launcher | `bash -n scripts/run_game.sh`; launch with window flags | Syntax valid and arguments applied. |
| Game files/dependencies | Launcher checks | Checks required game files, executable, and linked libraries before launch. |

## Remaining checks

- Play a longer session, including scene transitions and levels, to look for issues not seen in a short session.
- Check resolution and aspect ratio in more than one monitor mode.

Useful commands:

```bash
./scripts/run_game.sh --ui.fullscreen=false --ui.window_width=1280 --ui.window_height=720
./scripts/run_game.sh --ui.fullscreen=true
SDL_AUDIODRIVER=pulseaudio ./scripts/run_game.sh
```

## Comparison with Xenia

A local attempt to start Xenia through Wine failed with `could not load kernel32.dll (c0000135)`, so a comparable reference is not yet available.

When Xenia can run, compare the same game copy and scene at the same resolution and frame limit. Record time to menu, level load time, average/stable FPS, menu audio, and controller/focus behavior. Do not compare FPS from different scenes.

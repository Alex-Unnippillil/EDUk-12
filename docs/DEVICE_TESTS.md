# Lantern Cove device test sheet

Use a fresh test profile. Record the build ID, device, OS, screen size, graphics mode and result for each run. Keep any captures free of children's names, faces or voices.

## Automated preflight

Run from the repository root with Python 3.8+ and the Godot 4.8 Standard editor. Put `godot` on PATH or set `GODOT` to its absolute executable path. On Windows, use the console executable so the verifier can inspect the export log.

```powershell
# Example for Windows PowerShell
$env:GODOT = 'C:\Godot\Godot_v4.8-stable_win64_console.exe'
py -3 tools/verify.py --packs
```

```sh
# macOS or Linux with godot on PATH
python3 tools/verify.py --packs
```

Omit `--packs` for import and headless tests only. The full run also checks the Android and iOS export logs for curriculum JSON, imported models and sound effects, rejects packaged tests and boots both resource packs from `build/`. The PCK files contain game data. Complete the hardware checks below using installed native builds.

## Platform pass

- [ ] **Windows** • Run the project with F5. Open each island by mouse and keys 1–4. Test Escape, Enter, window resizing and Alt+Tab during a drag. Click the edges of targets after resizing.
- [ ] **Android** • Install an ARM64 build on a mid-range phone. Launch in airplane mode, test the system Back gesture from an activity, open the notification shade while holding a piece and resume after screen lock.
- [ ] **iOS** • Install a signed Xcode build on a physical iPhone. Check the notch and home indicator in landscape. Interrupt a move with Control Center, background the app, lock the screen, then return.
- [ ] **Each device** • Confirm that controls remain inside the playable area, taps align with the visible models, and touching the letterbox bars does nothing. A cancelled touch or second finger must never duplicate a placement, trap a piece or block the next gesture.

## Play all 23 rounds

| Activity | Test | Expected result |
| --- | --- | --- |
| Firefly Ferry · 5 | Tap and drag. On the first crossing, board left twice, then right. Tap the overloaded boat, then undo. Try 5 + 0 and 1 + 4 in the last round. | Only the selected passenger returns. Undo removes the latest remaining move. The open crossing needs a passenger on each boat. |
| Pattern Pier · 6 | Try a wrong token, request a hint and fill a missing item at the start, middle and end of a sequence. Undo a correct move in a multi-gap round. | The pattern stays visible. Feedback permits another try. Undo reopens one gap. |
| Shape Studio · 6 | Build the cottage and owl. Try a mismatched piece and a cancelled drag. Check rotations, overlapping layers and undo before the last piece. | The active outline and matching piece stay recognizable. Only an accepted choice adds a layer. |
| Lily Trail · 6 | Tap a pad, try open water with a direction button, then follow a hint. Queue arrows, undo before launch and run a partial route. | Each arrow moves one pad. A blocked direction offers guidance. The flower ends the round once. |

## State, comfort and performance

- [ ] Finish one round in each activity. Return home midway through the next round, close the app fully and reopen it offline. Completed rounds and settings persist. The unfinished round can restart. Replay a finished island and confirm the total stays at or below 23.
- [ ] Test sound off, reduced motion and low power individually and together. Reopen the app after each change. Look for quiet scenery, stable touch targets, visual success cues without sound and readable icons in low power mode.
- [ ] Check small screens, grayscale and low brightness. Try playing without reading instructions or relying on colour alone. Flag any required gesture that has no tap alternative, or any hint that obscures a target.
- [ ] Run a 15-minute loop across all islands on each phone. Record cold launch time, typical and 95th-percentile frame time, peak memory, thermal warnings and input stalls. Compare early and late runs. The frame budgets are 16.7 ms at 60 FPS and 33.3 ms at 30 FPS in low power mode.
- [ ] File each issue with the device, activity, round, settings, exact actions, expected result and observed result. Treat a crash, lost completed progress or an unreachable target as a release blocker.

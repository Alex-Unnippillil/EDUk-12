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

The Pages workflow runs [check_pages.cjs](../tools/check_pages.cjs) after deployment. It opens the published page in a fresh Chrome profile, uses touch input to select an outfit, enters the village, answers both literacy activities and checks the saved results after reload. It then visits Ferry Post, plays the first stage, verifies the checkpoint and exits to the village. For local reproduction, install Playwright Core 1.62.1 in a temporary directory and set NODE_PATH to that directory’s node_modules. With Chrome installed, run `node tools/check_pages.cjs http://127.0.0.1:8080/` against a locally served web export. CHROME_BIN optionally selects a custom Chrome executable.

## Platform pass

- [ ] **Windows** • Run the project with F5. Open each island by mouse and keys 1–6. Test Escape, Enter, window resizing and Alt+Tab during a drag. Click the edges of targets after resizing.
- [ ] **Android** • Install an ARM64 build on a mid-range phone. Launch in airplane mode, test the system Back gesture from an activity, open the notification shade while holding a piece and resume after screen lock.
- [ ] **iOS** • Install a signed Xcode build on a physical iPhone. Check the notch and home indicator in landscape. Interrupt a move with Control Center, background the app, lock the screen, then return.
- [ ] **Each device** • Confirm that controls remain inside the playable area, taps align with the visible models, and touching the letterbox bars does nothing. A cancelled touch or second finger must never duplicate a placement, trap a piece or block the next gesture.

## Browser, village and story

- [ ] Load [the deployed game](https://alex-unnippillil.github.io/EDUk-12/) in a fresh WebGL 2 browser. Verify that the progress screen disappears, all six islands are visible, and there are no missing file requests or script errors.
- [ ] Try the first crossing cutscene. Let it play through once, then press R on the map and skip. Try reduced motion. Check the celebration and return route for an activity started from each entry point.
- [ ] Steer by dragging, tapping paths, pressing arrows and using WASD. Visit all six doors, tap the signs, collect five butterflies and return to the studio. Check the windmill, camera, shoreline boundary and position after leaving the studio.
- [ ] Try all six looks and five colours. Cancel a change, save another, complete a round, wait for the next round and reload. Check that the saved outfit and completed round are restored.
- [ ] Test sound on and off, portrait rotation advice and browser tabs losing focus. Check the sky and lake for streaked particles after changing scenes.

## Play all 75 rounds

| Activity | Test | Expected result |
| --- | --- | --- |
| Firefly Ferry · 5 | Tap and drag. On the first crossing, board left twice, then right. Tap the overloaded boat, then undo. Try 5 + 0 and 1 + 4 in the last round. | Only the selected passenger returns. Undo removes the latest remaining move. The open crossing needs a passenger on each boat. |
| Pattern Pier · 6 | Try a wrong token, request a hint and fill a missing item at the start, middle and end of a sequence. Undo a correct move in a multi-gap round. | The pattern stays visible. Feedback permits another try. Undo reopens one gap. |
| Shape Studio · 6 | Build the cottage and owl. Try a mismatched piece and a cancelled drag. Check rotations, overlapping layers and undo before the last piece. | The active outline and matching piece stay recognizable. Only an accepted choice adds a layer. |
| Lily Trail · 6 | Tap a pad, try open water with a direction button, then follow a hint. Queue arrows, undo before launch and run a partial route. | Each arrow moves one pad. A blocked direction offers guidance. The flower ends the round once. |
| Letter Grove · 26 | Match uppercase to lowercase by tapping, dragging and using number keys. Try the wrong answer, a cancelled drag and undo. | The first two rounds offer two choices, then three. Wrong answers can be retried. |
| Sound Safari · 26 | Listen to all 26 words. Check the Q before U in queen and the final X in box. Replay the picture, leave while the narrator speaks and retry muted. | The voice stops on exit or a correct answer. The written cue is available with sound off. |

## Interiors and lanterns

- [ ] Enter each door and travel directly from Rooms. Drag Pip to each corner, release and switch apps mid-drag. Look for stuck motion or props hidden by the room controls. Try all three discoveries. Check the label, garland and return position after leaving a lesson.
- [ ] Play all six introductions and endings with sound on and off. Check framing in every outfit. Replay the narration, skip mid-line and listen for speech continuing into another scene.
- [ ] Complete all three stages per room. Retry a mismatch, undo a pair, count the empty muffin wells, put the sprout second and replay the longest dance. Check the digits and all three printed word clues in silent play.
- [ ] Close during the first success animation and confirm Resume starts at step two. Reload a version 3 save and check stars, letters, outfit, badges and preferences before and after the upgrade.
- [ ] After five lamps, verify that the parade stays locked. Earn the sixth and check that six friends wave and the lanterns rise. Replay with Less motion. Confirm the finale can be closed, reopened and replayed without changing the journal.
- [ ] Compare frame time, memory and heat with Battery saver on and off during repeated travel between the garden, eight-button board and parade. Record screen dimensions, 3D scale and any frame stalls when a room first appears.

## Friendship quests and free letter selection

- [ ] Meet each resident with the touch marker and the Friends book. Check speech replay, subtitles, mute, reduced motion, a cancelled touch and an interruption. Fly over each friend to check clearance.
- [ ] Give Poppy three, five and four carrots. Check overfill recovery. Try Maple’s biggest jar first and use the hint. Take a detour on Sunny’s pond, undo after collecting a duckling, then return to the nest with all three.
- [ ] Finish each quest twice. Verify the three keepsakes, the changed replay layouts and the return to each friend. Check that badges remain separate from stars. Reload after accepting and after finishing.
- [ ] Load an older journal with all 35 earlier stars. Each literacy island should open at B. Select Z from A–Z, solve it, reload, then confirm that Z stays earned and B is still available. Try X and Q in both activities with sound on and off.

## State, comfort and performance

- [ ] Finish one round in each activity. Return home midway through the next round, close the app fully and reopen it offline. Completed rounds and settings persist. The unfinished round can restart. Replay a finished island and confirm the total stays at or below 75.
- [ ] Test sound off, reduced motion and low power individually and together. Reopen the app after each change. Look for quiet scenery, stable touch targets, visual success cues without sound and readable icons in low power mode.
- [ ] Check small screens, grayscale and low brightness. Try playing without reading instructions or relying on colour alone. Flag any required gesture that has no tap alternative, or any hint that obscures a target.
- [ ] Run a 15-minute loop across all islands on each phone. Record cold launch time, typical and 95th-percentile frame time, peak memory, thermal warnings and input stalls. Compare early and late runs. The frame budgets are 16.7 ms at 60 FPS and 33.3 ms at 30 FPS in low power mode.
- [ ] File each issue with the device, activity, round, settings, exact actions, expected result and observed result. Treat a crash, lost completed progress or an unreachable target as a release blocker.

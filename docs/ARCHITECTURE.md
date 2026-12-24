# Lantern Cove architecture

## What happens on a turn

The main scene restores progress and shows the island map. A tap selects a 3D stage. The activity projects a touch into the play space or checks it against projected mesh positions, applies its own rules and animates the result. A successful round emits a checkpoint. The app saves it, the next round begins automatically, and finishing an island brings the child home. A hint always leaves the next action to the player.

| Component | Responsibility |
| --- | --- |
| [App host](../game/app/main.gd) | Loads the map or one active stage, connects signals, transitions, sound and graphics settings. |
| [Island models](../game/app/islands.gd) and [HUD](../game/app/interface.gd) | Build the four selectable miniature worlds, controls, progress pips and celebrations. |
| [Journal](../game/app/journal.gd) | Validates and saves local progress and preferences, independent of the 3D scene. |
| [Ferry rules](../game/domain/ferry.gd) and [view](../game/ui/ferry_view.gd) | Check group sizes, board, return, undo and animate a crossing. The [cove](../game/world/cove.gd) keeps each passenger's identity during movement. |
| [Workshop](../game/garden/workshop.gd) | Creates a board from data, highlights one target at a time, validates the answer, flies the piece into place and reveals the next target. |
| [Trail rules](../game/trail/plan.gd) and [scene](../game/trail/trail.gd) | Validate arrow sequences against a grid. A breadth-first search from the goal gives a useful next move after a detour. |
| [World](../game/world/) | Shared lake, environment, character animation, toy geometry and surface materials. |

### Activity contract

The host assigns `start_index` and `reduced_motion` before the activity enters the tree. `placed` triggers a short effect. `round_completed(index)` advances the journal only for the next uncredited round. `finished` returns to the map. The ferry also has a standalone replay mode, so it uses `hosted` and `activity_finished`. The two workshop islands use a common scene with a `shapes` selector. Each stage handles one pointer at a time, clears a held gesture on focus loss and accepts mouse input for desktop testing.

## Kindergarten scope

These are design mappings for selected skills in the [Ontario 2026 Kindergarten expectations](https://www.kprschools.ca/media/x0yfph5h/kindergarten-overall-expectations-specific-expectations-may6-1.pdf). The activities offer practice. A star records completion and cannot establish independent mastery.

| Activity | Target | Source and progression | Follow-up away from the screen |
| --- | --- | --- | --- |
| Firefly Ferry | A6.5 · compose and decompose small quantities | [Ferry data](../game/content/k_ferry.json) uses totals 3–5. Fixed targets give way to any split with both boats occupied. | Give the child five counters and two cups. Ask for a different way to share them. |
| Pattern Pier | A7.4 · extend and repair a repeating pattern | [Pattern data](../game/content/patterns.json) uses units of length 2 or 3 across six positions. Gaps move from the end to the middle and beginning. | Start a clap, clap, tap pattern. Pause at a different point. |
| Shape Studio | A9.5 · combine shapes into pictures | [Picture data](../game/content/shapes.json) builds six pictures from three to six pieces. Rotation is assisted. | Invite the child to make a new picture from the same shapes. |
| Lily Trail | B11.1–B11.3 · give and revise directions | [Map definitions](../game/trail/plan.gd) move from one hop to plans of up to four. A child can undo, follow another path or run a shorter plan. | Arrange floor markers and have the child direct an adult to a destination. |

## Content and saves

The app stores version 1 of `user://lantern-v1.json` in Godot's app data folder. It contains completed counts keyed by ferry, pattern, shapes and trail, plus sound, reduced motion and battery settings. It writes a candidate file, reads it back, keeps a valid backup and promotes the candidate. Restoration checks the main file, candidate and backup in order. There are no names, cloud calls or tracking IDs. An interrupted round restarts. Replay preserves all earned stars.

To append a round, keep the previous IDs and order. Add a unique ID and the data described below. Update `Journal.LENGTHS`, the total on the map, relevant tests and documentation. The current save format relies on order. Introduce a migration to stable round IDs **before** reordering existing levels or combining grade packs.

- **Ferry** · Supply a total and two targets summing to it, or enable an open split with zero targets. Check the layout before expanding beyond five passengers.
- **Pattern** · Enter an ordered `unit`, zero-based `holes` and distinct `choices`. The child must be able to infer the unit from the remaining positions. Include the correct token for every gap.
- **Shape** · Each tile is an ordered array of shape name, local X, local Y, radius and rotation in degrees. Positive Y points up. Tiles added later sit closer to the camera. Check overlaps in the smallest supported layout.
- **Trail** · In `Plan.ROUNDS` use rows of equal width, exactly one S and F, lowercase o for a pad and a dot for water. Keep all pads connected, stay within the 12-pad pool and check the projected positions against the compass.

For a future grade, add a catalogue mapping grade, skill, pack version and activity type to a scene and data source. Reuse an existing rule when only difficulty changes. Introduce a new scene for a new action. A grade selector, catalogue and save migration remain future work.

## Rendering and assets

The landscape design area is 1280 × 720 with aspect fit. Wider screens can have side bars. The characters, lake, boats, islands, pads, workshop and tokens are geometry. Text, icons and guide arrows use a canvas overlay. The Mobile renderer uses a single active camera, directional light, cool ambient fill and simulated water reflections. [Habitat](../game/world/habitat.gd) groups petals, drifting lights and chimney wisps in MultiMeshes. [Toys](../game/world/toys.gd) caches extruded shapes and enamel materials. The default cap is 60 FPS with 2× MSAA. Battery saver caps at 30 FPS with 0.78 linear 3D render scale and MSAA off. These are settings. Actual frame pacing and battery use require [device measurements](DEVICE_TESTS.md).

The [character controller](../game/world/firefly_actor.gd) animates a hierarchy of pivots. Keep Hover, Face, Eyes, Pupils, Smile, Ribbon, HandL, HandR, WingL and WingR when changing the firefly. Travel belongs to the activity, while the actor supplies blink timing, wing strokes, gaze, banking, gestures and settling.

### Rebuild artwork

All four ready-to-import GLBs are tracked. To replace them after editing the generators, run Blender 4.3.2 from the repository root. Regeneration overwrites models. Reimport and run the tests afterward.

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/make_cast.py
blender --background --factory-startup --python-exit-code 1 --python tools/make_shore.py
godot --headless --path game --import
```

To regenerate the documentation art, export the posed geometry from Godot after import. The Blender script renders the cover and each still. The gallery leaves out interface controls, particles and runtime effects. The temporary GLBs go to the ignored build directory.

```sh
godot --headless --path game --script ../tools/export_gallery.gd
blender --background --factory-startup --python-exit-code 1 --python tools/render_preview.py
for scene in islands pattern-pier shape-studio lily-trail
do
    blender --background --factory-startup --python-exit-code 1 --python tools/render_preview.py -- "$scene"
done
```

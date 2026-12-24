# Lantern Cove architecture

## What happens on a turn

The main scene restores progress and shows the island map. A tap selects a 3D stage. Explore village opens a short arrival sequence on the first visit, then the player can steer Pip around the village. The activity projects a touch into the play space or checks it against projected mesh positions, applies its own rules and animates the result. A successful round emits a checkpoint. The app saves it, the next round begins automatically, and finishing an activity sends up a lantern before returning to the map or the room where play began. A hint always leaves the next action to the player.

| Component | Responsibility |
| --- | --- |
| [App host](../game/app/main.gd) | Loads the map or one active stage, connects signals, transitions, sound and graphics settings. |
| [Island models](../game/app/islands.gd) and [HUD](../game/app/interface.gd) | Build the six selectable miniature worlds, controls, progress pips and celebrations. |
| [Journal](../game/app/journal.gd) | Validates and saves local progress and preferences, independent of the 3D scene. |
| [Ferry rules](../game/domain/ferry.gd) and [view](../game/ui/ferry_view.gd) | Check group sizes, board, return, undo and animate a crossing. The [cove](../game/world/cove.gd) keeps each passenger's identity during movement. |
| [Workshop](../game/garden/workshop.gd) | Creates a board from data, highlights one target at a time, validates the answer, flies the piece into place and reveals the next target. |
| [Trail rules](../game/trail/plan.gd) and [scene](../game/trail/trail.gd) | Validate arrow sequences against a grid. A breadth-first search from the goal gives a useful next move after a detour. |
| [Village](../game/village/village.gd) | Bounded ground projection, tap targets, drag steering, keyboard motion, camera follow, destination markers, windmill and five butterfly followers. |
| [Interiors](../game/festival/room.gd) and [room controls](../game/festival/room_ui.gd) | Project taps to a safe flying area, handle discoveries, choreograph the conversation, present the puzzle and play the ending. |
| [Story data](../game/festival/festival.gd), [rules](../game/festival/challenge.gd) and [props](../game/festival/props.gd) | Pair each gate with its cast, story, feedback, puzzle rules and 3D objects. |
| [Parade](../game/festival/parade.gd) | Present six live portraits for travel and stage the parade with moving floats, a camera pass, Pip and six rising lanterns. |
| [Friend actors](../game/village/friend.gd) and [visit stage](../game/app/visit.gd) | Use the same articulated models for proximity greetings, the Friends book, spoken requests, games and thank-you scenes. The stage also builds the alphabet tray from the content order. |
| [Minigames](../game/play/play.gd) | Own carrot selection, jar ordering and the duckling route. [Pond](../game/play/pond.gd) searches the pad and flock state together to suggest a next hop after a detour. |
| [Outfit studio](../game/app/studio.gd) and [wardrobe](../game/app/wardrobe.gd) | Preview six accessories and five colour choices. Keep temporary changes on the preview until the child selects Wear it. Attach the saved outfit to Pip's face pivot. |
| [Story](../game/app/story.gd) | Move the camera, boat, lanterns and hero on the lake in real time. Tapping skips a sequence. Reduced motion skips both automatic sequences. |
| [Literacy](../game/literacy/literacy.gd) | Share the scene and interaction rules between two activities. Generate rounded letter meshes and 3D objects from code, load matching word prompts, and show a text cue in quiet mode. |
| [World](../game/world/) | Shared lake, environment, character animation, toy geometry and surface materials. |

### Navigation and continuity

The app host tracks the source of each activity. The six entries in `ACTIVITIES`, `TITLES` and the village gates use the same order. Negative IDs select the menu, village, wardrobe, cutscene, Friends book, request or reward, minigame, alphabet tray, room, room selector and parade. The saved journal holds completed counts, outfit, introduction flag and accessibility settings. The current village position and five butterfly flags live in memory. Switching outfits restores the position. An island lesson returns to its caller. Leaving an interior restores the matching outdoor entrance. Returning from Rooms without choosing a destination restores the previous scene. A full restart begins a fresh butterfly search.

### Interior stories

Each door opens the same cutaway shell with one room-specific furniture mesh and one resident. Both are loaded on demand. The [room builder](../game/festival/art/build_rooms.py) samples occlusion against each layer and adds warm light near fixtures to the vertex colours. Four additive halos and two soft contact shadows avoid a real-time shadow pass. The [cast builder](../game/festival/art/build_cast.py) uses the village pivot layout and optional tail. Head turns follow Pip, ears settle after hops and the hands and feet swing in opposition. Less motion keeps the camera still while exploring and shows the conversation at its final framing.

The room has four modes. Exploring lets Pip steer toward toys and follows Pip across the floor. Talking freezes navigation, brings the two characters together, plays the request and shows a clue. Accepting starts the first unfinished stage. The final success lights the room lantern and offers the parade once all six are lit. Back always returns to exploration before leaving the room. Each mode clears pointer capture and stops the previous line of dialogue.

A challenge owns the ordered choices and move history. The room handles timing and input, including the delay before a mismatched button flips back. The board projects each choice into the camera view at the same screen coordinate used to test taps. Rounded digit meshes share the alphabet stroke renderer. The dance uses shape, position, a marker and a halo so colour is optional. Hints leave the actual choice to the child.

### Activity contract

The host assigns `start_index` and `reduced_motion` before the activity enters the tree. `placed` triggers a short effect. `round_completed(index)` advances a sequential island at its next uncredited round, or records any new letter once. `finished` returns to the map. The ferry also has a standalone replay mode, so it uses `hosted` and `activity_finished`. The two workshop islands use a common scene with a `shapes` selector. The literacy pair uses `phonics` to switch modes. The host provides the sound and outfit preferences on entry. Each stage handles one pointer at a time, clears a held gesture on focus loss and accepts mouse input for desktop testing.

### Friendship loop

A resident emits `meet_friend(id)` through the village. The book provides a second way to start the conversation. The host records the return point, plays the request and starts the chosen game on acceptance. `placed` provides feedback and `finished` awards a keepsake. Each entry in `quests` is 0 before acceptance, 1 while unfinished or 2 once complete. Leaving restarts the puzzle on the next attempt. Replay retains the reward and changes the arrangement. Book visits return to the resident’s meeting spot.

## Kindergarten scope

These are design mappings for selected skills in the [Ontario 2026 Kindergarten expectations](https://www.kprschools.ca/media/x0yfph5h/kindergarten-overall-expectations-specific-expectations-may6-1.pdf). The activities offer practice. A star records completion and cannot establish independent mastery.

| Activity | Target | Source and progression | Follow-up away from the screen |
| --- | --- | --- | --- |
| Firefly Ferry | A6.5 · compose and decompose small quantities | [Ferry data](../game/content/k_ferry.json) uses totals 3–5. Fixed targets give way to any split with both boats occupied. | Give the child five counters and two cups. Ask for a different way to share them. |
| Pattern Pier | A7.4 · extend and repair a repeating pattern | [Pattern data](../game/content/patterns.json) uses units of length 2 or 3 across six positions. Gaps move from the end to the middle and beginning. | Start a clap, clap, tap pattern. Pause at a different point. |
| Shape Studio | A9.5 · combine shapes into pictures | [Picture data](../game/content/shapes.json) builds six pictures from three to six pieces. Rotation is assisted. | Invite the child to make a new picture from the same shapes. |
| Lily Trail | B11.1–B11.3 · give and revise directions | [Map definitions](../game/trail/plan.gd) move from one hop to plans of up to four. A child can undo, follow another path or run a shorter plan. | Arrange floor markers and have the child direct an adult to a destination. |

The two English literacy activities cover all 26 letters. The village offers a second setting for counting a set, comparing size and planning a route.

| Activity | Target | Progression | Follow-up |
| --- | --- | --- | --- |
| Letter Grove | Match letter forms | Start with two lowercase options, then distinguish three. | Find the same letter on a book cover in a different typeface. |
| Sound Safari | Connect sounds and spelling | A spoken word and model prompt the child to select the beginning letter in 24 rounds. Queen pairs Q with U for /kw/. Box uses final X for /ks/. Muted play uses the written word and practises visual matching. | Try a new object with the same beginning sound. |

The two activities share [literacy.json](../game/content/literacy.json). To replace a picture or extend the pack, provide its uppercase target, unique lowercase options, [letter shapes](../game/literacy/letter_tiles.gd), a [3D picture](../game/literacy/field_kit.gd), a spoken WAV matching the word ID, and validation tests. Keep each row position stable. Review the vowel sounds and the special cases in queen and box with an educator. This activity introduces one example per letter. Further phonics work should include more examples, blending and segmentation. Confirm the muted alternative separately.

### Extending a story

Keep the indexes of the six doors stable across releases. Edit the spoken lines and captions together. Each room currently has three tasks and uses an explicit chapter value per stage. Add a save migration before changing that length. Keep an early success, a retry with the pieces still visible and an unhurried way to repeat the prompt. Test silent play and a return to the scene after closing it. The [festival suite](../game/festival/tests/festival_test.gd) covers all six games, including repeat play.

To look for transfer, try the task with different objects. Show a tray with five spaces and two counters. Ask how many will fill the tray, let the child check and then change the starting number. After a dance round, take turns making a two-action pattern with claps and taps. For missing letters, invite the child to tell you where the sound occurs and try another familiar word.

## Content and saves

The app stores version 4 of `user://lantern-v1.json` in Godot's app data folder. The filename stays unchanged so version 1 saves can be migrated in place. Four original counts and preferences are retained. The new letter and sound counts start at zero. Version 2 adds those counts, the outfit, colour and intro state. Version 3 adds the three quest states and two 26-bit masks keyed by content row. Older completed letter counts become contiguous prefixes, so all six previous letters keep their original positions. Version 4 adds six validated chapter values in stable door order. An unvisited story has value 0. Values 1–3 point to the next unfinished stage and 4 lights the lantern permanently. Only the next checkpoint is accepted. Earlier saves start with zero lanterns and retain all progress. The A–Z buttons resolve the displayed letter through the content pack. The host validates the population of each mask against its saved count. Keep the project-scoped `lantern-cove.v2:` browser key so upgrades find the old data.

Native builds write a candidate file, read it back, keep a valid backup and promote the candidate. The Web build writes the validated JSON synchronously to localStorage using a key scoped to the project path. It reads back the value before acknowledging a save. The Godot file journal remains the fallback for restricted storage and existing browser saves. Restoration checks the main file, candidate and backup in order. There are no names, cloud calls or tracking IDs. An interrupted round restarts. Replay preserves all earned stars.

To append a round, keep the previous IDs and order. Add a unique ID and the data described below. Update `Journal.LENGTHS`, `Journal.CAP` and the web check, relevant tests and documentation. The current save format relies on order. Introduce a migration to stable round IDs **before** reordering existing levels or combining grade packs.

- **Ferry** · Supply a total and two targets summing to it, or enable an open split with zero targets. Check the layout before expanding beyond five passengers.
- **Pattern** · Enter an ordered `unit`, zero-based `holes` and distinct `choices`. The child must be able to infer the unit from the remaining positions. Include the correct token for every gap.
- **Shape** · Each tile is an ordered array of shape name, local X, local Y, radius and rotation in degrees. Positive Y points up. Tiles added later sit closer to the camera. Check overlaps in the smallest supported layout.
- **Trail** · In `Plan.ROUNDS` use rows of equal width, exactly one S and F, lowercase o for a pad and a dot for water. Keep all pads connected, stay within the 12-pad pool and check the projected positions against the compass.

For a future grade, add a catalogue mapping grade, skill, pack version and activity type to a scene and data source. Reuse an existing rule when only difficulty changes. Introduce a new scene for a new action. A grade selector, catalogue and save migration remain future work.

## Rendering and assets

The landscape design area is 1280 × 720 with aspect fit. Wider screens can have side bars. The characters, lake, boats, islands, pads, workshop and tokens are geometry. Text, icons and guide arrows use a canvas overlay. The Android and iOS Mobile renderer uses a single active camera, directional light, cool ambient fill and simulated water reflections. [Habitat](../game/world/habitat.gd) groups petals, drifting lights and chimney wisps in MultiMeshes. [Toys](../game/world/toys.gd) caches extruded shapes and enamel materials. The browser uses Compatibility rendering and small individual particle meshes to avoid a WebGL instancing issue during scene changes. In the village, each butterfly uses one shader-animated mesh and the 52 drifting petals and glints share one mesh. Away from the village, distant decoration updates target 30 Hz. The HUD reuses cached drawing between changes. The default cap is 60 FPS with 2× MSAA. Battery saver caps at 30 FPS with 0.78 linear 3D render scale and MSAA off. On high-density touchscreens the world targets at most 1080 pixels in height or 720 in Battery saver, with a minimum 0.25 linear scale. HUD text retains display resolution. Actual frame pacing and battery use require [device measurements](DEVICE_TESTS.md).

The [character controller](../game/world/firefly_actor.gd) animates a hierarchy of pivots. Keep Hover, Face, Eyes, Pupils, Smile, Grin, Ribbon, HandL, HandR, WingL and WingR when changing the firefly. Travel belongs to the activity, while the actor supplies blink timing, wing strokes, gaze, banking, gestures and settling.

### Rebuild artwork

All 21 ready-to-import GLBs are tracked. To replace them after editing the generators, run Blender 4.3.2 from the repository root. Regeneration overwrites models. Reimport and run the tests afterward.

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/make_cast.py
blender --background --factory-startup --python-exit-code 1 --python tools/make_shore.py
blender --background --factory-startup --python-exit-code 1 --python game/village/art/build_village.py
blender --background --factory-startup --python-exit-code 1 --python game/village/art/build_friends.py
blender --background --factory-startup --python-exit-code 1 --python game/festival/art/build_cast.py
blender --background --factory-startup --python-exit-code 1 --python game/festival/art/build_rooms.py
blender --background --factory-startup --python-exit-code 1 --python game/village/art/render_friends.py -- docs/web-cover.jpg
godot --headless --path game --import
```

To regenerate the documentation art, export the posed geometry from Godot after import. The Blender script renders the cover and each still. The gallery leaves out interface controls, particles and runtime effects. The temporary GLBs go to the ignored build directory.

```sh
godot --headless --path game --script ../tools/export_gallery.gd
blender --background --factory-startup --python-exit-code 1 --python tools/render_preview.py
for scene in islands pattern-pier shape-studio lily-trail letter-grove sound-safari
do
    blender --background --factory-startup --python-exit-code 1 --python tools/render_preview.py -- "$scene"
done
```

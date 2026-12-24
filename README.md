# EDUk-12 • Lantern Cove

**Version 0.2.0** · A fully 3D, offline kindergarten game built in Godot 4.8 Standard. Pick one of four floating islands and help a little firefly explore the cove. All four islands are open from the start, with 23 rounds to explore. There are no countdowns, ads, purchases or sign-ins.

![Three fireflies hover over two rowboats in a lantern-lit woodland cove.](docs/firefly-ferry.jpg)

*Firefly Ferry art preview. This Blender render uses the game's models with posed characters, still-frame lighting and an approximation of the lake shader. It is separate from the live mobile renderer.*

## Play

1. Download the [project ZIP](https://github.com/Alex-Unnippillil/EDUk-12/archive/refs/heads/main.zip) and extract it, or clone the repository.
2. In [Godot 4.8 Standard](https://godotengine.org/download/archive/4.8-stable/), choose **Import**, select `game/project.godot` and let the assets import.
3. Press **F5**. Tap an island or use the number keys **1–4**. **Enter** starts the highlighted island. A mouse works anywhere a tap does.

| Island | Rounds | What to do |
| --- | ---: | --- |
| 1 · Firefly Ferry | 5 | Tap a boat or drag a passenger aboard. Light each porthole and help everyone cross. In the last round each boat needs at least one friend. |
| 2 · Pattern Pier | 6 | Find what comes next or repair gaps in a repeating pattern. Tap a token or drag it to the sparkling space. |
| 3 · Shape Studio | 6 | Match a silhouette to build a cottage, train, sailboat, butterfly, rocket and owl. Pieces turn as they fly into place. |
| 4 · Lily Trail | 6 | Reach the flower by tapping adjacent pads or directional arrows. Later rounds let you plan up to four hops. Press the centre button to run a shorter route. Arrow keys and Space also work. |

Use **Undo** to revise a move, the **light bulb** for a visual hint and **Home** or **Esc** to return to the cove. A wrong choice leaves the round open for another try. The journal saves one star per completed round on this device. Reopening an island starts at its first unfinished round. Finished islands can be replayed.

The speaker, **Less motion** and **Battery saver** switches are on the island map. Sound effects are optional. Important feedback also appears on screen. The default profile targets 60 FPS. Battery saver caps the game at 30 FPS and reduces 3D resolution while keeping the controls sharp.

## Gallery

| Island map | Pattern Pier |
| --- | --- |
| ![Four miniature islands rising from the lake](docs/islands.jpg) | ![A wooden pattern board and two enamel tokens](docs/pattern-pier.jpg) |
| **Shape Studio** | **Lily Trail** |
| ![An owl assembled from circles, triangles and a diamond](docs/shape-studio.jpg) | ![A winding path of lily pads leading to a lotus](docs/lily-trail.jpg) |

*These Blender stills use geometry exported from the game scenes. The in-game controls and effects are omitted to show the models.*

## Build and review

- [Setup, verification and native Android and iOS exports](SETUP.md)
- [Scene architecture, curriculum map and content authoring](docs/ARCHITECTURE.md)
- [Device test checklist and performance targets](docs/DEVICE_TESTS.md)
- [Development roadmap](docs/ROADMAP.md)

The game includes original 3D models, Blender generators, shaders, GDScript, sound effects, curriculum data and five automated test suites. The Android and iOS presets contain example identifiers. Device performance, signing, accessibility and classroom playtests still need validation.

## Credits

The project uses the [Godot Engine](https://godotengine.org/license/) and [Nunito Bold](game/fonts/OFL.txt) by the Nunito Project Authors under the SIL Open Font License 1.1. The two gameplay sound effects were generated with OpenAI Sound and edited for the game. The art generators and preview script are in [tools](tools/). No project-wide licence has been selected. Include [Godot and third-party notices](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html) before distributing binaries.

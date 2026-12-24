# Lantern Cove · EDUk-12

**[Play Lantern Cove on GitHub Pages](https://alex-unnippillil.github.io/EDUk-12/)**

Help Poppy gather carrots, sort honey jars for Maple and lead Sunny’s ducklings home. Fly freely with Pip, collect five butterflies or choose a lesson from the island map. **Version 0.4.0 has 75 kindergarten rounds and three replayable friendship quests.**

![Maple, Poppy and Sunny in Lantern Cove, rendered from the game models](docs/web-cover.jpg)

## Start playing

Open the [game](https://alex-unnippillil.github.io/EDUk-12/) in a browser with WebGL 2 and WebAssembly. Allow the first download to finish. Turn a phone sideways. Select **Explore village** for the animated arrival, or tap an island to go directly to a game. There is no account, timer, advertising or in-game purchase.

| In the game | Touch or mouse | Keyboard |
| --- | --- | --- |
| Island map | Select an island, Explore village or Outfit | 1–6 for activities, Enter to explore, C for outfits |
| Village | Tap a path, drag to steer or select a destination sign. Press the gold button near the door. | Arrows or WASD to fly, 1–6 to approach a destination, E or Enter to enter |
| Village friends | Tap a resident and use the meeting button, or open **Friends** at the top of the village. | 7–9 approach a friend, Enter talks. F opens Friends, then 1–3 choose a portrait. |
| Friend request | Tap the speaker or character to hear the request again. Select **Let’s help!** | Space repeats the request, Enter continues. |
| A–Z | Open A–Z in either literacy game. Tap any letter. Stars mark ones already earned. | Tab opens the picker. Type a letter. |
| Outfit studio | Pick a look and a colour. Tap Pip to spin. **Wear it!** saves. The back arrow cancels. | 1–6 to try looks, left and right change colour, Enter saves |
| Cutscenes | Tap anywhere to skip | Space or Enter skips. R on the island map replays the arrival. |
| Return | Home leaves an activity. Map leaves the village. | Esc |

![Pip arriving by boat during the opening cutscene](docs/arrival.png)

Pip can wear six looks with five colour choices. Find the butterflies around the village and they will follow Pip for this session, including trips through the outfit studio. Each finished activity has a lantern celebration. The **Less motion** setting skips automatic cutscenes and simplifies movement. The speaker button toggles sound. **Battery saver** lowers 3D resolution and sets a 30 FPS cap.

![Pip wearing a star above a blue bow, with six looks and five colour choices](docs/outfits.png)

## Meet the neighbours

![The three selectable 3D characters on the Friends screen in Chromium](docs/friends.png)

| Friend | Mission | Ways to play |
| --- | --- | --- |
| Poppy the rabbit | Carrot Patch | Pick four of six carrots, then deliver the basket. If there are too many, tap one back into its patch. Keys 1–6 select carrots and Enter submits. |
| Maple the bear | Honey Shelf | Tap the three honey jars in order from smallest to biggest. Look at the outlines for clues. Keys 1–3 work too. |
| Sunny the duck | Duckling Rescue | Move to adjacent lily pads, find the three ducklings and return to the nest. Tap pads or direction buttons, or use arrows or WASD. |

Each friend gives Pip a keepsake. The berry heart, honey star and pond flower appear in the Friends book. Replays change the layout while keeping all three awards. Return later to retry an accepted quest from its beginning. The village remembers your meeting place during the session.

## Activities

| Destination | Rounds | What to try |
| --- | ---: | --- |
| 1 · Firefly Ferry | 5 | Tap a boat or drag a passenger aboard. Light the portholes. In the last round, both boats need at least one friend. |
| 2 · Pattern Pier | 6 | Find what comes next or repair the gaps in a repeating pattern. Tap a token or drag it to the sparkling space. |
| 3 · Shape Studio | 6 | Build a cottage, train, sailboat, butterfly, rocket and owl from matching shapes. |
| 4 · Lily Trail | 6 | Reach the flower by tapping pads or arrows. Plan up to four hops. The centre button runs a shorter route. |
| 5 · Letter Grove | 26 | Match all uppercase letters to their lowercase partners. Tap a tile, drag it into place or press its position key. |
| 6 · Sound Safari | 26 | Listen to one word per letter and choose the matching tile. Focus on the beginning sound for 24 words, **qu** in **queen** and final **x** in **box**. Tap the picture or speaker to hear it again. With sound off, use the visible word. |

Both literacy games start with S, M, F, L, A and N. Pick any letter with **A–Z**. The next round skips letters you have already earned, wrapping around from Z when needed.

Use the light bulb for help. Undo can revise an in-progress move. Each completed round earns one star. Previously earned stars stay earned during replay. The game resumes at the first unfinished round of each activity. Progress and outfit choices stay in local app or browser storage. Clearing site data can erase browser progress. The native game works offline. The web edition needs a connection to load.

## Art gallery

| Letter Grove | Sound Safari |
| --- | --- |
| ![Match uppercase S to lowercase s](docs/letter-grove.jpg) | ![Find the first letter of fish](docs/sound-safari.jpg) |
| **Shape Studio** | **Lily Trail** |
| ![An owl assembled from shapes](docs/shape-studio.jpg) | ![A lily-pad path to a lotus](docs/lily-trail.jpg) |
| **Firefly Ferry** | **Pattern Pier** |
| ![Passengers and two boats](docs/firefly-ferry.jpg) | ![A wooden pattern board](docs/pattern-pier.jpg) |

*The gallery uses offline Blender renders of the models with still-frame lighting. Game controls and runtime effects are omitted.*

## Development

Open `game/project.godot` with [Godot 4.8 Standard](https://godotengine.org/download/archive/4.8-stable/), let assets import and press **F5**. Alternatively, download the [source ZIP](https://github.com/Alex-Unnippillil/EDUk-12/archive/refs/heads/main.zip). Run `python3 tools/verify.py --packs` for the eight suites and both mobile resource checks.

- [Local setup, GitHub Pages and native builds](SETUP.md)
- [Architecture, content authoring and curriculum](docs/ARCHITECTURE.md)
- [Device test checklist](docs/DEVICE_TESTS.md)
- [Development roadmap](docs/ROADMAP.md)
- [Automated deployment](.github/workflows/pages.yml)

The Android and iOS presets contain example identifiers. Signed builds, phone performance, accessibility and classroom use still need validation.

## Credits

The project uses the [Godot Engine](https://godotengine.org/license/) and [Nunito Bold](game/fonts/OFL.txt) by the Nunito Project Authors under the SIL Open Font License 1.1. The game effects and 26 spoken word prompts and six quest lines were generated with OpenAI Sound and edited for use in the game. Art generators are in [tools](tools/) and [village/art](game/village/art/). No project-wide licence has been selected. See the [Godot licence and third-party notices](https://godotengine.org/license/) and [distribution guide](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html).

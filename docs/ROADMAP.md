# Lantern Cove development roadmap

## 0.5.0 • In this repository

The prototype has a free-flight 3D village, a six-island map and six activities with 75 rounds, including 26 in each English literacy activity. Three villagers offer outdoor quests with persistent friendship rewards. Six more residents host narrated indoor stories with 18 saved stages. A waterfront parade reunites the new friends after all the lanterns are lit. It includes local checkpoints, a reusable animated guide, optional sound, visual hints, undo and two rendering profiles. The [verification script](../tools/verify.py) exercises the rules, scene interactions and a complete touch playthrough. The [web game](https://alex-unnippillil.github.io/EDUk-12/) deploys from main through GitHub Actions. Android and iOS resource packs can be exported and launched headlessly.

## Next milestones

| Milestone | Development work | Decision to move forward |
| --- | --- | --- |
| Phone pilot | Install native Android and iOS builds. Profile the map, the five-passenger crossing, a six-piece picture, the longest trail, the village, the pond quest, the garden interior, the eight-button board and the parade. Check interruptions and safe areas. | Complete [device tests](DEVICE_TESTS.md). Resolve crashes, lost progress, input stalls and unreachable targets. Record 95th-percentile frame time after 15 minutes on each target phone. |
| Kindergarten playtest | With permission and adult supervision, observe first taps, retries, spontaneous replay, fatigue and whether hints help. Try one off-screen example for each skill. | Children can begin each activity with minimal prompting. Rework ambiguous cues and repeat the observation. Keep observations anonymous and separate from the app. |
| Literacy expansion | Review all 26 word prompts and the Q and X cues with educators. Add more words for familiar letters, short vowel contrasts, and picture pairs that share a starting sound. | Test transfer using new words and compare sound-on responses with visual matching in silent play. |
| Grade expansion | Introduce a versioned activity catalogue, stable per-round completion and a migration from the mixed count and letter journal. Add a Grade 1 pilot using number bonds to 10. | All old saves and stars survive migration. Both grades load offline. The new pack passes content, layout and device tests. |
| Distribution | Finalize package identifiers, signing, icons, localized text, third-party notices, privacy review, store declarations and support information. | Complete a signed internal Android release and TestFlight pilot before broader distribution. |

## What success looks like

A child can choose an island, figure out a move, revise a mistake without losing progress and decide whether to play again. Watch for choices that reveal thinking. For example, ask for another way to seat five passengers or a shorter route across the pond. Finishing quickly and collecting every star are insufficient evidence of understanding.

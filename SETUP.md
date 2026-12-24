# Run, test and export Lantern Cove

## Get the source

Use Git and Godot 4.8 Standard. The GLB models, fonts and sounds are in the repository. Blender is optional. From a development folder run the following commands.

```powershell
git clone https://github.com/Alex-Unnippillil/EDUk-12.git
Set-Location EDUk-12
git status --short --branch
```

If you have a clone, check your working tree first and use `git pull --ff-only origin main` on a clean main branch. Import `game/project.godot` in Godot. Press **F5** to start from the island map. Pressing **F6** on an individual activity bypasses the app and its journal.

## Run verification

Use Python 3.8 or newer and the Godot 4.8 console executable. With Godot available as `godot` on PATH, omit the environment variable below.

```powershell
$env:GODOT = 'C:\Godot\Godot_v4.8-stable_win64_console.exe'
py -3 tools/verify.py --packs
```

On macOS or Linux, use `python3 tools/verify.py --packs`. Remove `--packs` to run only the import and nine headless suites. The full command exports and launches Android and iOS resource packs inside `build/` and checks their contents. A PCK holds game resources. Launching a PCK in the desktop engine does not test phone hardware, native permissions, platform signing or installation.

Use [the device checklist](docs/DEVICE_TESTS.md) after creating native builds. Both presets are configured in [game/export_presets.cfg](game/export_presets.cfg). Keep the content files and font licence in their include filters and the test folders in the exclusions.

## Browser and GitHub Pages

Play at [alex-unnippillil.github.io/EDUk-12](https://alex-unnippillil.github.io/EDUk-12/). GitHub Pages uses **GitHub Actions** as its publishing source. [The workflow](.github/workflows/pages.yml) checks out main, verifies the Godot archive checksums, installs single-threaded Web templates, runs the nine suites, then publishes the exported site. Only the deployment job has Pages write access. A final read-only job opens the public URL in Chrome and checks the outfit studio, cutscene, village, a friend request, Carrot Patch, both literacy games, the A–Z picker, saved progress after a reload and the first checkpoint in Ollie’s room. Browser test failures are reported separately after deployment. There is no separate web fork or compiled binary committed to Git.

The [loading screen](game/web/index.html) is a Godot template. Serve its **exported** output through HTTP. Opening the template directly will leave unexpanded placeholders. Install the matching Godot 4.8 Standard templates from the editor first. After verification run the following commands from the repository root.

```powershell
New-Item -ItemType Directory -Path build/web -Force | Out-Null
godot --headless --path game --export-release Web ../build/web/index.html
Copy-Item docs/web-cover.jpg build/web/
py -3 -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

Open [localhost on port 8080](http://127.0.0.1:8080/). Test both the desktop keyboard and a landscape touch screen. The web export uses the Compatibility renderer, WebGL 2, WebAssembly and a single thread. No cross-origin isolation headers are needed. If the loading screen reports missing WebGL 2, check hardware acceleration or use a WebGL 2 capable browser. Interact with the game to allow browser audio. If private browsing restricts persistent storage, progress can disappear on closing the tab. The web build uses local browser storage on its own origin and does not sync with the native app.

The built site includes index.html, index.js, index.wasm, index.pck, the splash image, the cover and two audio worklets. Keep all paths relative so hosting under /EDUk-12/ continues to work. Serve the WebAssembly file as `application/wasm`. For a release, inspect the [build log](https://github.com/Alex-Unnippillil/EDUk-12/actions/workflows/pages.yml) and check the published menu, village, outfit selection, sound prompts and saved progress.

## Android from Windows

1. Install matching Standard export templates via **Editor > Manage Export Templates**. Under **Project > Export > Android** follow the Java and Android SDK setup link if needed. Godot 4.8 also offers manual setup with OpenJDK 17 and the Android SDK.
2. Replace the example package name with a unique permanent identifier that you control. Confirm ARM64 and leave unnecessary permissions disabled. Create the build directory. Start with an APK and **Export With Debug** for USB testing on a physical phone.
3. Install the APK using `adb install -r build/lantern-cove.apk` with a connected, authorized development device. Play all six activities, three outdoor quests and six room stories with networking disabled, resume after backgrounding and test an interruption while dragging.
4. For a Play build, install the Android build template, enable Gradle Build, switch the export format and output path to AAB, increment the version code and configure a private release upload key. Disable debug export. Submit the signed bundle to a Play internal test track first.

[Android setup](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) • [Gradle builds](https://docs.godotengine.org/en/stable/tutorials/export/android_gradle_build.html)

## iOS from macOS

1. Use your own Mac or a macOS build runner with a supported Xcode installation. Install the same Godot editor and matching Standard export templates and check out the same commit. Ensure Xcode has selected its developer tools and the intended team.
2. Open **Project > Export > iOS**. Set your Apple Team ID and unique bundle identifier. Export to a fresh build/ios/ directory outside game/. Choose a project name distinct from the Godot app name, for example CoveMobile. Generate the Xcode project and open it in Xcode.
3. Configure Signing & Capabilities, select your connected iPhone and run. Verify launch, safe areas, input, memory and resume. Archive a release in Xcode to distribute via TestFlight with the required Apple developer membership.

[iOS export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html) • [TestFlight](https://developer.apple.com/testflight/)

## Release discipline

Use a pinned engine version for headless import and tests on each pull request. Fail on script/import errors in logs, then smoke-test both resource packs. Later, allow only trusted workflows on reviewed commits to sign or upload builds. Keep signing credentials outside Git, including .godot/export_credentials.cfg. For a public release, complete privacy and store reviews and recheck target SDK requirements, SDK data flows, icons, age declarations, notices and accessibility on current devices.

## Contribute a change

```powershell
git switch -c feature/new-activity
# Edit, import in Godot, play the change and run verification.
py -3 tools/verify.py --packs
if ($LASTEXITCODE -ne 0) { throw 'Fix verification failures before committing' }
git add -- game tools docs README.md SETUP.md
git diff --cached --check
git diff --cached --stat
git status --short
```

Review the staged files. Commit scene and script UIDs, imported asset sidecars and source assets together. Exclude generated imports, native outputs and credentials. Then commit with a descriptive message, push your branch with `git push -u origin HEAD` and open a pull request against main.

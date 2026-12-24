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

On macOS or Linux, use `python3 tools/verify.py --packs`. Remove `--packs` to run only the import and five headless suites. The full command exports and launches Android and iOS resource packs inside `build/` and checks their contents. A PCK holds game resources. Launching a PCK in the desktop engine does not test phone hardware, native permissions, platform signing or installation.

Use [the device checklist](docs/DEVICE_TESTS.md) after creating native builds. Both presets are configured in [game/export_presets.cfg](game/export_presets.cfg). Keep the content files and font licence in their include filters and the test folders in the exclusions.

## Android from Windows

1. Install matching Standard export templates via **Editor > Manage Export Templates**. Under **Project > Export > Android** follow the Java and Android SDK setup link if needed. Godot 4.8 also offers manual setup with OpenJDK 17 and the Android SDK.
2. Replace the example package name with a unique permanent identifier that you control. Confirm ARM64 and leave unnecessary permissions disabled. Create the build directory. Start with an APK and **Export With Debug** for USB testing on a physical phone.
3. Install the APK using `adb install -r build/lantern-cove.apk` with a connected, authorized development device. Play all four islands with networking disabled, resume after backgrounding and test an interruption while dragging.
4. For a Play build, install the Android build template, enable Gradle Build, switch the export format and output path to AAB, increment the version code and configure a private release upload key. Disable debug export. Submit the signed bundle to a Play internal test track first.

[Android setup](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) • [Gradle builds](https://docs.godotengine.org/en/stable/tutorials/export/android_gradle_build.html)

## iOS from macOS

1. Use your own Mac or a macOS build runner with a supported Xcode installation. Install the same Godot editor and matching Standard export templates and check out the same commit. Ensure Xcode has selected its developer tools and the intended team.
2. Open **Project > Export > iOS**. Set your Apple Team ID and unique bundle identifier. Export to a fresh build/ios/ directory outside game/. Choose a project name distinct from the Godot app name, for example CoveMobile. Generate the Xcode project and open it in Xcode.
3. Configure Signing & Capabilities, select your connected iPhone and run. Verify launch, safe areas, input, memory and resume. Archive a release in Xcode to distribute via TestFlight with the required Apple developer membership.

[iOS export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html) • [TestFlight](https://developer.apple.com/testflight/)

## Release discipline

Use a pinned engine version for headless import and tests on each pull request. Fail on script/import errors in logs, then smoke-test both resource packs. Later, allow only trusted workflows on reviewed commits to sign or upload builds. Keep signing credentials outside Git, including .godot/export_credentials.cfg. GitHub Pages is unnecessary. For a public release, complete privacy and store reviews and recheck target SDK requirements, SDK data flows, icons, age declarations, notices and accessibility on current devices.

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

#!/usr/bin/env python3
"""Import the Godot 4.8 project, run all suites and optionally smoke-test both PCKs."""

import argparse
import os
from pathlib import Path
import re
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
BUILD = ROOT / "build"
GODOT = os.environ.get("GODOT") or "godot"
ANSI = re.compile(r"\x1b\[[0-9;:]*[a-zA-Z]")
ERROR = re.compile(r"\b(?:SCRIPT ERROR|ERROR|Parse Error|Compile Error|Fatal Error):", re.I)
SUITES = (
    "tests/ferry_test.gd",
    "tests/view_test.gd",
    "tests/workshop_test.gd",
    "trail/tests/trail_test.gd",
    "literacy/tests/literacy_test.gd",
    "village/tests/village_test.gd",
    "play/tests/play_test.gd",
    "festival/tests/festival_test.gd",
    "tests/flow_test.gd",
)
CONTENT = {"content/k_ferry.json", "content/patterns.json", "content/shapes.json", "content/literacy.json"}
IMPORTED = {"village/art/village.glb", "audio/drop.wav", "audio/spark.wav", "models/firefly.glb",
            "models/jade.glb", "models/coral.glb", "models/shore.glb", "fonts/Nunito_700Bold.ttf"}


def godot(label, *args, cwd=GAME, timeout=180):
    print(f"\n> {label}", flush=True)
    result = subprocess.run(
        [GODOT, "--headless", *args], cwd=cwd, timeout=timeout,
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        encoding="utf-8", errors="replace", check=False,
    )
    log = ANSI.sub("", result.stdout)
    if result.returncode or ERROR.search(log):
        raise RuntimeError(f"{log}\n{label} failed (exit {result.returncode}).")
    return log


def check_files(log):
    """Check the paths Godot says it actually stored, including import payloads."""
    entries = {name.strip() for name in re.findall(r"Storing File:\s*res://([^\r\n]+)", log)}
    if not entries:
        raise RuntimeError("No export file list found. Check the editor log language and version.")
    required = CONTENT | {p.relative_to(GAME).as_posix() for p in (GAME / "content").glob("*.json")}
    assets = IMPORTED | {p.relative_to(GAME).as_posix() for folder, suffix in
                         (("audio", "*.wav"), ("models", "*.glb"), ("village", "*.glb"), ("play", "*.glb"), ("festival", "*.glb"))
                         for p in (GAME / folder).rglob(suffix)}
    assets.update(f"audio/{cue}{i}.wav" for cue in ("request", "thanks") for i in range(3))
    assets.update(f"audio/{cue}{i}.wav" for cue in ("wish", "glow") for i in range(6))
    assets.update(f"audio/{cue}.wav" for cue in ("readcat", "readbox", "readjam", "parade"))
    missing = (required | {"fonts/OFL.txt"}) - entries
    for asset in assets:
        if asset + ".import" not in entries:
            missing.add(asset + ".import")
        prefix = ".godot/imported/" + Path(asset).name + "-"
        suffix = {".glb": ".scn", ".wav": ".sample", ".ttf": ".fontdata"}[Path(asset).suffix]
        if not any(f.startswith(prefix) and f.endswith(suffix) for f in entries):
            missing.add(asset + " (imported data)")
    leaked = {f for f in entries if "tests" in f.split("/") or "_test.gd" in f}
    if missing or leaked:
        raise RuntimeError(f"Missing resources {sorted(missing)}. Packaged tests {sorted(leaked)}.")
    print(f"  {len(entries)} files, {len(required)} content packs, {len(assets)} imported assets, no tests.")


def verify_pack(preset):
    BUILD.mkdir(exist_ok=True)
    output = BUILD / f"lantern-{preset.lower()}.pck"
    previous = output.stat().st_mtime_ns if output.exists() else None
    log = godot(f"Export {preset} resources", "--language", "en", "--export-pack", preset, str(output), timeout=360)
    if not output.is_file() or not output.stat().st_size or output.stat().st_mtime_ns == previous:
        raise RuntimeError(f"No fresh resource pack at {output}.")
    check_files(log)
    # Boot outside game/ so loose project files cannot mask missing resources.
    godot(f"Boot {output.name}", "--main-pack", str(output), "--quit-after", "6", cwd=BUILD)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--packs", action="store_true", help="export and launch Android and iOS resource packs")
    args = parser.parse_args()
    version = godot("Check engine", "--version").strip()
    print(" ", version)
    if not re.search(r"\b4\.8(?:\.|\s|$)", version):
        raise RuntimeError("Use Godot 4.8. Set GODOT to its absolute executable path.")
    godot("Import editor resources", "--import", timeout=360)
    discovered = {p.relative_to(GAME).as_posix() for folder in ("tests", "trail/tests", "village/tests", "literacy/tests", "play/tests", "festival/tests")
                  for p in (GAME / folder).rglob("*_test.gd")}
    suites = list(SUITES) + sorted(discovered.difference(SUITES))
    for suite in suites:
        if not (GAME / suite).is_file():
            raise RuntimeError(f"Missing required suite {suite}.")
        log = godot(suite, "--script", "res://" + suite)
        for line in log.splitlines():
            if line.strip() and not line.startswith("Godot Engine"):
                print(" ", line)
    if args.packs:
        for preset in ("Android", "iOS"):
            verify_pack(preset)
    print(f"\nPassed {len(suites)} suites." + (" Both PCKs booted." if args.packs else ""))


if __name__ == "__main__":
    try:
        main()
    except (OSError, subprocess.TimeoutExpired, RuntimeError) as error:
        print(f"Verification stopped. {error}", file=sys.stderr)
        sys.exit(1)

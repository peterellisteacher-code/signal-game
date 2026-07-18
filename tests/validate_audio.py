"""Ensure SIGNAL's feedback audio is actual game-length audio, not TTS."""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
AUDIO = ROOT / "assets" / "audio"
LIMITS = {
    "sfx_correct.ogg": (0.05, 0.60),
    "sfx_miss.ogg": (0.10, 1.00),
    "sfx_shatter.ogg": (0.15, 1.00),
    "sfx_reveal.ogg": (0.30, 1.60),
    "music_bg.ogg": (20.0, 70.0),
}
errors: list[str] = []
for name, (minimum, maximum) in LIMITS.items():
    path = AUDIO / name
    if not path.exists():
        errors.append(f"missing {name}")
        continue
    completed = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "json", str(path)],
        capture_output=True,
        text=True,
        check=False,
    )
    if completed.returncode != 0:
        errors.append(f"ffprobe failed for {name}: {completed.stderr.strip()}")
        continue
    duration = float(json.loads(completed.stdout)["format"]["duration"])
    print(f"{name}: {duration:.3f}s")
    if not minimum <= duration <= maximum:
        errors.append(f"{name} duration {duration:.3f}s is outside {minimum:.2f}–{maximum:.2f}s")

if errors:
    print("AUDIO CONTRACT FAILED")
    print("\n".join(f"- {e}" for e in errors))
    sys.exit(1)
print("AUDIO CONTRACT PASSED")

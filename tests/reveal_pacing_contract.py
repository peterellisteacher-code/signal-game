"""Contract: reveal cards wait for learner action; they do not auto-advance on a fixed timer."""
from pathlib import Path
import sys

source = (Path(__file__).resolve().parents[1] / "scripts" / "Main.gd").read_text(encoding="utf-8")
errors: list[str] = []

if "elapsed < 10.0" in source:
    errors.append("reveal progression still contains a ten-second auto-dismiss timeout")
if "while not dismissed:" not in source:
    errors.append("reveal progression must wait for an explicit dismiss action")

if errors:
    print("REVEAL PACING CONTRACT FAILED")
    print("\n".join(f"- {error}" for error in errors))
    sys.exit(1)

print("REVEAL PACING CONTRACT PASSED")

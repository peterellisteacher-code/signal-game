"""Input-map contract: no dead actions with contradictory keyboard semantics."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
text = (ROOT / "project.godot").read_text(encoding="utf-8")
errors: list[str] = []

for action in ("ui_next", "ui_point"):
    if re.search(rf"(?m)^{re.escape(action)}=", text):
        errors.append(f"{action} is configured but unused by SIGNAL")

if errors:
    print("INPUT MAP CONTRACT FAILED")
    print("\n".join(f"- {error}" for error in errors))
    sys.exit(1)

print("INPUT MAP CONTRACT PASSED")

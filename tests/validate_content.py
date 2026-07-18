"""Content contract for SIGNAL's JSON learning database."""
from __future__ import annotations

import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
data = json.loads((ROOT / "ContentDB.json").read_text(encoding="utf-8"))
errors: list[str] = []


def fail(item_id: str, message: str) -> None:
    errors.append(f"{item_id}: {message}")


def word_char(character: str) -> bool:
    return character.isalnum() or character in "_'"


broadcasts = data.get("broadcasts", [])
allowed_speakers = {"hex", "tri", "circle"}
if len(broadcasts) < 44:
    errors.append(f"database: expected at least 44 broadcasts, found {len(broadcasts)}")

for item in broadcasts:
    item_id = item.get("id", "<missing id>")
    status = item.get("reasoning_status")
    shape = item.get("shape")
    panels = item.get("panels")
    reveal = item.get("reveal", {})

    if status not in {"clean", "fallacious"}:
        fail(item_id, f"invalid reasoning_status {status!r}")
    if shape not in {"exchange", "sentence", "chain"}:
        fail(item_id, f"invalid shape {shape!r}")
    if not isinstance(panels, list) or not panels or not all(str(p.get("text", "")).strip() for p in panels):
        fail(item_id, "must contain non-empty panel text")
    elif any(str(panel.get("speaker", "")) not in allowed_speakers for panel in panels):
        fail(item_id, "uses an unsupported speaker glyph")
    if not str(reveal.get("name", "")).strip() or not str(reveal.get("plain", "")).strip():
        fail(item_id, "must contain a usable reveal")

    if status == "clean":
        if item.get("fallacy") != "sound_reasoning":
            fail(item_id, "clean broadcasts must use the shared sound_reasoning category")
        hints = item.get("hints", [])
        if not isinstance(hints, list) or len(hints) < 2 or not all(str(h).strip() for h in hints[:2]):
            fail(item_id, "clean broadcasts need two authored verdict-retry hints")
        if not str(item.get("wrong_feedback", "")).strip():
            fail(item_id, "clean broadcasts need authored incorrect-verdict feedback")
        if not str(item.get("clean_explanation", "")).strip():
            fail(item_id, "clean broadcasts need a clean_explanation")
        if "break_target" in item or "break_zone" in item:
            fail(item_id, "clean broadcasts must not carry inactive POINT target metadata")
        continue

    hints = item.get("hints", [])
    if not isinstance(hints, list) or len(hints) < 2 or not all(str(h).strip() for h in hints[:2]):
        fail(item_id, "fallacious broadcasts need two non-empty Socratic hints")
    if not str(item.get("wrong_feedback", "")).strip():
        fail(item_id, "fallacious broadcasts need conceptual first-miss feedback")

    if shape == "exchange":
        if "break_zone" in item:
            fail(item_id, "exchange must not carry sentence-only break_zone metadata")
        target = item.get("break_target")
        if not isinstance(target, int) or not 0 <= target < len(panels):
            fail(item_id, "exchange needs an in-range break_target")
        continue

    if "break_target" in item:
        fail(item_id, "sentence or chain must not carry exchange-only break_target metadata")

    text = str(panels[0].get("text", ""))
    zone = item.get("break_zone")
    if not isinstance(zone, list) or len(zone) != 2 or not all(isinstance(n, int) for n in zone):
        fail(item_id, f"text broadcast needs integer break_zone, got {zone!r}")
        continue
    start, end = zone
    if not (0 <= start < end <= len(text)):
        fail(item_id, f"break_zone {zone!r} is outside text length {len(text)}")
        continue
    if start > 0 and word_char(text[start - 1]) and word_char(text[start]):
        fail(item_id, f"break_zone starts inside a word: {text[max(0, start-8):start+8]!r}")
    if end < len(text) and word_char(text[end - 1]) and word_char(text[end]):
        fail(item_id, f"break_zone ends inside a word: {text[max(0, end-8):end+8]!r}")
    if start == 0 and end == len(text):
        fail(item_id, "break_zone consumes the entire argument, leaving no meaningful POINT choice")
    if text[start].isspace() or text[end - 1].isspace():
        fail(item_id, "break_zone must begin and end on visible reasoning text, not spacing")
    if not text[:start].strip() or not text[end:].strip():
        fail(item_id, "break_zone must leave meaningful reasoning alternatives on both sides")
    if (end - start) / len(text) > 0.45:
        fail(item_id, "break_zone is too broad; POINT must isolate the exact unsupported inference")

if errors:
    print("CONTENT CONTRACT FAILED")
    print("\n".join(f"- {error}" for error in errors))
    sys.exit(1)

print(f"CONTENT CONTRACT PASSED: {len(broadcasts)} broadcasts")

"""Capture a named native window for local visual QA without foregrounding it."""
from __future__ import annotations

import ctypes
import sys
from pathlib import Path
from PIL import ImageGrab

user32 = ctypes.windll.user32
found: list[tuple[int, str]] = []
CALLBACK = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)

@CALLBACK
def enum_windows(hwnd: int, _lparam: int) -> bool:
    if not user32.IsWindowVisible(hwnd):
        return True
    buffer = ctypes.create_unicode_buffer(512)
    user32.GetWindowTextW(hwnd, buffer, len(buffer))
    if buffer.value:
        found.append((hwnd, buffer.value))
    return True

needle = sys.argv[1] if len(sys.argv) > 1 else "SIGNAL"
out = Path(sys.argv[2] if len(sys.argv) > 2 else "qa-window.png")
user32.EnumWindows(enum_windows, 0)
matches = [(hwnd, title) for hwnd, title in found if needle.lower() in title.lower()]
if not matches:
    raise SystemExit("No matching visible window. Available: " + repr(found))
hwnd, title = matches[0]
image = ImageGrab.grab(window=hwnd)
out.parent.mkdir(parents=True, exist_ok=True)
image.save(out)
print(f"Captured {title!r} ({hwnd:#x}) at {image.size} -> {out}")

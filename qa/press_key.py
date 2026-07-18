"""Send a key press to the named SIGNAL window."""
from __future__ import annotations

import ctypes
import sys

user32 = ctypes.windll.user32
WM_KEYDOWN = 0x0100
WM_KEYUP = 0x0101
VK_RETURN = 0x0D

needle = sys.argv[1]
found: list[int] = []
CALLBACK = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)

@CALLBACK
def enum_windows(hwnd: int, _lparam: int) -> bool:
    buffer = ctypes.create_unicode_buffer(512)
    user32.GetWindowTextW(hwnd, buffer, len(buffer))
    if user32.IsWindowVisible(hwnd) and needle.lower() in buffer.value.lower():
        found.append(hwnd)
    return True

user32.EnumWindows(enum_windows, 0)
if not found:
    raise SystemExit(f"No visible window contains {needle!r}")
hwnd = found[0]
# Send Enter key
user32.SendMessageW(hwnd, WM_KEYDOWN, VK_RETURN, 0)
import time
time.sleep(0.05)
user32.SendMessageW(hwnd, WM_KEYUP, VK_RETURN, 0)
print(f"Sent Enter to {needle!r}")

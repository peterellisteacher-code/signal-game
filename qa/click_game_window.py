"""Send a test click to the named SIGNAL window without moving the physical cursor."""
from __future__ import annotations

import ctypes
import sys

user32 = ctypes.windll.user32
WM_LBUTTONDOWN = 0x0201
WM_LBUTTONUP = 0x0202
MK_LBUTTON = 0x0001
needle, x, y = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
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
lparam = (y << 16) | (x & 0xFFFF)
import time
user32.SendMessageW(hwnd, WM_LBUTTONDOWN, MK_LBUTTON, lparam)
time.sleep(0.05)
user32.SendMessageW(hwnd, WM_LBUTTONUP, 0, lparam)
print(f"Clicked {needle!r} at client ({x}, {y})")

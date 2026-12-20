#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Play a short FF_RUMBLE effect on a Linux evdev force-feedback device.

Usage: sudo python3 haptic-test.py [/dev/input/event2] [duration_ms]
"""

import ctypes
import os
import struct
import sys
import time

dev = sys.argv[1] if len(sys.argv) > 1 else "/dev/input/event2"
duration_ms = int(sys.argv[2]) if len(sys.argv) > 2 else 800

# _IOW('E', 0x80, struct ff_effect) on arm64 (sizeof(struct ff_effect) == 48)
EVIOCSFF = 0x40304580
EV_FF = 0x15
FF_RUMBLE = 0x50

fd = os.open(dev, os.O_RDWR)

# struct ff_effect:
#   type, id, direction, trigger{button,interval}, replay{length,delay}, union
# union starts at offset 16 and is 32 bytes on 64-bit; rumble is at 16..19.
buf = bytearray(48)
struct.pack_into("<HhHHHHH", buf, 0, FF_RUMBLE, -1, 0, 0, 0,
                 duration_ms, 0)
struct.pack_into("<HH", buf, 16, 0xffff, 0xffff)

cbuf = (ctypes.c_char * len(buf)).from_buffer(buf)
libc = ctypes.CDLL(None, use_errno=True)
libc.ioctl.argtypes = [ctypes.c_int, ctypes.c_ulong, ctypes.c_void_p]
libc.ioctl.restype = ctypes.c_int

if libc.ioctl(fd, EVIOCSFF, ctypes.addressof(cbuf)) < 0:
    err = ctypes.get_errno()
    raise OSError(err, os.strerror(err), dev)

effect_id = struct.unpack_from("<h", buf, 2)[0]
print(f"playing FF_RUMBLE id={effect_id} for {duration_ms} ms on {dev}")

os.write(fd, struct.pack("=qqHHi", 0, 0, EV_FF, effect_id, 1))
time.sleep(duration_ms / 1000)
os.write(fd, struct.pack("=qqHHi", 0, 0, EV_FF, effect_id, 0))
os.close(fd)

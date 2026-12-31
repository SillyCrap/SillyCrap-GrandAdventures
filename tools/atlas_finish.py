#!/usr/bin/env python3
"""Gentle navigation-map cleanup; no reprojection, invented shapes or path paint."""
import sys
from PIL import Image, ImageFilter
import numpy as np

if len(sys.argv) != 3:
    raise SystemExit("usage: atlas_finish.py native_orthographic.png world_orthographic.jpg")
im = Image.open(sys.argv[1]).convert("RGB")
if im.size != (1320, 2300):
    raise SystemExit("Expected exact 1320×2300 two-tile survey")
arr = np.asarray(im).astype(np.float32)
lum = arr[:, :, 0] * .2126 + arr[:, :, 1] * .7152 + arr[:, :, 2] * .0722
sat = arr.max(axis=2) - arr.min(axis=2)
mask = np.clip((lum - 195) / 55, 0, 1) * np.clip((46 - sat) / 32, 0, 1) * .35
smooth = np.asarray(im.filter(ImageFilter.GaussianBlur(.42))).astype(np.float32)
out = arr * (1 - mask[:, :, None]) + smooth * mask[:, :, None]
out = np.clip(7. + out * .922, 0, 255).astype(np.uint8)
Image.fromarray(out, "RGB").save(sys.argv[2], quality=90, optimize=True, subsampling=2)

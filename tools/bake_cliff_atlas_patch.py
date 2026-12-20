#!/usr/bin/env python3
"""Bake a stone-only, repeatable color patch from the project's Cliff and Gorge Town archive."""
import argparse
from pathlib import Path, PurePosixPath
from zipfile import ZipFile
from PIL import Image, ImageChops

ATLAS = "Meshy_AI_Cliff_and_Gorge_Town_20261216_texture.png"
# Interior of the lower-left blockwork UV island. Excludes timber and its black borders.
STONE_BOX = (350, 5880, 1100, 6630)
SIZE = 512

def smoother(t):
    t = max(0., min(t, 1.))
    return t * t * (3. - 2. * t)

def grade_cloud_dock(tile):
    pixels = []
    for r, g, b in tile.getdata():
        luma = (.2126*r + .7152*g + .0722*b) / 255.0
        # Preserve the dark joints and pale chips, mute moss and warm beige.
        shoulder = smoother((luma - .24) / .51)
        mid = .163 + .476 * shoulder
        channels = (mid * .93 + .12 * (r/255.0-luma),
                    mid * .985 + .12 * (g/255.0-luma),
                    mid * 1.047 + .12 * (b/255.0-luma))
        pixels.append(tuple(round(255*max(0.,min(1.,c))) for c in channels))
    out = Image.new("RGB", tile.size)
    out.putdata(pixels)
    return out

def bake(archive, output, profile="warm"):
    with ZipFile(archive) as z:
        entries = [p for p in z.namelist() if PurePosixPath(p).name == ATLAS]
        if len(entries) != 1:
            raise ValueError("Could not uniquely locate the expected color atlas")
        with z.open(entries[0]) as f:
            atlas = Image.open(f)
            if atlas.size != (8192, 8192) or atlas.mode != "RGB":
                raise ValueError("Unexpected atlas; review the crop coordinates")
            patch = atlas.crop(STONE_BOX).resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    tile = patch
    half = SIZE // 2
    stripe = [round(255 * smoother((1 - abs(x-half)/half) / .47)) for x in range(SIZE)]
    # Feather the two axes separately: a center patch leaves a visible cross
    # where an internal cut reaches the other axis's outer edge.
    for dx, dy in ((half, 0), (0, half)):
        mask = Image.new("L", (SIZE, SIZE))
        mask.putdata([stripe[x if dx else y] for y in range(SIZE) for x in range(SIZE)])
        tile = Image.composite(tile, ImageChops.offset(tile, dx, dy), mask)
    (grade_cloud_dock(tile) if profile == "cloud-dock" else tile).save(output)

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("archive", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--profile", choices=("warm", "cloud-dock"), default="warm")
    args = parser.parse_args()
    bake(args.archive, args.output, args.profile)

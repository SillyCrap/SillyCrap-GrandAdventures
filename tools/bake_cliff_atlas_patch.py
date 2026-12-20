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

def bake(archive, output):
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
    tile.save(output)

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("archive", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    bake(args.archive, args.output)

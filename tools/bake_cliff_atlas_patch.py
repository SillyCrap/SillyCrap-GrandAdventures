#!/usr/bin/env python3
"""Bake a stone-only, repeatable color patch from the project's Cliff and Gorge Town archive."""
import argparse
from math import sqrt
from pathlib import Path, PurePosixPath
from zipfile import ZipFile
from PIL import Image, ImageChops, ImageFilter, ImageOps

ATLAS = "Meshy_AI_Cliff_and_Gorge_Town_20261216_texture.png"
# Interior of the lower-left blockwork UV island. Excludes timber and its black borders.
STONE_BOX = (350, 5880, 1100, 6630)
SIZE = 512
# Relief strengths are intentionally conservative; the source is a color atlas.
RELIEF = {"warm": .23, "cloud-dock": .34, "jade-valley": .18}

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

def grade_jade_valley(tile):
    pixels = []
    for r, g, b in tile.getdata():
        luma = (.2126*r + .7152*g + .0722*b) / 255.0
        mid = .125 + .45 * smoother((luma - .18) / .59)
        moss = max(0.0, (g - b) / 255.0 - .035)
        channels = (mid * .93 + .15 * (r/255.0-luma),
                    mid + .18 * (g/255.0-luma) + moss * .11,
                    mid * .89 + .15 * (b/255.0-luma))
        pixels.append(tuple(round(255*max(0.,min(1.,c))) for c in channels))
    out = Image.new("RGB", tile.size)
    out.putdata(pixels)
    return out

def bake_relief(tile, profile):
    # Periodic filtering removes broad baked shadows and restrains fine grain.
    # This authored approximation is not measured depth or a normal extracted
    # from the OBJ. Use the raw shared tile so scene grading doesn't move edges.
    n = tile.width
    gray = ImageOps.grayscale(tile)
    padded = Image.new("L", (3*n, 3*n))
    for y in range(3):
        for x in range(3):
            padded.paste(gray, (x*n, y*n))
    fine = padded.filter(ImageFilter.GaussianBlur(1.35)).crop((n, n, 2*n, 2*n))
    broad = padded.filter(ImageFilter.GaussianBlur(8.0)).crop((n, n, 2*n, 2*n))
    height = [(a-b)/255.0 for a,b in zip(fine.tobytes(),broad.tobytes())]
    gain = RELIEF[profile] * 31.0
    pixels = []
    for y in range(n):
        row = y*n
        up, down = ((y-1)%n)*n, ((y+1)%n)*n
        for x in range(n):
            gx = max(-.67, min(.67, gain*(height[row+(x-1)%n]-height[row+(x+1)%n])))
            gy = max(-.67, min(.67, gain*(height[down+x]-height[up+x])))
            inv = 1.0/sqrt(1.0+gx*gx+gy*gy)
            pixels.append(tuple(round(127.5*(1.0+c*inv)) for c in (gx,gy,1.0)))
    out = Image.new("RGB", tile.size)
    out.putdata(pixels)
    return out

def bake(archive, output, profile="warm", normal_out=None):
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
    grade = {"cloud-dock": grade_cloud_dock, "jade-valley": grade_jade_valley}.get(profile)
    (grade(tile) if grade else tile).save(output)
    if normal_out is not None:
        bake_relief(tile, profile).save(normal_out)

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("archive", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--profile", choices=tuple(RELIEF), default="warm")
    parser.add_argument("--normal-out", type=Path, help="Optional linear OpenGL (+Y) normal PNG")
    args = parser.parse_args()
    bake(args.archive, args.output, args.profile, args.normal_out)

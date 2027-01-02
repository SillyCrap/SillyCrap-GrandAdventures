#!/usr/bin/env python3
"""Assemble the actual 24 fps Godot recorder PNGs with the owner's existing
approved trailer soundtrack, delayed by the exact 30-frame hut prelude.
This only produces a review MP4; it never edits or swaps shipped media.
"""
from argparse import ArgumentParser
from pathlib import Path
import subprocess

FRAMES = 395
FPS = 24
PRELUDE_MS = 1250

def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("frames", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--reference", type=Path, default=Path(__file__).resolve().parents[2]/"assets/video/opening.ogv")
    parser.add_argument("--ffmpeg", default="ffmpeg")
    args = parser.parse_args()
    if args.output.suffix.lower() != ".mp4":
        parser.error("Review output must be MP4; shipped OGV is a separate approved step.")
    if not args.reference.is_file():
        parser.error("Missing owner-approved source trailer. No external soundtrack is fetched.")
    missing = [i for i in range(FRAMES) if not (args.frames / f"frame_{i:04}.png").is_file()]
    if missing:
        parser.error(f"Missing {len(missing)} native Godot frames, first: {missing[:8]}")
    if args.output.exists():
        parser.error("Review MP4 exists; choose a new path to preserve the earlier render.")
    args.output.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run([
        args.ffmpeg, "-hide_banner", "-n", "-framerate", str(FPS), "-start_number", "0", "-i", str(args.frames/"frame_%04d.png"),
        "-i", str(args.reference), "-filter_complex", f"[1:a:0]adelay={PRELUDE_MS}:all=1,apad[a]",
        "-map", "0:v:0", "-map", "[a]", "-frames:v", str(FRAMES), "-t", f"{FRAMES/FPS:.9f}",
        "-c:v", "libx264", "-crf", "18", "-preset", "medium", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", str(args.output)
    ], check=True)
    subprocess.run([args.ffmpeg,"-hide_banner","-loglevel","error","-i",str(args.output),"-f","null","-"],check=True)
    print(f"Review MP4 decoded clean: {args.output}")

if __name__ == "__main__": main()

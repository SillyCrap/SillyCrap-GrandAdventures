#!/usr/bin/env python3
"""Fetch chosen original CC0 Poly Haven source files; no runtime dependency."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--manifest",type=Path,default=Path(__file__).with_name("asset-scan-source-manifest.json"))
    ap.add_argument("--out",type=Path,required=True)
    ap.add_argument("--quality",choices=["2k","4k","8k"],default="4k")
    ap.add_argument("assets",nargs="*",help="Asset IDs. Omit to fetch all.")
    args=ap.parse_args()
    source=json.loads(args.manifest.read_text())
    ids=args.assets or list(source["assets"])
    if any(a not in source["assets"] for a in ids):
        ap.error("Unknown asset; choose from: "+", ".join(source["assets"]))
    for name in ids:
        item=source["assets"][name]
        for relative,meta in item["versions"][args.quality].items():
            if not meta["url"].startswith("https://dl.polyhaven.org/"):
                raise ValueError("Unexpected asset host")
            path=Path(relative)
            if path.is_absolute() or ".." in path.parts:
                raise ValueError("Unexpected asset path")
            target=args.out/name/args.quality/path
            target.parent.mkdir(parents=True,exist_ok=True)
            def valid(p):
                return p.is_file() and p.stat().st_size==meta["size"] and hashlib.md5(p.read_bytes()).hexdigest()==meta["md5"]
            if not valid(target):
                partial=target.with_name(target.name+".part")
                subprocess.run(["curl","--fail","--location","--retry","2","--max-time","300",meta["url"],"--output",str(partial)],check=True)
                if not valid(partial):raise ValueError(f"Checksum mismatch: {target}")
                partial.replace(target)
            print(f"Verified {target}")
if __name__=="__main__":main()

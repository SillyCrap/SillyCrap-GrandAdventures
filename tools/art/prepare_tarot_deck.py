"""Derive current owner's Tarot runtime artwork from checksum-verified originals.

Usage: python prepare_tarot_deck.py ORIGINALS OUTPUT docs/tarot-deck-source.json
Originals named with source id in manifest: minus_01.jpg, 00.jpg, ..., back.jpg.
Requires Pillow, numpy, scipy. Never touches originals or invents card 16.
"""
import hashlib, json, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import binary_propagation
src,out,manifest=map(Path,sys.argv[1:])
out.mkdir(parents=True,exist_ok=True)
for entry in json.loads(manifest.read_text())["entries"]:
    code=entry["id"]; original=src/f"{code}.jpg"
    assert hashlib.md5(original.read_bytes()).hexdigest()==entry["md5"], original
    face="back" if code=="back" else f"face_{code}"
    im=Image.open(original)
    if code in {"02","09","19","21"}:
        rgb=im.convert("RGB");a=np.asarray(rgb)
        near=(a.min(axis=2)>222)&((a.max(axis=2).astype("int16")-a.min(axis=2))<24)
        seed=np.zeros_like(near)
        seed[0,:]=near[0,:];seed[-1,:]=near[-1,:];seed[:,0]=near[:,0];seed[:,-1]=near[:,-1]
        bg=binary_propagation(seed,mask=near)
        rgba=rgb.convert("RGBA");rgba.putalpha(Image.fromarray(np.where(bg,0,255).astype("uint8")))
        rgba=rgba.crop(rgba.getbbox());rgba.thumbnail((1536,2048),Image.Resampling.LANCZOS)
        canvas=Image.new("RGBA",(1536,2048),(0,0,0,0));canvas.paste(rgba,((1536-rgba.width)//2,(2048-rgba.height)//2))
        full=out/f"{face}.webp";thumb=out/f"thumb_{code}.webp"
        canvas.save(full,quality=95,method=4);canvas.thumbnail((192,256),Image.Resampling.LANCZOS);canvas.save(thumb,quality=92,method=4)
    else:
        full=out/f"{face}.jpg";thumb=out/f"thumb_{code}.jpg"
        if max(im.size)>2048:
            i=im.copy();i.thumbnail((2048,2048),Image.Resampling.LANCZOS);i.convert("RGB").save(full,quality=95,subsampling=0,optimize=True)
        else: full.write_bytes(original.read_bytes())
        i=im.copy();i.thumbnail((256,256),Image.Resampling.LANCZOS);i.convert("RGB").save(thumb,quality=88,subsampling=0,optimize=True)
    for p,k in ((full,"runtime_face_sha256"),(thumb,"runtime_thumb_sha256")):
        assert hashlib.sha256(p.read_bytes()).hexdigest()==entry[k], f"Derivative mismatch: {p}; check Pillow/WebP version"

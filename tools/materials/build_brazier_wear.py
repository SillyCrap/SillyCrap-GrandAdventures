"""Deterministic microdefect atlas: R scratches, G fingerprints, B tarnish."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
W,H=1024,768
rng=np.random.default_rng(642118)
y,x=np.mgrid[0:H,0:W].astype(np.float32)
x=(x+.5)/W
y=(y+.5)/H
# Coarse darker tarnish under brown-copper blotches; subtle grain above it.
def blur_grid(nx,ny):
    grid=Image.fromarray(np.uint8(rng.random((ny,nx))*255))
    return np.asarray(grid.resize((W,H),Image.Resampling.BICUBIC),dtype=np.float32)/255.
tarnish=np.clip(blur_grid(7,7)*.51+blur_grid(23,24)*.29+blur_grid(91,72)*.15+rng.uniform(0,.07,(H,W)),0,1)
scratches=Image.new('L',(W,H),0)
draw=ImageDraw.Draw(scratches)
for i in range(172):
    ax=float(rng.uniform(-12,W))
    ay=float(rng.uniform(0,H))
    length=float(rng.uniform(7,43) if i<138 else rng.uniform(32,86))
    angle=float(rng.normal(-.14,.44) if i%3 else rng.uniform(-2.1,1.8))
    dx,dy=np.cos(angle)*length,np.sin(angle)*length
    jitter=float(rng.uniform(-2.5,2.5))
    rough=int(rng.integers(35,106) if i<141 else rng.integers(106,207))
    for repeat in (-W,0,W):
        draw.line([(ax+repeat,ay),(ax+dx*.45+repeat,ay+dy*.45+jitter),(ax+dx+repeat,ay+dy)],fill=rough,width=1 if i%13 else 2)
scratch=np.asarray(scratches.filter(ImageFilter.GaussianBlur(.40)),dtype=np.float32)/255.
prints=np.zeros((H,W),dtype=np.float32)
for cx,cy,rx,ry,angle,weight in [
    (.36,.425,.030,.074,-.42,1.0),(.402,.427,.024,.058,.31,.64),
    (.349,.483,.023,.064,-.26,.65),(.14,.51,.030,.072,.71,.57),
    (.79,.43,.027,.069,-.21,.86),(.77,.39,.021,.052,-.33,.44),
    (.58,.50,.021,.041,.84,.40)]:
    a=(x-cx+0.5)%1.0-.5
    b=y-cy
    xx=(a*np.cos(angle)-b*.70*np.sin(angle))/rx
    yy=(a*np.sin(angle)/.70+b*np.cos(angle))/ry
    rr=np.sqrt((xx+.11*np.sin(yy*2.0))**2+(yy+.11*np.sin(xx*3.0))**2)
    curve=(rr*11.4+.34*np.arctan2(yy,xx+0.22)+.40*np.sin(yy*3.0))
    ridges=np.exp(-((curve-np.rint(curve))*5.4)**2)
    partial=np.clip((1.10-rr)*4.5,0,1)*np.clip(.43+.78*xx+.65*yy,0,1)
    breaks=np.clip(.49+.6*np.sin(12*xx+29*yy)+.43*np.sin(46*xx-18*yy),0,1)*.36+.64
    field=partial*(ridges*.86*breaks+.14)*weight
    prints=np.maximum(prints,field)
out=np.dstack((scratch,prints,tarnish))
p=Path(sys.argv[1]);p.parent.mkdir(parents=True,exist_ok=True)
Image.fromarray(np.uint8(np.round(out*255)),mode='RGB').save(p,optimize=True)

#!/usr/bin/env python3
"""Check actual native render captures, not generated images. NumPy and Pillow."""
import json, sys, numpy as np
from pathlib import Path
from PIL import Image
p=Path(sys.argv[1]);a=np.array(Image.open(p/'baseline.png').convert('RGB')).astype('int16');h,w=a.shape[:2];g=json.loads((p/'guard.json').read_text());x0,y0,x1,y1=g['guard'];x0=int(x0*w);x1=int(np.ceil(x1*w));y0=int(y0*h);y1=int(np.ceil(y1*h));guard=np.zeros((h,w),bool);guard[y0:y1,x0:x1]=True;hud=np.zeros((h,w),bool);u,v,u1,v1=g['hud'];hud[v:v1,u:u1]=True
rows=[]
for phase in ['inhale','hold','exhale']:
 b=np.array(Image.open(p/(phase+'.png')).convert('RGB')).astype('int16');d=np.abs(b-a);mx=d.max(2);row={'phase':phase,'hero_max_difference':int(mx[guard].max()),'hero_changed_pixels':int((mx[guard]>0).sum()),'hud_max_difference':int(mx[hud].max()),'world_changed_pixels':int((mx[~guard&~hud]>2).sum()),'world_max_difference':int(mx[~guard&~hud].max())};print(row);rows.append(row)
 assert row['hero_max_difference']==0 and row['hud_max_difference']==0 and row['world_changed_pixels']>500
(p/'pixel-proof.json').write_text(json.dumps({'resolution':[w,h],'guard_pixels':[x0,y0,x1,y1],'rows':rows,'scope':'actual native Godot OpenGL Compatibility Mesa software viewport; static neutral 3D fixture, not full game/Pet/HUD device'},indent=2)+'\n')

"""Real held-out cloth mesh playback, original topology, no music/audio.
All four variants share the exact same camera and source rig poses."""
from pathlib import Path
import numpy as np,json,subprocess
from PIL import Image,ImageDraw,ImageFont
exec(compile(Path('train_sparse_cloth.py').read_text().split('results={};preds={};selecteds={}')[0],'cloth_shared.py','exec'))
p=np.load('cloth_sparse_heldout_projected.npz');metrics=json.loads(Path('cloth_sparse_metrics_projected.json').read_text())
cols=[('Native 42 points',p['actual']),('Neural 16 solved',p['pred_16']),('Neural 8 solved',p['pred_8']),('Neural 4 solved',p['pred_4'])]
meshes=[mesh(q,pose[held]) for name,q in cols]
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
F=ImageFont.truetype(font,24);S=ImageFont.truetype(font,17);XS=ImageFont.truetype(font,15)
W,H=320,420
def draw(im,xyz,x,y):
 eye=unit(np.array([1.0,.22,1.2]));right=unit(np.cross(np.array([0,1,0]),eye));up=np.cross(eye,right)
 cen=np.array([0,-.05,.48]);pr=(xyz-cen)@np.stack([right,up,eye],1);px=pr[:,:2]*390+np.array([x+W/2,y+H/2]);px[:,1]=2*(y+H/2)-px[:,1]
 z=pr[tris,2].mean(1);pts=xyz[tris];n=unit(np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0]));l=np.abs(n@unit(np.array([.45,.8,.40])));base=np.array([195,73,77]);dr=ImageDraw.Draw(im)
 for k in np.argsort(z):
  col=tuple(np.clip(base*(.62+.48*l[k]),0,255).astype(int));dr.polygon([tuple(v) for v in px[tris[k]]],fill=col)
OUT=(4*W,H+146)
enc=subprocess.Popen(['ffmpeg','-hide_banner','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{OUT[0]}x{OUT[1]}','-r','30','-i','-','-an','-c:v','libx264','-pix_fmt','yuv420p','-crf','19','-movflags','+faststart','Larry_Cloth_Neural_Sparse_Motion.mp4'],stdin=subprocess.PIPE)
# H +145 = 565 odd. H.264 4:2:0 needs even height.
for f in range(180):
 im=Image.new('RGB',OUT,(23,32,45));dr=ImageDraw.Draw(im)
 dr.text((18,14),'Larry scarf • real held-out cloth motion, neural geometry reconstruction',font=F,fill=(240,238,226))
 for k,(label,_) in enumerate(cols):
  x=k*W;dr.text((x+12,57),label,font=S,fill='white')
  if k:
   n=[42,16,8,4][k];e=metrics['results'][str(n)]['neural_constraint_envelope']['mesh_mean_mm']
   dr.text((x+12,81),f'{e:.1f} mm average shape error',font=XS,fill=(157,220,230))
  draw(im,meshes[k][f],x,75)
 dr.rectangle((18,OUT[1]-45,OUT[0]-18,OUT[1]-42),fill=(68,80,95));dr.rectangle((18,OUT[1]-45,18+int((OUT[0]-36)*f/179),OUT[1]-42),fill=(201,150,75))
 dr.text((18,OUT[1]-33),'Half-speed playback of actual 60 Hz geometry | 1,488 original vertices | sparse inputs from native solved cloth, not a replacement solver',font=XS,fill=(221,225,231))
 enc.stdin.write(im.tobytes())
enc.stdin.close();assert enc.wait()==0

"""Teacher data is accessed ONLY after independent field predictions."""
from render_field import *
import json
from PIL import ImageDraw,ImageFont
from scipy.ndimage import map_coordinates
BG=np.array([.10,.14,.18]);light=normalize(np.array([-.6,-1.,1.35]))
def comp(color,alpha):return np.clip(color*alpha[...,None]+BG*(1-alpha[...,None]),0,1)
def pil(x):return Image.fromarray(np.uint8(np.clip(x,0,1)*255+.5))
def clay(n,mask):
 sh=.21+.79*np.maximum(n@light,0);base=np.array([.9,.77,.57]);return comp(sh[...,None]*base,mask)
def depth_im(dep):
 a=np.isfinite(dep);z=np.nan_to_num(dep,nan=4.5);v=np.clip((4.5-z)/2,0,1);return comp(np.stack([v,v,v],-1),a)
def compare(pred,actual):
 a=pred['mask'];b=np.isfinite(actual['depth']);common=a&b;diff=pred['depth'][common]-actual['depth'][common]; return {'iou':float(common.sum()/(a|b).sum()),'precision':float(common.sum()/a.sum()),'recall':float(common.sum()/b.sum()),'depth_mae_normalized':float(abs(diff).mean()),'depth_rmse_normalized':float(np.sqrt((diff**2).mean())),'depth_median_normalized':float(np.median(abs(diff))),'common':int(common.sum()),'predicted_pixels':int(a.sum()),'teacher_pixels':int(b.sum())}
W=Path(__file__).parent;photo=np.asarray(Image.open(W/'reference_card.png').convert('RGBA'),dtype='f')/255;field=Field();ref=render(field,0,15,photo.shape[0])
meta=json.loads((W/'teacher_meta.json').read_text());views=meta['angles'];rows=[];metrics=[]
for i,(az,el) in enumerate(views[1:],1):
 g=render(field,az,el); rgb,coverage=reference_rgb(g,ref,photo)
 # Shape predictions made before loading teacher.
 a=np.load(W/f'teacher_{i:02d}.npz'); metric=compare(g,a);actualmask=np.isfinite(a['depth']);metric.update(view=i,angle=[az,el],photo_coverage_mean=float(coverage[g['mask']].mean()))
 # Reference flat billboard: identical 2D source photo at every orientation.
 literal=photo;mask_lit=literal[...,3]>.5;metric['flat_card_iou']=float((mask_lit&actualmask).sum()/(mask_lit|actualmask).sum())
 # Physical geometric first hit if using nothing but collision box.
 c,r,u,f,o=camera(az,el);safe=np.where(abs(f)<1e-9,1e-9,f);lo=np.array(meta['bounds'][0]);hi=np.array(meta['bounds'][1]);aa=(lo-o)/safe;bb=(hi-o)/safe;near=np.minimum(aa,bb).max(1);far=np.maximum(aa,bb).min(1);box=(near<far).reshape(actualmask.shape)
 metric['collision_box_iou']=float((box&actualmask).sum()/(box|actualmask).sum())
 metric['depth_mae_meters_source_units']=metric['depth_mae_normalized']*meta['scale'];metrics.append(metric)
 pbr=W/f'pbr_teacher_{i:02d}.png'
 if pbr.exists():
  exact=np.asarray(Image.open(pbr).convert('RGBA'),dtype='f')/255; teacher=comp(exact[...,:3],exact[...,3])
 else:teacher=comp(a['rgb'],actualmask)
 cols=[teacher,comp(photo[...,:3],photo[...,3]),clay(a['normal'],actualmask),clay(g['normal'],g['mask']),comp(rgb,g['mask']),depth_im(a['depth']),depth_im(g['depth'])]
 if i in (1,2,4,7):rows.append((f'Withheld {az}° / {el}°   shape IoU {metric["iou"]:.3f} • depth MAE {metric["depth_mae_meters_source_units"]*1000:.1f} mm',cols))
 Image.fromarray(np.uint8(np.clip(np.dstack([rgb,g['mask']]),0,1)*255+.5),'RGBA').save(W/f'field_{i:02d}.png')
 np.savez_compressed(W/f'field_geometry_{i:02d}.npz',depth=g['depth'],normal=g['normal'],mask=g['mask'])
 print(metric,flush=True)
m={k:float(np.mean([x[k] for x in metrics])) for k in ['iou','precision','recall','depth_mae_normalized','depth_rmse_normalized','depth_median_normalized','depth_mae_meters_source_units','flat_card_iou','collision_box_iou','photo_coverage_mean']}
(W/'heldout_metrics.json').write_text(json.dumps({'summary':m,'frames':metrics},indent=2))
f='/usr/share/fonts/truetype/dejavu/DejaVuSans';title=ImageFont.truetype(f+'-Bold.ttf',24);body=ImageFont.truetype(f+'.ttf',15)
s=224;can=Image.new('RGB',(s*7,4*(s+34)+92),(18,26,35));d=ImageDraw.Draw(can);d.text((10,6),'Honey jar • learned continuous 3D distance field, actual held-out orientations',font=title,fill=(245,225,183))
for j,label in enumerate(['Source photo teacher','Fixed one-photo card','Actual triangle clay','Learned field clay','One photo + field','Actual ray depth','Learned field depth']):d.text((j*s+5,40),label,font=body,fill='white')
for k,(label,cols) in enumerate(rows):
 y=64+k*(s+34);d.text((10,y),label,font=body,fill=(218,228,237))
 for j,c in enumerate(cols):can.paste(pil(c).resize((s,s)),(j*s,y+23))
d.text((10,can.height-23),f'Mean heldout shape IoU: fixed photo {m["flat_card_iou"]:.3f} • collision box {m["collision_box_iou"]:.3f} • learned field {m["iou"]:.3f}. No original render triangles at inference.',font=body,fill=(222,232,240));can.save(W/'Honey-Jar-Implicit-Field-Comparison.jpg',quality=93)
print('SUMMARY',m,flush=True)

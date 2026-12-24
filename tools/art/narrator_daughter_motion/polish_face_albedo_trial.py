import numpy as np
from scipy.ndimage import gaussian_filter,maximum_filter
from PIL import Image
from pathlib import Path
P=Path('narrator_daughter_rig');F=np.load(P/'face_surface.npz');src_path=Path('new-cast-source/narrator-daughter/native/narrator_daughter_original_albedo.png');im=Image.open(src_path);arr=np.array(im);rgb=arr[:,:,:3].astype(float)/255.;H,W=F['depth'].shape;ext=F['ext'];x,y=np.meshgrid(np.linspace(ext[0],ext[1],W),np.linspace(ext[2],ext[3],H));z=F['depth'];uv=F['uv'];c=F['img'];r,g,b=c[:,:,0],c[:,:,1],c[:,:,2]
def sm(a,b,t):
 q=np.clip((t-a)/(b-a),0,1);return q*q*(3-2*q)
# Original pure albedo reveals triangle-shaped baked color seams in cheeks and neck. Protect eyes/brows, lips, nose, freckles, hair, costume and their UV charts.
ax=abs(x);skin=(r>.52)&(g>r*.48)&(g<r*.92)&(b>r*.40)&(b<r*.85)&(z>.065)
cheek=sm(.020,.034,ax)*(1-sm(.064,.083,ax))*sm(1.534,1.552,y)*(1-sm(1.593,1.607,y))
# Keep real lip mouth corners, eye lower lashes, nose and original blush geometry edges intact.
mouth_keep=(1-sm(.031,.043,ax))*sm(1.539,1.545,y)*(1-sm(1.567,1.573,y));nose_keep=(1-sm(.023,.035,ax))*sm(1.568,1.576,y)*(1-sm(1.595,1.607,y))
cheek*=1-np.maximum(mouth_keep,nose_keep)
neck=(1-sm(.026,.052,ax))*sm(1.471,1.480,y)*(1-sm(1.505,1.521,y))
# avoid altering natural fixed under-chin silhouette shadow via feather as source neck meets chin.
m=np.maximum(cheek*.78,neck*.56)*skin*(F['tri']>=0)
ty=np.clip(np.rint(uv[:,:,1]*(arr.shape[0]-1)).astype(int),0,arr.shape[0]-1);tx=np.clip(np.rint(uv[:,:,0]*(arr.shape[1]-1)).astype(int),0,arr.shape[1]-1)
mask=np.zeros(arr.shape[:2],float);np.maximum.at(mask,(ty,tx),m)
# Densify actual source UV mask, avoid bleed across UV islands or source feature colors.
mask=maximum_filter(mask,size=3);mask=gaussian_filter(mask,1.0);mask[mask<.018]=0
protect=np.zeros_like(mask)
px=(abs(x)<.090)&(y>1.608)&(y<1.671) | ((abs(x)<.038)&(y>1.542)&(y<1.571)) | ((abs(x)<.025)&(y>1.569)&(y<1.607))
np.maximum.at(protect,(ty,tx),px*(F['tri']>=0));protect=maximum_filter(protect,size=5);mask*=1-np.clip(protect,0,1)
sr,sg,sb=rgb[:,:,0],rgb[:,:,1],rgb[:,:,2]
skin_uv=(sr>.52)&(sg>sr*.48)&(sg<sr*.92)&(sb>sr*.40)&(sb<sr*.85)
mask*=skin_uv
# The angular source discontinuities cross UV seams, so smooth only the actual projected source cheek/neck surface rather than blurring separate chart islands.
# Normalize blur over source skin within region, preserve broad blush/neck lighting and solve corrections back onto the exact original UV texels.
mwork=m.copy();den=gaussian_filter(mwork,16.0);proj=np.stack([gaussian_filter(c[:,:,k]*mwork,16.0)/np.maximum(den,1e-7) for k in range(3)],2)
dproj=np.clip(proj-c,-.12,.12)
weight=np.zeros(arr.shape[:2],float);corr=np.zeros(arr.shape[:2]+(3,),float)
np.add.at(weight,(ty,tx),mwork)
for k in range(3):np.add.at(corr[:,:,k],(ty,tx),dproj[:,:,k]*mwork)
delta=corr/np.maximum(weight,1e-8)[:,:,None]
mapped=weight>0
# fill tiny unsampled texel pockets only from actual mapped source region, no unrelated color leakage.
d2=gaussian_filter(mapped.astype(float),.9)
for k in range(3):
 fill=gaussian_filter(delta[:,:,k]*mapped,.9)/np.maximum(d2,1e-7)
 delta[:,:,k]=np.where(mapped,delta[:,:,k],fill)
mask*=np.clip(d2*2,0,1);base=mask>0
out=np.uint8(np.clip((rgb+np.clip(delta,-.12,.12)*mask[:,:,None]*1.00)*255+.5,0,255));res=arr.copy();res[:,:,:3]=out
# Original exact outside measured mask, including alpha if present.
res[~base]=arr[~base]
trial=P/'texture_trial_surface_v3';trial.mkdir(exist_ok=True);Image.fromarray(res).save(trial/'narrator_daughter_face_polished_albedo.png');np.save(trial/'mask.npy',mask)
d=np.abs(res.astype(int)-arr.astype(int));print('source dimensions',arr.shape,'changed pixel count',np.sum(d.max(2)>0),'protected UV changed',np.sum((d.max(2)>0)&(protect>0)),'outside mask changed',np.sum((d.max(2)>0)&(~base)),'max channel delta',d.max(),flush=True)
# Same exact pure source raster as comparison, no shading/runtime camera effect.
sample=res[ty,tx,:3].astype(float)/255.;sample[F['tri']<0]=0
Image.fromarray(np.uint8(np.clip(sample[::-1]*255+.5,0,255))).save(trial/'face_albedo_after.png')
sample_original=arr[ty,tx,:3].astype(float)/255.;sample_original[F['tri']<0]=0;Image.fromarray(np.uint8(np.clip(sample_original[::-1]*255+.5,0,255))).save(trial/'face_albedo_before.png')
Image.fromarray(np.uint8(np.clip(mask*255,0,255))).save(trial/'face_uv_mask.png')

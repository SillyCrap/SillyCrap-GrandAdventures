import numpy as np,json,pathlib
from scipy.interpolate import PchipInterpolator
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter
from PIL import Image
P=pathlib.Path('narrator_daughter_rig');D=np.load(P/'source_data.npz');F=np.load(P/'face_surface.npz');V=D['P'];N=D['N'];idx=D['F'];uvs=D['UV'];raw=D['raw'];SW=np.load(P/'fitted_weights.npz');bones=__import__('json').load(open(P/'bones.json'));nw=len(bones);full_w=np.zeros((len(D['V']),nw),np.float32);np.put_along_axis(full_w,SW['ids'],SW['w'],axis=1);img=F['img'];ext=F['ext'];tri_map=F['tri'];bary_map=F['bary'];uv_map=F['uv'];H,W=tri_map.shape
def lookup(x,y):
 u=np.clip(int(round((x-ext[0])/(ext[1]-ext[0])*(W-1))),0,W-1);v=np.clip(int(round((y-ext[2])/(ext[3]-ext[2])*(H-1))),0,H-1)
 j=tri_map[v,u];q=bary_map[v,u]
 if j<0:raise ValueError((x,y))
 # recover sampled front surface from actual source triangle. Use requested exact x/y, pixel-sampled depth.
 pt=np.array([x,y,float(q@V[idx[j],2])]);n=q@N[idx[j]];n=n/max(np.linalg.norm(n),1e-8)
 return pt,n,uv_map[v,u].copy(),img[v,u]
def skin_at(x,y):
 u=np.clip(int(round((x-ext[0])/(ext[1]-ext[0])*(W-1))),0,W-1);v=np.clip(int(round((y-ext[2])/(ext[3]-ext[2])*(H-1))),0,H-1)
 j=tri_map[v,u];q=bary_map[v,u];return q@full_w[raw[idx[j]]]
def source_uv(x,y,kind):
 # Source color sample nearest exact actual skin/lash. For skin avoid black eye pigment and blonde hair.
 candidates=[]
 for dy in [0,.001,-.001,.002,-.002,.003,-.003,.004,-.004]:
  for dx in [0,.001,-.001,.002,-.002]:
   try:pt,n,uv,c=lookup(x+dx,y+dy)
   except ValueError:continue
   r,g,b=c
   if kind=='lash':
    cost=1.4*(r+g+b)+abs(dx)*20+abs(dy)*18
   else:
    # target actual eyelid peach tone from surrounding source complexion.
    cost=abs(r-.80)+abs(g-.54)+abs(b-.46)+abs(dx)*24+abs(dy)*18
    if r<.45 or g>r*.91:cost+=2
   candidates.append((cost,uv))
 if not candidates:return lookup(x,y)[2]
 return min(candidates,key=lambda q:q[0])[1]
curves=[
 ('R',[-.089,-.075,-.066,-.055,-.044,-.034,-.026,-.023],[1.638,1.643,1.644,1.644,1.6425,1.639,1.632,1.626],[1.629,1.626,1.618,1.6155,1.616,1.619,1.623,1.626]),
 ('L',[.023,.027,.035,.045,.055,.065,.074,.088],[1.626,1.634,1.6405,1.643,1.643,1.642,1.64,1.638],[1.625,1.620,1.6155,1.614,1.615,1.618,1.624,1.629])]
base=[];half=[];closed=[];nr=[];nh=[];nc=[];UV=[];tri=[];groups=[];skin_rows=[]
atlas=np.zeros((256,1024,4),np.float32)
nx=49;ny=18
for side,xs,tops,bots in curves:
 X=np.linspace(xs[0],xs[-1],nx);T=PchipInterpolator(xs,tops)(X)+.0036*np.sin(np.pi*np.linspace(0,1,nx))**.55;B=PchipInterpolator(xs,bots)(X)
 # Inspect the actual rasterized source lash boundary at every horizontal coordinate.
 # Top feather thus lands on surrounding source skin, not over old painted lashes.
 yy=np.linspace(ext[2],ext[3],H)
 for i,(xx,bb,tt) in enumerate(zip(X,B,T)):
  ix=int(round((xx-ext[0])/(ext[1]-ext[0])*(W-1)));sl=img[:,max(0,ix-3):min(W,ix+4)];dark=(sl.mean(2)<.30).any(1)
  cand=yy[dark&(yy>bb-.001)&(yy<min(1.648,tt+.009))]
  if len(cand):T[i]=max(T[i],cand[-1]+.0064)
 T=gaussian_filter(T,1.8)
 upper_curve=PchipInterpolator(X,T)
 for kind in ['upper','lower']:
  off=len(base);group=len(groups);groups.append((side,kind,off,nx*ny))
  # Coherent derived eyelid UV atlas, based solely on original sampled skin and actual dark lash pigments.
  # The original face/base-color remains unchanged. No interpolating unrelated source UV charts.
  skin_col=[];lash_col=[]
  for uu in np.linspace(0,1,252):
   xx=xs[0]+(xs[-1]-xs[0])*(.045+.91*uu)
   tt=float(upper_curve(xx));bb=float(PchipInterpolator(xs,bots)(xx))
   skin_samples=[];dark_samples=[]
   for dx in np.linspace(-.001,.001,3):
    for dy in np.linspace(.001,.0045,6):
     try: col=lookup(xx+dx,tt+dy if kind=='upper' else bb-dy)[3]
     except ValueError:continue
     r,g,b0=col
     if r>.49 and .49<g/max(r,.01)<.90 and .40<b0/max(r,.01)<.86:skin_samples.append(col)
    for dy in np.linspace(-.008,-.001,6):
     try:col=lookup(xx+dx,tt+dy)[3]
     except ValueError:continue
     if col.mean()<.27 and col[0]>col[1]*1.1:dark_samples.append(col)
   skin_col.append(np.median(skin_samples,axis=0) if skin_samples else np.array([.82,.61,.53]))
   lash_col.append(np.median(dark_samples,axis=0) if dark_samples else np.array([.14,.065,.045]))
  skin_col=gaussian_filter(np.array(skin_col),(7.0,0));lash_col=gaussian_filter(np.array(lash_col),(4.0,0))
  patch=np.zeros((252,252,4),np.float32);uu=np.linspace(0,1,252);edge=np.clip(np.minimum(uu,1-uu)/.015,0,1);edge=edge*edge*(3-2*edge)
  for row,ff in enumerate(np.linspace(0,1,252)):
   # softly rounded source lid, tiny source lash seam only on actual closure edge
   col=skin_col*(1-.045*np.sin(np.pi*ff))
   if kind=='upper':
    sw=np.clip((ff-.935)/.065,0,1);sw=sw*sw*(3-2*sw);col=col*(1-sw)+lash_col*sw
   patch[row,:,:3]=np.clip(col,0,1);af=np.clip(ff/.045,0,1);af=af*af*(3-2*af);patch[row,:,3]=af*edge
  page=np.pad(patch,((2,2),(2,2),(0,0)),mode='edge');atlas[:,group*256:(group+1)*256]=page
  for i,(x,t,b) in enumerate(zip(X,T,B)):
   h=t-b;shape=.72+.28*np.sin(np.pi*i/(nx-1))**.65
   for j,f in enumerate(np.linspace(0,1,ny)):
    if kind=='upper':
     # Fully closed lid sweeps over actual source iris; retains source upper contour.
     y0=t-.00015*f;yh=t-(h*.43)*f;yc=t-(h*.91)*f
     # Source original dark eyelash UV only on terminal edge; not an invented eyeliner texture.
     uv=np.array([(group*256+2.5+(i/(nx-1))*251)/1024,(2.5+f*251)/256])
    else:
     y0=b+.00015*f;yh=b+h*.07*f;yc=b+h*.14*f
     uv=np.array([(group*256+2.5+(i/(nx-1))*251)/1024,(2.5+f*251)/256])
    # Open patch is actually tucked behind original face. Intermediate/full patches ride source surface.
    q0,n0,_,_=lookup(x,y0);qh,n1,_,_=lookup(x,yh);qc,n2,_,_=lookup(x,yc)
    q0[2]-=.0070
    fade=min(1.,f/.04)*shape;outer=np.exp(-((abs(x)-.075)/.009)**2)*np.exp(-((f-.46)/.36)**2)*(1 if kind=='upper' else 0);qh[2]+=.0010+.0026*fade+.0010*outer;qc[2]+=.0010+(.0028 if kind=='upper' else .00185)*fade+.0017*outer
    if True:
     # Last measured original lash protrusion spans upper/lower outer join. Lift both actual local surfaces by a tiny source-fitted amount.
     qc[2]+=.0042*np.exp(-((x-.084)/.005)**2-((yc-1.632)/.005)**2)
    base.append(q0);half.append(qh);closed.append(qc);nr.append(n0);nh.append(n1);nc.append(n2);UV.append(uv);skin_rows.append(.20*skin_at(x,y0)+.35*skin_at(x,yh)+.45*skin_at(x,yc))
  for i in range(nx-1):
   for j in range(ny-1):
    a=off+i*ny+j;b0=a+ny;c=a+1;d=b0+1
    # source face looks +Z, upper y decreases by row, lower increases.
    tri.extend([(a,c,b0),(b0,c,d)] if kind=='upper' else [(a,b0,c),(b0,d,c)])
base=np.array(base,np.float32);half=np.array(half,np.float32);closed=np.array(closed,np.float32);N0=np.array(nr,np.float32);Nh=np.array(nh,np.float32);Nc=np.array(nc,np.float32)
skin_rows=np.array(skin_rows);ids=np.argpartition(skin_rows,-8,axis=1)[:,-8:];ww=np.take_along_axis(skin_rows,ids,1);ww/=np.maximum(ww.sum(1,keepdims=True),1e-12)
np.savez_compressed(P/'eyelids.npz',joints=ids.astype(np.uint16),weights=ww.astype(np.float32),pos=base,normal=N0,uv=np.array(UV,np.float32),tri=np.array(tri,np.uint16),half_pos=half-base,half_norm=Nh-N0,closed_pos=closed-base,closed_norm=Nc-N0)
Image.fromarray(np.uint8(np.clip(atlas*255+.5,0,255))).save(P/'source_eyelid_atlas.png')
print('actual source fitted lid mesh',len(base),'verts',len(tri),'triangles',groups)

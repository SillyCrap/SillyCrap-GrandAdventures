import json,struct,sys,pathlib,numpy as np
from PIL import Image,ImageDraw
src=pathlib.Path(sys.argv[1]); label=src.stem
a=src.read_bytes();n,_=struct.unpack_from('<II',a,12);d=json.loads(a[20:20+n]);bin=a[28+n:]
acc=d['accessors'][d['meshes'][0]['primitives'][0]['attributes']['POSITION']];view=d['bufferViews'][acc['bufferView']]
v=np.frombuffer(bin,dtype='<f4',count=acc['count']*3,offset=view.get('byteOffset',0)+acc.get('byteOffset',0)).reshape(-1,3).copy()
# Apply the glTF node rotation before converting to Blender axes.
q=np.array(d["nodes"][0].get("rotation",[0,0,0,1]),dtype=float);u=q[:3];w=q[3];v=v+2*w*np.cross(u,v)+2*np.cross(u,np.cross(u,v))
# glTF Y-up; Blender X, -Z, Y coordinates
v=v[:,[0,2,1]];v[:,1]*=-1
lo=v.min(0);hi=v.max(0);print(label,lo,hi)
s=600/max(hi-lo);midz=(hi[2]+lo[2])/2
for nm,i,j,dep,sign in [('front',0,2,1,1),('left',1,2,0,1),('right',1,2,0,-1),('top',0,1,2,1),('rear',0,2,1,-1)]:
 # side uses Y horizontal; negative Y = front to left.
 x=360+v[:,i]*s*sign;y=360-(v[:,j]-(midz if j==2 else 0))*s
 X=x.astype(int);Y=y.astype(int);valid=(X>=0)&(X<720)&(Y>=0)&(Y<720)
 X,Y,D=X[valid],Y[valid],v[valid,dep]*(-sign if nm in ['left','right','top'] else sign)
 zp=np.full((720,720),float('inf'));np.minimum.at(zp,(Y,X),D)
 mask=np.isfinite(zp);shade=np.zeros(zp.shape,np.uint8);shade[mask]=(80+175*(zp[mask]-D.min())/(D.max()-D.min())).astype(np.uint8)
 # enlarge sparse points with small filter
 from PIL import ImageFilter
 im=Image.fromarray(shade).filter(ImageFilter.MaxFilter(3)).convert('RGB');draw=ImageDraw.Draw(im)
 for val in np.arange(-1.25,1.26,.125):
  ix=round(360+val*s*sign);iy=round(360-(val-(midz if j==2 else 0))*s)
  if 0<ix<720:draw.line((ix,0,ix,719),fill=(30,50,70));draw.text((ix,5),f'{val:.3g}',fill='white')
  if 0<iy<720:draw.line((0,iy,719,iy),fill=(30,50,70));draw.text((4,iy),f'{val:.3g}',fill='white')
 im.save(src.parent.parent/'rigs'/(label+'_'+nm+'.png'))

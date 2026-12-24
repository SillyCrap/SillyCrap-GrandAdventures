"""Build source-informed lotus material images and exact pod top triangulation."""
import pathlib,json,math,numpy as np
from scipy.spatial import Delaunay
from PIL import Image
import sys
base=pathlib.Path(sys.argv[1]) if len(sys.argv)>1 else pathlib.Path('.')
photo=base/'photos';out=base/'materials';out.mkdir(exist_ok=True)
def crop(name,box,tag,size=None):
 im=Image.open(photo/(name+'.jpg')).convert('RGB');w,h=im.size; scale=w/1000
 coords=tuple(round(i*scale) for i in box);im=im.crop(coords)
 if size:im=im.resize(size,Image.Resampling.LANCZOS)
 p=out/(tag+'.png');im.save(p);print(tag,im.size,coords,flush=True)
 return im
# Source crop represented by UVs; no invented replacement leaf art.
crop('leaf',(100,40,850,745),'lotus_leaf',(2048,2048))
# Source photographic microstructure of unobscured pink inner petal (base/tip gradient supplied in geometry).
crop('pink',(500,330,565,392),'lotus_petal_grain',(512,512))
# Actual immature pod fluted side photo and mature pod top photo.
crop('fruit',(340,510,480,585),'lotus_pod_side',(768,512))
crop('dry',(198,60,800,660),'lotus_seed_top',(2048,2048))
# Golden receptacle microtexture from a clean segment of actual public-domain bloom.
crop('flower',(405,300,440,342),'lotus_gold',(256,256))
# Pod top source coordinates measured in 1000px-wide photo preview.
center=np.array([496.,360.]); radius=284.
holes=[(423,172,30,27),(532,183,25,26),(354,250,22,25),(461,256,28,30),(552,286,26,31),(642,262,29,30),(394,321,27,27),(482,369,35,34),(593,370,27,28),(681,370,28,25),(309,359,31,28),(387,417,29,31),(350,492,25,28),(466,478,32,32),(560,460,28,31),(650,482,27,27),(431,555,29,26),(537,555,27,25)]
# Convex elliptical perimeter approximating organic real shape; map UV separately so no green background spills.
outer=[]
for i in range(96):
 a=2*math.pi*i/96
 outer.append([center[0]+(282-4*math.cos(a*3))*math.cos(a),center[1]+(277-3*math.cos(a*3))*math.sin(a)])
outer=np.array(outer);points=outer.tolist();rings=[]
for cx,cy,rx,ry in holes:
 ring=[]
 for i in range(24):
  a=2*math.pi*i/24;ring.append(len(points));points.append([cx+rx*.87*math.cos(a),cy+ry*.87*math.sin(a)])
 rings.append(ring)
rng=np.random.default_rng(792)
def inhole(p):
 return any(((p[0]-x)/(rx*.87))**2+((p[1]-y)/(ry*.87))**2<1 for x,y,rx,ry in holes)
def inouter(p):
 return ((p[0]-center[0])/275)**2+((p[1]-center[1])/270)**2<1
# Dense top micro-surface geometry around actual hole loops.
for x in np.arange(220,790,12):
 for y in np.arange(85,640,12):
  p=np.array([x,y])+rng.uniform(-2.0,2.0,2)
  if inouter(p) and not any(((p[0]-a)/(rx*.87+4))**2+((p[1]-b)/(ry*.87+4))**2<1 for a,b,rx,ry in holes):points.append(p.tolist())
v=np.array(points);d=Delaunay(v)
tris=[t.tolist() for t in d.simplices if not inhole(v[t].mean(axis=0))]
# all recess edges must be actual boundaries of cap.
e=np.sort(np.concatenate([np.array(tris)[:,[0,1]],np.array(tris)[:,[1,2]],np.array(tris)[:,[2,0]]]),axis=1);u,c=np.unique(e,axis=0,return_counts=True)
bd={tuple(x) for x in u[c==1]};expected={tuple(sorted([r[i],r[(i+1)%len(r)]])) for r in rings for i in range(len(r))}
assert expected<=bd,(len(expected-bd),len(expected))
print('pod top triangles',len(tris),'actual hole boundary edges',len(expected),flush=True)
(base/'generated').mkdir(exist_ok=True)
(base/'generated'/'pod_top.json').write_text(json.dumps({'points':points,'triangles':tris,'rings':rings,'holes':holes,'center':center.tolist(),'outer':list(range(96))}))

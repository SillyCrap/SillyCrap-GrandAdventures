"""Generate removable snow patches conforming to actual owner Commander source mesh.
Original character buffers/rig are read only. Connected surface pieces are fitted
to a specific bone, extruded with an irregular snow crust, and serialized separately.
"""
import sys,pathlib,json,numpy as np,hashlib
from scipy.spatial import cKDTree
P=pathlib.Path(sys.argv[1]);root=P.parent;d=json.load(open(P)); raw=[(root/b['uri']).read_bytes() for b in d['buffers']]
def a(i):
 s=d['accessors'][i];v=d['bufferViews'][s['bufferView']];return np.frombuffer(raw[v['buffer']],dtype={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[s['componentType']],count=s['count']*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[s['type']],offset=v.get('byteOffset',0)+s.get('byteOffset',0)).reshape(s['count'],-1)
pr=d['meshes'][0]['primitives'][0];att=pr['attributes'];v=a(att['POSITION']).astype(float);n=a(att['NORMAL']).astype(float);tri=a(pr['indices']).reshape(-1,3)
ids=np.hstack([a(att[x]) for x in ['JOINTS_0','JOINTS_1']]);w=np.hstack([a(att[x]) for x in ['WEIGHTS_0','WEIGHTS_1']]);dom=ids[np.arange(len(v)),w.argmax(1)]
names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']]
# Weld only positional duplicates when finding the real contiguous patch.
_,weld=np.unique(np.round(v,5),axis=0,return_inverse=True)
cent=v[tri].mean(1);normal=n[tri].mean(1);normal/=np.maximum(np.linalg.norm(normal,axis=1,keepdims=True),1e-8)
# (attachment, surface reference, footprint radius, maximum snow thickness)
# These are exact source head-metal and plume vertex coordinates, not made-up
# points floating above the crown. Patch selection follows real triangle edges.
specs=[
 ('head',[-.1367,1.6164,-.0315],.055,.024),
 ('head',[-.1355,1.6174,.0679],.048,.023),
 ('head',[-.0331,1.6018,.1666],.062,.026),
 ('head',[.0682,1.5788,.0664],.058,.027),
 ('head',[.1563,1.5780,.0668],.048,.022),
 ('plume',[-.0657,1.7695,.0206],.035,.018),
 ('plume_mid',[-.0335,1.8016,.069],.033,.016),
 ('plume_tip',[.1381,1.756,-.0097],.033,.017),
]
patches=[]
for k,(bone,guess,radius,thick) in enumerate(specs):
 bid=names.index(bone);possible=np.flatnonzero((dom==bid)&(w.max(1)>.62)&(n[:,1]>.30))
 i=possible[np.argmin(np.linalg.norm(v[possible]-guess,axis=1))]
 anchor=v[i];up=n[i]
 # Irregular perimeter determined by tangent angle, keeping on actual source.
 delta=cent-anchor
 tangent=np.cross(up,[0,0,1.]);tangent/=np.linalg.norm(tangent)
 across=np.cross(up,tangent)
 theta=np.arctan2(delta@across,delta@tangent)
 contour=radius*(1+.10*np.sin(theta*3+k)+.075*np.cos(theta*5-k*.5))
 valid=(np.linalg.norm(delta,axis=1)<contour)&((normal@up)>.24)&(normal[:,1]>.13)
 # Restrict to bone dominance to follow attached surface rather than span an
 # animated crease. A tiny amount of neighboring influence stays native-fit.
 valid &= np.all(dom[tri]==bid,axis=1) & np.all(w[tri].max(2)>.56,axis=1)
 face_ids=np.flatnonzero(valid)
 if len(face_ids)<6:raise RuntimeError((bone,'insufficient source faces',len(face_ids)))
 # Actual connected components by welded source edge/vertex; select nearest
 # connected component, not a cluster of disconnected floating confetti.
 incident={}
 for f in face_ids:
  for vi in weld[tri[f]]:incident.setdefault(int(vi),[]).append(int(f))
 seed=int(face_ids[np.argmin(np.linalg.norm(cent[face_ids]-anchor,axis=1))]);seen={seed};todo=[seed]
 while todo:
  for vi in weld[tri[todo.pop()]]:
   for f in incident[int(vi)]:
    if f not in seen:seen.add(f);todo.append(f)
 fs=np.array(sorted(seen));tr=tri[fs];pts=np.unique(tr)
 if len(fs)<6:raise RuntimeError((bone,'disconnected small region',len(fs)))
 # Pick precise actual contact at center of connected component. Each shell
 # base exactly follows source vertices; the patch falls as a single chunk.
 i=int(pts[np.argmin(np.linalg.norm(v[pts]-anchor,axis=1))]);anchor=v[i]
 # Consolidate UV duplicate vertices to make the rendered snow crust closed.
 unique_w=np.unique(weld[pts]);map_w={int(wi):i for i,wi in enumerate(unique_w)}
 src=np.array([pts[np.where(weld[pts]==wi)[0][0]] for wi in unique_w])
 tt=np.array([[map_w[int(weld[x])] for x in f] for f in tr]);tt=tt[(tt[:,0]!=tt[:,1])&(tt[:,1]!=tt[:,2])&(tt[:,2]!=tt[:,0])]
 edges=np.concatenate([tt[:,[0,1]],tt[:,[1,2]],tt[:,[2,0]]]);sorted_edges=np.sort(edges,axis=1)
 uq,count=np.unique(sorted_edges,axis=0,return_counts=True);boundary=uq[count==1];border=np.unique(boundary)
 base=v[src]-anchor;nn=n[src];rad=np.linalg.norm(base,axis=1)
 # Feather edges, tiny organic faceted variation; no plate-like sphere or
 # uniform disk. The bottom is embedded 2mm in the native source surface.
 noise=.85+.15*np.sin(src*.718)
 amount=thick*(.18+.82*np.maximum(0,1-rad/(radius*1.22)))*noise
 amount[border]=.004+amount[border]*.26
 top=base+nn*amount[:,None];bottom=base-nn*.003
 verts=np.vstack([top,bottom]);m=len(src)
 # Top native source winding and side closure; bottom capped against fur/metal.
 idx=tt.tolist()+[(m+f[2],m+f[1],m+f[0]) for f in tt]
 for edge in boundary:
  x,y=map(int,edge);idx.extend([(x,y,m+y),(x,m+y,m+x)])
 # Native source contact audit samples evenly spaced from actual underlying
 # mesh points, including the anchor and far edges.
 sel=np.unique(np.r_[0, np.argmin(rad), np.argsort(rad)[-4:], np.linspace(0,m-1,min(m,6),dtype=int)])
 patch=dict(bone=bone,anchor=anchor.round(6).tolist(),vertices=verts.round(6).tolist(),normals=np.vstack([nn,-nn]).round(6).tolist(),indices=np.array(idx).ravel().tolist(),contacts=v[src[sel]].round(6).tolist(),source_triangles=len(tt),max_thickness=round(float(amount.max()),5),radius=radius)
 patches.append(patch);print(k,bone,'actual anchor',anchor.round(5),'source triangles',len(tt),'verts',len(verts),'max thick',amount.max(),'weights min',w[src].max(1).min())
# Exact fitted free-claw tip source position from original articulated model.
bone="claw_point.L";possible=np.flatnonzero(dom==names.index(bone));guess=[.616,1.133,.535]
i=possible[np.argmin(np.linalg.norm(v[possible]-guess,axis=1))]
claw=dict(bone=bone,point=v[i].round(6).tolist())
output=dict(revision="Irregular source-surface snow crust v1",source_geometry={b['uri']:hashlib.sha256(raw[i]).hexdigest() for i,b in enumerate(d['buffers']) if 'buffer_0' in b['uri']},patches=patches,free_claw=claw)
dest=pathlib.Path(sys.argv[2]);payload=json.dumps(output,separators=(',',':'))
dest.write_text(('extends RefCounted\n## Exact fitted Commander snow surface data; generated by fit_commander_snow.py.\nconst DATA = '+payload+'\n') if dest.suffix=='.gd' else payload)
print("TOTAL",sum(len(x['vertices']) for x in patches),sum(x['source_triangles'] for x in patches),"claw",claw,"bytes",dest.stat().st_size)

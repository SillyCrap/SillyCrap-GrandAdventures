#!/usr/bin/env python3
"""Inventory existing mesh boundaries and separated shells for all character GLBs.
Never modifies source. Components use a position weld within each primitive to
avoid mistaking UV splits for detached accessories. Connectedness is a lead,
not proof that a shell is an accessory. Coincident but separate geometry and
cross-material seams need a visual and role review before cutting or mirroring.
Usage: python3 character_part_inventory.py SOURCE_ROOT RAW_AUDIT_JSON OUT_JSON
Requires numpy/scipy.
"""
import hashlib,json,struct,sys
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
root,ledger,out=map(Path,sys.argv[1:4])
manifest=json.loads(ledger.read_text())
def inspect(path,sha):
 raw=path.read_bytes()
 assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()==sha,path
 size,kind=struct.unpack_from('<II',raw,12)
 assert raw[:4]==b'glTF' and kind==0x4e4f534a
 d=json.loads(raw[20:20+size]); off=28+size
 def acc(i):
  a=d['accessors'][i]; v=d['bufferViews'][a['bufferView']]
  assert 'sparse' not in a
  dtype=np.dtype({5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']])
  k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
  x=np.ndarray((a['count'],k), dtype=dtype,buffer=raw,offset=off+v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dtype.itemsize),dtype.itemsize))
  if a.get('normalized'):
   x=x.astype(np.float32)/np.iinfo(dtype).max
   if dtype.kind=='i': x=np.maximum(x,-1.)
  return x
 nodes=d.get('nodes',[]); parts=[]
 for ni,n in enumerate(nodes):
  if 'mesh' not in n:continue
  m=d['meshes'][n['mesh']]
  skin=d['skins'][n['skin']] if 'skin' in n else None
  names=[nodes[j].get('name',str(j)) for j in skin['joints']] if skin else []
  prims=[]
  for pi,p in enumerate(m['primitives']):
   a=p['attributes'];P=acc(a['POSITION']); span=float(np.ptp(P,axis=0).max())
   if p.get('mode',4)!=4:continue
   tri=acc(p['indices']).reshape(-1,3).astype(np.int64) if 'indices' in p else np.arange(len(P)).reshape(-1,3)
   used=np.unique(tri); points=P[used]
   eps=max(1e-7,span*1e-6)
   xyz, inv=np.unique(np.rint(points/eps).astype('int64'),return_inverse=True,axis=0)
   remap=np.full(len(P),-1,np.int64);remap[used]=inv
   wtri=remap[tri]
   edge=np.concatenate((wtri[:,[0,1]],wtri[:,[1,2]],wtri[:,[2,0]]))
   graph=coo_matrix((np.ones(len(edge),dtype=np.int8),(edge[:,0],edge[:,1])),shape=(len(xyz),len(xyz))).tocsr()
   nc,lab=connected_components(graph,directed=False)
   labels=lab[inv];tc=np.bincount(lab[wtri[:,0]],minlength=nc);vc=np.bincount(labels,minlength=nc)
   J=W=None
   if 'JOINTS_0' in a:
    J=np.concatenate([acc(a[key]) for key in ('JOINTS_0','JOINTS_1') if key in a],axis=1)[used]
    W=np.concatenate([acc(a[key]) for key in ('WEIGHTS_0','WEIGHTS_1') if key in a],axis=1)[used]
   shells=[]
   for k in np.argsort(-tc)[:16]:
    mask=labels==k; pts=points[mask]
    q={'component_id':int(k),'triangles':int(tc[k]),'used_rows':int(vc[k]),'welded_vertices':int(np.count_nonzero(lab==k)),'bounds_min':np.round(pts.min(axis=0),5).tolist(),'bounds_max':np.round(pts.max(axis=0),5).tolist()}
    if J is not None:
     vals=np.bincount(J[mask].ravel(),W[mask].ravel(),minlength=len(names))
     den=vals.sum()
     q['weight_leads']=[{'joint':names[j],'share':round(float(vals[j]/den),4)} for j in np.argsort(-vals)[:4] if vals[j]>0]
    shells.append(q)
   prims.append({'index':pi,'material':d.get('materials',[{}])[p['material']].get('name',str(p['material'])) if 'material'in p else None,'morph_targets':len(p.get('targets',[])),'triangles':len(tri),'source_rows':len(P),'used_rows':len(used),'weld_grid':eps,'shell_count':nc,'largest_shells':shells})
  parts.append({'node':n.get('name',str(ni)),'mesh':m.get('name',str(n['mesh'])),'skin':n.get('skin'),'primitives':prims})
 return {'sha':sha,'mesh_node_count':len(parts),'parts':parts}
r={}
for p,v in manifest['results'].items():
 r[p]=inspect(root/p,v['sha'])
 print(p,'nodes',r[p]['mesh_node_count'],'shells',sum(q['shell_count'] for m in r[p]['parts'] for q in m['primitives']),flush=True)
out.write_text(json.dumps({'parent_snapshot':manifest.get('main_snapshot'),'definition':'Welded topology per primitive; largest 16 shells by face count with bounds and weight shares. Skin names, mesh and material names only. Not a semantic accessory classifier or mirror approval; inspect all corresponding surfaces and visual/role reference before separating. No source edits.', 'results':r},separators=(',',':'))+'\n')

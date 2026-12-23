#!/usr/bin/env python3
"""Deterministic conservative source-skin bending inventory for all actual art forms.
No model edits. For every weighted skin and joint, rotate its descendant chain ±25°
around each *mesh-space* coordinate axis about that joint's inverse-bind pivot;
compare unique indexed edges longer than .008 of weighted source span. This is a
stress-screen, NOT certification of gameplay or even a real anatomical joint's
range. Co-located UV/mesh split edges can count separately. Keep this distinct
from role-specific native Godot tests.
Requires numpy; run python3 tools/rig/character_stress_inventory.py SOURCE_ROOT LEDGER_JSON OUT [--full].
"""
import sys, struct, json, hashlib, math
from pathlib import Path
import numpy as np
root,ledger,out=map(Path,sys.argv[1:4])
baseline=json.loads(ledger.read_text())
ANGLES=(25,-25)
def load_glb(path):
 raw=path.read_bytes();assert raw[:4]==b'glTF'
 size,typ=struct.unpack_from('<II',raw,12);assert typ==0x4E4F534A
 doc=json.loads(raw[20:20+size]);offset=28+size
 def acc(index):
  a=doc['accessors'][index];assert 'sparse' not in a
  v=doc['bufferViews'][a['bufferView']]
  dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5122:'<i2',5121:'u1',5120:'i1'}[a['componentType']])
  k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
  start=offset+v.get('byteOffset',0)+a.get('byteOffset',0)
  stride=v.get('byteStride',k*dt.itemsize)
  values=np.ndarray((a['count'],k),dtype=dt,buffer=raw,offset=start,strides=(stride,dt.itemsize))
  if a.get('normalized'):
   values=values.astype(np.float32)/np.iinfo(dt).max
   if dt.kind=='i':values=np.maximum(values,-1.)
  return values
 return raw,doc,acc
def rotation(axis,angle):
 a=math.radians(angle);c,s=math.cos(a),math.sin(a)
 if axis==0:return np.array([[1,0,0],[0,c,-s],[0,s,c]],np.float32)
 if axis==1:return np.array([[c,0,s],[0,1,0],[-s,0,c]],np.float32)
 return np.array([[c,-s,0],[s,c,0],[0,0,1]],np.float32)
def model(path,expected):
 raw,d,acc=load_glb(path)
 sha=hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()
 if sha!=expected['sha']:raise RuntimeError(f'{path} hash changed: {sha} != {expected["sha"]}')
 if not d.get('skins'):return {'sha':sha,'status':'intentionally static; no source skin'}
 nodes=d['nodes'];parent={ch:i for i,n in enumerate(nodes) for ch in n.get('children',[])}
 primitives=[]
 for n in nodes:
  if 'mesh' not in n or 'skin' not in n:continue
  si=n['skin'];sk=d['skins'][si]
  names=[nodes[j].get('name',str(j)) for j in sk['joints']]
  g=np.linalg.inv(acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(np.float64))
  descendants=[]
  for bone in sk['joints']:
   desc=[]
   for i,node in enumerate(sk['joints']):
    while node is not None:
     if node==bone:desc.append(i);break
     node=parent.get(node)
   descendants.append(desc)
  for prim in d['meshes'][n['mesh']]['primitives']:
   att=prim['attributes']
   if 'WEIGHTS_0' not in att:continue
   assert prim.get('mode',4)==4,'not triangle mesh'
   P=acc(att['POSITION']).astype(np.float32)
   J=np.concatenate([acc(att[key]) for key in ('JOINTS_0','JOINTS_1') if key in att],axis=1)
   W=np.concatenate([acc(att[key]) for key in ('WEIGHTS_0','WEIGHTS_1') if key in att],axis=1).astype(np.float32)
   assert np.all(J<len(names))
   sums=W.sum(axis=1);assert np.max(abs(sums-1))<.005
   W/=sums[:,None]
   ind=acc(prim['indices']).reshape(-1,3)
   faces=np.concatenate([ind[:,[0,1]],ind[:,[1,2]],ind[:,[2,0]]]);faces=np.unique(np.sort(faces,axis=1),axis=0)
   primitives.append((si,names,g,descendants,P,J,W,faces))
 assert primitives, f'{path} skin with no weighted primitives'
 span=max(float(np.ptp(p[4],axis=0).max()) for p in primitives)
 cutoff=.008*span
 report={};edge_total=0
 for si,names,G,desc,P,J,W,E in primitives:
  lengths=np.linalg.norm(P[E[:,1]]-P[E[:,0]],axis=1)
  mask=lengths>cutoff;E=E[mask];lengths=lengths[mask];edge_total+=len(E)
  for i,name in enumerate(names):
   key=f'{si}:{name}'
   if key not in report:report[key]={'peak_ratio':1.,'summed_high_edges':0,'poses':{f'{axis}:{deg:+}':{'max_ratio':1.,'high_edges':0} for axis in 'XYZ' for deg in ANGLES}}
   result=report[key];w=np.sum(W*np.isin(J,desc[i]),axis=1)
   # Equal-weight endpoints undergo same (contractive or rigid) linear transform.
   # Only relative influence mismatch can stretch an edge over original length.
   active=np.abs(w[E[:,1]]-w[E[:,0]])>1e-6
   ep=E[active];le=lengths[active]
   if not len(ep):continue
   pivot=G[i,:3,3].astype(np.float32)
   pa=P[ep[:,0]]-pivot;pb=P[ep[:,1]]-pivot
   wa=w[ep[:,0],None];wb=w[ep[:,1],None]
   for ax,axis in enumerate('XYZ'):
    for deg in ANGLES:
     R=rotation(ax,deg);a=pa+(pa@R.T-pa)*wa;b=pb+(pb@R.T-pb)*wb
     ratio=np.linalg.norm(a-b,axis=1)/le
     peak=float(ratio.max());high=int(np.count_nonzero(ratio>1.6))
     assert math.isfinite(peak)
     q=result['poses'][f'{axis}:{deg:+}'];q['high_edges']+=high;q['max_ratio']=max(q['max_ratio'],peak)
 for v in report.values():
  v['peak_ratio']=max(p['max_ratio'] for p in v['poses'].values())
  v['summed_high_edges']=sum(p['high_edges'] for p in v['poses'].values())
  v['worst_pose']=max(v['poses'],key=lambda k:(v['poses'][k]['high_edges'],v['poses'][k]['max_ratio']))
 by_count=sorted(report.items(),key=lambda x:(x[1]['summed_high_edges'],x[1]['peak_ratio']),reverse=True)
 worst_ratio=max((v['peak_ratio'] for v in report.values()),default=1.)
 return {'sha':sha,'status':'screened','weighted_source_span_m':span,'min_edge_m':cutoff,'indexed_edges':edge_total,'joint_probes':len(report)*6,'summed_high_edges':sum(v['summed_high_edges'] for v in report.values()),'max_ratio':worst_ratio,'worst_by_count':[{'joint':k,**v} for k,v in by_count[:8]],'all_joints':report}
result={}
for p,expect in baseline['results'].items():
 data=model(root/p,expect);result[p]=data
 if '--full' not in sys.argv[4:] and data['status']=='screened':
  data['all_joints']={k:{'summed_high_edges':v['summed_high_edges'],'peak_ratio':round(v['peak_ratio'],6),'worst_pose':v['worst_pose']} for k,v in data['all_joints'].items()}
  data['worst_by_count']=[{k:v for k,v in item.items() if k!='poses'} for item in data['worst_by_count']]
 print(p,data.get('summed_high_edges','static'),round(data.get('max_ratio',0),3),[(x['joint'],x['summed_high_edges']) for x in data.get('worst_by_count',[])[:4]],flush=True)
summary={'snapshot':baseline.get('main_snapshot'),'candidate_changes':baseline.get('candidate_changes',{}), 'definition':'Source-space signed ±25 degree XYZ axis rotation of each existing joint subtree about inverse-bind pivot; unique original indexed edges >0.8% of largest weighted primitive span; high strain >1.6x. No gameplay, cloth collision or anatomical range certification. Static sculpture exempt; procedural actors rely on separate native role tests. Counts summed over all six poses, not unique persistent defects. Do not compare directly to earlier differently scoped tests.', 'results':result}
out.write_text(json.dumps(summary,indent=2)+'\n')

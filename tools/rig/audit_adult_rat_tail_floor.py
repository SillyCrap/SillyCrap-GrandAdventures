import json,struct,hashlib,math,sys
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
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


SRC="f64609be6c00c79501c5e2b3070ad57c8b6857dd"; DST="471254a902f341fa41c422ee69e5a694b20cb37e"
def exact(source,candidate):
 raw,A,acc=load_glb(source);new,B,get=load_glb(candidate)
 for k in ("nodes","skins","materials","textures","images","samplers","scenes"):
  assert A.get(k)==B.get(k),k
 tip=next(i for i,n in enumerate(A["nodes"]) if n["name"]=="tail.tip")
 for ca,cb in zip(A["animations"],B["animations"]):
  assert ca["name"]==cb["name"]
  if ca["name"] not in ("idle","crouch","run"):
   assert ca==cb,ca["name"]
   continue
  def copied(q):return [x for x in q["channels"] if x["target"]!={"node":tip,"path":"rotation"}]
  assert copied(ca)==copied(cb)
  assert ca["samplers"]==cb["samplers"][:len(ca["samplers"])]
  assert len(cb["samplers"])==len(ca["samplers"])+1
  ch=[x for x in cb["channels"] if x["target"]=={"node":tip,"path":"rotation"}]
  assert len(ch)==1 and ch[0]["sampler"]==len(cb["samplers"])-1
 print("All original clip bytes retained; only tail.tip rotation channels in idle/crouch/run updated; exact other channels and original sampler prefix.")
 s=A["meshes"][0]["primitives"][0];d=B["meshes"][0]["primitives"][0]
 for k in s["attributes"]:
  if not k.startswith(("JOINTS","WEIGHTS")):assert np.array_equal(acc(s["attributes"][k]),get(d["attributes"][k])),k
 assert np.array_equal(acc(s["indices"]),get(d["indices"]))
 n=len(acc(s["attributes"]["POSITION"]))
 def full(p,f):
  w=np.zeros((n,27))
  for i in range(2):
   if "JOINTS_"+str(i) not in p["attributes"]:continue
   j=f(p["attributes"]["JOINTS_"+str(i)]);v=f(p["attributes"]["WEIGHTS_"+str(i)])
   np.add.at(w,(np.arange(n)[:,None],j),v)
  return w
 a,b=full(s,acc),full(d,get);delta=b-a;limbs=[0,15]
 other=[i for i in range(27) if i not in limbs+[24]]
 assert np.max(abs(delta[:,other]))<1e-7
 assert (delta[:,limbs]<1e-7).all()
 assert (delta[:,24]>-1e-7).all()
 assert np.max(abs(delta[:,24]+delta[:,limbs].sum(1)))<1e-7
 assert np.max(abs(delta.sum(1)))<1e-7
 def data_bytes(blob,doc):
  q=struct.unpack_from("<I",blob,12)[0]+28
  return blob[q:]
 assert data_bytes(new,B).startswith(data_bytes(raw,A))
 assert np.max((b>1e-8).sum(1))<=8
 print("Source original geometry/UV/indices, native images/texture and all original existing clip bytes and every non-target source weight incl jaw, hips limbs and proximal tail.mid exact; genuine distal root/base-to-tip transfer only",int(np.any(abs(delta)>1e-7,axis=1).sum()),"rows; effective >.005",int(np.any(abs(delta)>.005,axis=1).sum()),"max weight sum error",float(np.max(abs(b.sum(1)-1))))
 print("Max pinned root/base authority reclaimed",float(delta[:,24].max()),"sum transferred",float(delta[:,24].sum()))
 return {"sha":DST,"expected":27,"bones":27,"weighted_vertices":n,"textured_vertices":n,"weighted_controls":27,"max_weight_error":float(np.max(abs(b.sum(1)-1)))}
if __name__=="__main__":
 p,q=map(Path,sys.argv[1:3]);raw=exact(p,q);before=model(p,{"sha":SRC});after=model(q,{"sha":DST})
 print("Universal source screen",before["summed_high_edges"],"->",after["summed_high_edges"],"worst",before["max_ratio"],"->",after["max_ratio"])
 report={"raw":raw,"before":before,"after":after,"part":inspect(q,DST)}
 if len(sys.argv)>3:Path(sys.argv[3]).write_text(json.dumps(report,indent=2)+"\n")

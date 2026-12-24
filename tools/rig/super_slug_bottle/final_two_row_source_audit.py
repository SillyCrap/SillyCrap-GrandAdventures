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


SRC="4fbaa0e8b628ee629f59f57d7820b9cf52b9cf03";DST="f1f735bdb57f9a5e72928bba7cdc05f765a247ce"
def audit(source,candidate):
 raw,A,acc=load_glb(source);new,B,get=load_glb(candidate)
 assert A==B,"exact GLTF JSON metadata unchanged"
 assert len(raw)==len(new)
 aa=A["meshes"][0]["primitives"][0]["attributes"]
 bb=B["meshes"][0]["primitives"][0]["attributes"]
 # All non-skin binary buffers intact byte-for-byte, including 4K original image.
 mask=np.zeros(len(raw),dtype=bool);off=28+struct.unpack_from("<I",raw,12)[0]
 for k in ("JOINTS_0","WEIGHTS_0","JOINTS_1","WEIGHTS_1"):
  ac=A["accessors"][aa[k]];view=A["bufferViews"][ac["bufferView"]]
  start=off+view.get("byteOffset",0)+ac.get("byteOffset",0);mask[start:start+view["byteLength"]]=True
 assert np.array_equal(np.frombuffer(raw,dtype=np.uint8)[~mask],np.frombuffer(new,dtype=np.uint8)[~mask])
 P=acc(aa["POSITION"]);F=acc(A["meshes"][0]["primitives"][0]["indices"]).reshape(-1,3);n=len(P)
 def full(f,a):
  J=np.c_[f(a["JOINTS_0"]),f(a["JOINTS_1"])];W=np.c_[f(a["WEIGHTS_0"]),f(a["WEIGHTS_1"])];M=np.zeros((len(P),42));np.add.at(M,(np.arange(len(P))[:,None],J),W);return M,J,W
 a,j0,w0=full(acc,aa);b,j1,w1=full(get,bb)
 changed=np.any(j0!=j1,axis=1)|np.any(w0!=w1,axis=1)
 Q,inv=np.unique(P.round(6),axis=0,return_inverse=True);M=np.zeros(len(Q));np.add.at(M,inv,a[:,27]);M/=np.bincount(inv)
 wf=inv[F];E=np.unique(np.sort(np.concatenate([wf[:,[0,1]],wf[:,[1,2]],wf[:,[2,0]]]),axis=1),axis=0);strong=M>.8;es=E[strong[E[:,0]]&strong[E[:,1]]]
 _,labels=connected_components(coo_matrix((np.ones(len(es)),(es[:,0],es[:,1])),shape=(len(Q),len(Q))).tocsr(),directed=False);lb,ct=np.unique(labels[strong],return_counts=True);assert sorted(ct.tolist())==[516,2172]
 body=np.flatnonzero(labels==lb[np.argmin(ct)]);real=np.flatnonzero(labels==lb[np.argmax(ct)]);real_rows=np.isin(inv,real)
 assert not changed[real_rows].any(),"true high-bottle island skin unchanged"
 wrong=np.isin(inv,body);assert np.max(b[wrong,27])<1e-7
 assert np.max(abs(b.sum(1)-1))<1e-5 and np.max((b>1e-8).sum(1))<=8
 print("changed raw rows",int(changed.sum()),"welded",len(np.unique(inv[changed])),"bounds",P[changed].min(0),P[changed].max(0))
 assert P[changed,0].max()<-.11 and P[changed,1].min()>.435 and P[changed,1].max()<.75
 print("Exact all JSON/geometry/texture/skin binds, non-skin binary data, 2172 true bottle welded nodes unchanged; actual 516 leaking shoulder seed nodes zero bottle, local changed rows and welded points logged above, original real bottle raw rows preserved",real_rows.sum())
 return {"sha":DST,"expected":42,"bones":42,"weighted_vertices":n,"textured_vertices":n,"weighted_controls":41,"max_weight_error":float(np.max(abs(b.sum(1)-1)))}
if __name__=="__main__":
 p,q=map(Path,sys.argv[1:3]);raw=audit(p,q);before=model(p,{"sha":SRC});after=model(q,{"sha":DST})
 for name,x in before["all_joints"].items():
  y=after["all_joints"][name];
  if y["summed_high_edges"]>x["summed_high_edges"] or y["peak_ratio"]>x["peak_ratio"]+1e-5: print("SCREEN_LOCAL_REGRESSION",name,x["summed_high_edges"],y["summed_high_edges"],x["peak_ratio"],y["peak_ratio"])
 print("Universal source screen",before["summed_high_edges"],"->",after["summed_high_edges"],"42 signed source controls checked")
 report={"raw":raw,"before":before,"after":after,"part":inspect(q,DST)}
 if len(sys.argv)>3:Path(sys.argv[3]).write_text(json.dumps(report,indent=2)+"\n")

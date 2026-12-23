"""Paw ankle and calf local authority reallocation on original Chef Whiskers GLB. No geometry or clip changes.
Usage: python refine_chef_ankles.py input.glb output.glb
"""
import struct,json,hashlib,sys
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation
from scipy.sparse import coo_matrix,diags
source,out=map(Path,sys.argv[1:3]);raw=source.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=="d8d41150acde0269149c3bcfefcc0d33fcb920ed"
ln=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+ln]);buf=bytearray(raw[28+ln:]);A=g['accessors'];B=g['bufferViews']
def read(i):
 a=A[i];b=B[a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=t,buffer=buf,offset=b.get('byteOffset',0)+a.get('byteOffset',0),strides=(b.get('byteStride',k*t.itemsize),t.itemsize))
skin=g['skins'][0];ns=[g['nodes'][n]['name'] for n in skin['joints']];assert len(ns)==28
rest=np.linalg.inv(read(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
parent={c:i for i,n in enumerate(g['nodes']) for c in n.get('children',[])}
def affected(i):
 aa=[]
 for k,n in enumerate(skin['joints']):
  while n in parent and n!=skin['joints'][i]:n=parent[n]
  if n==skin['joints'][i]:aa.append(k)
 return aa
pr=g['meshes'][0]['primitives'][0];at=pr['attributes'];p=read(at['POSITION']);j=np.column_stack([read(at['JOINTS_0']),read(at['JOINTS_1'])]);w=np.column_stack([read(at['WEIGHTS_0']),read(at['WEIGHTS_1'])]);tri=read(pr['indices']).reshape(-1,3);N=len(p)
orig=np.zeros((N,len(ns)),dtype=np.float64)
for k in range(8):np.add.at(orig,(np.arange(N),j[:,k]),w[:,k])
# Weld UV duplicates only where original weights coincide, never unrelated coincident paw/body shells.
gp,gi=np.unique(np.column_stack((np.round(p,6),np.round(orig,6))),axis=0,return_inverse=True);K=len(gp);gw=gp[:,3:];gp=gp[:,:3]
_,first=np.unique(gi,return_index=True);gw=orig[first].copy();gp=p[first]
rawedges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]],axis=0),axis=1),axis=0)
e=np.unique(np.sort(gi[rawedges],axis=1),axis=0);e=e[e[:,0]!=e[:,1]]
el=np.linalg.norm(gp[e[:,0]]-gp[e[:,1]],axis=1)
a,b=e.T;valid=el>.008
def probes(i):
 # source global and bone-local axes; same bone descendants rigidly move with pivot.
 axes=np.concatenate((np.eye(3),rest[i,:3,:3].T/np.linalg.norm(rest[i,:3,:3],axis=0)[:,None]))
 q=gp-rest[i,:3,3]
 return np.array([(Rotation.from_rotvec(axis*np.deg2rad(angle)).apply(q)-q).astype(np.float32) for axis in axes for angle in [-25,25]])
pdelta={i:probes(i) for i in range(1,len(ns))}
desc=[affected(i) for i in range(len(ns))]
def stress(v,i,edge=None):
 if edge is None:edge=valid
 aa,bb=a[edge],b[edge]
 wa=v[:,desc[i]].sum(1);res=[]
 for d in pdelta[i]:
  dv=gp[aa]-gp[bb]+d[aa]*wa[aa,None]-d[bb]*wa[bb,None]
  res.append(np.linalg.norm(dv,axis=1)/el[edge])
 return np.asarray(res)
def stat(v,i):
 st=stress(v,i)
 return st.max(1), (st>1.6).sum(1),st.max(0)
keys=[ns.index(s) for s in ('foot.L','toe_pad.L','foot.R','toe_pad.R')]
for i in keys:
 mx,ct,r=stat(gw,i);print(ns[i], 'max',mx.max(),'sum severe',ct.sum(), 'distinct', sum(r>1.6))
 for k in np.argsort(-r)[:4]:
  u,v=e[valid][k];print('edge',r[k],gp[u],gp[v],gw[u,desc[i]].sum(),gw[v,desc[i]].sum())
# For each own shin/foot chain, mix its existing fractions across
# the measured high-gradient edge, leaving every other bone and total
# ancestor influence bit-equivalent aside from float rounding.
v=gw.copy()
for side in ['L','R']:
 chain=[ns.index(n+'.'+side) for n in ('shin','foot')]
 total=gw[:,chain].sum(1)
 m=(total>.12)&(gw[:,chain].min(1)>1e-8)
 assert np.all(gw[:,chain]>=0)
 old=v[:,chain].copy()
 frac=np.divide(old,total[:,None],out=np.zeros_like(old),where=total[:,None]>1e-8)
 baseline=[stress(v,i) for i in chain[1:]]
 basemax=np.array([s.max(1) for s in baseline]);basect=np.array([(s>1.6).sum(1) for s in baseline])
 best=None
 for threshold in [1.43,1.49,1.52]:
  for alpha in [.16,.28]:
   vv=frac.copy()
   for t in range(25):
    cand=v.copy();cand[:,chain]=vv*total[:,None]
    st=np.array([stress(cand,i) for i in chain[1:]])
    maxr=st.max((0,1));severity=np.maximum(maxr-threshold,0)
    aa,bb=e[valid].T
    sev=severity*np.minimum(total[aa],total[bb])*m[aa]*m[bb]
    de=(vv[bb]-vv[aa])*np.clip(sev*alpha,0,.32)[:,None]
    d=np.zeros_like(vv);cnt=np.zeros(len(vv))
    np.add.at(d,aa,de);np.add.at(d,bb,-de)
    np.add.at(cnt,aa,sev>0);np.add.at(cnt,bb,sev>0)
    vv+=d/np.maximum(cnt,1)[:,None]
    if t%5==4 or t==34:
     cand=v.copy();cand[:,chain]=vv*total[:,None]
     ss=np.array([stress(cand,i) for i in chain[1:]])
     ct=(ss>1.6).sum(2); mx=ss.max(2)
     if np.any(ct>basect) or np.any(mx>basemax+.015):continue
     if np.any((ss>1.6)&(np.array(baseline)<=1.6)):continue
     # bound absolute skin changes (don't erase paw articulation)
     if np.max(abs(cand[:,chain]-old))>.25:continue
     
     # Maintain 8 or fewer existing glTF weights.
     if np.max(np.count_nonzero(cand>1e-9,axis=1))>8:continue
     score=(ct.sum(),mx.max(),np.count_nonzero(np.max(abs(cand-v),axis=1)>1e-7))
     if best is None or score<best[0]:best=(score,cand,threshold,alpha,t)
 if best is None:raise RuntimeError('No safe candidate')
 print('selected',side,best[0],best[2:]);v=best[1]
# Check all controls signed world and local stress; no unrelated authority changed.
for i in range(1,len(ns)):
 s=stress(gw,i);t=stress(v,i)
 assert not ((t>1.6)&(s<=1.6)).any(),ns[i]
 assert np.all(t.max(1)<=s.max(1)+.015),ns[i]
 if i in keys:print('FINAL',ns[i],s.max(),t.max(),(s>1.6).sum(),(t>1.6).sum())
affected_rows=(np.max(abs(v-gw),axis=1)>1e-7)[gi]
candidate=v[gi];candidate[~affected_rows]=orig[~affected_rows]
assert np.max(abs(candidate.sum(1)-orig.sum(1)))<1e-6
assert np.max(np.count_nonzero(candidate>1e-9,axis=1))<=8
# Original BIN bytes remain as a prefix; only new joint/weight accessors live
# after it. All unaffected rows keep exact packed 8-influence order and values.
top=np.argsort(-candidate,axis=1,kind='stable')[:,:8]
val=np.take_along_axis(candidate,top,axis=1)
top[~affected_rows]=j[~affected_rows];val[~affected_rows]=w[~affected_rows]
def append(data,typ,component):
 global buf
 data=np.ascontiguousarray(data)
 buf+=b'\0'*(-len(buf)%4);base=len(buf);pbytes=data.tobytes();buf+=pbytes
 vi=len(g['bufferViews']);g['bufferViews'].append({'buffer':0,'byteOffset':base,'byteLength':len(pbytes)})
 ai=len(g['accessors']);g['accessors'].append({'bufferView':vi,'componentType':component,'count':len(data),'type':typ})
 return ai
for s in range(2):
 at['JOINTS_'+str(s)]=append(top[:,s*4:s*4+4].astype('u1'),'VEC4',5121)
 at['WEIGHTS_'+str(s)]=append(val[:,s*4:s*4+4].astype('<f4'),'VEC4',5126)
g['buffers'][0]['byteLength']=len(buf)
js=json.dumps(g,separators=(',',':'),ensure_ascii=False).encode('utf8');js+=b' '*(-len(js)%4);buf+=b'\0'*(-len(buf)%4)
out.write_bytes(struct.pack('<III',0x46546c67,2,28+len(js)+len(buf))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(buf),0x004e4942)+buf)
print('changed rows',sum(affected_rows),'unchanged',sum(~affected_rows),'max change',np.max(abs(candidate-orig)))

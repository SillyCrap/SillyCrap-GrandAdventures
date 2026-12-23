#!/usr/bin/env python3
"""Recover Ja-Wu's welded authentic pipe with localized closed skin contacts.
Input is exact pupil-restored source; original face indices refer to pre-pupil
source primitive, mapped through the five known preserved UV faces.
"""
import struct,json,sys,copy,hashlib,math
from pathlib import Path
from collections import defaultdict
import numpy as np
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='1fe3f6abef5cbf7aa0d9365afc0b997f765442c0'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);old=raw[n+28:];blob=bytearray(old)
def a(i):
 q=d['accessors'][i];v=d['bufferViews'][q['bufferView']];t=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[q['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[q['type']]
 return np.ndarray((q['count'],k),dtype=t,buffer=old,offset=v.get('byteOffset',0)+q.get('byteOffset',0),strides=(v.get('byteStride',k*t.itemsize),t.itemsize)).copy()
def append(i,v):
 v=np.ascontiguousarray(v)
 while len(blob)%4:blob.append(0)
 ac=copy.deepcopy(d['accessors'][i]);bv=copy.deepcopy(d['bufferViews'][ac['bufferView']]);bv['byteOffset']=len(blob);bv['byteLength']=v.nbytes;bv.pop('byteStride',None);ac['count']=len(v);ac['bufferView']=len(d['bufferViews']);d['bufferViews'].append(bv);ac.pop('byteOffset',None)
 if 'min' in ac:ac['min']=v.min(0).tolist()
 if 'max' in ac:ac['max']=v.max(0).tolist()
 d['accessors'].append(ac);blob.extend(v.tobytes());return len(d['accessors'])-1
pr=d['meshes'][0]['primitives'][0];A={k:a(v) for k,v in pr['attributes'].items()};P=A['POSITION'];F=a(pr['indices']).reshape(-1,3);U=A['TEXCOORD_0'];N=A['NORMAL'];J=A['JOINTS_0'];W=A['WEIGHTS_0'];assert len(F)==11969
orig=np.array([i for i in range(11974) if i not in [5031,5319,5524,5700,5953]])
Q,wi,w=np.unique(np.round(P,6),axis=0,return_inverse=True,return_index=True);FW=w[F];C=P[F].mean(1)
edges=defaultdict(list)
for f,t in enumerate(FW):
 for i,j in [(0,1),(1,2),(2,0)]:edges[tuple(sorted((t[i],t[j])))].append((f,t[i],t[j]))
ids={9011,9025,9284,9310,9329,9375,9575,10209,10356,10436,10505,10673,10776,10866,10908,11033,11141,11156,11181,11251,11303,11320,11333,11349,11477,11541,11561,11608,11683,11693,11695,11726,11757,11771,11817,11830,11836,11843,11846,11858,11861,11862,11867,11882,11887,11891,11897,11900,11903,11913,11914,11915,11916,11917,11918,11926,11928,11931,11932,11933,11934,11935,11936,11937,11938,11939,11940,11941,11942,11943,11950,11957,11961,11963,11967,11971,8547,11653,11769,11784,8058}
chosen=set(np.where(np.isin(orig,list(ids)))[0]);shaft=set(np.where(np.isin(orig,[f for f in ids if f<11141]))[0]);bowl=set(np.where(np.isin(orig,[f for f in ids if f>=11817]))[0])
def boundary(sel):
 es=[]
 for edge,fs in edges.items():
  yes=[r for r in fs if r[0] in sel];no=[r for r in fs if r[0] not in sel]
  if yes and no:
   assert len(yes)==len(no)==1;es.append((yes[0][1],yes[0][2],no[0][0]))
 graph={u:(v,f) for u,v,f in es};assert len(graph)==len(es)
 chains=[]
 while graph:
  start=next(iter(graph));u=start;ch=[]
  while u in graph:
   v,f=graph.pop(u);ch.append((u,v,f));u=v
  assert u==start;chains.append(ch)
 return chains
def vraw(f,u):return F[f][np.where(FW[f]==u)[0][0]]
def normal(p):
 v=np.cross(p[1]-p[0],p[2]-p[0]);return v/max(np.linalg.norm(v),1e-9)
def mix_weights(rows):
 ww=np.zeros(len(d['skins'][0]['joints']))
 for r in rows:
  for j,z in zip(J[r],W[r]):ww[j]+=z
 ix=np.argsort(ww)[-4:][::-1];vals=ww[ix]/ww[ix].sum();return ix.astype(J.dtype),vals.astype(W.dtype)
def arrays_from_rows(rows):
 return {k:np.asarray([r[k] for r in rows],dtype=A[k].dtype) for k in A}
def base_row(r):
 return {k:A[k][r].copy() for k in A}
def add_triangle(rows,xyz,uv,weights,normals=None):
 nor=normal(np.array(xyz))
 for i in range(3):
  j,z=weights[i]
  rows.append(dict(POSITION=xyz[i],NORMAL=nor if normals is None else normals[i],TEXCOORD_0=uv[i],JOINTS_0=j,WEIGHTS_0=z))
def normalize(v):return v/max(np.linalg.norm(v),1e-9)
# Body: exact original closed two contact loops, original adjacent skin
# on each boundary edge, localized surface re-created behind prop.
cap_rows=[];caps=boundary(chosen);assert sorted(map(len,caps))==[5,8]
for ch in caps:
 rows=[vraw(f,u) for u,v,f in ch];center=P[rows].mean(0);nrm=normalize(N[rows].mean(0));jc,wc=mix_weights(rows)
 # Small depression in the hand's grasp, rather than a flat plug.
 if len(ch)==8:center=center-nrm*.003
 else:center=center-nrm*.0015
 for u,v,f in ch:
  ru,rv=vraw(f,u),vraw(f,v);uv0,uv1=U[ru],U[rv];uvc=U[F[f]].mean(0);xyz=[P[ru],P[rv],center]
  add_triangle(cap_rows,xyz,[uv0,uv1,uvc],[(J[ru],W[ru]),(J[rv],W[rv]),(jc,wc)],[N[ru],N[rv],normalize(nrm+normal(np.array(xyz)))])
# New independent child localized at actual grip center. Existing hand grip
# control and every original weighted row remain unchanged; only the pipe
# is rigidly bound to this new child.
skin=d['skins'][0];oldj=skin['joints'].copy();assert len(oldj)==26 and d['nodes'][oldj[21]]['name']=='pipe_grip.R'
old_ibm=a(skin['inverseBindMatrices']);world_to_bone=old_ibm.reshape(-1,4,4).transpose(0,2,1);parent_world=np.linalg.inv(world_to_bone[21]);pivot=np.array([.299,.544,.174],dtype=np.float64);local=(world_to_bone[21]@np.r_[pivot,1])[:3]
ni=len(d['nodes']);d['nodes'].append(dict(name='pipe.prop',translation=local.tolist()));d['nodes'][oldj[21]].setdefault('children',[]).append(ni);skin['joints'].append(ni)
newrest=parent_world.copy();newrest[:3,3]=pivot;new_ibm=np.linalg.inv(newrest).astype(np.float32);skin['inverseBindMatrices']=append(skin['inverseBindMatrices'],np.concatenate([old_ibm,new_ibm.T.reshape(1,16)]))
# Keep all original exposed shaft and hollow bowl triangles, with their
# exact authentic UVs. The covered stem section is restored via loft between
# actual three-point shaft seam and four-point bowl seam, using source cross
# section at x≈.21, translated along its existing axis.
pipe_rows=[];rigid=(np.array([26,0,0,0],dtype=J.dtype),np.array([1,0,0,0],dtype=W.dtype))
for f in sorted(shaft|bowl):
 for r in F[f]:
  row=base_row(r);row['JOINTS_0'],row['WEIGHTS_0']=rigid;pipe_rows.append(row)
sc=boundary(shaft);bc=boundary(bowl);assert sorted(map(len,sc))==[3,5] and len(bc)==1 and len(bc[0])==4
end=next(ch for ch in sc if len(ch)==3);mouth=next(ch for ch in sc if len(ch)==5);bch=bc[0]
# Close the original tip behind the mouth. Retain exact boundary orientation.
wood_uv=U[F[np.where(orig==10673)[0][0]]]
def woodtri(xyz):add_triangle(pipe_rows,xyz,wood_uv,[rigid]*3)
mouthpos=[P[wi[u]] for u,v,f in mouth];mc=np.mean(mouthpos,axis=0)
for u,v,f in mouth:woodtri([P[wi[v]],P[wi[u]],mc])
# The angular cross section is four actual source vertices near x=.21.
cross=np.array([[.207941,.582787,.157321],[.208733,.577819,.171659],[.211493,.598398,.164085],[.213617,.590076,.179696]])
mid=cross-cross.mean(0)+np.array([.299,.544,.174])
axis=normalize(np.array([.202,-.09,.006]))
axis_u=normalize(np.cross(axis,[0,0,1]));axis_v=np.cross(axis,axis_u)
def angle(v,center):return np.arctan2((v-center)@axis_v,(v-center)@axis_u)
# Orient faces from exact existing boundary winding. Choose cyclic alignment
# minimizing total skinny-triangle bridge edges, then dynamic triangulation.
def bridge(a,b):
 # sequences orient in same angular direction. First new faces reverse a
 # boundary, second ring boundary follows b. b reversed target seam.
 na,nb=len(a),len(b);best=None
 for k in range(nb):
  B=np.roll(np.array(b),-k,axis=0);A=np.array(a)
  dp={(0,0):(0.,[])}
  for i in range(na+1):
   for j in range(nb+1):
    if (i,j) not in dp:continue
    c,fs=dp[(i,j)];u=A[i%na];v=B[j%nb]
    if i<na and not (i+1==na and j==0):
     w=A[(i+1)%na];tri=[w,u,v];cost=c+np.linalg.norm(w-v)**2+np.linalg.norm(u-v)**2
     if (i+1,j) not in dp or cost<dp[i+1,j][0]:dp[i+1,j]=(cost,fs+[tri])
    if j<nb and i>0 and not (j+1==nb and i<na):
     w=B[(j+1)%nb];tri=[u,v,w];cost=c+np.linalg.norm(u-w)**2+np.linalg.norm(u-v)**2
     if (i,j+1) not in dp or cost<dp[i,j+1][0]:dp[i,j+1]=(cost,fs+[tri])
  val=dp[na,nb]
  if best is None or val[0]<best[0]:best=val
 for tri in best[1]:woodtri(tri)
S=np.array([P[wi[u]] for u,v,f in end]);B=np.array([P[wi[u]] for u,v,f in bch])[::-1]
# Orient mid-ring to match the directed shaft boundary and reverse bowl bound.
order=np.argsort([angle(v,mid.mean(0)) for v in mid]);mid=mid[order]
if np.dot(np.cross(S[1]-S[0],S[2]-S[0]),axis)*np.dot(np.cross(mid[1]-mid[0],mid[2]-mid[0]),axis)<0:mid=mid[::-1]
bridge(S,mid);bridge(mid,B)
def prim_rows(rows,template):
 q=copy.deepcopy(template);q['attributes']={k:append(template['attributes'][k],v) for k,v in arrays_from_rows(rows).items()};q['indices']=append(template['indices'],np.arange(len(rows),dtype=F.dtype).reshape(-1,1));return q
# Body original unmodified faces plus cap as separate material primitive;
# eye chart stays byte exact and its existing node/material untouched.
mask=~np.isin(np.arange(len(F)),list(chosen));pr['indices']=append(pr['indices'],F[mask].reshape(-1,1));d['meshes'][0]['primitives'].append(prim_rows(cap_rows,pr))
d['meshes'].append(dict(name='JaWu_Pipe',primitives=[prim_rows(pipe_rows,pr)]));node=next(i for i,o in enumerate(d['nodes']) if o.get('mesh')==0);ni=len(d['nodes']);d['nodes'].append(dict(name='JaWu_Pipe',mesh=1,skin=0));par=next((o for o in d['nodes'] if node in o.get('children',[])),None)
if par:par['children'].append(ni)
else:d['scenes'][0]['nodes'].append(ni)
while len(blob)%4:blob.append(0)
d['buffers'][0]['byteLength']=len(blob);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
z=struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(blob))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(blob),0x004e4942)+blob;out.write_bytes(z)
print('Removed fused faces',len(chosen),'body closed contacts',list(map(len,caps)),'authentic pipe faces',len(shaft|bowl),'pipe total',len(pipe_rows)//3,'body cap faces',len(cap_rows)//3,'SHA',hashlib.sha1(b'blob %d\0'%len(z)+z).hexdigest())

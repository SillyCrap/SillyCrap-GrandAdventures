#!/usr/bin/env python3
"""Extract original fused cane shaft and exposed hook tip; reconstruct the
covered grip span and close the two removed contact patches on Granny's hand.
Keep chime, original exterior triangles/material/UV and all existing rig clips.
Add a fitted rigid cane joint under original hand grip. No mirror of posed limbs.
Usage: python separate_granny_cane.py source.glb output.glb
"""
import sys, json, struct, hashlib, copy
from collections import Counter
from pathlib import Path
import numpy as np
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=="0c5aeca6c2e0497c1c220186d111f9b71c975236"
nl=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+nl]);oldbin=raw[28+nl:];blob=bytearray(oldbin)
pr=copy.deepcopy(d['meshes'][0]['primitives'][0])
def read(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 return np.frombuffer(oldbin,dtype=dt,offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*k).reshape(-1,k)
def append(srcidx,val):
 while len(blob)%4:blob.append(0)
 orig=copy.deepcopy(d['accessors'][srcidx]);cfg=copy.deepcopy(d['bufferViews'][orig['bufferView']]);cfg['byteOffset']=len(blob);cfg['byteLength']=val.nbytes;orig['bufferView']=len(d['bufferViews']);d['bufferViews'].append(cfg)
 orig['count']=len(val);orig.pop('byteOffset',None)
 if 'min' in orig:orig['min']=val.min(axis=0).tolist()
 if 'max' in orig:orig['max']=val.max(axis=0).tolist()
 d['accessors'].append(orig);blob.extend(val.tobytes());return len(d['accessors'])-1
attrs={k:read(a) for k,a in pr['attributes'].items()};P=attrs['POSITION'];F=read(pr['indices']).reshape(-1,3);C=P[F].mean(1);Q,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);faces=iv[F]
shaft=(C[:,0]>.115)&(C[:,0]<.21)&(C[:,2]>.16)&(C[:,1]<.413)
tip=(C[:,0]>.200)&(C[:,0]<.25)&(C[:,2]>.232)&(C[:,1]<.46)&(C[:,1]>.405)
# 85 wood shaft faces and 25 exposed hooked-end faces (separate at the
# two hand contacts). The original hidden grip itself is fused with digits.
assert shaft.sum()==85 and tip.sum()==25 and not np.any(shaft&tip)
sel=shaft|tip
def E(fs):return Counter(tuple(sorted(e)) for e in fs[:,[0,1,1,2,2,0]].reshape(-1,2) if e[0]!=e[1])
def boundary(mask):
 e=set(E(faces[mask]))&set(E(faces[~mask]));deg=Counter(v for ed in e for v in ed);assert set(deg.values())=={2}
 directed=[]
 for f in faces[mask]:
  for a,b in zip(f,np.roll(f,-1)):
   if tuple(sorted((a,b))) in e:directed.append((int(b),int(a)))
 by=dict(directed);assert len(by)==len(e)
 seq=[min(by)]
 while by[seq[-1]]!=seq[0]:seq.append(by[seq[-1]]);assert len(seq)<=len(by)
 assert len(seq)==len(e)
 return seq
rings=[boundary(shaft),boundary(tip)];print('contact loops',rings,[Q[x].mean(0) for x in rings])
assert [len(x) for x in rings]==[5,9]
skin=d['skins'][0];names=[d['nodes'][i]['name'] for i in skin['joints']];hand=names.index('hand_cane.R');newb=len(names);pivot=np.array([.184,.458,.225],np.float64)
oldibm=read(skin['inverseBindMatrices']);g=oldibm.reshape(-1,4,4).transpose(0,2,1);parent_world=np.linalg.inv(g[hand]);assert np.allclose(parent_world[:3,:3],np.eye(3),atol=1e-5)
local=(g[hand]@np.r_[pivot,1])[:3];newnode=len(d['nodes']);d['nodes'].append({'name':'cane.prop','translation':local.tolist()});d['nodes'][skin['joints'][hand]].setdefault('children',[]).append(newnode);skin['joints'].append(newnode)
ibm=np.eye(4,dtype=np.float32);ibm[:3,3]=-pivot;skin['inverseBindMatrices']=append(skin['inverseBindMatrices'],np.concatenate([oldibm,ibm.T.reshape(1,16)]))
# Each output retains face corner data for every original exterior triangle.
def build(mask):
 rows=np.unique(F[mask]);reindex=np.full(len(P),-1,dtype=int);reindex[rows]=np.arange(len(rows));fs=reindex[F[mask]];assert np.array_equal(rows[fs],F[mask]);vs={k:np.array(v[rows]) for k,v in attrs.items()}
 return rows,vs,fs.tolist()
def push(vs,p,n,uv,bone):
 at=len(vs['POSITION']);vals={'POSITION':p,'NORMAL':n,'TEXCOORD_0':uv,'JOINTS_0':[bone,0,0,0],'WEIGHTS_0':[1,0,0,0]}
 for k in vs:vs[k]=np.concatenate([vs[k],np.asarray(vals[k],dtype=vs[k].dtype).reshape(1,-1)])
 return at
def unit(v):return v/max(np.linalg.norm(v),1e-10)
br,bv,bf=build(~sel);cr,cv,cf=build(sel)
# Body unaffected exterior arrays retain exact original weights, the newly
# covered contact surface follows the existing hand grip. Caps face toward
# the removed wood, with a nearby dark hoof UV from the adjoining exterior.
for ring in rings:
 loop=list(reversed(ring));coords=Q[loop];cen=coords.mean(0)
 normal=unit(np.sum([np.cross(coords[i]-cen,coords[(i+1)%len(coords)]-cen) for i in range(len(coords))],axis=0))
 selectedrows=np.flatnonzero(np.isin(iv,loop));texrow=selectedrows[np.argmin(P[selectedrows,2])]
 uv0=attrs['TEXCOORD_0'][F[5598]].mean(0) # adjacent dark claw surface
 # Slightly recessed cap center inside the held hand; boundary coordinates
 # and original corner positions do not move.
 ci=push(bv,cen-normal*.002,normal,uv0,hand);ids=[]
 for x in loop:
  idx=np.flatnonzero(iv[br]==x)[0];ci_row=push(bv,bv['POSITION'][idx],normal,uv0,hand);ids.append(ci_row)
  # Match every cap boundary skin to the exact preserved exterior corner.
  bv['JOINTS_0'][ci_row]=bv['JOINTS_0'][idx];bv['WEIGHTS_0'][ci_row]=bv['WEIGHTS_0'][idx]
 summed=np.zeros(len(names)+1)
 np.add.at(summed,bv['JOINTS_0'][ids].ravel(),bv['WEIGHTS_0'][ids].ravel())
 top=np.argsort(-summed)[:4];bv['JOINTS_0'][ci]=top;bv['WEIGHTS_0'][ci]=summed[top]/summed[top].sum()
 bf.extend([[ids[i],ids[(i+1)%len(ids)],ci] for i in range(len(ids))])
# All cane geometry is rigidly owned by its new prop control, never cloth or legs.
cv['JOINTS_0'][:]=[newb,0,0,0];cv['WEIGHTS_0'][:]=[1,0,0,0]
# Bridge the two original cane cross sections through the palm with an authored
# rounded grip. Existing ring topology is preserved, zipper triangulation
# supports unequal ring sizes without leaving open edges.
def zipper(a,b,fs):
 i=j=0;na,nb=len(a),len(b)
 while i<na or j<nb:
  if j==nb or (i<na and (i+1)/na<=(j+1)/nb):
   fs.append([a[i%na],a[(i+1)%na],b[j%nb]]);i+=1
  else:
   fs.append([a[i%na],b[(j+1)%nb],b[j%nb]]);j+=1
# Reversed distal boundary is required for an oriented bridge. Align phase
# by the closest boundary direction in transverse planes.
r0,r1=rings[0],list(reversed(rings[1]));p0,p1=Q[r0],Q[r1];c0,c1=p0.mean(0),p1.mean(0)
n=10;mid=(c0+c1)/2+np.array([0,.012,0]);axis=unit(c1-c0)
axis0=unit(p0[0]-c0);axis0=unit(axis0-axis*np.dot(axis0,axis));axis1=unit(np.cross(axis,axis0))
# Pick winding orientation by the first cross section's actual local order.
if np.dot(np.cross(p0[0]-c0,p0[1]-c0),axis)<0:axis1=-axis1
angles=np.arange(n)*2*np.pi/n;middle=np.array([mid+.013*(np.cos(t)*axis0+np.sin(t)*axis1) for t in angles])
# Start distal loop at corresponding radial direction.
k=int(np.argmax((p1-c1)@axis0));r1=r1[k:]+r1[:k]
# Source wood UVs from actual upper shaft and hook rings; bridge is mostly
# covered, original exposed surface UVs never changed.
old0=[int(np.flatnonzero(iv[cr]==x)[0]) for x in r0];old1=[int(np.flatnonzero(iv[cr]==x)[0]) for x in r1]
# Use a continuous atlas patch inside actual shaft UV faces 5173/5228.
# Do NOT interpolate unrelated UV islands across the bridge.
def uv_wood(i,total,axial):
 return np.array([.214+.045*axial,.4695+.0024*np.cos(2*np.pi*i/total)])
bridge0=[push(cv,cv['POSITION'][j],cv['NORMAL'][j],uv_wood(i,len(old0),0),newb) for i,j in enumerate(old0)]
bridge1=[push(cv,cv['POSITION'][j],cv['NORMAL'][j],uv_wood(i,len(old1),1),newb) for i,j in enumerate(old1)]
midids=[push(cv,m,unit(m-mid),uv_wood(i,n,.5),newb) for i,m in enumerate(middle)]
zipper(bridge0,midids,cf);zipper(midids,bridge1,cf)
# Reconstruct topology verification on exact position welds. Any original
# border outside these patches is historical; cane itself must close.
p=cv['POSITION'];_,v=np.unique(np.round(p,6),axis=0,return_inverse=True)
assert set(E(v[np.array(cf)]).values())=={2},Counter(E(v[np.array(cf)]).values())
print('cane original faces',sel.sum(),'reconstructed grip faces',len(cf)-sel.sum(),'cane closed manifold',len(cf))
def prim(v,fs):
 p=copy.deepcopy(pr);p['attributes']={k:append(pr['attributes'][k],vs) for k,vs in v.items()};p['indices']=append(pr['indices'],np.array(fs,dtype=F.dtype).reshape(-1,1));return p
d['meshes'][0]['primitives']=[prim(bv,bf)];d['meshes'].append({'name':'GrannyRam_CompleteCane','primitives':[prim(cv,cf)]})
body=next(i for i,n in enumerate(d['nodes']) if n.get('mesh')==0);si=d['nodes'][body]['skin'];node=len(d['nodes']);d['nodes'].append({'mesh':len(d['meshes'])-1,'name':'GrannyRam_CompleteCane','skin':si})
par=next((n for n in d['nodes'] if body in n.get('children',[])),None)
if par is not None:par['children'].append(node)
else:d['scenes'][d['scene']]['nodes'].append(node)
while len(blob)%4:blob.append(0)
d['buffers'][0]['byteLength']=len(blob);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(blob))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(blob),0x004e4942)+blob)
print('body new cap tris',len(bf)-(len(F)-sel.sum()),'cane total',len(cf),'new control',newb,'pivot',pivot)

"""Targeted base NPC Casey rig repair. Preserve every source vertex, texture,
index and existing animation key. Append only inverse binds and named joints.
Usage: python refine_casey_npc.py casey source.glb output.glb
The expected hashes pin the actual approved scanned assets from main.
"""
from __future__ import annotations
import argparse, hashlib, json, struct
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

HASH={"casey":"3966d4616e7b10ddc5d1d450b4f3a8f5dd9194ac"}
arg=argparse.ArgumentParser();arg.add_argument("model",choices=HASH);arg.add_argument("source",type=Path);arg.add_argument("target",type=Path)
q=arg.parse_args(); src=q.source.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(src)+src).hexdigest()==HASH[q.model],"Wrong original mesh; inspect new geometry before reusing masks."
ln=struct.unpack_from("<I",src,12)[0]; g=json.loads(src[20:20+ln]);raw=bytearray(src[28+ln:]);A=g["accessors"];V=g["bufferViews"];skin=g["skins"][0]
def read(i):
    a=A[i];v=V[a["bufferView"]];k={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}[a["type"]];t=np.dtype({5126:"<f4",5123:"<u2",5121:"u1",5125:"<u4"}[a["componentType"]])
    return np.ndarray((a["count"],k),dtype=t,buffer=raw,offset=v.get("byteOffset",0)+a.get("byteOffset",0),strides=(v.get("byteStride",k*t.itemsize),t.itemsize))
inv=read(skin["inverseBindMatrices"]).copy(); names=[g["nodes"][n]["name"] for n in skin["joints"]]
prim=g["meshes"][0]["primitives"][0];at=prim["attributes"]; p=read(at["POSITION"]).copy(); j=read(at["JOINTS_0"]).copy(); w=read(at["WEIGHTS_0"]).copy(); idx=read(prim["indices"]).copy().reshape(-1,3)
orig_j,orig_w=j.copy(),w.copy(); count_old=len(names); val=np.zeros((len(p),count_old),float)
for k in range(j.shape[1]): np.add.at(val,(np.arange(len(p)),j[:,k]),w[:,k])
v,ix=np.unique(np.round(p,5),axis=0,return_inverse=True);tri=ix[idx]
edges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1),axis=0)
def components(edge):
    return connected_components(coo_matrix((np.ones(len(edge)),(edge[:,0],edge[:,1])),shape=(len(v),len(v))).tocsr(),directed=False)[1]
def smooth(a,b,x):
    t=np.clip((x-a)/(b-a),0.,1.); return t*t*(3.-2.*t)
def append(parent,name,pivot):
    global inv,val
    old=names.index(parent);old_n=skin["joints"][old];old_inv=inv[old].reshape(4,4).T
    delta=(old_inv@np.array([*pivot,1.]))[:3]; shift=np.eye(4);shift[:3,3]=-delta
    inv=np.vstack([inv,(shift@old_inv).T.reshape(1,16)]);g["nodes"][old_n].setdefault("children",[]).append(len(g["nodes"]));skin["joints"].append(len(g["nodes"]))
    g["nodes"].append({"name":name,"translation":delta.tolist()});names.append(name);val=np.column_stack([val,np.zeros(len(p))])
    return len(names)-1
def transfer(parent,child,amount):
    old,new=names.index(parent),names.index(child);part=val[:,old]*amount;val[:,old]-=part;val[:,new]+=part
    print(child,"transferred vertices",int(np.sum(part>.01)),"full",int(np.sum(part>.9)))
    assert np.sum(part>.01)>25
def rigid(mask,target,amount=1.):
    i=names.index(target);a=np.where(mask,amount,0.) if np.isscalar(amount) else mask*amount;val[:]*=(1.-a[:,None]);val[:,i]+=a
def qgroup(mask):
    e=edges[np.all(mask[edges],axis=1)];return components(e)
# NPC-specific first pass: original 14 rest matrices and parents must remain
# byte-identical. The playable overdrive gait rebases against this stock model.
# Add the four individually located fetlocks and hoof pivots only as children.
# Keep the intentionally asymmetric drunken stance; never copy a player's
# right foreleg, detached bottle or hat topology onto this different base variant.
feet={"frontlower.L":((-.059,.082,.173),(-.057,.037,.180)),
      "frontlower.R":((.066,.105,.221),(.064,.055,.225)),
      "backlower.L":((-.073,.080,-.347),(-.073,.036,-.346)),
      "backlower.R":((.119,.080,-.229),(.119,.036,-.226))}
low=qgroup(v[:,1]<.16);groups=[int(i) for i in np.unique(low[v[:,1]<.16]) if (low==i).sum()>20]
assert len(groups)==4
for parent,(pivot,hoof) in feet.items():
    f=parent.replace("lower","fetlock");h=parent.replace("lower","hoof")
    append(parent,f,pivot);append(f,h,hoof)
    g0=min(groups,key=lambda c:np.linalg.norm(v[low==c].mean(0)[[0,2]]-np.array(pivot)[[0,2]]))
    own=low[ix]==g0
    transfer(parent,f,own*(1.-smooth(pivot[1]-.018,pivot[1]+.030,p[:,1])))
    transfer(f,h,own*(1.-smooth(hoof[1]-.012,hoof[1]+.023,p[:,1])))
    rigid(own&(p[:,1]<hoof[1]-.005),h,1.-smooth(hoof[1]-.022,hoof[1]-.005,p[:,1]))
    groups.remove(g0)
# Existing fused mouth has real lower lip / tongue geometry. Modest chew
# and drinking deformation, leaving the upper muzzle, eyes, hat and reins alone.
append("head","casey_npc_jaw",(0.,.710,.452))
mask=(1.-smooth(.584,.644,p[:,1]))*smooth(.435,.515,p[:,2])
transfer("head","casey_npc_jaw",mask)
# Distal tail follows its real dock and hair lengths, not the saddle.
append("tail","casey_npc_tail_mid",(-.015,.482,-.523))
transfer("tail","casey_npc_tail_mid",(1.-smooth(.438,.530,p[:,1]))*smooth(.400,.455,-p[:,2]))
append("casey_npc_tail_mid","casey_npc_tail_tip",(-.033,.316,-.543))
transfer("casey_npc_tail_mid","casey_npc_tail_tip",1.-smooth(.265,.355,p[:,1]))
# Keep all untouched rows byte-for-byte, no global weight remapping.
expanded=np.pad(np.zeros((len(p),count_old)),((0,0),(0,len(names)-count_old)))
for k in range(j.shape[1]):np.add.at(expanded,(np.arange(len(p)),orig_j[:,k]),orig_w[:,k])
changed=np.max(np.abs(val-expanded),axis=1)>1.e-8
for row in np.flatnonzero(changed):
    top=np.argsort(-val[row],kind="stable")[:j.shape[1]]
    j[row]=top;w[row]=val[row,top]/val[row,top].sum()
assert np.all(np.isfinite(w)) and np.max(abs(w.sum(1)-1.))<2.e-5
assert np.array_equal(j[~changed],orig_j[~changed]) and np.array_equal(w[~changed],orig_w[~changed])
assert np.array_equal(read(at["POSITION"]),p) and np.array_equal(read(prim["indices"]).reshape(-1,3),idx)
read(at["JOINTS_0"])[:]=j;read(at["WEIGHTS_0"])[:]=w
# Append the extended inverse-bind matrix table. All original animation accessors are unchanged.
assert len(raw)%4==0;dat=inv.astype("<f4").tobytes();V.append({"buffer":0,"byteOffset":len(raw),"byteLength":len(dat)});raw.extend(dat)
A.append({"bufferView":len(V)-1,"componentType":5126,"count":len(inv),"type":"MAT4"});skin["inverseBindMatrices"]=len(A)-1
g["buffers"][0]["byteLength"]=len(raw)
ds=json.dumps(g,separators=(",",":")).encode();ds+=b" "*((-len(ds))%4)
out=struct.pack("<I4s",len(ds),b"JSON")+ds+struct.pack("<I4s",len(raw),b"BIN\0")+raw
q.target.write_bytes(struct.pack("<4sII",b"glTF",2,len(out)+12)+out)
print(q.model,"bones",count_old,"→",len(names),"changed vertices",changed.sum(),"unchanged",len(p)-changed.sum(),"rest geometry and old animation tracks unchanged")

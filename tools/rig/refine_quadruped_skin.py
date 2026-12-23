"""Targeted Carl and harness-yak rig repair. Preserve every source vertex, texture,
index and existing animation key. Append only inverse binds and named joints.
Usage: python refine_quadruped_skin.py carl|yak source.glb output.glb
The expected hashes pin the actual approved scanned assets from main.
"""
from __future__ import annotations
import argparse, hashlib, json, struct
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

HASH={"carl":"cae4fe7cbcbc26e6e632d2b09c02ac20c185b896","yak":"eec5e39b45084e59e3d858daf953eddc298725d7"}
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
if q.model=="carl":
    # Exactly one separate blue strap/tag assembly on the left face.
    comp=components(edges);ids=np.unique(comp[np.all((v>[-.215,.590,.380])&(v<[-.090,.785,.440]),axis=1)])
    candidates=[i for i in ids if 140<int(np.sum(comp==i))<165]
    assert len(candidates)==1, candidates
    attachment=comp[ix]==candidates[0]
    assert attachment.sum()==484
    assert val[attachment,names.index("frontupper.L")].mean()>.75
    rigid(attachment,"head")
    print("Carl separate face tag (484 split vertices) now 100% head bound, no foreleg influences.")
    # The closed scanned muzzle has no mouth cavity: conservative calf-chew articulation only.
    # Do not move the upper lip, eyes, horns or cheek strap.
    append("head","carl_jaw",(0.,.685,.462))
    mask=(1.-smooth(.575,.628,p[:,1]))*smooth(.468,.560,p[:,2])*(1.-smooth(.145,.195,abs(p[:,0])))
    transfer("head","carl_jaw",mask)
    # Tail follows its actual curved, left-biased dock and tuft rather than a straight arbitrary axis.
    append("tail","carl_tail_mid",(-.177,.421,-.551));mid=(1.-smooth(.375,.465,p[:,1]))*smooth(.475,.530,-p[:,2])
    transfer("tail","carl_tail_mid",mid)
    append("carl_tail_mid","carl_tail_tip",(-.234,.300,-.594));tip=1.-smooth(.250,.325,p[:,1])
    transfer("carl_tail_mid","carl_tail_tip",tip)
else:
    # The original tail influence includes the leather/wood cart shafts and reins
    # projecting half a body length rearward. Those are a rigid harness, not hair.
    # Reassign the far extension only; the true tail near the dock is untouched.
    old=val[:,names.index("tail")].copy()
    amount=smooth(.580,.680,-p[:,2])
    part=old*amount;val[:,names.index("tail")]-=part;val[:,names.index("hips")]+=part
    print("Yak far harness tail→hips transfer",int(np.sum(part>.025)))
    assert np.sum(part>.025)>500
    # Four real independently connected hoof shells, anatomically centered by the
    # native rest stance, not a mirrored generic rig. Add fetlocks below each original joint.
    feet={"frontlower.L":(-.174,.069,.288),"frontlower.R":(.094,.067,.286),
          "backlower.L":(-.196,.075,-.367),"backlower.R":(.116,.075,-.365)}
    low=qgroup(v[:,1]<.16);groups=[int(i) for i in np.unique(low[v[:,1]<.16]) if (low==i).sum()>20]
    assert len(groups)==4,groups
    for parent,pivot in feet.items():
        name=parent.replace("lower","fetlock");append(parent,name,pivot)
        g0=min(groups,key=lambda c:np.linalg.norm(v[low==c].mean(0)[[0,2]]-np.array(pivot)[[0,2]]))
        own=low[ix]==g0
        # Full sole follows its own hoof; smooth blend through the true lower-leg shell.
        fade=1.-smooth(.049,.103,p[:,1])
        transfer(parent,name,own*fade)
        sole=own&(p[:,1]<.055)
        rigid(sole,name,1.-smooth(.034,.055,p[:,1]))
        print(name,"sole vertices",int(sole.sum()),"others excluded",int((~own).sum()))
        groups.remove(g0)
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

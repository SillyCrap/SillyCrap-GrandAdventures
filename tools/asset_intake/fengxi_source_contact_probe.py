"""Read-only source glTF skin/animation audit. No authored combat or live readiness."""
import argparse
import json
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation, Slerp

ap=argparse.ArgumentParser()
ap.add_argument("gltf",type=Path)
a=ap.parse_args()
g=json.loads(a.gltf.read_text())
buffers=[(a.gltf.parent/b["uri"]).read_bytes() for b in g["buffers"]]
component={5120:"i1",5121:"u1",5122:"<i2",5123:"<u2",5125:"<u4",5126:"<f4"}
components={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}
def accessor(i):
    ac=g["accessors"][i];view=g["bufferViews"][ac["bufferView"]]
    dt=np.dtype(component[ac["componentType"]]);n=components[ac["type"]]
    stride=view.get("byteStride",n*dt.itemsize)
    assert stride>=n*dt.itemsize
    out=np.ndarray((ac["count"],n),dtype=dt,buffer=buffers[view["buffer"]],offset=view.get("byteOffset",0)+ac.get("byteOffset",0),strides=(stride,dt.itemsize))
    if ac.get("normalized"):
        assert dt.kind in "iu"
        out=out.astype(np.float64)/np.iinfo(dt).max
    return out
nodes=g["nodes"];skin=g["skins"][0];joints=skin["joints"];by_name={nodes[j]["name"]:i for i,j in enumerate(joints)}
base={i:{k:np.array(n.get(k,v),dtype=np.float64) for k,v in {"translation":[0,0,0],"rotation":[0,0,0,1],"scale":[1,1,1]}.items()} for i,n in enumerate(nodes)}
parents={ch:i for i,n in enumerate(nodes) for ch in n.get("children",[])}
pr=g["meshes"][0]["primitives"][0];attrs=pr["attributes"]
pos=accessor(attrs["POSITION"]);j0=accessor(attrs["JOINTS_0"]);j1=accessor(attrs["JOINTS_1"])
w0=accessor(attrs["WEIGHTS_0"]);w1=accessor(attrs["WEIGHTS_1"])
# Real weighted hoof contact patches: vertices with substantial actual hoof
# weight, selected from the lowest native source surface band. No invented
# bone endpoint declared to be a ground contact.
feet=["fore_hoof.L","fore_hoof.R","hind_hoof.L","hind_hoof.R"]
patches={}
for name in feet:
    i=by_name[name]
    influence=np.sum(np.where(j0==i,w0,0),axis=1)+np.sum(np.where(j1==i,w1,0),axis=1)
    ids=np.flatnonzero(influence>=.35)
    floor=float(np.quantile(pos[ids,1],.04))
    subset=ids[pos[ids,1]<=floor+.05]
    subset=subset[np.linspace(0,len(subset)-1,min(len(subset),300),dtype=int)]
    patches[name]=subset
    print("REAL SOURCE FOOT CONTACT PATCH",name,"weighted cohort",len(ids),"sampled",len(subset),"source floor band",floor,"center",np.mean(pos[subset],axis=0).tolist())
ids=np.concatenate(list(patches.values()));v=pos[ids].astype(np.float64)
h=np.concatenate((v,np.ones((len(v),1))),axis=1)
ji=np.concatenate((j0[ids],j1[ids]),axis=1).astype(int)
we=np.concatenate((w0[ids],w1[ids]),axis=1).astype(np.float64)
assert np.max(np.abs(we.sum(axis=1)-1.))<1e-3
ib=accessor(skin["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1)
def world(local):
    out={}
    def get(i):
        if i not in out:
            r=local[i];m=np.eye(4);m[:3,:3]=Rotation.from_quat(r["rotation"]).as_matrix()@np.diag(r["scale"]);m[:3,3]=r["translation"]
            out[i]=get(parents[i])@m if i in parents else m
        return out[i]
    return np.array([get(i)@ib[j] for j,i in enumerate(joints)])
def patch_pose(mat):
    out=np.einsum("nkjl,nl,nk->nj",mat[ji],h,we)[:,:3]
    k=0;row={}
    for n,inds in patches.items():
        subset=out[k:k+len(inds)];k+=len(inds)
        row[n]=[round(float(np.quantile(subset[:,1],.04)),5),*[round(float(i),5) for i in np.mean(subset,axis=0)]]
    low=min(r[0] for r in row.values())
    return {name:{"y_band":r[0],"relative_lowest":round(r[0]-low,5),"weighted_center":r[1:]} for name,r in row.items()}
print("AUTHENTIC SOURCE BIND PATCHES",json.dumps(patch_pose(world(base))))
for anim in g["animations"]:
    samplers=[]
    for ch in anim["channels"]:
        sampler=anim["samplers"][ch["sampler"]];key=ch["target"]["path"];i=ch["target"]["node"]
        mode=sampler.get("interpolation","LINEAR")
        assert mode in ("LINEAR","STEP")
        time=accessor(sampler["input"])[:,0].astype(float);values=accessor(sampler["output"]).astype(float)
        samplers.append((i,key,time,values,mode,Slerp(time,Rotation.from_quat(values)) if mode=="LINEAR" and key=="rotation" and len(time)>1 else None))
    duration=max(row[2][-1] for row in samplers)
    print("ORIGINAL SOURCE CLIP",anim["name"],"duration",duration,"channels",len(samplers))
    for t in np.linspace(0,duration,11):
        local={i:{k:v.copy() for k,v in row.items()} for i,row in base.items()}
        for i,key,ts,values,mode,sl in samplers:
            t0=np.clip(t,ts[0],ts[-1])
            local[i][key]=values[np.searchsorted(ts,t0,side="right")-1].copy() if mode=="STEP" else sl([t0]).as_quat()[0] if sl is not None else np.array([np.interp(t0,ts,values[:,k]) for k in range(values.shape[1])])
        print("ORIGINAL SOURCE CONTACT PHASE",round(float(t),5),json.dumps(patch_pose(world(local)),sort_keys=True))

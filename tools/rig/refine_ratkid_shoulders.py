#!/usr/bin/env python3
"""Repaint only welded Ratkid belly/face transition hotspots in the original
four-influence skin. Independent local- and world-axis +/-25 degree poses;
original model/art/binds and keyframes are byte-exact. Requires numpy/scipy.
Usage: python refine_ratkid_shoulders.py CURRENT_RATKID.glb OUTPUT.glb
"""
import argparse, hashlib, json, struct
from pathlib import Path
from itertools import product
import numpy as np
from scipy.spatial.transform import Rotation

SOURCE_BLOB = "5f76614842685fb0ba10f9c649997942744e162b"
def read_glb(path):
    raw = bytearray(Path(path).read_bytes())
    assert hashlib.sha1(("blob %d\0" % len(raw)).encode()+raw).hexdigest() == SOURCE_BLOB
    n, typ = struct.unpack_from("<II",raw,12)
    assert typ == 0x4e4f534a
    doc = json.loads(raw[20:20+n])
    bin_offset = 28+n
    def accessor(i):
        a = doc["accessors"][i]; v = doc["bufferViews"][a["bufferView"]]
        typ = {"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}[a["type"]]
        dt = {5126:"<f4",5123:"<u2",5121:"u1",5125:"<u4"}[a["componentType"]]
        assert not v.get("byteStride")
        return np.frombuffer(raw,dtype=dt,offset=bin_offset+v.get("byteOffset",0)+a.get("byteOffset",0),count=a["count"]*typ).reshape(-1,typ)
    return raw, doc, accessor

def optimize(source, dest):
    raw, doc, read = read_glb(source)
    skin = doc["skins"][0]; joints = skin["joints"]; names = [doc["nodes"][i]["name"] for i in joints]
    prim = doc["meshes"][0]["primitives"][0]; attrs=prim["attributes"]
    original_p=read(attrs["POSITION"]).copy()
    J=read(attrs["JOINTS_0"]); We=read(attrs["WEIGHTS_0"])
    original_j=J.copy(); original_we=We.copy()
    bone_count=len(joints); assert bone_count==27
    original_w=np.zeros((len(original_p),bone_count),dtype=float)
    for col in range(4):np.add.at(original_w,(np.arange(len(We)),J[:,col]),We[:,col])
    G=np.linalg.inv(read(skin["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1))
    parents={c:i for i,n in enumerate(doc["nodes"]) for c in n.get("children",[])}
    desc=[]
    for joint in joints:
        ss=[]
        for i,n in enumerate(joints):
            while n is not None:
                if n==joint:ss.append(i);break
                n=parents.get(n)
        desc.append(ss)
    p,inv=np.unique(np.round(original_p,6),axis=0,return_inverse=True)
    W=np.zeros((len(p),bone_count));np.add.at(W,inv,original_w);W/=np.bincount(inv)[:,None]
    assert np.max(abs(W[inv]-original_w))<1e-7
    idx=read(prim["indices"]).reshape(-1,3)
    edges=np.unique(np.sort(np.vstack([inv[idx[:,[0,1]]],inv[idx[:,[1,2]]],inv[idx[:,[2,0]]]]),axis=1),axis=0)
    lengths=np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1)
    e=edges[lengths>.002]; l=lengths[lengths>.002]
    x,y,z=p.T; n=len(p); bones=bone_count; name={k:i for i,k in enumerate(names)}
    mat=np.zeros((bones,bones))
    for i,s in enumerate(desc):mat[s,i]=1
    axes=np.array([[Rotation.from_rotvec(axis*np.deg2rad(theta)).as_matrix()-np.eye(3)
       for axis,theta in product(np.vstack([np.eye(3),g[:3,:3].T]),[-25,25])] for g in G])
    D=np.einsum("baij,nbj->nbai",axes,p[:,None,:]-G[None,:,:3,3]).astype("float64")
    arms=np.array(sorted(set(desc[name["upperarm.L"]]+desc[name["upperarm.R"]])))
    A=(W@mat)[...,None,None]*D
    E=[[] for _ in range(n)]
    for ix,(a,b) in enumerate(e):E[a].append((b,ix));E[b].append((a,ix))
    near=[[] for _ in range(n)]
    for ix,(a,b) in enumerate(edges):
        if lengths[ix]>.0005:near[a].append((b,ix));near[b].append((a,ix))
    def norm4(ws):
        k=np.argsort(-ws,axis=-1,kind="stable")[...,:4];v=np.take_along_axis(ws,k,axis=-1)
        out=np.zeros_like(ws);np.put_along_axis(out,k,v/v.sum(axis=-1,keepdims=True),axis=-1)
        return out
    armidx=[name[k] for k in ["upperarm.L","forearm.L","upperarm.R","forearm.R"]]
    def score_all(ws,i):
        q = p[:,None,:]+(ws[:,desc[i]].sum(1)[:,None,None])*D[:,i]
        return (np.linalg.norm(q[e[:,0]]-q[e[:,1]],axis=-1)/l[:,None]).max(axis=-1)
    orig=np.array([score_all(W,i) for i in range(bones)])
    bad=np.where((orig[armidx]>1.55).any(0))[0]
    region=set(e[bad].ravel().tolist())
    for _ in range(2):region|={b for a in region for b,_ in E[a]}
    region={i for i in region if y[i]<.445 or y[i]>.61}
    out=W.copy()
    def propose(i, mass_transfer):
        v=out[i];ns=np.array([j for j,_ in near[i]],int);cand=[v]
        if mass_transfer:
            active=np.flatnonzero(v>.0001)
            for src in active:
                for dst in active:
                    if src==dst:continue
                    for amount in [.0125,.025,.05,.08]:
                        if v[src]<amount:continue
                        w=v.copy();w[src]-=amount;w[dst]+=amount;cand.append(w)
        # Remove leaked arm authority only from visible inner belly below the
        # hands and the muzzle above them, not off the actual paw.
        if (abs(x[i])<.11 and y[i]<.445 and y[i]>.24) or (y[i]>.61 and z[i]>.15):
            dst=name["head"] if y[i]>.61 else name["hips"] if y[i]<.38 else name["chest"]
            for m in [.25,.5,.75,1]:
                w=v.copy();w[arms]*=1-m;w[dst]+=v[arms].sum()*m;cand.append(w)
        for neighbor in ns:
            for m in [.25,.5,.75,1]:cand.append(v*(1-m)+out[neighbor]*m)
        if len(ns):
            for m in [.25,.5,.75,1]:cand.append(v*(1-m)+np.mean(out[ns],axis=0)*m)
        return np.unique(norm4(np.asarray(cand)).round(8),axis=0)
    def improve(i,mass_transfer):
        ns=np.array([j for j,_ in near[i]],int);ll=np.linalg.norm(p[i]-p[ns],axis=1)
        if not len(ns):return False
        cs=propose(i,mass_transfer)
        V=(cs@mat)[...,None,None]*D[i][None]
        ed=p[i]-p[ns]
        m=(np.linalg.norm((V[:,None]-A[ns][None])+ed[None,:,None,None],axis=-1)/ll[None,:,None,None]).max(axis=-1)
        long=ll>.002;threshold=np.where(long,1.40,1.70)[None,:,None]
        obj=np.sum(np.maximum(m-threshold,0)**2,axis=(1,2))
        obj+=8*np.sum(np.maximum(m[:,long]-1.54,0)**2,axis=(1,2))
        obj+=.10*np.sum((cs-W[i])**2,axis=1)
        if (abs(x[i])<.075 and y[i]<.405 and y[i]>.27) or (y[i]>.63 and z[i]>.20):
            obj+=.18*cs[:,arms].sum(axis=1)**2
        old_index=np.argmin(np.linalg.norm(cs-out[i],axis=1));best=np.argmin(obj)
        if obj[best]+1e-8<obj[old_index] and not np.allclose(cs[best],out[i]):
            out[i]=cs[best];A[i]=V[best];return True
        return False
    def pass_region(region,loops,mass_transfer):
        rng=np.random.default_rng(25)
        for it in range(loops):
            changes=sum(improve(i,mass_transfer) for i in rng.permutation(sorted(region)))
            if changes==0:break
    pass_region(region,24,False)
    residual=np.array([score_all(out,i) for i in armidx]);rem=np.where((residual>1.48).any(0))[0]
    hot=set(e[rem].ravel());hot|={b for a in hot for b,_ in E[a]}
    pass_region(region&hot,10,True)
    changed=np.max(abs(out-W),axis=1)>1e-6
    changed_rows=changed[inv]
    k=np.argsort(-out[inv],axis=1,kind="stable")[:,:4]
    w=np.take_along_axis(out[inv],k,axis=1);w/=w.sum(1,keepdims=True)
    J[changed_rows]=k[changed_rows]
    We[changed_rows]=w[changed_rows]
    # Audit the exact float32/u8 or u16 rows, not just analytical proposal.
    dense=np.zeros_like(original_w)
    for c in range(4):np.add.at(dense,(np.arange(len(We)),J[:,c]),We[:,c])
    final=np.zeros_like(W);np.add.at(final,inv,dense);final/=np.bincount(inv)[:,None]
    actual=np.array([score_all(final,i) for i in range(bones)])
    assert np.max(abs(final[inv]-dense))<1e-7
    assert np.max(abs(dense.sum(1)-1))<1e-6
    assert np.max(actual[armidx])<1.6
    assert (actual.max(1)<=orig.max(1)+1e-6).all()
    assert ((actual>1.6).sum(1)<=(orig>1.6).sum(1)).all()
    assert np.array_equal(original_j[~changed_rows],J[~changed_rows])
    assert np.array_equal(original_we[~changed_rows],We[~changed_rows])
    for i,k in enumerate(names):
        print("%-14s %.3f -> %.3f, %d -> %d edges >1.60" % (k,orig[i].max(),actual[i].max(),(orig[i]>1.6).sum(),(actual[i]>1.6).sum()))
    print("Changed welded vertices",changed.sum(),"raw skin rows",changed_rows.sum(),
          "sum error",np.max(abs(dense.sum(1)-1)))
    Path(dest).write_bytes(raw)

if __name__=="__main__":
    parser=argparse.ArgumentParser();parser.add_argument("source");parser.add_argument("dest");args=parser.parse_args()
    optimize(args.source,args.dest)

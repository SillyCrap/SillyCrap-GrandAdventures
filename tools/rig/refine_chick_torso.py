#!/usr/bin/env python3
"""Constrained welded-neighbour correction of authentic Baby/squad chick,
on the exact source with 21 controls. Correct wrong thigh authority across
central belly and underwing, and smooth tail/chest transition at rear neck;
protect all rows carrying toe, wing tip or party-blower controls. No new
joints, changes to texture/geometry, rest frames or authored clip bytes.
Usage: python refine_chick_torso.py CURRENT_CHICK.glb OUTPUT.glb.
Requires NumPy and SciPy; set OPENBLAS_NUM_THREADS=1 for reproducible order.
"""
import argparse, hashlib, json, struct
from pathlib import Path
from itertools import product
import numpy as np
from scipy.spatial.transform import Rotation

SOURCE_BLOB = "d14854405211bc7ffa2ed7eab774db6a670362c0"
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
    bone_count=len(joints); assert bone_count==21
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
    arms=np.array([name["tail"]])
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
    armidx=[name[k] for k in ["tail","thigh.L","thigh.R","head","spine","chest"]]
    def score_all(ws,i):
        q = p[:,None,:]+(ws[:,desc[i]].sum(1)[:,None,None])*D[:,i]
        return (np.linalg.norm(q[e[:,0]]-q[e[:,1]],axis=-1)/l[:,None]).max(axis=-1)
    orig=np.array([score_all(W,i) for i in range(bones)])
    bad=np.where((orig[armidx]>1.55).any(0))[0]
    region=set(e[bad].ravel().tolist())
    for _ in range(2):region|={b for a in region for b,_ in E[a]}
    region={i for i in region if ((y[i]>.45 and y[i]<.64 and z[i]<-.23 and abs(x[i])<.24) or (y[i]>.26 and y[i]<.37 and z[i]>.08 and abs(x[i])<.11) or (.32<y[i]<.47 and -.30<z[i]<.05 and .15<abs(x[i])<.32)) and not (W[i,16:].sum()>1e-7)}
    print("INITIAL",[(names[i],round(orig[i].max(),3),int((orig[i]>1.6).sum())) for i in range(bones)],"region",len(region),flush=True)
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
        if y[i]>.45 and z[i]<-.23:
            dst=name["chest"];remove=arms
        else:
            dst=name["hips"] if y[i]<.37 and abs(x[i])<.11 else name["chest"];remove=np.array([name["thigh.L"],name["thigh.R"]])
        for m in [.25,.5,.75,1]:
            w=v.copy();w[remove]*=1-m;w[dst]+=v[remove].sum()*m;cand.append(w)
        for neighbor in ns:
            for m in [.25,.5,.75,1]:cand.append(v*(1-m)+out[neighbor]*m)
        if len(ns):
            for m in [.25,.5,.75,1]:cand.append(v*(1-m)+np.mean(out[ns],axis=0)*m)
        q=np.asarray(cand);q=q[q[:,16:].sum(1)<1.e-8];return np.unique(norm4(q).round(8),axis=0)
    def improve(i,mass_transfer):
        ns=np.array([j for j,_ in near[i]],int);ll=np.linalg.norm(p[i]-p[ns],axis=1)
        if not len(ns):return False
        cs=propose(i,mass_transfer)
        V=(cs@mat)[...,None,None]*D[i][None]
        ed=p[i]-p[ns]
        m=(np.linalg.norm((V[:,None]-A[ns][None])+ed[None,:,None,None],axis=-1)/ll[None,:,None,None]).max(axis=-1)
        long=ll>.002;threshold=np.where(long,1.40,1.70)[None,:,None]
        obj=np.sum(np.maximum(m-threshold,0)**2,axis=(1,2))
        obj+=15*np.sum(np.maximum(m[:,long]-1.54,0)**2,axis=(1,2))
        obj+=.10*np.sum((cs-W[i])**2,axis=1)
        if y[i]>.45 and z[i]<-.23:
            obj+=.20*cs[:,arms].sum(axis=1)**2
        elif y[i]>.26 and z[i]>.08:
            obj+=1.0*cs[:,[name["thigh.L"],name["thigh.R"]]].sum(axis=1)**2
        elif .32<y[i]<.47 and abs(x[i])>.15:
            obj+=.45*cs[:,[name["thigh.L"],name["thigh.R"]]].sum(axis=1)**2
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
    residual=np.array([score_all(out,i) for i in [name["head"],name["chest"]]])
    hot=set(e[np.where((residual>1.55).any(0))[0]].ravel());hot|={b for a in hot for b,_ in E[a]}
    hot|={b for a in list(hot) for b,_ in E[a]}
    hot={i for i in hot if .40<y[i]<.62 and -.35<z[i]<.08 and .14<abs(x[i])<.32 and W[i,16:].sum()<1e-8}
    pass_region(hot,10,True)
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
    print("final",[(names[i],round(actual[i].max(),3),int((actual[i]>1.6).sum())) for i in range(bones)],flush=True)
    assert (actual.max(1)<=orig.max(1)+1e-6).all()
    assert ((actual>1.6).sum(1)<=(orig>1.6).sum(1)).all()
    assert not np.any((actual>1.6)&~(orig>1.6))
    rx,ry,rz=original_p.T
    for label,mask,leak,max_fraction in [
        ("front belly",(ry>.26)&(ry<.37)&(rz>.08)&(abs(rx)<.11),[name["thigh.L"],name["thigh.R"]],.25),
        ("underwing",(ry>.32)&(ry<.47)&(rz>-.30)&(rz<.05)&(abs(rx)>.15)&(abs(rx)<.32),[name["thigh.L"],name["thigh.R"]],.65),
        ("rear neck",(ry>.45)&(ry<.64)&(rz<-.23)&(abs(rx)<.24),[name["tail"]],.96)]:
        m=mask&changed_rows
        old=original_w[m][:,leak].sum(1).mean();new=dense[m][:,leak].sum(1).mean()
        assert m.sum()>10 and new<max_fraction*old
        print(label,"rows",m.sum(),"leaked",old,"->",new)

    assert np.max(actual[armidx])<1.6
    assert np.max(abs(dense[:,16:]-original_w[:,16:]))==0
    protected=original_w[:,16:].sum(1)>0
    assert np.array_equal(original_j[protected],J[protected]) and np.array_equal(original_we[protected],We[protected])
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

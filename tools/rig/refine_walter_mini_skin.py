#!/usr/bin/env python3
"""Localized anatomical mini Walter weighting; original geometry, materials and binds untouched. Requires NumPy and SciPy. Usage: python refine_walter_mini_skin.py SOURCE DEST."""
import numpy as np,struct,json,sys
from scipy.spatial.transform import Rotation
from itertools import product
from pathlib import Path
def model(path):
    raw=bytearray(Path(path).read_bytes());n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);b=28+n
    def read(i):
        a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt={5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]
        assert not v.get('byteStride')
        return np.frombuffer(raw,dtype=dt,offset=b+v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*typ).reshape(-1,typ)
    pr=d['meshes'][0]['primitives'][0];a=pr['attributes'];P,J,V=map(read,[a['POSITION'],a['JOINTS_0'],a['WEIGHTS_0']]);s=d['skins'][0];names=[d['nodes'][n]['name'] for n in s['joints']];G=np.linalg.inv(read(s['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1));parents={c:i for i,n in enumerate(d['nodes']) for c in n.get('children',[])}; N=len(names)
    W=np.zeros((len(P),N));np.add.at(W,(np.arange(len(P))[:,None],J),V)
    descendants=[]
    for joint in s['joints']:
        desc=[]
        for i,n in enumerate(s['joints']):
            while n is not None:
                if n==joint:desc.append(i);break
                n=parents.get(n)
        descendants.append(desc)
    p,inv=np.unique(np.round(P,6),axis=0,return_inverse=True); w=np.zeros((len(p),N));np.add.at(w,inv,W);w/=np.bincount(inv)[:,None]
    print('weld',len(P),len(p),'diff',np.max(np.abs(w[inv]-W)))
    t=inv[read(pr['indices']).reshape(-1,3)]
    E=np.unique(np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),axis=1),axis=0)
    l=np.linalg.norm(p[E[:,0]]-p[E[:,1]],axis=1)
    E=E[l>.004];l=l[l>.004]
    return raw,d,read,P,J,V,p,inv,w,descendants,G,E,l,names
def stress(mod,verbose=False):
    raw,d,read,P,J,V,p,inv,w,desc,G,E,l,names=mod
    scores=[]
    for i,name in enumerate(names):
        strength=w[:,desc[i]].sum(1);axes=np.array([[Rotation.from_rotvec(axis*np.deg2rad(theta)).as_matrix()-np.eye(3) for axis,theta in product(np.vstack([np.eye(3),g[:3,:3].T]),[-25,25])] for g in [G[i]]])[0]
        D=np.einsum('aij,nj->nai',axes,p-G[i,:3,3])
        pos=p[:,None,:]+strength[:,None,None]*D
        r=np.linalg.norm(pos[E[:,0]]-pos[E[:,1]],axis=-1)/l[:,None];r=r.max(axis=1);scores.append(r)
        print(name,'pivot',G[i,:3,3].round(3),'peak',round(r.max(),3),'high',sum(r>1.6))
        if verbose:
            for k in np.argsort(-r)[:3]:
                if r[k]<=1.6:break
                a,b=E[k]; print(' ',round(r[k],3),p[a],p[b],[(names[x],round(w[a,x],3),round(w[b,x],3)) for x in range(len(names)) if max(w[a,x],w[b,x])>.01])
    return np.asarray(scores)
def refine(src,dest):
    import hashlib
    source=Path(src).read_bytes()
    assert hashlib.sha1(("blob %d\0"%len(source)).encode()+source).hexdigest()=="459b7e0810e68140461bb3eef6d532f92a0eddc5"
    mod=model(src); raw,d,read,P,J,V,p,inv,W,desc,G,E,l,names=mod
    ix={n:i for i,n in enumerate(names)};N=len(names)
    before=stress(mod)
    mat=np.zeros((N,N))
    for i,ds in enumerate(desc):mat[ds,i]=1
    axes=np.array([[Rotation.from_rotvec(axis*np.deg2rad(theta)).as_matrix()-np.eye(3) for axis,theta in product(np.vstack([np.eye(3),g[:3,:3].T]),[-25,25])] for g in G])
    D=np.einsum('baij,nbj->nbai',axes,p[:,None,:]-G[None,:,:3,3])
    A=(W@mat)[...,None,None]*D
    baseline=A.copy(); out=W.copy()
    neighbors=[[] for _ in p]
    for a,b in E:neighbors[a].append(b);neighbors[b].append(a)
    hot=set(E[np.where((before>1.42).any(0))[0]].ravel())
    for _ in range(2):hot|={b for a in list(hot) for b in neighbors[a]}
    # Distal pure anatomical weights remain pinned. Joint transition vertices
    # can exchange influence within one physically coupled local chain.
    def region(i):
        x,y,z=p[i]; w=W[i];side='L' if x<0 else 'R'
        body=ix['Body'];head=ix['Head'];jaw=ix['Jaw']
        fl,tip=ix['Flipper_'+side],ix['FlipperTip_'+side]
        ft,web=ix['Foot_'+side],ix['WebToes_'+side]
        s,st=ix['ScarfTail'],ix['ScarfTip']
        if y>.565:
            if w[s]+w[st]>.03: return [body,head],.32,None
            if y>.76:return [],0,None
            # Preserve existing lower-beak ownership where art is genuinely open.
            return [body,head],.34,(head if z>.16 and y>.595 else None)
        if y<.18 and abs(x)>.045:
            if y<.045 and w[ft]+w[web]>.98:return [],0,None
            # Rear tail/body must not be grabbed by the foot mask.
            return [body,ft,web],.38,(body if z<-.15 else ft if z>.10 and y<.135 else None)
        if .26<y<.60 and abs(x)>.17:
            if w[tip]>.985 and abs(x)>.38:return [],0,None
            return [body,fl,tip],.38,(tip if abs(x)>.405 else fl if abs(x)>.335 and y<.50 else None)
        return [],0,None
    region_by={i:region(i) for i in hot}
    ids=sorted(i for i in hot if region_by[i][0])
    print('candidate transition vertices',len(ids))
    def improve(i,detail):
        allowed,cap,goal=region_by[i]; v=out[i]
        ns=np.array(neighbors[i],int);ll=np.linalg.norm(p[i]-p[ns],axis=1)
        if not len(ns):return False
        cand=[v.copy()]
        for dst in allowed:
            for src in allowed:
                if dst==src:continue
                for a in ([.015,.035,.07,.12,.20,.32] if detail else [.04,.10,.18,.30]):
                    if v[src]<a:continue
                    w=v.copy();w[src]-=a;w[dst]+=a;cand.append(w)
        mass=v[allowed].sum()
        for nbr in list(ns)+[-1]:
            ref=out[nbr,allowed] if nbr>=0 else out[ns][:,allowed].mean(0)
            if ref.sum()<1e-6:continue
            ref=ref/ref.sum()*mass
            for k in [.2,.4,.65]:
                w=v.copy();w[allowed]=v[allowed]*(1-k)+ref*k;cand.append(w)
        cs=np.asarray(cand)
        cs=cs[(np.abs(cs-W[i]).sum(1)<=2*cap+1e-6)&((cs>1e-7).sum(1)<=4)&(cs.min(1)>=-1e-8)]
        if not len(cs):return False
        V=(cs@mat)[...,None,None]*D[i][None]
        ed=p[i]-p[ns]
        rat=np.linalg.norm((V[:,None]-A[ns][None])+ed[None,:,None,None],axis=-1)/ll[None,:,None,None]
        orig=np.linalg.norm((baseline[i]-baseline[ns])+ed[:,None,None],axis=-1)/ll[:,None,None]
        # Penalise newly severe edges across every tested pose. Do not trade a
        # seam from one joint into another; preserve source pose authority.
        obj=np.sum(np.maximum(rat-1.35,0)**2,axis=(1,2,3))
        obj+=25*np.sum(np.maximum(rat-1.54,0)**2,axis=(1,2,3))
        obj+=80*np.sum((rat>1.60)&(orig[None]<=1.60),axis=(1,2,3))
        obj+=1.5*np.sum((cs-W[i])**2,axis=1)
        if goal is not None:obj+=.30*(mass-cs[:,goal])**2
        # Distal tip shares should not significantly change except body spill.
        best=np.argmin(obj);old=np.argmin(np.linalg.norm(cs-v,axis=1))
        if obj[best]+1e-8<obj[old] and np.linalg.norm(cs[best]-v)>1e-7:
            out[i]=cs[best];A[i]=V[best];return True
        return False
    rng=np.random.default_rng(125)
    for it in range(14):
        n=sum(improve(i,it>=3) for i in rng.permutation(ids))
        print('pass',it,n,flush=True)
        if not n:break
    changed=(np.max(abs(out-W),axis=1)>1e-6)[inv]
    oldJ=J.copy();oldV=V.copy();ids4=np.argsort(-out[inv],axis=1,kind='stable')[:,:4];val4=np.take_along_axis(out[inv],ids4,axis=1);val4/=val4.sum(1,keepdims=True)
    J[changed]=ids4[changed];V[changed]=val4[changed]
    assert np.array_equal(J[~changed],oldJ[~changed]) and np.array_equal(V[~changed],oldV[~changed])
    # Every original jaw/scarf weight is preserved in actual bone influence;
    # row order may change when another member of that transition is repaired.
    for n in ["Jaw","ScarfTail","ScarfTip"]:
        assert np.max(np.abs(out[:,ix[n]]-W[:,ix[n]]))<1e-8
    # Assert binary modifications are confined to the original skin streams.
    base=28+struct.unpack_from("<I",raw,12)[0]
    attr=d['meshes'][0]['primitives'][0]['attributes']
    allowed=np.zeros(len(raw),dtype=bool)
    for key in ('JOINTS_0','WEIGHTS_0'):
        a=d['accessors'][attr[key]];v=d['bufferViews'][a['bufferView']]
        start=base+v.get('byteOffset',0)+a.get('byteOffset',0)
        allowed[start:start+a['count']*4*(2 if key=='JOINTS_0' else 4)]=True
    diff=np.frombuffer(source,dtype='u1')!=np.frombuffer(raw,dtype='u1')
    assert not np.any(diff & ~allowed)
    print('only original skin bytes changed',int(diff.sum()))
    Path(dest).write_bytes(raw)
    after=stress(model(dest))
    print('ROWS',changed.sum(),'HIGH',int((before>1.6).sum()),int((after>1.6).sum()))
    print([(n,int((a>1.6).sum()),int((b>1.6).sum()),round(a.max(),3),round(b.max(),3)) for n,a,b in zip(names,before,after)])
    assert np.all((after>1.6).sum(1)<=(before>1.6).sum(1))
    assert np.all(after.max(1)<=before.max(1)+.015)
if __name__=='__main__':refine(*sys.argv[1:])

"""Repaint the two shoulder-to-torso transitions on the authored Larry GLB.

Usage: python tools/rig/repaint_larry_shoulders.py source.glb repaired.glb .048 1.0
Requires NumPy and SciPy. Only the body primitive's joint indices and weights
are changed. The source asset already includes the proximal calf repair.
"""
import json,struct,sys
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree

def mesh(path):
    raw=Path(path).read_bytes()
    n=struct.unpack_from('<I',raw,12)[0]
    data=json.loads(raw[20:20+n])
    head,buf=raw[:28+n],bytearray(raw[28+n:])
    names=[data['nodes'][n]['name'] for n in data['skins'][0]['joints']]
    def get(idx):
        a=data['accessors'][idx]; view=data['bufferViews'][a['bufferView']]
        dt=np.dtype({5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']])
        k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        return np.ndarray((a['count'],k),dtype=dt,buffer=buf,
            offset=view.get('byteOffset',0)+a.get('byteOffset',0),
            strides=(view.get('byteStride',k*dt.itemsize),dt.itemsize))
    return data,names,head,buf,get

def smoothstep(a,b,t):
    z=np.clip((t-a)/(b-a),0,1)
    return z*z*(3-2*z)

def repaint(source,out,sigma=.061,mix=.96):
    g,names,head,buf,read=mesh(source)
    cloth=g['meshes'][0]['primitives'][0]['attributes']
    xyz,j,w=[read(cloth[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0')]
    # Coincident UV seam positions receive the same smoothing neighborhood.
    unique, rev, count=np.unique(np.round(xyz,5),axis=0,return_inverse=True,return_counts=True)
    tree=cKDTree(unique)
    for sign, side in [(1.,'FL'),(-1.,'FR')]:
        upper,lower,hoof=(names.index(side+k) for k in ('_upper','_lower','_hoof'))
        own=(j==upper)|(j==lower)|(j==hoof)
        influence=(w*own).sum(1)
        vals=np.bincount(rev,weights=influence,minlength=len(unique))/count
        x,y,z=xyz.T
        # Shoulder/armpit blend only. Firm chest, neck and kneecap outside the
        # graded boundary, all hooves and original leg channels stay unchanged.
        locality=smoothstep(-.037,.039,x*sign)*smoothstep(-.622,-.530,y)*(1-smoothstep(-.330,-.220,y))
        locality*=smoothstep(.047,.135,z)*(1-smoothstep(.475,.591,z))
        # Leave vertices already attached to separate head, eyes, scarf, or feet untouched.
        bulk=set(names.index(s) for s in ['root','hips','chest','neck','spine'] if s in names)
        area=np.flatnonzero(locality>1e-4)
        dist,idx=tree.query(unique[np.unique(rev[area])],k=110,distance_upper_bound=sigma*3)
        weights=np.exp(-.5*(dist/sigma)**2)*np.isfinite(dist)
        samples=vals[np.minimum(idx,len(vals)-1)]
        averaged=(weights*samples).sum(1)/weights.sum(1)
        avg=np.zeros(len(unique));avg[np.unique(rev[area])]=averaged
        fixes=0
        for i in area:
            state={int(k):float(v) for k,v in zip(j[i],w[i]) if v>1e-6}
            if not all(k in bulk or k in (upper,lower,hoof) for k in state): continue
            under=state.get(lower,0.)+state.get(hoof,0.)
            target=max(under,influence[i]+float(locality[i])*mix*(avg[rev[i]]-influence[i]))
            if abs(target-influence[i])<.00015: continue
            state[upper]=max(0,target-under)
            old_passive=sum(v for k,v in state.items() if k in bulk)
            if old_passive>1e-6:
                for k in state.keys()&bulk: state[k]*=(1-target)/old_passive
            elif target<.9999:
                state[names.index('chest')]=1-target
            keeps=sorted(((k,v) for k,v in state.items() if v>=.00005),key=lambda t:-t[1])[:4]
            j[i]=[k for k,v in keeps]+[0]*(4-len(keeps))
            w[i]=[v/sum(w for _,w in keeps) for k,v in keeps]+[0]*(4-len(keeps))
            fixes+=1
        print(side,fixes,'shoulder weight rows')
    Path(out).write_bytes(head+buf)

if __name__=='__main__':
    repaint(*sys.argv[1:3],*(float(x) for x in sys.argv[3:]))

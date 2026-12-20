"""Repair Cheeks's mispainted coat, face and shin without moving art or bones.

Run: python repaint_cheeks_neutral.py ORIGINAL.glb REPAIRED.glb
Dependencies: NumPy, SciPy. Input is the feet-cleaned original candidate.
"""
from __future__ import annotations
import argparse
import hashlib
import numpy as np, json, struct
from scipy.spatial.transform import Rotation
from pathlib import Path
parser=argparse.ArgumentParser()
parser.add_argument("source",type=Path)
parser.add_argument("out",type=Path)
args=parser.parse_args()
b=args.source.read_bytes(); ln=struct.unpack_from('<I',b,12)[0]; j=json.loads(b[20:20+ln]); buf=bytearray(b[28+ln:])
def acc(i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]; dt=np.dtype(dt)
 return np.ndarray((a['count'],k),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize))
v=acc(0);js=acc(3);w=acc(4); t=acc(5).reshape(-1,3)
ids=j['skins'][0]['joints']; ns=j['nodes']; names=[ns[q]['name'] for q in ids]
mat=np.linalg.inv(acc(6).reshape(-1,4,4).transpose(0,2,1))
piv={n:mat[k,:3,3] for k,n in enumerate(names)}
ed=np.unique(np.sort(np.concatenate((t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]),axis=0),axis=1),axis=0)
vl=np.linalg.norm(v[ed[:,0]]-v[ed[:,1]],axis=1)
def chain(i):
 c=[i]
 for k in ns[i].get('children',[]): c+=chain(k)
 return c
def weight(n,js=js,w=w):
 keys=[ids.index(q) for q in chain(ids[names.index(n)])]
 return (w*np.isin(js,keys)).sum(1)
def stretch(n, axis, angle, js=js,w=w):
 r=Rotation.from_rotvec(np.array(axis)*np.radians(angle))
 k=weight(n,js,w)
 p=piv[n]
 d=v+(r.apply(v-p)+p-v)*k[:,None]
 return np.linalg.norm(d[ed[:,0]]-d[ed[:,1]],axis=1)/np.maximum(.0001,vl)
assert hashlib.sha1(b"blob %d\0"%len(b)+b).hexdigest()=="b72730eef66e0bdd4bed41ecc860c9be77ccc486"
def smooth(a,b,x):
 q=np.clip((x-a)/(b-a),0,1)
 return q*q*(3-2*q)
def add(k,n,m,into):
    source=names.index(n); dst=names.index(into)
    take=k[source]*m
    k[source]-=take
    k[dst]+=take
origj=js.copy(); origw=w.copy()
edit=0; head_hits=0; low_hits=0; arm_hits=0
for i,(x,y,z) in enumerate(v):
    # Lower leg only extends to its hock; upper coat wisps should move
    # with the thigh and torso, not with a tiny, distant shin swing.
    leg_trim=smooth(.178,.258,y)
    # Feather from the sternum into the shoulders. Side wings/horns
    # remain on their original axes; a shin or horn never drives face.
    side=abs(x)
    # These patches follow the two false feather attachments found in
    # the source. They are not a mirrored sleeve, wing, or prop cut.
    flank_d=np.linalg.norm([(x+.334)/.112,(y-.193)/.110,(z+.109)/.135])
    bib_d=np.linalg.norm([(x+.126)/.110,(y-.377)/.143,(z-.218)/.115])
    arm_trim=max((1-smooth(.43,1.0,flank_d))*(1-smooth(.193,.240,y)),1-smooth(.37,1.0,bib_d))
    ear_cap=smooth(.715,.790,y)*(1-smooth(.16,.230,side))*(1-smooth(.18,.29,z))
    glasses_face=smooth(.648,.704,y)*(1-smooth(.095,.176,side))*smooth(.47,.65,sum(float(ww) for q,ww in zip(js[i],w[i]) if names[q]=="head"))
    facial_trim=max(ear_cap,glasses_face)
    if max(leg_trim,arm_trim,facial_trim)<=.0001:continue
    old=np.bincount(js[i],weights=w[i],minlength=len(names))
    k=old.copy()
    if leg_trim:
        for s in ("L","R"):
            add(k,f"shin.{s}",leg_trim,f"thigh.{s}")
            # An unrelated high toe channel is as misplaced as a shin.
            add(k,f"foot.{s}",leg_trim,f"thigh.{s}")
    if arm_trim or facial_trim:
        for s in ("L","R"):
            for part in ("upperarm", "forearm"):
                add(k,f"{part}.{s}",facial_trim,"head")
                to="chest" if y>.326 else "spine"
                add(k,f"{part}.{s}",arm_trim,to)
            # Upper forearm weights, well inward from the hand/elbow, belong
            # to the shoulder as it passes the chest. Keep the real props.
            fore_trim=(1-smooth(.159,.241,side))*(1-smooth(.463,.525,y))
            add(k,f"forearm.{s}",fore_trim,f"upperarm.{s}")
    if np.abs(k-old).sum()<.00001:continue
    top=np.argsort(-k,kind="stable")[:4]
    js[i]=top; w[i]=k[top]/k[top].sum()
    edit+=1
    if facial_trim>.05:head_hits+=1
    if leg_trim>.05:low_hits+=1
    if arm_trim>.05:arm_hits+=1
assert np.allclose(w.sum(1),1,atol=1e-6)
for n in ["upperarm.L","forearm.L","upperarm.R","shin.L","shin.R","head"]:
    ax=[0,0,-1] if n.startswith("upperarm") else [1,0,0]
    old=stretch(n,ax,25,origj,origw); new=stretch(n,ax,25)
    hot=lambda x: np.count_nonzero((x>1.60)&(vl>=.008))
    peak=lambda x: np.max(x[vl>=.008])
    print(n,hot(old),hot(new),round(peak(old),3),round(peak(new),3))
print("Painted",edit,"vertices; affected face/cap",head_hits,"coat",arm_hits,"above-hock",low_hits)
parts=b[0:28+ln]+buf
args.out.write_bytes(parts)

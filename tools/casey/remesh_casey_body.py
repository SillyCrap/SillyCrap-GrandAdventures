"""Conservative topology/skin repair of Casey's existing body shell.

Protect hard tack/material islands and all head, hair, hat and bottle
geometry. Split over-long faces around the major articulation bands;
preserve and separately interpolate UV seams. Does not weld the atlas.
"""
from collections import defaultdict
from pathlib import Path
import struct,json,sys
import numpy as np
raw=Path(sys.argv[1]).read_bytes()
n,=struct.unpack_from('<I',raw,12)
g=json.loads(raw[20:20+n]); binary=bytearray(raw[28+n:])
A,V=g['accessors'],g['bufferViews']
types={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}
dims={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
prim=g['meshes'][0]['primitives'][0]
names=[g['nodes'][i]['name'] for i in g['skins'][0]['joints']]

def rd(i):
    a=A[i];v=V[a['bufferView']]
    typ=np.dtype(types[a['componentType']]);k=dims[a['type']]
    return np.ndarray((a['count'],k),dtype=typ,buffer=binary,offset=v.get('byteOffset',0)+a.get('byteOffset',0),
      strides=(v.get('byteStride',k*typ.itemsize),typ.itemsize)).copy()

def write(arr,tag,typ,target):
    arr=np.asarray(arr,dtype=types[typ]).reshape((-1,dims[tag]))
    binary.extend(bytes(-len(binary)%4))
    blob=arr.tobytes()
    V.append({'buffer':0,'byteOffset':len(binary),'byteLength':len(blob),'target':target})
    binary.extend(blob)
    item={'bufferView':len(V)-1,'componentType':typ,'type':tag,'count':len(arr)}
    if tag=='VEC3': item.update(min=arr.min(0).tolist(),max=arr.max(0).tolist())
    A.append(item)
    return len(A)-1

def unit(x):return x/max(np.linalg.norm(x),1e-9)
D={k:rd(i) for k,i in prim['attributes'].items()}
p,j,w,nrm=D['POSITION'],D['JOINTS_0'],D['WEIGHTS_0'],D['NORMAL']
tris=rd(prim['indices']).reshape((-1,3))
roots=('frontupper','frontlower','foreelbow','forescapula','forefetlock','forepastern','forecoffin',
       'backupper','backlower','hindstifle','hindhock','hindfetlock','hindpastern','hindcoffin',
       'hips','chest','casey_lumbar','casey_withers')
body_ids=[i for i,x in enumerate(names) if x.split('.')[0] in roots]
limb_ids=[i for i,x in enumerate(names) if x.split('.')[0] in roots[:-4]]
leg=(w*np.isin(j,limb_ids)).sum(1)>.52
body=(w*np.isin(j,body_ids)).sum(1)>.90
safe=body & (p[:,1]<.58) & (p[:,2]<.295) & (p[:,2]>-.48)
safeleaf=safe & leg
canonical=np.round(p,6)
groups=defaultdict(list)
for i,q in enumerate(canonical): groups[tuple(q)].append(i)
weights=[{int(k):float(v) for k,v in zip(ids,r) if v>1e-8} for ids,r in zip(j,w)]
touched=set()

def pack(vals):
    top=sorted(vals.items(),key=lambda t:-t[1])[:4]
    total=sum(v for _,v in top)
    return np.array([k for k,v in top]+[0]*(4-len(top))), np.array([v/total for k,v in top]+[0.]*(4-len(top)))

# The underarm needs a broad weight transition rather than a sharp
# chest-to-humerus switch. Keep straps/groom out of this deformation web.
def smooth(a,b,value):
    t=np.clip((value-a)/(b-a),0,1)
    return t*t*(3-2*t)

web=0
for i,(x,y,z) in enumerate(p):
    if not safe[i] or abs(x)<.037 or abs(x)>.161 or y<.30 or y>.44 or z<-.025 or z>.114:
        continue
    chest=names.index('chest')
    arm=names.index('frontupper.'+('R' if x>0 else 'L'))
    elbow=names.index('foreelbow.'+('R' if x>0 else 'L'))
    donor=weights[i].get(chest,0)+weights[i].get(arm,0)+weights[i].get(elbow,0)
    if donor<.58:continue
    gate=(smooth(.037,.063,abs(x))*(1-smooth(.126,.161,abs(x)))
          *smooth(.30,.341,y)*(1-smooth(.398,.441,y))
          *smooth(-.025,.005,z)*(1-smooth(.079,.114,z)))
    if gate<.05:continue
    amount=gate
    # Core uses a continuous three-joint field rather than preserving
    # varying elbow or stray hindleg weights on adjacent chest vertices.
    arm_weight=float(np.clip(.47+(.36-y)*1.7+(z-.027)*.55,.28,.63))
    elbow_weight=float(np.clip(.18+(.36-y)*1.2,.08,.26))
    desired={arm:arm_weight,elbow:elbow_weight,chest:1-arm_weight-elbow_weight}
    item={b:weights[i].get(b,0)*(1-amount)+desired.get(b,0)*amount
          for b in (weights[i].keys()|desired.keys())}
    ji,wi=pack(item)
    j[i]=ji;w[i]=wi;weights[i]={int(k):float(v) for k,v in zip(ji,wi) if v>1e-8}
    web+=1

neck_ids=[names.index(x) for x in ['chest','neck','head','casey_withers','casey_upper_neck']]
smooth_neck=(((w*np.isin(j,neck_ids)).sum(1)>.96)
             &(p[:,1]>.47)&(p[:,1]<.77)&(p[:,2]>.045)&(p[:,2]<.350))
seam_safe=safe|smooth_neck

# Group actual surface copies at UV seams rather than welding topology.
# Weight discontinuities are removed only for same-shell copies with
# compatible normals and the same dominant donor side.
for member in groups.values():
    active=[i for i in member if seam_safe[i]]
    while len(active)>1:
        a=active.pop()
        donor=max(weights[a],key=weights[a].get)
        family=names[donor].rsplit('.',1)[-1] if '.' in names[donor] else ''
        same=[]
        for b in active:
            d=max(weights[b],key=weights[b].get);other=names[d].rsplit('.',1)[-1] if '.' in names[d] else ''
            overlap=sum(min(v,weights[b].get(k,0.)) for k,v in weights[a].items())
            neck_match=smooth_neck[a] and smooth_neck[b] and np.dot(nrm[a],nrm[b])>.92
            if neck_match or ((family==other or not family or not other) and np.dot(nrm[a],nrm[b])>.67 and overlap>.48):
                same.append(b)
        if not same:continue
        common=defaultdict(float)
        for k in [a]+same:
            for q,v in weights[k].items():common[q]+=v
        ji,wi=pack(common)
        for k in [a]+same:
            if sum(abs(weights[k].get(int(b),0.)-float(v)) for b,v in zip(ji,wi))>.012:
                touched.add(k)
            j[k]=ji;w[k]=wi
        active=[b for b in active if b not in same]

# The calf graft has its own horn/coat material. Keep both copies of
# the shared collar motion-identical after reweighting the torso web.
# Otherwise UV/material duplicates open when the armpit flexes.
rim_pairs=0
if len(g['meshes'][0]['primitives'])>4:
    graft=g['meshes'][0]['primitives'][-1]
    pos=rd(graft['attributes']['POSITION'])
    gj=rd(graft['attributes']['JOINTS_0'])
    gw=rd(graft['attributes']['WEIGHTS_0'])
    top=float(pos[:,1].max())
    rim_inds=np.flatnonzero(abs(pos[:,1]-top)<.00001)
    collar_inds=np.flatnonzero(abs(p[:,1]-top)<.00001)
    changes=[]
    for i in rim_inds:
        d=np.linalg.norm(p[collar_inds]-pos[i],axis=1)
        near=collar_inds[d<.000019]
        if not len(near):continue
        n=defaultdict(float)
        for b in near:
            for bone,v in zip(j[b],w[b]):n[int(bone)]+=float(v)
        outj,outw=pack(n)
        for b in near:
            j[b]=outj;w[b]=outw
        gj[i]=outj;gw[i]=outw
        changes.append(int(i))
        rim_pairs+=len(near)
    assert len(changes)==len(rim_inds), "unmatched collar sample"
    # Ease the adjoining ring toward the newly reconciled weights.
    for i in changes:
        lower=i+len(rim_inds)
        n=defaultdict(float)
        for pair,ratio in ((i,.35),(lower,.65)):
            for bone,v in zip(gj[pair],gw[pair]):n[int(bone)]+=float(v)*ratio
        gj[lower],gw[lower]=pack(n)
    graft['attributes']['JOINTS_0']=write(gj,'VEC4',5123,34962)
    graft['attributes']['WEIGHTS_0']=write(gw,'VEC4',5126,34962)

# Establish welded edge identity for splitting, independently of UV indices.
# Existing positions are not moved just to improve a topology statistic.
def pkey(i):return tuple(canonical[i])
def ekey(a,b):return tuple(sorted((pkey(a),pkey(b))))
def focus(point):
    x,y,z=point
    if abs(x)>.025 and any(abs(y-mark)<radius for mark,radius in [(.102,.032),(.186,.038),(.239,.034),(.347,.045),(.433,.045)]):
        return True
    return .44<y<.57 and -.37<z<.24 and .07<abs(x)<.215

edges=set()
for tri in tris:
    for ia,ib in ((0,1),(1,2),(2,0)):
        a,b=map(int,(tri[ia],tri[ib]))
        if "--refine" in sys.argv[3:] and safe[a] and safe[b] and focus((p[a]+p[b])*.5) and np.linalg.norm(p[a]-p[b])>.042:
            edges.add(ekey(a,b))

vert={k:list(a) for k,a in D.items()}
mid={}
def split(a,b):
    key=tuple(sorted((a,b)))
    if key in mid:return mid[key]
    idx=len(vert['POSITION']);mid[key]=idx
    blend=defaultdict(float)
    for source in (a,b):
        for k,v in zip(j[source],w[source]):blend[int(k)]+=.50*float(v)
    ji,wi=pack(blend)
    for k,values in D.items():
        x=(values[a]+values[b])*.5
        if k=='JOINTS_0':x=ji
        if k=='WEIGHTS_0':x=wi
        if k=='NORMAL':x=unit(x)
        if k=='TANGENT':x=np.r_[unit(x[:3]),1.0 if x[-1]>=0 else -1.0]
        vert[k].append(x)
    return idx

# Split the flagged edges without T-junctions. Subdivide exact contour
# positions and UVs; the existing materials and bind shell remain stable.
out=[]; replaced=0; degenerate=0
for a,b,c in tris.tolist():
    notes=[(a,b),(b,c),(c,a)]
    picks=[ekey(*pair) in edges for pair in notes]
    if not any(picks):
        out.append((a,b,c));continue
    triangle=[a,b,c]
    pos=p[triangle]
    if np.linalg.norm(np.cross(pos[1]-pos[0],pos[2]-pos[0]))<1e-10:
        degenerate+=1;continue
    replaced+=1
    count=sum(picks)
    if count==1:
        q=picks.index(True);a,b,c=triangle[q:]+triangle[:q];ab=split(a,b)
        out.extend([(a,ab,c),(ab,b,c)])
    elif count==2:
        q=(picks.index(False)+1)%3;a,b,c=triangle[q:]+triangle[:q]
        ab,bc=split(a,b),split(b,c)
        out.extend([(a,ab,c),(ab,bc,c),(ab,b,bc)])
    else:
        ab,bc,ca=split(a,b),split(b,c),split(c,a)
        out.extend([(a,ab,ca),(ab,b,bc),(ab,bc,ca),(ca,bc,c)])

for k,values in vert.items():
    old=A[prim['attributes'][k]]
    prim['attributes'][k]=write(values,old['type'],old['componentType'],34962)
prim['indices']=write(out,'SCALAR',5125,34963)
g['buffers'][0]['byteLength']=len(binary)
blob=json.dumps(g,separators=(',',':')).encode()
blob+=b' '*(-len(blob)%4)
Path(sys.argv[2]).write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(blob)+len(binary),len(blob),b'JSON')+blob+
    struct.pack('<I4s',len(binary),b'BIN\0')+binary)
print("synced collar pairs",rim_pairs,"armpit transition weights",web,"seam weights resynchronized",len(touched),"shared geometric edges refined",len(edges),
      "redelimited triangles",replaced,"faces",len(tris),'->',len(out),"zero-area skipped",degenerate)

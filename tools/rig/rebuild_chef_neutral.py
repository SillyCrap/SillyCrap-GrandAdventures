"""Chef's isolated neutral proof, from the exact original scan. Never rewrites stock."""
from pathlib import Path
from collections import Counter,defaultdict
import argparse, io
import json,struct,copy,hashlib
import numpy as np
from scipy.spatial.transform import Rotation
from scipy.spatial import cKDTree
from PIL import Image
def glb(p):
    b=p.read_bytes()
    n=struct.unpack_from('<I',b,12)[0]
    return json.loads(b[20:20+n]),b[28+n:]
def acc(j,b,i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']]
    d={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
    s={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    return np.frombuffer(b,dtype=d,count=a['count']*s,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,s)
def img(j,b,i=0):
    d=j['bufferViews'][j['images'][i]['bufferView']]; x=d.get('byteOffset',0)
    return np.asarray(Image.open(io.BytesIO(b[x:x+d['byteLength']])).convert("RGB"))


parse=argparse.ArgumentParser(description=__doc__)
parse.add_argument("original", type=Path)
parse.add_argument("output", type=Path)
args=parse.parse_args()
src=args.original
if args.output.resolve()==src.resolve():
    parse.error("output must not overwrite the NPC or playable source scan")
if "assets" in args.output.resolve().parts:
    parse.error("write the inspection rig outside the game assets until the clips are retargeted")
raw=src.read_bytes()
assert hashlib.sha1(f'blob {len(raw)}\0'.encode()+raw).hexdigest()=='e77ae081fc57f035831294a1b42d96cc76f54ba1'
j,b=glb(src)
pos,nor,uv,ji,jw,ix=[acc(j,b,i).copy() for i in range(6)]
ix=ix.reshape(-1,3); tex=img(j,b)
original_nodes=copy.deepcopy(j['nodes'])
j['animations']=[]
# Re-use the free arm only; the raised paw never becomes a donor.
rail=np.array([[-.088,.481,.124],[-.070,.399,.187],[.004,.353,.252],[.038,.316,.288]])
rad=[.074,.066,.064,.058]
segments=np.diff(rail,axis=0)
lens=np.linalg.norm(segments,axis=1)
cum=np.r_[0.,np.cumsum(lens)]
def nearest(points):
    p=points[:,None,:]-rail[None,:-1,:]
    k=np.clip((p*segments[None,:,:]).sum(axis=2)/(lens*lens),0,1)
    v=p-k[:,:,None]*segments[None,:,:]
    r=np.asarray(rad[:-1])[None,:]+k*np.diff(rad)
    d=(v*v).sum(2)/(r*r)
    seg=d.argmin(1); q=np.arange(len(points))
    return seg,k[q,seg],v[q,seg],d[q,seg]
ctr=pos[ix].mean(axis=1)
_,_,_,dist=nearest(ctr)
left=(dist<1.10)&(ctr[:,1]<.545)&(ctr[:,1]>.272)&(ctr[:,0]<.109)&(ctr[:,2]>.036)
right_y=[.395,.413,.429,.45,.48,.51,.54,.56,.58,.61,.65,.70,.725,.736,.75]
right_x=[.5,.30,.255,.227,.218,.232,.237,.255,.270,.268,.272,.268,.266,.294,.5]
x,y,z=ctr.T
sill=np.interp(y,right_y,right_x,left=.6,right=.6)
right=(x-sill-np.maximum(0,z-.242)*.9-np.maximum(0,-z-.038)*.33)>0
# The tiny detached 4-face whisker island is not the offending paw.
right &= ~((ctr[:,1]<.553)&(ctr[:,2]>.26))
# Clip the last light paw fringe outside the eye line, without touching the eye.
sample=(uv[ix].mean(1)*np.array([tex.shape[1]-1,tex.shape[0]-1])).astype(int)
sample=np.clip(sample,[0,0],[tex.shape[1]-1,tex.shape[0]-1])
pixels=tex[sample[:,1],sample[:,0]].astype(float)
pale=(pixels.min(1)>126)&((pixels.max(1)-pixels.min(1))<49)
right |= pale&(ctr[:,0]>.252)&(ctr[:,1]>.628)&(ctr[:,1]<.746)&(ctr[:,2]>.172)
weld,inv=np.unique(pos.round(5),axis=0,return_inverse=True)
tri_w=inv[ix]
def components(mask):
    nodes=defaultdict(list)
    for f in np.flatnonzero(mask):
        for v in tri_w[f]:nodes[v].append(f)
    seen=set(); groups=[]
    for f in np.flatnonzero(mask):
        if f in seen:continue
        found=[f];seen.add(f)
        for k in found:
            for v in tri_w[k]:
                for f2 in nodes[v]:
                    if f2 not in seen:
                        seen.add(f2);found.append(f2)
        groups.append(np.array(found))
    return sorted(groups,key=len,reverse=True)
L=np.zeros(len(ix),bool); L[components(left)[0]]=True
R=np.zeros(len(ix),bool); R[components(right)[0]]=True
keep=~(R|L)
# This scan has one welded component before surgery. Discard only the
# islands made by taking the arm away (56 leftover garment/paw triangles).
islands=components(keep)
for island in islands[1:]:
    keep[island]=False
face_donors=np.flatnonzero((pos[:,0]<.055)&(pos[:,1]>.54)&(pos[:,1]<.79))
cheek_tree=cKDTree(pos[face_donors])
print('donor left faces', L.sum(), 'raised right faces removed',R.sum(), 'remaining',keep.sum())
source_tr={}
old_parent={c:i for i,d in enumerate(original_nodes) for c in d.get('children',[])}
for i,d in enumerate(original_nodes):
    mat=np.eye(4);mat[:3,:3]=Rotation.from_quat(d.get('rotation',[0,0,0,1])).as_matrix()@np.diag(d.get('scale',[1,1,1]));mat[:3,3]=d.get('translation',[0,0,0]);source_tr[i]=mat
def world(i):
    return world(old_parent[i])@source_tr[i] if i in old_parent else source_tr[i]
rig_joints=list(j['skins'][0]['joints'])
orig_bind={j['nodes'][n]['name']:i for i,n in enumerate(rig_joints)}
node_by_name={n['name']:i for i,n in enumerate(j['nodes'])}
changes={}
sides={}
paw_roll=Rotation.from_rotvec([1.00,0,0]).as_matrix()
fur_origins=[np.array([.218,0,-.024]),np.array([.249,0,-.026])]
def paw_space(p,sign,shoulder):
    return (p@paw_roll.T)*[sign,1,1]+shoulder+[0,-.009,.026]

for side,sign in [('L',-1),('R',1)]:
    shoulder=np.array([.064+sign*.151,.493,.090])
    elbow=shoulder+np.array([sign*.124,-.005,.008])
    wrist=shoulder+np.array([sign*.223,-.009,.026])
    sides[side]=(sign,shoulder,elbow,wrist)
    upper=node_by_name['upperarm.'+side]; fore=node_by_name['forearm.'+side]; wristidx=len(j['nodes'])
    j['nodes'].append({'name':'chef_wrist.'+side})
    j['nodes'][fore].setdefault('children',[]).append(wristidx)
    rig_joints.append(wristidx)
    for node,coord,basis in [(upper,shoulder,world(upper)[:3,:3]),(fore,elbow,world(fore)[:3,:3]),(wristidx,wrist,world(fore)[:3,:3])]:
        g=np.eye(4);g[:3,:3]=basis;g[:3,3]=coord;changes[node]=g
    for fi,local_root in enumerate(fur_origins):
        node=len(j['nodes'])
        j['nodes'].append({'name':f'chef_fur{fi}.{side}'})
        j['nodes'][wristidx].setdefault('children',[]).append(node)
        rig_joints.append(node)
        g=changes[wristidx].copy()
        g[:3,3]=paw_space(local_root,sign,shoulder)
        changes[node]=g
new_parent={c:i for i,d in enumerate(j['nodes']) for c in d.get('children',[])}
for n,g in changes.items():
    par=new_parent[n]
    local=np.linalg.inv(changes[par] if par in changes else world(par))@g
    node=j['nodes'][n]
    for k in ['translation','rotation','scale','matrix']:node.pop(k,None)
    node['translation']=local[:3,3].tolist()
    node['rotation']=Rotation.from_matrix(local[:3,:3]).as_quat().tolist()
ibms=np.asarray([np.linalg.inv(changes[n] if n in changes else world(n)).T for n in rig_joints],dtype=np.float32)
j['skins'][0]['joints']=rig_joints
newbind={j['nodes'][n]['name']:i for i,n in enumerate(rig_joints)}
# Keep the skull and torso on the skeleton when the new arms move.
arm_ids=[orig_bind[k+t] for t in ['.L','.R'] for k in ['upperarm','forearm']]
head,chest=newbind['head'],newbind['chest']
for i,v in enumerate(pos):
    for z in range(jw.shape[1]):
        if ji[i,z] in arm_ids:
            ji[i,z]=head if v[1]>.57 else chest
def paint(uv):
    ix=np.minimum((np.abs(uv)%1.0*np.array([tex.shape[1]-1,tex.shape[0]-1])).astype(int),[tex.shape[1]-1,tex.shape[0]-1])
    col=tex[ix[:,1],ix[:,0],:3].astype(float)/255
    return np.where(col<=.04045,col/12.92,((col+.055)/1.055)**2.4)
def fur_palette():
    fore=paint(uv[(pos[:,1]<.16)&(pos[:,2]>.14)])
    feet=fore[(fore[:,0]>.37)&(fore[:,1]/np.maximum(.001,fore[:,0])>.63)]
    body=paint(uv[(pos[:,0]<-.062)&(pos[:,1]>.145)&(pos[:,1]<.29)&(pos[:,2]>.06)])
    body=body[(body[:,2]<body[:,1]*.91)&(body[:,1]>body[:,0]*.56)]
    assert len(feet)>20 and len(body)>20
    neutral=body.mean(1)
    swatches=(np.median(feet,axis=0),np.median(body[neutral>=np.quantile(neutral,.62)],axis=0),
              np.median(body[neutral<=np.quantile(neutral,.29)],axis=0))
    return swatches

def loops(selected, excluded):
    edges=defaultdict(list)
    for i,tri in enumerate(tri_w):
        for k in range(3):
            a,c=tri[k],tri[(k+1)%3]
            if a!=c:edges[tuple(sorted((a,c)))].append((i,k))
    strands=defaultdict(list)
    for q in edges.values():
        yes=[(i,k) for i,k in q if selected[i]];no=[(i,k) for i,k in q if excluded[i]]
        if yes and no:
            i,k=yes[0]
            s,e=ix[i,(k+1)%3],ix[i,k]
            strands[inv[s]].append((inv[e],int(s),int(e)))
    result=[]
    while any(strands.values()):
        a=next(k for k,v in strands.items() if v);here=a;path=[]
        for i in range(2000):
            if not strands[here]:break
            here,u,v=strands[here].pop()
            path.append(u)
            if here==a:
                if len(path)>2:result.append(np.asarray(path))
                break
    return result
def arm_weights(x,side):
    s=lambda t: np.clip(t,0,1)**2*(3-2*np.clip(t,0,1))
    blend=s((x-.095)/.067)
    paw=s((x-.187)/.060)
    js=np.tile([newbind['upperarm.'+side],newbind['forearm.'+side],newbind['chef_wrist.'+side],0],(len(x),1))
    ws=np.stack([1-blend,blend*(1-paw),blend*paw,np.zeros(len(x))],axis=1)
    return js,ws
def paw_mesh():
    """Build one closed paw, then mirror it. Local X follows the forearm.
    Local Z faces the pads, rotated downward in the assembled neutral pose.
    """
    toes=np.array([-.034,-.012,.012,.034])
    lengths=np.array([.285,.301,.303,.288])
    def field(q):
        def e(center, r):
            r=np.asarray(r)
            return (np.linalg.norm((q-center)/r,axis=-1)-1)*r.min()
        def joint(a,b,k):
            return np.minimum(a,b)-np.maximum(k-np.abs(a-b),0)**2/(4*k)
        d=e([.180,0,0],[.057,.032,.030])
        d=joint(d,e([.241,0,0],[.047,.045,.032]),.020)
        for y,x in zip(toes,lengths):
            d=joint(d,e([x,y,.004],[.029,.014,.021]),.007)
        return d
    step=.0048
    axes=[np.arange(a,b,step) for a,b in ((.11137,.342),(-.06023,.062),(-.04761,.047))]
    grid=np.stack(np.meshgrid(*axes,indexing='ij'),axis=-1)
    dist=field(grid)
    offsets=np.array([[0,0,0],[1,0,0],[1,1,0],[0,1,0],[0,0,1],[1,0,1],[1,1,1],[0,1,1]])
    tets=[(0,1,2,6),(0,2,3,6),(0,3,7,6),(0,7,4,6),(0,4,5,6),(0,5,1,6)]
    cube=np.stack([dist[i:i+len(axes[0])-1,j:j+len(axes[1])-1,k:k+len(axes[2])-1]
                   for i,j,k in offsets],axis=-1)
    verts=[]; faces=[]; cache={}
    for cell in np.argwhere((cube.min(-1)<0)&(cube.max(-1)>=0)):
        coords=cell+offsets
        points=grid[tuple(coords.T)]
        keys=np.ravel_multi_index(coords.T,dist.shape)
        vals=cube[tuple(cell)]
        for tet in tets:
            ins=[i for i in tet if vals[i]<0]; outs=[i for i in tet if vals[i]>=0]
            if not ins or not outs:continue
            def cross(i,j):
                key=tuple(sorted([keys[i],keys[j]]))
                if key not in cache:
                    cache[key]=len(verts)
                    verts.append(points[i]+(points[j]-points[i])*vals[i]/(vals[i]-vals[j]))
                return cache[key]
            if len(ins)==2:
                a,b,c,d=[cross(i,j) for i in ins for j in outs]
                faces.extend([[a,b,c],[b,d,c]])
            else:
                faces.append([cross(i,j) for i in ins for j in outs])
    p=np.asarray(verts); f=np.asarray(faces)
    ctr=p[f].mean(axis=1)
    eps=np.eye(3)*.0002
    grad=lambda p: np.stack([field(p+d)-field(p-d) for d in eps],axis=-1)
    flip=(np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])*grad(ctr)).sum(1)<0
    f[flip]=f[flip][:,::-1]
    n=grad(p); n/=np.maximum(1e-9,np.linalg.norm(n,axis=1)[:,None])
    # Cream toe tips, tabby wrist, and four digital pads over one central pad.
    x,y,z=p.T
    q=np.clip((x-.231+.004*np.sin(y*159+z*66)+.002*np.sin(y*429-z*261))/.038,0,1)
    q=q*q*(3-2*q)
    cream,base,dark=fur_palette()
    grain=1.03+.060*np.sin(y*413+z*512+x*125)+.046*np.cos(y*537-z*239+x*136)
    stripe=.87*np.exp(-((x-.209+.007*np.sin(y*53+z*88)+.002*np.cos(y*360))/.008)**2)
    tabby=base*(1-stripe[:,None])+dark*stripe[:,None]
    c=(tabby*(1-q[:,None])+cream*q[:,None])*grain[:,None]
    marks=[((x-.243)/.021)**2+(y/(.021+.003*np.cos((x-.243)*101)))**2]
    marks += [((x-(u+.003))/.015)**2+((y-v)/.010)**2 for v,u in zip(toes,lengths)]
    pad=np.clip((1.13-np.min(marks,axis=0))/.25,0,1)*np.clip((n[:,2]-.33)/.36,0,1)
    c=c*(1-pad[:,None])+np.array([.38,.184,.185])*pad[:,None]*grain[:,None]
    edges=Counter(tuple(sorted((u,v))) for tri in f for u,v in zip(tri,np.roll(tri,-1)))
    assert set(edges.values())=={2}, 'paw shell must be closed'
    assert np.min(np.linalg.norm(np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]]),axis=1))>1e-16
    return p,n,c,f

def paw_fur(p,n,color):
    """Closed paw stays intact. Low-cost fur tips bend, roots keep their skin weights."""
    candidates=np.flatnonzero((p[:,0]>.188)&(p[:,0]<.268)&(n[:,2]<-.16))
    rng=np.random.default_rng(5129)
    rng.shuffle(candidates)
    chosen=[]
    for i in candidates:
        if any(np.linalg.norm(p[i]-p[j])<.0049 for j in chosen):continue
        chosen.append(i)
        if len(chosen)==128:break
    out=[]; shades=[]; normals=[]; faces=[]; tip_weights=[]; guides=[]
    for i in chosen:
        r=p[i]
        no=n[i]
        u=np.cross(no,[1.,0.,0.])
        u/=max(.01,np.linalg.norm(u))
        v=np.cross(u,no)
        length=rng.uniform(.0045,.0135)*(1-.35*np.clip((r[0]-.235)/.032,0,1))
        width=rng.uniform(.0012,.0025)
        root=r-no*.001
        mid=r+no*length*.29+v*length*.38
        tip=r+no*length*.46+v*length*.87
        a=len(out)
        # Two crossing, tapered ribbons for an oblique view, not billboard fuzz.
        for across in (u,(u+v)*.707):
            out += [root-across*width,root+across*width,mid-across*width*.57,
                    mid+across*width*.57,tip]
            tint=color[i]*rng.uniform(.91,1.10)
            shades.extend([tint*.90,tint*.90,tint,tint,tint*1.09])
            tip_weights.extend([0.,0.,.34,.34,.81])
            guides.extend([int(r[0]>.234)]*5)
            normals.extend([no]*5)
            faces.extend([[a,a+1,a+2],[a+1,a+3,a+2],[a+2,a+3,a+4]])
            a+=5
    return tuple(map(np.asarray,(out,normals,shades,faces,tip_weights,guides)))

def with_normal(p,f):
    n=np.zeros_like(p)
    face=np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])
    for k in range(3):np.add.at(n,f[:,k],face)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-8)
caps=[]
def cap(boundary, p, side=None):
    if len(p)<3:return
    # Preserve the boundary size. A narrow intermediate ring rounds the recess.
    center=p.mean(0)
    normal=np.cross(p-center,np.roll(p, -1,axis=0)-center).sum(0)
    normal/=max(np.linalg.norm(normal),1e-8)
    center+=normal*.012
    inner=p*.58+center*.42
    q=np.vstack([p,inner,center[None,:]])
    n=len(p); quad=[]
    for i in range(n):
        k=(i+1)%n
        quad.extend([[i,k,n+i],[k,n+k,n+i],[n+i,n+k,2*n]])
    tri=np.asarray(quad)
    c=paint(uv[boundary])
    if c.max()<=0:return
    c=np.vstack([c,c*.78+c.mean(0)*.22,c.mean(0)[None,:]])
    if side is None:
        # The inside of the cut takes colour from the clean mirrored cheek.
        # Leave the exact seam colours from the retained original vertices.
        cheek_sel=(q[:,0]>.205)&(q[:,1]>.537)
        cheek_sel[:len(p)]=False
        sample=q[cheek_sel].copy()
        if len(sample):
            sample[:,0]=.148-sample[:,0]
            distances,donors=cheek_tree.query(sample,k=4)
            wk=1./np.maximum(distances,.006)**2
            wk/=wk.sum(axis=1,keepdims=True)
            colors=paint(uv[face_donors[donors]].reshape(-1,2)).reshape(-1,4,3)
            c[cheek_sel]=.30*c[cheek_sel]+.70*np.einsum('si,sic->sc',wk,colors)
        # The repair is under the new tailored sleeve. Give exposed cap
        # centres the deep coat colour instead of stretching old fold pixels.
        trim=(q[:,0]<.022)&(q[:,1]>.36)&(q[:,1]<.555)&(q[:,2]>.02)
        c[trim]=c[trim]*.33+np.array([.256,.035,.024])*.67
    if side is None:
        idx,wt=np.zeros((len(q),4),int),np.zeros((len(q),4))
        f=np.clip((q[:,1]-.516)*17.,0.,1.)
        idx[:,:2]=[chest,head];wt[:,:2]=np.stack([1-f,f],1)
    else:
        sign,sh,_,_=sides[side]
        idx,wt=arm_weights((q[:,0]-sh[0])*sign,side)
    caps.append((q,with_normal(q,tri),c,idx,wt,tri))
for loop in loops(keep,~keep):
    cap(loop,pos[loop])
prims=[]; binary=bytearray(b)
def aligned(data):
    off=len(binary)
    binary.extend(data);binary.extend(b'\0'*((-len(binary))%4))
    return off
def accessor(values,typ):
    arr=np.ascontiguousarray(values)
    code={np.dtype('float32'):5126,np.dtype('uint16'):5123,np.dtype('uint32'):5125}[arr.dtype]
    off=aligned(arr.tobytes());iv=len(j['bufferViews'])
    j['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':arr.nbytes})
    ia=len(j['accessors'])
    d={'bufferView':iv,'componentType':code,'count':len(arr),'type':typ}
    if typ=='VEC3' and code==5126:
        d.update(min=arr.min(0).tolist(),max=arr.max(0).tolist())
    j['accessors'].append(d)
    return ia
def primitive(p,n,uv1,ids,w,f,mat,colors=None):
    a={'POSITION':accessor(p.astype(np.float32),'VEC3'),'NORMAL':accessor(n.astype(np.float32),'VEC3'),
       'JOINTS_0':accessor(ids.astype(np.uint16),'VEC4'),'WEIGHTS_0':accessor(w.astype(np.float32),'VEC4')}
    if uv1 is not None:a['TEXCOORD_0']=accessor(uv1.astype(np.float32),'VEC2')
    if colors is not None:a['COLOR_0']=accessor(colors.astype(np.float32),'VEC3')
    z={'attributes':a,'indices':accessor(f.astype(np.uint32).reshape(-1),'SCALAR'),'material':mat}
    prims.append(z)
used, remap=np.unique(ix[keep],return_inverse=True)
primitive(pos[used],nor[used],uv[used],ji[used],jw[used],remap.reshape(-1,3),0)
paw_p,paw_n,paw_color,paw_f=paw_mesh()
fur_p,fur_n,fur_c,fur_f,fur_w,fur_g=paw_fur(paw_p,paw_n,paw_color)
for side,(sign,shoulder,elbow,wrist) in sides.items():
    # A paw, not an unbent scan mitten. Four sculpted toes and a palm are
    # a closed shell; the forearm end slides under the sleeve roll.
    pp=paw_space(paw_p,sign,shoulder)
    nn=(paw_n@paw_roll.T)*[sign,1,1]
    face=paw_f if sign==1 else paw_f[:,::-1]
    ids,weights=arm_weights(paw_p[:,0],side)
    caps.append((pp,nn,paw_color,ids,weights,face))
    gp=paw_space(fur_p,sign,shoulder)
    gn=(fur_n@paw_roll.T)*[sign,1,1]
    gi,gw=arm_weights(fur_p[:,0],side)
    gi[:,-1]=np.where(fur_g==0,newbind['chef_fur0.'+side],newbind['chef_fur1.'+side])
    gw*=1-fur_w[:,None]
    gw[:,-1]=fur_w
    caps.append((gp,gn,fur_c,gi,gw,fur_f if sign==1 else fur_f[:,::-1]))

    rings=[(-.035,.069,.065),(.008,.076,.069),(.043,.067,.064),(.097,.059,.056),
           (.126,.059,.055),(.139,.063,.059),(.162,.057,.052),(.169,.052,.048),(.173,.045,.042),(.168,.034,.030),(.162,.026,.024)]
    pp=[]; cc=[]; face=[]
    for si,(span,ry,rz) in enumerate(rings):
        for seg in range(24):
            t=seg*np.pi/12
            wrinkle=.0035*np.sin(3*t+si*.81)+.0015*np.cos(7*t)
            pp.append(shoulder+[sign*span,np.cos(t)*(ry+wrinkle)-.015*span,np.sin(t)*(rz+wrinkle)+.052*span])
            rim=si>=5
            hue=np.array([.162,.022,.016]) if rim else np.array([.255,.037,.029])
            light=.99+.22*np.sin(t+.25)+.095*np.cos(9*t+si)+.078*np.sin(17*t+si*1.40)
            if si>=8: light*=.76
            cc.append(np.clip(hue*light,0,1))
            if si:
                a=(si-1)*24+seg; b=(si-1)*24+(seg+1)%24;c=a+24;d=b+24
                face += [[a,b,c],[b,d,c]] if sign==1 else [[a,c,b],[b,c,d]]
    pp=np.asarray(pp);face=np.asarray(face)
    ids,weights=arm_weights((pp[:,0]-shoulder[0])*sign,side)
    caps.append((pp,with_normal(pp,face),np.asarray(cc),ids,weights,face))
j['materials'].append({'name':'Repaired seams • sampled original fur','pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':.91}, 'doubleSided':True})
cp=[];cn=[];cc=[];cj=[];cw=[];ci=[];off=0
for p,n,c,x,w,f in caps:
    cp.extend(p);cn.extend(n);cc.extend(c);cj.extend(x);cw.extend(w);ci.extend(f+off);off+=len(p)
if off:primitive(*map(np.asarray,[cp,cn]),None,*map(np.asarray,[cj,cw,ci]),len(j['materials'])-1,colors=np.asarray(cc))
j['meshes'][0]['primitives']=prims
j['skins'][0]['inverseBindMatrices']=accessor(ibms,'MAT4')
j['buffers'][0]['byteLength']=len(binary)
data=json.dumps(j,separators=(',',':')).encode()
data+=b' '*((-len(data))%4)
out=args.output
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(data)+len(binary))+struct.pack('<I4s',len(data),b'JSON')+data+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
print('repaired mesh pieces',len(caps),'new skinned joints',len(rig_joints), 'prototype vertices', sum(j['accessors'][p['attributes']['POSITION']]['count'] for p in prims),out)

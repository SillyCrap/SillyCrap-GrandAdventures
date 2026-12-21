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
    return (p@paw_roll.T)*[sign,1,1]+shoulder+[0,0.,.026]

for side,sign in [('L',-1),('R',1)]:
    shoulder=np.array([.064+sign*.151,.493,.090])
    elbow=shoulder+np.array([sign*.124,0.,.008])
    wrist=shoulder+np.array([sign*.223,0.,.026])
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
# Square the base without flattening the paws. The donor's right foot sat
# about 8 cm behind the left; split that correction across the two feet.
stance={'L':np.array([.025,0.,-.041]),'R':np.array([.044,0.,.042])}
for side,delta_foot in stance.items():
    for label,amount in [('foot',1.0),('shin',.20)]:
        node=node_by_name[f'{label}.{side}']
        g=world(node).copy()
        g[:3,3]+=delta_foot*amount
        changes[node]=g
# A coarse 4x15 cloth lattice maps to the original tailored panel chart.
# The top guide row ends exactly at the armhole, so sleeves keep their rig weights.
CLOTH_ROWS,CLOTH_COLS=4,15
def coat_shape(v,u):
    opening=.305+.215*(1-v)**1.6+.23*np.exp(-((v-.98)/.22)**2)
    t=opening+(2*np.pi-2*opening)*u
    yy=.278+v*.267+.008*np.cos(t*2+.55)*(1-v)**3
    rx=np.interp(v,[0,.27,.58,.78,1],[.181,.192,.182,.163,.129])
    rz=np.interp(v,[0,.35,.67,.85,1],[.187,.215,.174,.151,.121])
    fold=.0038*np.sin(t*9+v*6)+.0021*np.cos(t*13-v*8)
    return np.array([.066+(rx+fold)*np.sin(t),yy,.07+(rz+fold)*np.cos(t)]),t
chest_node=node_by_name['chest']
for rr in range(CLOTH_ROWS):
    for cc in range(CLOTH_COLS):
        index=len(j['nodes'])
        j['nodes'].append({'name':f'chef_coat_{rr:02d}_{cc:02d}'})
        j['nodes'][chest_node].setdefault('children',[]).append(index)
        rig_joints.append(index)
        g=world(chest_node).copy()
        g[:3,3]=coat_shape(.5*rr/(CLOTH_ROWS-1),cc/(CLOTH_COLS-1))[0]
        changes[index]=g
# The mandible rotates around the rear condyle, not the chin or nose.
# Tongue guides inherit that hinge and only add the small local soft flex.
JAW_PIVOT=np.array([.081,.569,.163])
TONGUE_RAIL=np.array([[.055,.558,.257],[.043,.533,.285],[.028,.501,.312]])
parent=node_by_name['head']
jaw_node=len(j['nodes'])
j['nodes'].append({'name':'chef_jaw'})
j['nodes'][parent].setdefault('children',[]).append(jaw_node)
rig_joints.append(jaw_node)
g=world(parent).copy()
g[:3,3]=JAW_PIVOT
changes[jaw_node]=g
for k in (1,2):
    idx=len(j['nodes'])
    j['nodes'].append({'name':f'chef_tongue_{k}'})
    j['nodes'][jaw_node].setdefault('children',[]).append(idx)
    rig_joints.append(idx)
    g=changes[jaw_node].copy()
    g[:3,3]=TONGUE_RAIL[k]
    changes[idx]=g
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
# Identify the dangling pink tongue, not the nearby lower lip or teeth.
front=(x>.002)&(x<.081)&(y>.489)&(y<.565)&(z>.252)&keep
pink=(pixels[:,0]>1.23*pixels[:,1])&(pixels[:,2]>.87*pixels[:,1])&(pixels[:,0]>115)
near=ctr-TONGUE_RAIL[0]
direction=TONGUE_RAIL[2]-TONGUE_RAIL[0]
centerline=np.clip((near@direction)/(direction@direction),0,1)
cross=near-centerline[:,None]*direction
region=front&pink&(np.linalg.norm(cross,axis=1)<.030)
groups=components(region)
assert groups
tongue_weld=np.unique(inv[ix[groups[0]]])
tongue=np.isin(inv,tongue_weld)
local=pos[tongue]-TONGUE_RAIL[0]
s=np.clip((local@direction)/(direction@direction),0,1)
mix=np.clip((s-.14)/.80,0,1)*2.
j1=newbind['chef_tongue_1'];j2=newbind['chef_tongue_2']
jaw_joint=newbind['chef_jaw']
ji[tongue]=[jaw_joint,j1,j2,head]
jw[tongue]=np.column_stack([np.clip(1.-mix,0,1),np.clip(1.-np.abs(mix-1.),0,1),np.clip(mix-1.,0,1),np.zeros(len(mix))])
seam=np.clip((pos[tongue,1]-.553)/.012,0,1)
seam=seam*seam*(3-2*seam)
jw[tongue,:3]*=(1-seam[:,None])
jw[tongue,3]=seam

assert 20<len(tongue_weld)<100, 'weight the tongue only'
assert np.count_nonzero(mix>1.55)>12, 'the visible tip must be driven'
print('CHEF TONGUE SKIN:',len(tongue_weld),'welded tongue vertices')
# Recover the mandible's fur, gum line and lower teeth from the fused scan.
# Keep the upper muzzle pinned and taper across the throat/outer cheeks.
vx,vy,vz=pos.T
def soft(a,b,v):
    n=np.clip((v-a)/(b-a),0.,1.)
    return n*n*(3.-2.*n)
side_v=np.abs(vx-.088)
edge=.544+.024*np.exp(-((vz-.207)/.043)**2)-.025*soft(.138,.075,vz)
back=soft(.145,.197,vz)
side_guard=1-soft(.069,.105,side_v)
jaw_w=back*side_guard*soft(.478,.519,vy)*(1-soft(edge-.009,edge+.010,vy))
# Get the lower canines with their gum, but never upper teeth/fangs.
front_tooth=(vz>.255)&(vy>.519)&(vy<.544)&(vx>.055)&(vx<.155)
jaw_w[front_tooth]=np.maximum(jaw_w[front_tooth],.97)
jaw_w[(vy>.562)|(vz<.145)]=0.
jaw_w[jaw_w<.045]=0
jaw_mask=(jaw_w>0)&~tongue
ji[jaw_mask]=[head,jaw_joint,0,0]
jw[jaw_mask]=np.column_stack([1-jaw_w[jaw_mask],jaw_w[jaw_mask],np.zeros((jaw_mask.sum(),2))])
assert np.sum(jaw_w>.82)>55
print('CHEF JAW SKIN:',int(np.sum(jaw_w>.82)),'high-influence lower jaw vertices')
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
    c=body_color[boundary].copy()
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
        c[trim]=c[trim]*.14+np.array([.473,.391,.276])*.86
        breast=(q[:,2]>.16)&(q[:,1]<.522)&(np.abs(q[:,0]-.066)<.14)
        c[breast]=c[breast]*.2+np.array([.655,.593,.465])*.80
    if side is None:
        idx,wt=np.zeros((len(q),4),int),np.zeros((len(q),4))
        f=np.clip((q[:,1]-.516)*17.,0.,1.)
        idx[:,:2]=[chest,head];wt[:,:2]=np.stack([1-f,f],1)
    else:
        sign,sh,_,_=sides[side]
        idx,wt=arm_weights((q[:,0]-sh[0])*sign,side)
    caps.append((q,with_normal(q,tri),c,idx,wt,tri))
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
def coat_weights(v,u):
    y=np.clip(2*v,0,1)*(CLOTH_ROWS-1)
    x=np.clip(u,0,1)*(CLOTH_COLS-1)
    r=min(int(y),CLOTH_ROWS-2);c=min(int(x),CLOTH_COLS-2)
    a=y-r;b=x-c
    return ([newbind[f'chef_coat_{k:02d}_{l:02d}'] for k,l in ((r,c),(r,c+1),(r+1,c),(r+1,c+1))],
            [(1-a)*(1-b),(1-a)*b,a*(1-b),a*b])

def tailored_jacket():
    """One open-front bodice, sewn to both sleeve rings on shared vertices."""
    ny,na=22,56
    center=np.array([.066,.07])
    red=(pixels[:,0]>pixels[:,1]*1.35)&(pixels[:,0]>pixels[:,2]*1.46)
    swatch=paint(uv[ix[red&(y>.30)&(y<.49)&(z>.045)]].mean(1))
    swatch=swatch[swatch[:,0]>np.quantile(swatch[:,0],.53)]
    palette=np.quantile(swatch,[.20,.55,.82],axis=0)
    palette=np.maximum(palette,np.array([.30,.041,.025]))
    pp=[]; cc=[]; faces=[]
    gi=[]; gw=[]
    holes={'R':(11,19,7,20),'L':(11,19,36,49)}
    def cloth_color(t,v,trim=0):
        folds=.072*np.sin(13*t+v*7)+.061*np.cos(17*t-v*11)+.035*np.cos(31*t+v*4)
        weave=.027*np.sin(v*219+t*114)+.024*np.cos(v*487-t*135)
        choice=.56+folds+weave
        color=palette[1]*(1+2.6*(choice-.5))
        return color*(1-trim)+palette[0]*.91*trim
    def push(p,c,i,w):
        pp.append(p);cc.append(c);gi.append(i);gw.append(w)
        return len(pp)-1
    def bind(p,w=0,side=None,span=0):
        if side is None:return [chest,0,0,0],[1,0,0,0]
        ii,ww=arm_weights(np.array([span]),side)
        return [chest,*ii[0,:3]], [1-w,*(ww[0,:3]*w)]
    def quad(a,b,c,d,flip=False):
        faces.extend([[a,d,b],[b,d,c]] if flip else [[a,b,d],[b,c,d]])
    def follow(point,c,parent):
        return push(point,c,gi[parent],gw[parent])
    ids={}
    for iy in range(ny+1):
        v=iy/ny
        for ia in range(na+1):
            u=ia/na
            p,t=coat_shape(v,u)
            wt=0.;side=None
            for sid,(lo,hi,a,b) in holes.items():
                if lo<=iy<=hi and a<=ia<=b and (iy in (lo,hi) or ia in (a,b)):
                    wt=.53;side=sid;break
            i,w=coat_weights(v,u) if v<.5 else bind(p,wt,side)
            trim=max(np.exp(-((u)/.034)**2),np.exp(-((1-u)/.034)**2),.76*np.exp(-(v/.052)**2))
            ids[iy,ia]=push(p,cloth_color(t,v,.55*trim),i,w)
    for yj in range(ny):
        for aj in range(na):
            if any(lo<=yj<hi and a<=aj<b for lo,hi,a,b in holes.values()):continue
            quad(ids[yj,aj],ids[yj,aj+1],ids[yj+1,aj+1],ids[yj+1,aj])
    # Each sleeve starts at its bodice opening, using the actual mesh indices.
    for side,(low,high,a,b) in holes.items():
        sign,shoulder,_,_=sides[side]
        cut=[ids[low,k] for k in range(a,b+1)]+[ids[k,b] for k in range(low+1,high+1)]
        cut+=[ids[high,k] for k in range(b-1,a-1,-1)]+[ids[k,a] for k in range(high-1,low,-1)]
        cp=np.array([pp[i] for i in cut])
        # Angle on the arm's YZ plane sets a twist-free correspondance to the cuff.
        mid=(cp[:,1:].min(0)+cp[:,1:].max(0))*.5
        theta=np.arctan2(cp[:,2]-mid[1],cp[:,1]-mid[0])
        ordered=np.unwrap(theta)
        flip=sign*(ordered[1]-ordered[0])<0
        last=cut
        rings=[(.038,.059,.064,.39),(.071,.055,.057,.78),(.101,.049,.050,1),
               (.129,.045,.047,1),(.141,.049,.049,1),(.156,.048,.048,1),
               (.169,.044,.043,1),(.174,.038,.037,1),(.170,.031,.033,1),(.162,.025,.026,1)]
        for r,(span,ry,rz,form) in enumerate(rings):
            row=[]
            for k,t in enumerate(theta):
                seam=.004*np.sin(t*3+span*39)+.0018*np.cos(t*7-span*10)
                ctr=shoulder+[sign*span,-.002*form,.023*form]
                p=ctr+np.array([0,(ry+seam)*np.cos(t),(rz+seam)*np.sin(t)])
                if form<1:
                    seam_target=cp[k].copy();seam_target[0]+=sign*(span+.021)
                    p=p*form+seam_target*(1-form)
                i,w=bind(p,1-.47*max(0,1-span/.072),side,span)
                trim=.62 if r>=4 else .10
                c=cloth_color(t,.5+span,trim)
                row.append(push(p,c if r<7 else c*.84,i,w))
            for k in range(len(last)):
                n=(k+1)%len(last)
                quad(last[k],last[n],row[n],row[k],flip)
            last=row
    # Sew an inward facing to each opening and the hem, with folded edges.
    borders=[[ids[y,0] for y in range(ny+1)],[ids[y,na] for y in range(ny+1)],
             [ids[0,k] for k in range(na+1)],[ids[ny,k] for k in range(na+1)]]
    for ib,border in enumerate(borders):
        folded=[]
        for i in border:
            p=np.array(pp[i]).copy()
            p[[0,2]]+=(center-p[[0,2]])*.058
            p[1]+=(.007 if ib==2 else (-.013 if ib==3 else 0))
            folded.append(follow(p,np.array(cc[i])*.57,i))
        for k in range(len(border)-1):
            quad(border[k],border[k+1],folded[k+1],folded[k],ib in (1,2))
    edges=Counter(tuple(sorted((a,b))) for tri in faces for a,b in zip(tri,np.roll(tri,-1)))
    assert max(edges.values())<=2, "no overlapping/duplicate faces along sewn sleeve joins"
    seen={faces[0][0]}
    links=defaultdict(set)
    for a,b in edges:
        links[a].add(b)
        links[b].add(a)
    check=list(seen)
    for a in check:
        for b in links[a]-seen:
            seen.add(b)
            check.append(b)
    assert len(seen)==len(links), "bodice, sleeves and facings must be one connected fabric mesh"
    print('CHEF COAT PASS:',len(links),'connected cloth vertices')
    # Small light brass buttons: put the fastenings on the placket, not the fur.
    for iy in (4,8,12):
        anchor=ids[iy,na-2]
        p=np.array(pp[anchor])
        p[2]+=.006
        start=len(pp)
        c=np.array([.425,.258,.116])
        hub=follow(p+[0,0,.004],c*1.19,anchor)
        for k in range(12):
            t=k*np.pi/6
            follow(p+[np.sin(t)*.008,np.cos(t)*.008,0],c,anchor)
        for k in range(12):faces.append([hub,start+1+k,start+1+(k+1)%12])
    f=np.asarray(faces)
    p=np.asarray(pp)
    # Orient sleeves and bodice outwards consistently across each sewn opening.
    fcp=p[f].mean(1)
    fn=np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])
    outward=fcp-np.column_stack([np.full(len(fcp),center[0]),fcp[:,1],np.full(len(fcp),center[1])])
    for sign in (-1,1):
        arm=(fcp[:,0]-center[0])*sign>.181
        outward[arm,1]=fcp[arm,1]-.483
        outward[arm,2]=fcp[arm,2]-.110
        outward[arm,0]=0
    outward[(fcp[:,2]>.15)&(np.abs(fcp[:,0]-center[0])<.09),2]=1
    # Propagate consistent winding at the sleeve join. Looking at each face
    # separately flips alternating triangles along a bent/rolled seam.
    emap=defaultdict(list)
    for i,tri in enumerate(f):
        for a,b in zip(tri,np.roll(tri,-1)):
            emap[tuple(sorted((a,b)))].append((i,a<b))
    adjacent=defaultdict(list)
    for e in emap.values():
        if len(e)==2:
            (a,da),(b,db)=e
            same=da==db
            adjacent[a].append((b,same))
            adjacent[b].append((a,same))
    done={}
    for start in range(len(f)):
        if start in done:continue
        done[start]=False
        queue=[start]
        for face in queue:
            for dst,flip in adjacent[face]:
                desired=done[face]^flip
                if dst not in done:
                    done[dst]=desired
                    queue.append(dst)
                else:
                    assert done[dst]==desired, "tailored surface must be orientable"
        flips=np.array([done[i] for i in queue])
        score=np.einsum('ij,ij->i',fn[queue],outward[queue])
        if np.sum(score*np.where(flips,-1,1))<0:flips=~flips
        reverse=np.array(queue)[flips]
        f[reverse]=f[reverse][:,::-1]
    return p,with_normal(p,f),np.asarray(cc),np.asarray(gi),np.asarray(gw),f

used, remap=np.unique(ix[keep],return_inverse=True)
# Remove the baked coat silhouette without punching holes in the torso scan:
# reshape only the connected colored coat area beneath the new tailored shell.
body_pos=pos.copy()
tip_clear=soft(.20,.88,s)
body_pos[tongue]+=tip_clear[:,None]*[-.002,0.,.008]
for side,delta_foot in stance.items():
    bind_ids=[newbind[f'{n}.{side}'] for n in ['thigh','shin','foot']]
    used_on_leg=(np.isin(ji,bind_ids)*jw).sum(1)
    blend=np.clip((.222-pos[:,1])/.156,0,1)
    blend=blend*blend*(3-2*blend)*np.clip(used_on_leg*1.9,0,1)
    body_pos+=blend[:,None]*delta_foot
feet_moved=np.linalg.norm(body_pos-pos,axis=1)>.001
front=[]
for side in ['L','R']:
    paw=(pos[:,1]<.065) & ((pos[:,0]<.066) if side=='L' else (pos[:,0]>=.066))
    front.append(float(np.quantile(body_pos[paw,2],.92)))
assert abs(front[0]-front[1])<.027, 'toe fronts should land across the same plane'
print('CHEF STANCE PASS: front toe difference %.3f m'%abs(front[0]-front[1]))

cx,cz=.066,.07
vx,vy,vz=pos.T
vclr=paint(uv)
red_verts=(vclr[:,0]>vclr[:,1]*1.82)&(vclr[:,0]>vclr[:,2]*1.74)
coat_faces=(pixels[:,0]>pixels[:,1]*1.31)&(pixels[:,0]>pixels[:,2]*1.48)
coat_faces &= (y>.248)&(y<.574)&(z>-.255)&(z<.322)&keep
red_verts[np.unique(ix[coat_faces])]=True
coat=red_verts&(vy>.247)&(vy<.572)&(vz>-.256)&(vz<.324)
# Exclude the scarf/mouth region, and gather actual white belly / tabby fur.
coat &= ~((vy>.507)&(vz>.205)&(np.abs(vx-cx)<.080))
protected=(((ji==newbind['tail'])*jw).sum(1)>.24)&((vy<.327)|(vz<-.153))
protected |= (vz<-.117)&(vx<-.102)&(vy<.333)
protected |= (((ji==head)*jw).sum(1)>.30)&(vy>.485)
protected |= (vy>.496)&(vz>.210)
protected |= tongue | jaw_mask
# A few rear coat spikes have stray tail weighting in the scan. They sit
# inside the upper torso's width, well above the tail's actual root.
rear_coat=(vy>.342)&(vy<.483)&(vz<-.096)&(vx>-.116)&(vx<.237)
protected &= ~rear_coat
protected=(np.bincount(inv,weights=protected.astype(float))[inv]>0)
tail_tris=np.any(protected[ix] & (vz[ix]<-.115) & (vx[ix]<-.105),axis=1)&(y<.338)
protected[np.unique(ix[tail_tris])]=True
protected=(np.bincount(inv,weights=protected.astype(float))[inv]>0)
coat=(np.bincount(inv,weights=coat.astype(float))[inv]>0)&~protected
donor=~red_verts&(vy>.246)&(vy<.489)&(vz>-.165)&(vclr[:,1]>.054)
donor_ids=np.flatnonzero(donor)
v=np.clip((vy[coat]-.296)/.244,0,1)
p=body_pos[coat].copy()
delta=p[:,[0,2]]-[cx,cz]
radx=np.interp(v,[0,.27,.58,.78,1],[.164,.171,.156,.138,.104])
radz=np.interp(v,[0,.35,.67,.85,1],[.163,.192,.147,.124,.090])
scale=np.minimum(1.,1./np.maximum(1e-6,np.linalg.norm(delta/np.column_stack([radx,radz]),axis=1)))
p[:,[0,2]]=[cx,cz]+delta*scale[:,None]
body_pos[coat]=p
q=p.copy()
q[:,1]=np.clip(q[:,1],.277,.404)
_,di=cKDTree(pos[donor_ids]).query(q)
cream,tabby,dark=fur_palette()
fore=np.clip((p[:,2]-.102)/.145,0,1)*np.clip((.155-np.abs(p[:,0]-cx))/.067,0,1)
bars=.23+.29*np.sin(p[:,1]*91+p[:,0]*41)**6
coat_fur=(tabby*(1-bars[:,None])+dark*bars[:,None])*(1-fore[:,None])+cream*fore[:,None]
local_col=paint(uv[donor_ids[di]])
body_color=vclr.copy()
body_color[coat]=coat_fur*.87+local_col*.13
# Bring connected underarm and shoulder remnants under the bodice.
mask=(vy>.29)&(vy<.552)&((np.abs(vx-cx)>.132)|(vz<.145))
mask &= (vz>-.26)
mask=(np.bincount(inv,weights=mask.astype(float))[inv]>0)&~protected
q=body_pos[mask].copy()
d=q[:,[0,2]]-[cx,cz]
vv=np.clip((q[:,1]-.278)/.267,0,1)
rx=np.interp(vv,[0,.27,.58,.78,1],[.154,.164,.149,.137,.108])
rz=np.interp(vv,[0,.35,.67,.85,1],[.157,.183,.144,.129,.097])
m=np.minimum(1,1./np.maximum(1e-6,np.linalg.norm(d/np.column_stack([rx,rz]),axis=1)))
q[:,[0,2]]=[cx,cz]+d*m[:,None]
body_pos[mask]=q
# Relax the welded undercoat repair, not the original fur, face or tail.
# UV and cut-cap vertices that share a position use the same displacement.
repair_weld=np.bincount(inv,weights=(coat|mask).astype(float))[inv]>0
repair_weld&=~protected
affected_welds=set(inv[repair_weld])
neighbours=defaultdict(set)
for tri in tri_w[keep]:
    for i in range(3):
        a,b,c=tri[i],tri[(i+1)%3],tri[(i+2)%3]
        if a in affected_welds:neighbours[a].update((b,c))
old_shell=body_pos.copy()
_,represent=np.unique(inv,return_index=True)
ids=np.asarray(sorted(affected_welds))
for _ in range(3):
    ref=body_pos[represent]
    target=ref.copy()
    for a in ids:
        ring=sorted(neighbours[a]-{a})
        if ring:
            d=(ref[ring].mean(0)-ref[a])*.36
            target[a]+=d*min(1.,.006/max(1e-8,np.linalg.norm(d)))
    body_pos[repair_weld]=target[inv[repair_weld]]
assert np.array_equal(old_shell[protected],body_pos[protected]), 'no silhouette repair on protected parts'
for loop in loops(keep,~keep):
    cap(loop,body_pos[loop])
# Preserve unaffected normals and weld shading only on the reformed area.
base_tri=remap.reshape(-1,3)
reformed=np.any((coat|mask)[used][base_tri],axis=1)
affected=np.unique(base_tri[reformed | np.any((feet_moved|repair_weld|tongue)[used][base_tri],axis=1)])
body_n=nor[used].copy()
normals_new=with_normal(body_pos[used],base_tri)
body_n[affected]=normals_new[affected]
primitive(body_pos[used],body_n,uv[used],ji[used],jw[used],base_tri[~reformed],0)
repair_ids,repair_tri=np.unique(base_tri[reformed],return_inverse=True)
j['materials'].append({'name':'Tailored seams • sampled coat and fur','pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':.91},'doubleSided':True})
primitive(body_pos[used[repair_ids]],body_n[repair_ids],None,ji[used[repair_ids]],jw[used[repair_ids]],repair_tri.reshape(-1,3),len(j['materials'])-1,colors=body_color[used[repair_ids]])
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

caps.append(tailored_jacket())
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

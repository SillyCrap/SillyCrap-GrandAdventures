"""Rebuild Casey's right forehoof from a watertight clipped collar."""
from collections import defaultdict
from io import BytesIO
from PIL import Image
from scipy.spatial import cKDTree
from pathlib import Path
import json, struct, sys
import numpy as np

src,dst=map(Path,sys.argv[1:3])
raw=src.read_bytes()
length,=struct.unpack_from('<I',raw,12)
g=json.loads(raw[20:20+length])
buf=bytearray(raw[28+length:])
access,views=g['accessors'],g['bufferViews']
dtypes={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}
dims={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
prim=g['meshes'][0]['primitives'][0]

def read(i):
    a=access[i];v=views[a['bufferView']]
    dt=np.dtype(dtypes[a['componentType']]);k=dims[a['type']]
    return np.ndarray((a['count'],k),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),
      strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize)).copy()

def add(values,tag,component=5126,target=34962):
    arr=np.asarray(values,dtype=dtypes[component]).reshape((-1,dims[tag]))
    buf.extend(bytes(-len(buf)%4))
    payload=arr.tobytes()
    views.append({'buffer':0,'byteOffset':len(buf),'byteLength':len(payload),'target':target})
    buf.extend(payload)
    a={'bufferView':len(views)-1,'componentType':component,'count':len(arr),'type':tag}
    if tag=='VEC3':
        a.update(min=arr.min(0).tolist(),max=arr.max(0).tolist())
    access.append(a)
    return len(access)-1

attr={k:read(i) for k,i in prim['attributes'].items()}
p,j,w=map(attr.get,['POSITION','JOINTS_0','WEIGHTS_0'])
tri=read(prim['indices']).reshape((-1,3))
names=[g['nodes'][i]['name'] for i in g['skins'][0]['joints']]
group=[names.index(q+'.R') for q in ('forecoffin','forepastern','forefetlock','frontlower','foreelbow','frontupper','forescapula')]
front_coffin=group[0]
weight=(w*np.isin(j,group)).sum(1)
CUT=.330

def unit(x):
    return x/max(np.linalg.norm(x),1e-9)

def mix_skin(ja,wa,jb,wb,t):
    d=defaultdict(float)
    for n,v in zip(ja,wa): d[int(n)]+=float(v)*(1-t)
    for n,v in zip(jb,wb): d[int(n)]+=float(v)*t
    top=sorted(d.items(),key=lambda x:-x[1])[:4];total=sum(v for _,v in top)
    return (np.array([n for n,v in top]+[0]*(4-len(top))),np.array([v/total for n,v in top]+[0]*(4-len(top))))

vert={k:list(a) for k,a in attr.items()}
cache={}; weld={}; graph=defaultdict(list)
upper=[]; changed=0; original_cut_verts=set()

def crossing(a,b):
    key=tuple(sorted((a,b)))
    if key in cache:return cache[key]
    t=(CUT-p[a,1])/(p[b,1]-p[a,1])
    idx=len(vert['POSITION'])
    skin=mix_skin(j[a],w[a],j[b],w[b],float(t))
    for k, array in attr.items():
        x=array[a]*(1-t)+array[b]*t
        if k=='JOINTS_0': x=skin[0]
        if k=='WEIGHTS_0': x=skin[1]
        if k=='NORMAL': x=unit(x)
        if k=='TANGENT': x=np.r_[unit(x[:3]),1 if x[-1]>=0 else -1]
        vert[k].append(x)
    cache[key]=idx
    point=tuple(np.round(vert['POSITION'][idx][[0,2]],5))
    weld.setdefault(point,idx)
    return idx

for ids in tri:
    xyz=p[ids]
    affected=(xyz[:,1].min()<CUT and xyz[:,1].max()<.58 and xyz[:,0].min()>.015
              and .014<np.median(xyz[:,2])<.36 and weight[ids].max()>.34)
    if not affected:
        upper.append(ids.tolist());continue
    changed+=1
    original_cut_verts.update(int(i) for i in ids if p[i,1]<CUT)
    poly=[]; edges=[]
    for k in range(3):
        a,b=int(ids[k]),int(ids[(k+1)%3])
        ia,ib=p[a,1]>=CUT,p[b,1]>=CUT
        if ia: poly.append(a)
        if ia!=ib:
            c=crossing(a,b);poly.append(c)
            edges.append(tuple(np.round(vert['POSITION'][c][[0,2]],5)))
    if len(edges)==2 and edges[0]!=edges[1]:
        graph[edges[0]].append(edges[1])
        graph[edges[1]].append(edges[0])
    upper.extend((poly[0],poly[k],poly[k+1]) for k in range(1,len(poly)-1))

assert changed>30 and len(graph)>12 and all(len(p)==2 for p in graph.values())
loop=[min(graph)]; prev=None
while True:
    next_q=next(q for q in graph[loop[-1]] if q!=prev)
    if next_q==loop[0]: break
    assert next_q not in loop
    prev=loop[-1];loop.append(next_q)
assert len(loop)==len(graph)
ring=np.array([vert['POSITION'][weld[q]] for q in loop])
# CCW in the x,z projection so outer wall normals point outward.
area=np.sum(ring[:,0]*np.roll(ring[:,2],-1)-np.roll(ring[:,0],-1)*ring[:,2])
if area<0:
    loop.reverse();ring=ring[::-1]
center=np.median(ring[:,[0,2]],axis=0)
ax=ring[:,0]-center[0];az=ring[:,2]-center[1]
angles=np.arctan2(az,ax)
signed_pow=lambda a,exp:np.sign(a)*abs(a)**exp
round_x=signed_pow(np.cos(angles),.83)
round_z=signed_pow(np.sin(angles),.85)
rows=[ring]; sole=.00245
# Transfer a clean sectional silhouette through the carpus, cannon,
# fetlock and horn wall. Denser rings are left at each deformation pivot.
for y,blend,cx,cz,width,toward,heel in [
 (.315,.50,.084,.163,.032,.057,.049),(.293,.92,.088,.172,.034,.051,.048),
 (.263,1.,.089,.181,.031,.039,.036),(.237,1.,.090,.180,.030,.033,.035),
 (.216,1.,.089,.177,.025,.025,.026),(.182,1.,.087,.174,.022,.025,.025),
 (.145,1.,.085,.172,.021,.023,.024),(.118,1.,.083,.171,.022,.025,.025),
 (.096,1.,.082,.171,.023,.027,.026),(.078,1.,.082,.176,.026,.027,.027),
 (.059,1.,.081,.186,.028,.031,.032),(.045,1.,.080,.194,.031,.043,.038),
 (.027,1.,.078,.190,.037,.067,.045),(.012,1.,.078,.189,.041,.073,.049),
 (sole,1.,.078,.189,.0365,.064,.045)]:
    outer=np.c_[cx+round_x*width,np.full(len(ring),y),cz+round_z*np.where(round_z>=0,toward,heel)]
    goal=ring*(1-blend)+outer*blend
    goal[:,1]=y
    rows.append(goal)
center=np.array([.078,.189])
points=np.vstack(rows)
n=len(ring);idxs=[]
for i in range(len(rows)-1):
    for k in range(n):
        kk=(k+1)%n
        a=i*n+k;b=i*n+kk;c=(i+1)*n+kk;d=(i+1)*n+k
        idxs.extend([(a,b,c),(a,c,d)])
sole_center=len(points)
points=np.vstack((points,[center[0],sole,center[1]]))
for k in range(n):
    idxs.append((sole_center,(len(rows)-1)*n+k,(len(rows)-1)*n+(k+1)%n))
normals=np.zeros_like(points)
for a,b,c in idxs:
    normal=np.cross(points[b]-points[a],points[c]-points[a])
    assert np.linalg.norm(normal)>1e-8
    for i in (a,b,c): normals[i]+=normal
normals=np.array([unit(n) for n in normals])
for k,q in enumerate(loop):
    normals[k]=unit(.70*vert['NORMAL'][weld[q]]+.30*normals[k])
# Transfer actual local paint into the new leg. Keep texture seams of
# the protected geometry intact: the regenerated leg has its own colors.
im_idx=g['textures'][g['materials'][prim['material']]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']
view=views[g['images'][im_idx]['bufferView']]
offset=view.get('byteOffset',0)
pixels=np.asarray(Image.open(BytesIO(bytes(buf[offset:offset+view['byteLength']]))).convert('RGB'))/255.0
pw,ph=pixels.shape[1],pixels.shape[0]
def rgb(uv):
    c=pixels[min(ph-1,max(0,int(uv[1]*ph))),min(pw-1,max(0,int(uv[0]*pw)))]
    return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
indices=np.flatnonzero((weight>.46)&(p[:,1]<CUT+.025)&(p[:,0]>.03))
kd=cKDTree(p[indices]*[1,1.75,1])
colors=[];hj=[];hw=[]
def smooth(a,b,t):
    x=np.clip((t-a)/(b-a),0,1)
    return x*x*(3-2*x)
for i,point in enumerate(points):
    row=i//n;k=i%n;y=point[1];ri=weld[loop[k]]
    if row==0:
        color=rgb(vert['TEXCOORD_0'][ri])
    else:
        dist,near=kd.query(point*[1,1.75,1],k=5)
        rates=1/(dist+.010)**2
        c=np.array([rgb(attr['TEXCOORD_0'][indices[j]]) for j in near])
        color=(c*rates[:,None]).sum(0)/sum(rates)
    horn=np.array([.058,.035,.019])*(1+.10*np.sin(angles[k]*3)+.07*np.cos(angles[k]*7))
    if y<.013:horn*=.86
    mix=1-smooth(.032,.050,y)
    target=np.array([np.interp(y,[.043,.08,.15,.23,.33],v) for v in [
        [.09,.11,.15,.23,.36],[.052,.059,.074,.104,.163],[.029,.032,.035,.042,.066]]])
    body_color=target*.76+color*.24
    if row<=1:
        body_color=color*(.62 if row==0 else .38)+target*(.38 if row==0 else .62)
    coat=body_color*(1-mix)+horn*mix
    coat=np.where(coat<=.0031308,12.92*coat,1.055*coat**(1/2.4)-.055)
    colors.append(np.r_[coat,1.0])
    blends=[smooth(.196,.269,y),1-smooth(.066,.106,y),1-smooth(.043,.070,y),1-smooth(.031,.048,y)]
    w_foot=[blends[3],blends[2]-blends[3],blends[1]-blends[2],1-blends[1]-blends[0],blends[0]]
    candidates=sorted(zip(group[:5],np.maximum(0,w_foot)),key=lambda item:-item[1])[:4]
    nj,nw=map(list,zip(*candidates))
    bones,new_weights=mix_skin(vert['JOINTS_0'][ri],vert['WEIGHTS_0'][ri],nj,nw,1-smooth(.285,CUT,y))
    hj.append(bones);hw.append(new_weights)
m=len(g['materials'])
g['materials'].append({'name':'Casey · right foreleg and hoof','pbrMetallicRoughness':{
 'baseColorFactor':[1,1,1,1],'roughnessFactor':.83,'metallicFactor':0}})
g['meshes'][0]['primitives'].append({'material':m,'indices':add(idxs,'SCALAR',5125,34963),
 'attributes':{'POSITION':add(points,'VEC3'),'NORMAL':add(normals,'VEC3'),
 'COLOR_0':add(colors,'VEC4'),'JOINTS_0':add(hj,'VEC4',5123),'WEIGHTS_0':add(hw,'VEC4')}})
for k,data in vert.items():
    old=access[prim['attributes'][k]]
    prim['attributes'][k]=add(data,old['type'],old['componentType'])
prim['indices']=add(upper,'SCALAR',5125,34963)
g['buffers'][0]['byteLength']=len(buf)
js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
dst.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(buf),len(js),b'JSON')+js+
 struct.pack('<I4s',len(buf),b'BIN\0')+buf)
print("one closed rim:",len(ring),"old clipped faces:",changed,"new hoof faces:",len(idxs),
      "sole:",sole,"min max:",points.min(0),points.max(0))

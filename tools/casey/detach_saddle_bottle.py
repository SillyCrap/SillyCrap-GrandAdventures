"""Lift the actual labeled glass from Casey's left saddle pouch without moving the pouch."""
import copy,io,json,struct
from pathlib import Path
import numpy as np
from PIL import Image

d=Path('casey_hair_ears_hat.glb').read_bytes()
jlen,=struct.unpack_from('<I',d,12)
g=json.loads(d[20:20+jlen])
binary=bytearray(d[28+jlen:])
views=g['bufferViews'];acc=g['accessors']
body=g['meshes'][0]['primitives'][0]
skin=g['skins'][0]

def read(k):
    a=acc[k];v=views[a['bufferView']]
    dt=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']])
    cols={'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16,'SCALAR':1}[a['type']]
    return np.ndarray((a['count'],cols),dtype=dt,buffer=binary,
         offset=v.get('byteOffset',0)+a.get('byteOffset',0),
         strides=(v.get('byteStride',cols*dt.itemsize),dt.itemsize)).copy()

def append(arr,typ,kind,target=None,bounds=False):
    while len(binary)%4:binary.append(0)
    v={'buffer':0,'byteOffset':len(binary),'byteLength':arr.nbytes}
    if target:v['target']=target
    views.append(v)
    binary.extend(arr.tobytes())
    a={'bufferView':len(views)-1,'count':len(arr),'type':typ,'componentType':kind}
    if bounds:a.update(min=arr.min(0).tolist(),max=arr.max(0).tolist())
    acc.append(a)
    return len(acc)-1

def unit(v):return v/max(np.linalg.norm(v),1e-12)
P,N,U,J,W=(read(body['attributes'][n]) for n in ('POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0'))
tri=read(body['indices']).reshape(-1,3)
base=[(p,n,u,{int(k):float(w) for k,w in zip(js,ws) if w>0}) for p,n,u,js,ws in zip(P,N,U,J,W)]
hips=next(k for k,node in enumerate(g['nodes']) if node.get('name')=='hips')
hips_slot=skin['joints'].index(hips)
bottle_node=len(g['nodes'])
bottle_slot=len(skin['joints'])
inverse=read(skin['inverseBindMatrices'])
inv_hips=inverse[hips_slot].reshape(4,4).T
pivot=np.array([-.133,.735,-.150,1.0])
rel=(inv_hips@pivot)[:3]
g['nodes'][hips].setdefault('children',[]).append(bottle_node)
g['nodes'].append({'name':'casey_saddle_bottle','translation':rel.tolist()})
skin['joints'].append(bottle_node)
shift=np.eye(4);shift[:3,3]=-rel
inverse=np.vstack([inverse,(shift@inv_hips).T.reshape(1,16)])
skin['inverseBindMatrices']=append(inverse.astype('<f4'),'MAT4',5126)

cut_y=.604
cx,cz=-.153,-.154
rx,rz=.065,.061
planes=[(np.array([0.,1.,0.]),-cut_y)]
for t in np.arange(16)*2*np.pi/16:
    a,b=np.cos(t)/rx,np.sin(t)/rz
    planes.append((np.array([-a,0.,-b]),1+a*cx+b*cz))

def mix(v,w,t):
    joint={}
    for src,f in [(v[3],1-t),(w[3],t)]:
        for k,p in src.items():joint[k]=joint.get(k,0)+p*f
    return (v[0]*(1-t)+w[0]*t,unit(v[1]*(1-t)+w[1]*t),v[2]*(1-t)+w[2]*t,joint)

def split(poly,plane):
    n,b=plane
    dist=[float(n@v[0]+b) for v in poly]
    inside=[];out=[]
    for i,v in enumerate(poly):
        j=(i+1)%len(poly)
        (inside if dist[i]>=0 else out).append(v)
        if (dist[i]>=0)!=(dist[j]>=0):
            w=mix(v,poly[j],dist[i]/(dist[i]-dist[j]))
            inside.append(w);out.append(w)
    return inside,out

def tris(poly):
    return [v for i in range(2,len(poly)) for v in (poly[0],poly[i-1],poly[i])]

outside=[];island=[]
for face in tri:
    p=P[face]
    poly=[base[x] for x in face]
    if p[:,1].max()<cut_y or p[:,0].max()<cx-rx or p[:,0].min()>cx+rx or p[:,2].max()<cz-rz or p[:,2].min()>cz+rz:
        outside.extend(poly)
        continue
    dropped=[]
    for plane in planes:
        poly,out=split(poly,plane)
        dropped.extend(tris(out))
        if len(poly)<3:break
    if len(poly)<3:
        outside.extend([base[x] for x in face])
    else:
        outside.extend(dropped)
        island.extend(tris(poly))
assert len(island)>100

# Keep only the glass/label connected to the cork, not flyaway saddle fragments.
def key(p):return tuple(np.round(p,5))
link={}
for i in range(0,len(island),3):
    for v in island[i:i+3]: link.setdefault(key(v[0]),set()).add(i)
start=max(range(0,len(island),3),key=lambda i:max(v[0][1] for v in island[i:i+3]))
front={start};done=set()
while front:
    i=front.pop()
    if i in done:continue
    done.add(i)
    for v in island[i:i+3]:front.update(link[key(v[0])]-done)
shell=[]
for i in range(0,len(island),3):
    (shell if i in done else outside).extend(island[i:i+3])
assert len(shell)>=100

# Use stable patches from the original leather and glass UVs when closing
# the bottom of the released bottle and the opening under the pouch's rim.
photo=views[g['images'][0]['bufferView']]
first=photo.get('byteOffset',0)
tex=np.array(Image.open(io.BytesIO(bytes(binary[first:first+photo['byteLength']]))).convert('RGB'))
H,V=tex.shape[:2]
def choose(rows,color):
    uv=np.array([r[2] for r in rows])
    pix=tex[np.clip((uv[:,1]*(H-1)).astype(int),0,H-1),np.clip((uv[:,0]*(V-1)).astype(int),0,V-1)].astype(float)
    return uv[np.argmin(np.linalg.norm(pix-color,axis=1))]
brown=choose([z for z in shell if z[0][1]>.640],np.array([75,39,24]))
pouch_uv=choose([z for z in outside if .529<z[0][1]<.606 and z[0][0]<-.137 and -.227<z[0][2]<-.085],np.array([51,34,20]))
bottom=np.array([v[0] for v in shell if v[0][1]<cut_y+.009])
e=cx if len(bottom)==0 else float(np.median(bottom[:,0]))
f=cz if len(bottom)==0 else float(np.median(bottom[:,2]))
radx=.046 if len(bottom)==0 else min(.052,float((bottom[:,0].max()-bottom[:,0].min())*.50))
radz=.042 if len(bottom)==0 else min(.054,float((bottom[:,2].max()-bottom[:,2].min())*.50))
def ring(xx,yy,zz,a,b,uv,joints,orient):
    return [(np.array([xx+a*np.cos(t),yy,zz+b*np.sin(t)]),unit(np.array([np.cos(t),orient,np.sin(t)])),
             uv+np.array([np.cos(t)*5/V,np.sin(t)*5/H]),{joints:1.}) for t in np.arange(32)*2*np.pi/32]
r0=ring(e,cut_y+.0008,f,radx,radz,brown,bottle_slot,0)
r1=ring(e,cut_y-.018,f,radx*.93,radz*.93,brown,bottle_slot,0)
for i,a in enumerate(r0):
    j=(i+1)%32
    shell.extend([a,r0[j],r1[j],a,r1[j],r1[i]])
    shell.extend([r1[i],r1[j],(np.array([e,cut_y-.018,f]),np.array([0,-1,0]),brown,{bottle_slot:1.})])
r=ring(e,cut_y-.003,f,radx*1.16,radz*1.17,pouch_uv,hips_slot,1)
v=(np.array([e,cut_y-.014,f]),np.array([0,1,0]),pouch_uv,{hips_slot:1.})
for i,a in enumerate(r):outside.extend([r[(i+1)%32],a,v])

def encode(rows,rigid):
    pos,norm,uv=([v[k] for v in rows] for k in range(3))
    joints=np.zeros((len(rows),4),'<u2')
    weights=np.zeros((len(rows),4),'<f4')
    for i,v in enumerate(rows):
        staged=[(bottle_slot,1.)] if rigid else sorted(v[3].items(),key=lambda p:p[1],reverse=True)[:4]
        total=sum(w for _,w in staged)
        for l,(k,w) in enumerate(staged):joints[i,l]=k;weights[i,l]=w/total
    flat=np.column_stack([pos,norm,uv,joints,weights]).astype('<f4')
    flat,ind=np.unique(flat,axis=0,return_inverse=True)
    assert len(flat)<65536
    attrs={}
    for key_,lo,hi,ty,kind,t in [
            ('POSITION',0,3,'VEC3',5126,'<f4'),('NORMAL',3,6,'VEC3',5126,'<f4'),('TEXCOORD_0',6,8,'VEC2',5126,'<f4'),
            ('JOINTS_0',8,12,'VEC4',5123,'<u2'),('WEIGHTS_0',12,16,'VEC4',5126,'<f4')]:
        attrs[key_]=append(flat[:,lo:hi].astype(t),ty,kind,34962,key_=='POSITION')
    return {'attributes':attrs,'indices':append(ind.astype('<u2'),'SCALAR',5123,34963),'material':body['material']}
g['meshes'][0]['primitives'][0]=encode(outside,False)
g['meshes'][0]['primitives'].append(encode(shell,True))
g['buffers'][0]['byteLength']=len(binary)
js=json.dumps(g,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
asset=struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(binary),len(js),b'JSON')+js+struct.pack('<I4s',len(binary),b'BIN\0')+binary
Path('casey_overdrive.glb').write_bytes(asset)
print('Released original Cork/label glass:',len(done),'connected triangles;',len(island)//3-len(done),'side fragments kept on saddle.')
print('Bottle extents',np.min([z[0] for z in shell],0),np.max([z[0] for z in shell],0))

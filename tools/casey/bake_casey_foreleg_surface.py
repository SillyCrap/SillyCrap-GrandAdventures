"""Project Casey's original coat onto the rebuilt leg; add horn/fur microdetail."""
from io import BytesIO
from pathlib import Path
import json,struct,sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

def glb(path):
    b=Path(path).read_bytes();n,=struct.unpack_from('<I',b,12)
    return json.loads(b[20:20+n]),bytearray(b[28+n:])

types={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}
dims={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def rd(g,b,idx):
    a=g['accessors'][idx];v=g['bufferViews'][a['bufferView']]
    typ=np.dtype(types[a['componentType']]);k=dims[a['type']]
    return np.ndarray((a['count'],k),dtype=typ,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),
      strides=(v.get('byteStride',k*typ.itemsize),typ.itemsize)).copy()
def unit(v):
    return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def smooth(a,b,x):
    t=np.clip((x-a)/(b-a),0,1)
    return t*t*(3-2*t)

source,orig=glb(sys.argv[1]);g,buf=glb(sys.argv[2])
patch=g['meshes'][0]['primitives'][-1]
assert "right foreleg" in g['materials'][patch['material']]['name']
attrs={a:rd(g,buf,i) for a,i in patch['attributes'].items()}
p=attrs['POSITION'];faces=rd(g,buf,patch['indices']).reshape(-1,3)
n=int(np.count_nonzero(abs(p[:,1]-p[:,1].max())<1e-5))
assert n>10 and (len(p)-1)%n==0
ring_count=(len(p)-1)//n
r=p[:-1].reshape(ring_count,n,3)
rn=attrs['NORMAL'][:-1].reshape(ring_count,n,3)
ys=r[:,0,1]
sp=source['meshes'][0]['primitives'][0]
sa={a:rd(source,orig,i) for a,i in sp['attributes'].items()}
names=[source['nodes'][i]['name'] for i in source['skins'][0]['joints']]
mp=source['materials'][sp['material']]['pbrMetallicRoughness']
entry=source['textures'][mp['baseColorTexture']['index']]['source']
view=source['bufferViews'][source['images'][entry]['bufferView']]
i=view.get('byteOffset',0)
raw_im=np.asarray(Image.open(BytesIO(orig[i:i+view['byteLength']])).convert('RGB'))/255.
W,H=256,512

def atlas(uv):
    h,w=raw_im.shape[:2]
    u=np.clip(uv[...,0]*(w-1),0,w-1.01);v=np.clip(uv[...,1]*(h-1),0,h-1.01)
    ix=u.astype(int);iy=v.astype(int)
    x=(u-ix)[...,None];y=(v-iy)[...,None]
    return ((1-y)*((1-x)*raw_im[iy,ix]+x*raw_im[iy,ix+1])
            +y*((1-x)*raw_im[iy+1,ix]+x*raw_im[iy+1,ix+1]))

P=sa['POSITION'];J=sa['JOINTS_0'];B=sa['WEIGHTS_0'];N=sa['NORMAL'];UV=sa['TEXCOORD_0']
def choose(side,low,high):
    stems=('forecoffin','forepastern','forefetlock','frontlower','foreelbow','frontupper','forescapula')
    ids=[names.index(q+'.'+side) for q in stems]
    weight=(B*np.isin(J,ids)).sum(1)
    return np.flatnonzero((weight>.36)&(P[:,1]>=low)&(P[:,1]<=high)&(P[:,2]>.068)&(np.abs(P[:,0])>.024))

# The mirrored left leg supplies actual coat detail above the striped sock,
# and the right leg supplies original ground colors around the ankle seam.
right=choose('R',.006,.390)
left=choose('L',.196,.385)
rp=P[right]
lp=P[left]*[-1,1,1]
observed=np.vstack([rp,lp])
norm=np.vstack([N[right],N[left]*[-1,1,1]])
uv=np.vstack([UV[right],UV[left]])
side=np.concatenate([np.zeros(len(right)),np.ones(len(left))])
# Cylindrical UV: the same original rim indices are used at every height.
# Duplicate the longitudinal seam for unwrapped filtering.
along=(np.arange(W)+.5)/W*n
i0=np.floor(along).astype(int);i1=(i0+1)%n;uf=(along-i0)[None,:,None]
height=ys[0]-(np.arange(H)+.5)/H*(ys[0]-ys[-1])
row=np.clip(np.searchsorted(-ys,-height)-1,0,len(ys)-2)
vf=((ys[row]-height)/(ys[row]-ys[row+1]))[:,None,None]
def patch_grid(a):
    top=a[row[:,None],i0[None,:]]*(1-uf)+a[row[:,None],i1[None,:]]*uf
    bottom=a[(row+1)[:,None],i0[None,:]]*(1-uf)+a[(row+1)[:,None],i1[None,:]]*uf
    return top*(1-vf)+bottom*vf
Q=patch_grid(r).reshape(-1,3)
QN=unit(patch_grid(rn)).reshape(-1,3)
scale=np.array([1.0,1.75,1.15])
tree=cKDTree(observed*scale)
distance,near=tree.query(Q*scale,k=9)
aligned=np.clip(np.sum(norm[near]*QN[:,None,:],axis=-1),0,1)
# Blend multiple nearest points rather than copying a single UV island.
# Prefer the exact original right-leg palette at the connected collar.
seam=smooth(.268,.326,Q[:,1])[:,None]
preference=1-side[near]*(.25+.68*seam)
weights=preference*(.12+aligned**2.1)/(distance+.014)**2.1
sample=(atlas(uv[near])*weights[...,None]).sum(1)/weights.sum(1)[:,None]
coat=sample.reshape(H,W,3)
Y=height[:,None]
# Stabilize broad body colors from measured source quartiles. In the
# middle shaft the old folded mesh had deep UV shadows: mix their low
# frequency color with the uninterrupted upper coat, retaining detail.
desired=np.stack([np.interp(height,[.04,.08,.15,.22,.33],v) for v in [
 [.30,.37,.48,.57,.65],[.23,.24,.30,.37,.45],[.16,.15,.20,.25,.31]]],axis=-1)[:,None,:]
blur=gaussian_filter(coat,sigma=(11,9,0),mode=('nearest','wrap','nearest'))
transfer=desired*.53+blur*.47+(coat-blur)*.78
seamcoat=smooth(.285,.329,Y)[...,None]
coat=transfer*(1-seamcoat)+coat*seamcoat
rng=np.random.default_rng(61207)
raw=rng.normal(0,1,(H,W))
grain=gaussian_filter(raw,(2.0,.42),mode=('nearest','wrap'))
fine=gaussian_filter(raw,(.45,.48),mode=('nearest','wrap'))
grain/=grain.std()
fine/=fine.std()
# Use the unstriped right toe and the opposite bare hoof to set the
# horn palette without borrowing the red sock. Horn runs longitudinally.
left_horn=choose('L',.004,.033);right_horn=choose('R',.002,.036)
dark=atlas(UV[np.r_[left_horn,right_horn]])
use=dark[(dark[:,0]<.58)&(dark[:,0]>.13)&(dark[:,1]>.10)]
base=np.percentile(use,55,axis=0) if len(use) else np.array([.34,.27,.20])
angular=gaussian_filter(rng.normal(0,1,(1,W)),(0,1.8),mode='wrap')
angular/=angular.std()
toe=smooth(.005,.030,Y)
horn_pal=base[None,None,:]*(.87+.16*toe)[...,None]
striae=.013*angular+.006*grain+.005*fine
coat+= (.012*grain+.006*fine)[...,None]
horn_color=horn_pal+striae[...,None]*np.array([1.1,1.0,.78])
horn_weight=(1-smooth(.032,.049,Y))[...,None]
albedo=np.clip(coat*(1-horn_weight)+horn_color*horn_weight,.015,.96)
# Tangent-space micro-relief: coarse coat hair and lengthwise horn grain,
# quieter at the seam, nonmetal, with localized wear at the toe.
heightmap=(grain*.40+fine*.13)*(1-horn_weight[...,0])+(angular*.50+grain*.12)*horn_weight[...,0]
du=(np.roll(heightmap,-1,axis=1)-np.roll(heightmap,1,axis=1))*.12
dv=np.gradient(heightmap,axis=0)*.12
strength=1-smooth(.273,.330,Y)
normal=unit(np.stack([-du*strength,-dv*strength,np.ones_like(du)],axis=-1))*.5+.5
rough=np.clip(.88+.035*grain-(.15*horn_weight[...,0])+(.04*(1-toe)*horn_weight[...,0]),.58,.96)
orm=np.stack([np.ones_like(rough),rough,np.zeros_like(rough)],axis=-1)

def view(data,target=None):
    buf.extend(bytes(-len(buf)%4));d={'buffer':0,'byteOffset':len(buf),'byteLength':len(data)}
    if target:d['target']=target
    g['bufferViews'].append(d);buf.extend(data)
    return len(g['bufferViews'])-1
def tex(arr,name):
    content=BytesIO()
    Image.fromarray(np.round(arr*255).astype('uint8')).save(content,format='PNG',optimize=True)
    ii=len(g['images']);g['images'].append({'bufferView':view(content.getvalue()),'mimeType':'image/png','name':name})
    ti=len(g['textures']);g['textures'].append({'source':ii,'sampler':0})
    return ti
def acc(arr,typ,kind,target=34962):
    data=np.asarray(arr,dtype=kind)
    item={'bufferView':view(data.tobytes(),target),'componentType':5126 if kind=='<f4' else 5125,
          'count':len(data),'type':typ}
    if typ=='VEC3':item.update(min=data.min(0).tolist(),max=data.max(0).tolist())
    g['accessors'].append(item)
    return len(g['accessors'])-1

# Re-index the narrow longitudinal seam, preserving all geometry and skin
# weights. The bottom cap gets its own planar center but remains closed.
idx=list(range(len(p)));out=[]
v=(ys[0]-p[:,1])/(ys[0]-ys[-1])
uvs=np.c_[(np.arange(len(p))%n)/n,v]
uvs[-1]=[.50,.9995]
tangents=[]
for k in range(len(p)):
    row,mincol=divmod(k,n)
    if k==len(p)-1:tan=np.array([1,0,0])
    else:
        tan=unit(r[row,(mincol+1)%n]-r[row,(mincol-1)%n])
        tan=unit(tan-attrs['NORMAL'][k]*np.dot(tan,attrs['NORMAL'][k]))
    tangents.append(np.r_[tan,1.])
uvs=uvs.tolist()
duplicate={}
for face in faces:
    indices=list(map(int,face))
    ordinary=[k for k in indices if k!=len(p)-1]
    wrap=ordinary and min(k%n for k in ordinary)==0 and max(k%n for k in ordinary)==n-1
    if wrap:
        for f,k in enumerate(indices):
            if k!=len(p)-1 and k%n==0:
                if k not in duplicate:
                    duplicate[k]=len(idx);idx.append(k);uvs.append([1.0,uvs[k][1]]);tangents.append(tangents[k])
                indices[f]=duplicate[k]
    out.append(indices)
patch['indices']=acc(np.array(out).reshape(-1),'SCALAR','<u4',34963)
for key,values in attrs.items():
    if key=='COLOR_0':continue
    if key=='JOINTS_0':
        a={'bufferView':view(np.asarray(values[idx],dtype='<u2').tobytes(),34962),'componentType':5123,
           'count':len(idx),'type':'VEC4'}
        g['accessors'].append(a)
        patch['attributes'][key]=len(g['accessors'])-1
    else:
        patch['attributes'][key]=acc(values[idx], 'VEC3' if values.shape[1]==3 else 'VEC4','<f4')
patch['attributes'].pop('COLOR_0',None)
patch['attributes']['TEXCOORD_0']=acc(uvs,'VEC2','<f4')
patch['attributes']['TANGENT']=acc(tangents,'VEC4','<f4')
m=g['materials'][patch['material']]
m['pbrMetallicRoughness']={'baseColorTexture':{'index':tex(albedo,'casey right leg projected coat')},
 'metallicRoughnessTexture':{'index':tex(orm,'casey right leg roughness')},'metallicFactor':0,'roughnessFactor':1}
m['normalTexture']={'index':tex(normal,'casey right leg fine coat and horn normal'),'scale':.50}
g['buffers'][0]['byteLength']=len(buf)
buf.extend(bytes(-len(buf)%4))
js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
Path(sys.argv[3]).write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(buf),len(js),b'JSON')+js+
 struct.pack('<I4s',len(buf),b'BIN\0')+buf)
print("Projected",len(right),"+",len(left),"original coat samples onto",len(idx),"skinned vertices;",
      W,"x",H,"albedo, normal and roughness maps; bare horn",base)

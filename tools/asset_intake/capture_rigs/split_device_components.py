import sys,pathlib,json,numpy as np,hashlib,copy
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
src=pathlib.Path(sys.argv[1]);out=pathlib.Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
doc=json.loads(src.read_text());buffer=(src.parent/doc['buffers'][0]['uri']).read_bytes()
prim=doc['meshes'][0]['primitives'][0]
dtypes={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}
counts={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def arr(i):
 a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']];return np.frombuffer(buffer,dtype=dtypes[a['componentType']],count=a['count']*counts[a['type']],offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],counts[a['type']])
attrs={key:arr(i) for key,i in prim['attributes'].items()}
indices=arr(prim['indices']).reshape(-1,3)
v=attrs['POSITION'];q=np.array(doc['nodes'][0].get('rotation',[0,0,0,1]));u=q[:3];w=q[3]
world=v+2*w*np.cross(u,v)+2*np.cross(u,np.cross(u,v))
uniq,inv=np.unique(np.round(world*1e6).astype(np.int64),axis=0,return_inverse=True);tri=inv[indices]
edges=np.vstack([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]])
mat=coo_matrix((np.ones(len(edges),np.int8),(edges[:,0],edges[:,1])),shape=(len(uniq),len(uniq))).tocsr()
n,labels=connected_components(mat,directed=False);assert n==4
component=labels[tri[:,0]];assert np.all(labels[tri]==component[:,None])
# The physical plaque is the sole disconnected component fully below the
# exact visible gap. No cut-plane slicing, vertex welding, or reconstruction.
plaque_ids=[i for i in range(n) if (uniq[labels==i,1]/1e6).max()<-.73]
assert len(plaque_ids)==1
mask=np.isin(component,plaque_ids)
assert int(mask.sum())==4042 and int((~mask).sum())==175958
gap=float(world[indices[~mask].ravel(),1].min()-world[indices[mask].ravel(),1].max());assert gap>.06
print('COMPONENTS',n,'PLAQUE',int(mask.sum()),'DEVICE',int((~mask).sum()),'GAP',gap)
for stem,label,chosen in [('jade_chrono_talisman_equipped','Jade Chrono Talisman — Equipped Watch',~mask),('jade_chrono_talisman_plaque','Jade Chrono Talisman — Separated Decorative Plaque',mask)]:
 d=copy.deepcopy(doc);p=d['meshes'][0]['primitives'][0]
 faces=indices[chosen];vertices,invfaces=np.unique(faces,return_inverse=True);new_idx=invfaces.reshape(-1,3).astype('<u4').reshape(-1,1)
 payload=bytearray();views=[];accessors=[]
 def push(a,old,component_type,target):
  while len(payload)%4:payload.append(0)
  at=len(payload);data=a.tobytes();payload.extend(data);views.append({'buffer':0,'byteOffset':at,'byteLength':len(data),'target':target})
  ac={'bufferView':len(views)-1,'componentType':component_type,'count':int(len(a)),'type':old['type']}
  if old['type']=='VEC3' and 'min' in old:
   ac['min']=a.min(0).tolist();ac['max']=a.max(0).tolist()
  accessors.append(ac);return len(accessors)-1
 for key,i in prim['attributes'].items():
  sub=attrs[key][vertices];p['attributes'][key]=push(sub,doc['accessors'][i],doc['accessors'][i]['componentType'],34962)
  assert np.array_equal(sub[invfaces.reshape(-1,3)],attrs[key][faces])
 p['indices']=push(new_idx,doc['accessors'][prim['indices']],5125,34963)
 d['bufferViews']=views;d['accessors']=accessors
 geometry=stem+'_geometry.bin';d['buffers']=[{'uri':geometry,'byteLength':len(payload)}]
 d['nodes'][0]['name']=label;d['nodes'][0]['extras']['asset_id']=stem;d['nodes'][0]['extras']['asset_role']='capture_device_equipped_model' if not chosen[mask].all() else 'capture_device_decorative_plaque'
 d['meshes'][0]['name']=label+' — Exact Surface Subset';d['images'][0]['uri']='../jade_chrono_talisman_original_albedo.png'
 (out/geometry).write_bytes(payload);(out/(stem+'.gltf')).write_text(json.dumps(d,indent=2,ensure_ascii=False)+'\n')
 print(stem,'triangles',len(faces),'vertices',len(vertices),'geometry_sha256',hashlib.sha256(payload).hexdigest(),'world_y',float(world[vertices,1].min()),float(world[vertices,1].max()))
print('EXACT SOURCE FACE PARTITION PASS')

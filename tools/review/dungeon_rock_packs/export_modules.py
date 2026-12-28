"""Static, original OBJ topology/normal/UV extraction to standard external glTF.
No texture synthesis, no geometry replacement, no editing source masters."""
from pathlib import Path
from PIL import Image
import numpy as np,hashlib,json
root=Path('stage/assets/models/dungeons/original_rock_packs');root.mkdir(parents=True,exist_ok=True)
inventory=Path('inventory');manifest=[]
defs=[('Bee_Cave',0,'bee_honey_overhang'),('Cliff_and_Gorge_Town',1,'cliff_pagoda_rock'),('Cliff_and_Gorge_Town',4,'cliff_rock_balcony'),('Cliff_and_Gorge_Town',5,'cliff_rock_stairs'),('Cliff_and_Gorge_Town',2,'cliff_rock_winch'),('Snowbound_Village_Terrain_Set',1,'snow_crag_a'),('Snowbound_Village_Terrain_Set',5,'snow_crag_b'),('Snowbound_Village_Terrain_Set',24,'snow_curved_cliff'),('Snowbound_Village_Terrain_Set',13,'snow_crag_c'),('Snowbound_Village_Terrain_Set',16,'snow_crag_d')]
for family in sorted(set(a for a,_,_ in defs)):
 src=next(inventory.glob('*'+family+'*'));p=next((Path('original')/src.name).glob('*.png'));tx=family.lower()+'_atlas_4k.jpg'
 if not (root/tx).exists():
  im=Image.open(p).convert('RGB');im=im.resize((4096,4096),Image.Resampling.LANCZOS);im.save(root/tx,quality=96,subsampling=0,optimize=True)
 data=np.load(src/'source.npz');v=data['v'];uv=data['uv'];n=data['n'];f=data['f'];labels=data['face_labels']
 for _,comp,name in [a for a in defs if a[0]==family]:
  face=f[labels==comp]; unique,remap=np.unique(face.reshape(-1,3),axis=0,return_inverse=True)
  xyz=v[unique[:,0]];a=xyz.min(0);b=xyz.max(0);mid=(a+b)/2.;scale=float((b-a).max())
  pos=np.ascontiguousarray((xyz-mid)/scale,dtype='<f4')
  normal=np.ascontiguousarray(n[unique[:,2]],dtype='<f4')
  normal/=np.linalg.norm(normal,axis=1,keepdims=True).clip(1e-12)
  st=uv[unique[:,1]].copy();st[:,1]=1-st[:,1];st=np.ascontiguousarray(st,dtype='<f4')
  idx=np.ascontiguousarray(remap.reshape(-1),dtype='<u4')
  arr=[pos,normal,st,idx]
  vert=b''.join(t.tobytes() for t in arr[:3]); inds=idx.tobytes()
  (root/(name+'_vertices.bin')).write_bytes(vert);(root/(name+'_indices.bin')).write_bytes(inds)
  views=[];acc=[];offset=0
  for j,t in enumerate(arr):
   bv=1 if j==3 else 0;off=0 if j==3 else offset
   views.append(dict(buffer=bv,byteOffset=off,byteLength=t.nbytes,target=34963 if j==3 else 34962))
   row=dict(bufferView=j,componentType=5125 if j==3 else 5126,count=len(t),type=['VEC3','VEC3','VEC2','SCALAR'][j])
   if j==0:row.update(min=t.min(0).tolist(),max=t.max(0).tolist())
   if j==3:row.update(min=[0],max=[len(unique)-1])
   acc.append(row);offset+=t.nbytes
  gltf=dict(asset=dict(version='2.0',generator='Original source OBJ exact static module extraction'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name=name)],meshes=[dict(name=name,primitives=[dict(attributes=dict(POSITION=0,NORMAL=1,TEXCOORD_0=2),indices=3,material=0)])],materials=[dict(name='Source 8K atlas to shared 4K runtime',pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0.,roughnessFactor=.85))],images=[dict(uri=tx)],textures=[dict(source=0,sampler=0)],samplers=[dict(magFilter=9729,minFilter=9987,wrapS=33071,wrapT=33071)],accessors=acc,bufferViews=views,buffers=[dict(uri=name+'_vertices.bin',byteLength=len(vert)),dict(uri=name+'_indices.bin',byteLength=len(inds))])
  (root/(name+'.gltf')).write_text(json.dumps(gltf,separators=(',',':')))
  manifest.append(dict(module=name,source_family=family,source_component=comp,source_faces=len(face),native_vertices=len(unique),orig_bounds=[a.tolist(),b.tolist()],source_center=mid.tolist(),normalization=scale,local_dimensions=((b-a)/scale).tolist(),atlas=tx,source_atlas_sha256=hashlib.sha256(p.read_bytes()).hexdigest(),source_original_obj=next((Path('original')/src.name).glob('*.obj')).name))
  print(name,len(face),len(unique),round(len(vert)/1024**2,1),round(len(inds)/1024**2,1),flush=True)
Path('stage/source_module_manifest.json').write_text(json.dumps(manifest,indent=2))

"""Audit embedded glTF character texture decoding, texture bindings, UV indices and native source identity."""
import sys,json,struct,io,hashlib,pathlib
import numpy as np
from PIL import Image
ROOT=pathlib.Path(sys.argv[1]); manifest=json.load(open(sys.argv[2]))['results']; results={}
for path,expected in manifest.items():
    src=(ROOT/path).read_bytes()
    sha=hashlib.sha1(b'blob '+str(len(src)).encode()+b'\0'+src).hexdigest()
    errors=[]; notes=[]; images=[]; material_records=[]
    if sha!=expected['sha']: errors.append('source hash mismatch')
    n,t=struct.unpack_from('<II',src,12)
    g=json.loads(src[20:20+n]); bin=memoryview(src)[28+n:]
    for i, image in enumerate(g.get('images',[])):
        try:
            v=g['bufferViews'][image['bufferView']]
            data=bin[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
            im=Image.open(io.BytesIO(data)); im.load()
            dims=list(im.size); colors=im.convert('RGBA').resize((64,64)); a=np.asarray(colors)
            images.append(dict(index=i,name=image.get('name',''),format=im.format,width=dims[0],height=dims[1],mode=im.mode,sha256=hashlib.sha256(data).hexdigest(),mean_rgb=np.round(a[:,:,:3].mean(axis=(0,1)),2).tolist(),alpha_range=[int(a[:,:,3].min()),int(a[:,:,3].max())]))
            if len(data)==0 or min(dims)<4: notes.append(f'image {i}: very small texture {dims}')
        except Exception as e: errors.append(f'image {i} failed decode: {e}')
    used=set()
    for mi,m in enumerate(g.get('meshes',[])):
        for pi,p in enumerate(m['primitives']):
            idx=p.get('material',None)
            if idx is None: notes.append(f'mesh {mi}/{pi}: no explicit material');continue
            used.add(idx)
            if idx>=len(g.get('materials',[])): errors.append(f'missing material {idx}');continue
            mat=g['materials'][idx]; pbr=mat.get('pbrMetallicRoughness',{}); links={}
            for k,v in [('albedo',pbr.get('baseColorTexture')),('metallic_roughness',pbr.get('metallicRoughnessTexture')),('normal',mat.get('normalTexture')),('occlusion',mat.get('occlusionTexture')),('emissive',mat.get('emissiveTexture'))]:
                if v is None: continue
                try:
                    ti=v['index']; tex=g['textures'][ti]; source=tex['source']; assert 0<=source<len(g['images'])
                    uv=v.get('extensions',{}).get('KHR_texture_transform',{}).get('texCoord',v.get('texCoord',0))
                    accessor=g['accessors'][p['attributes'][f'TEXCOORD_{uv}']]
                    assert accessor['count']==g['accessors'][p['attributes']['POSITION']]['count']
                    bv=g['bufferViews'][accessor['bufferView']]
                    dt={5126:'<f4',5123:'<u2',5121:'u1'}[accessor['componentType']]
                    arr=np.ndarray((accessor['count'],2),dtype=dt,buffer=bin,offset=bv.get('byteOffset',0)+accessor.get('byteOffset',0),strides=(bv.get('byteStride',np.dtype(dt).itemsize*2),np.dtype(dt).itemsize))
                    assert np.isfinite(arr).all()
                    links[k]=dict(image=source,uv_set=uv,uv_min=np.round(arr.min(axis=0),6).tolist(),uv_max=np.round(arr.max(axis=0),6).tolist())
                except Exception as e: errors.append(f'mesh {mi}/{pi} {k}: invalid binding/UV: {e}')
            material_records.append(dict(mesh=mi,primitive=pi,material=idx,name=mat.get('name',''),bindings=links,base_color=pbr.get('baseColorFactor',[1,1,1,1]),metallic=pbr.get('metallicFactor',1),roughness=pbr.get('roughnessFactor',1),alpha=mat.get('alphaMode','OPAQUE'),double_sided=mat.get('doubleSided',False)))
    results[path]=dict(sha=sha,images=images,primitives=material_records,errors=errors,notes=notes,visual='pending')
    print(path,len(images),'images',len(material_records),'primitives',errors,notes,flush=True)
json.dump(dict(scope='33 authored source GLBs, pinned to exact main blobs; CPU decode and UV/material binding checks, not visual surface certification',results=results),open(sys.argv[3],'w'),indent=2)
sys.exit(any(r['errors'] for r in results.values()))

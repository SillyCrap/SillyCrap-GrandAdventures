import struct,json,pathlib,hashlib,sys
source=pathlib.Path(sys.argv[1])
label=sys.argv[2]
out=pathlib.Path(sys.argv[3])
out.mkdir(parents=True,exist_ok=True)
raw=source.read_bytes()
n,chunk=struct.unpack_from('<II',raw,12)
assert chunk==0x4e4f534a
data=json.loads(raw[20:20+n]); bin_size,bin_type=struct.unpack_from('<II',raw,20+n)
assert bin_type==0x004e4942
blob=raw[28+n:28+n+bin_size]; assert len(blob)==bin_size
assert len(data['images'])==1 and len(data['buffers'])==1
image=data['images'][0]
idx=image['bufferView']; assert idx==len(data['bufferViews'])-1
view=data['bufferViews'][idx]
start=view.get('byteOffset',0); end=start+view['byteLength']
assert 0 <= len(blob)-end <= 3 and not any(blob[end:]) and all(v.get('byteOffset',0)+v['byteLength']<=start for v in data['bufferViews'][:-1])
texture=blob[start:end]; geometry=blob[:start]
assert image['mimeType']=='image/png'
tex_name=source.stem+'_original_albedo.png'
bin_name=source.stem+'_geometry.bin'
image.pop('bufferView')
image.pop('mimeType')
image['uri']=tex_name
image['name']=label+' — Original 2K Color'
data['bufferViews'].pop()
data['buffers'][0]={'uri':bin_name,'byteLength':len(geometry)}
(out/tex_name).write_bytes(texture)
(out/bin_name).write_bytes(geometry)
(out/(source.stem+'.gltf')).write_text(json.dumps(data,indent=2,ensure_ascii=False)+'\n')
# prove byte parity for each exact raw GLB segment, and all geometry accessors remain unchanged.
assert (out/tex_name).read_bytes()==texture
assert (out/bin_name).read_bytes()==geometry
original=json.loads(raw[20:20+n])
assert data['accessors']==original['accessors']
assert data['materials']==original['materials']
assert data['meshes']==original['meshes']
assert data['bufferViews']==original['bufferViews'][:-1]
print('LOSSLESS_PARITY',len(texture),len(geometry),hashlib.sha256(texture).hexdigest(),hashlib.sha256(geometry).hexdigest())

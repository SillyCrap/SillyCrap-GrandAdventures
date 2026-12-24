import struct,json,pathlib,hashlib,sys
source=pathlib.Path(sys.argv[1]); label=sys.argv[2]; out=pathlib.Path(sys.argv[3]); out.mkdir(parents=True,exist_ok=True)
raw=source.read_bytes(); n,chunk=struct.unpack_from('<II',raw,12); assert chunk==0x4e4f534a
original=json.loads(raw[20:20+n]); data=json.loads(raw[20:20+n]); bin_size,bin_type=struct.unpack_from('<II',raw,20+n); assert bin_type==0x004e4942
blob=raw[28+n:28+n+bin_size]; assert len(blob)==bin_size
assert len(data['images'])==1 and len(data['buffers'])==1
image=data['images'][0]; idx=image['bufferView']; assert idx==len(data['bufferViews'])-1
view=data['bufferViews'][idx]; start=view.get('byteOffset',0); end=start+view['byteLength']
assert 0<=len(blob)-end<=3 and not any(blob[end:]); assert all(v.get('byteOffset',0)+v['byteLength']<=start for v in data['bufferViews'][:-1])
texture=blob[start:end]; geometry=blob[:start]; assert image['mimeType']=='image/png'
tex_name=source.stem+'_original_albedo.png'; image.pop('bufferView'); image.pop('mimeType'); image['uri']=tex_name; image['name']=label+' — Original 2K Color'
data['bufferViews'].pop(); data['buffers']=[]
# Partition only at existing aligned bufferView boundaries. Reconstruct all bytes in order,
# retaining exact vertex/normal/UV/index byte content and standard glTF accessors.
limit=8000000
cuts=[0]
for v in data['bufferViews']:
 offset=v.get('byteOffset',0); endv=offset+v['byteLength']
 if endv-cuts[-1]>limit:
  assert offset>cuts[-1] and offset%4==0
  cuts.append(offset)
 assert endv-cuts[-1]<=limit
cuts.append(start)
payloads=[]
for i,(a,b) in enumerate(zip(cuts,cuts[1:])):
 name=source.stem+('_geometry.bin' if len(cuts)==2 else f'_geometry_{i}.bin')
 payload=geometry[a:b]; (out/name).write_bytes(payload); data['buffers'].append({'uri':name,'byteLength':len(payload)})
 payloads.append((out/name).read_bytes())
for i,v in enumerate(data['bufferViews']):
 old=original['bufferViews'][i]; offset=old.get('byteOffset',0)
 buffer=next(b for b in range(len(cuts)-1) if cuts[b]<=offset<cuts[b+1])
 v['buffer']=buffer; v['byteOffset']=offset-cuts[buffer]
 assert payloads[buffer][v['byteOffset']:v['byteOffset']+v['byteLength']]==blob[offset:offset+old['byteLength']]
assert b''.join(payloads)==geometry
(out/tex_name).write_bytes(texture); assert (out/tex_name).read_bytes()==texture
assert data['accessors']==original['accessors'];assert data['materials']==original['materials'];assert data['meshes']==original['meshes']
(out/(source.stem+'.gltf')).write_text(json.dumps(data,indent=2,ensure_ascii=False)+'\n')
print('LOSSLESS_PARITY',len(texture),len(geometry),hashlib.sha256(texture).hexdigest(),hashlib.sha256(geometry).hexdigest(),'buffer lengths',[len(p) for p in payloads])

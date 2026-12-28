"""Losslessly externalize compact source-derived gate geometry, reuse original committed PBR atlas files. python script.py compact.glb original_atlas_dir output_dir"""
import pathlib,sys,struct,json,hashlib,copy
src,original_atlas,dst=map(pathlib.Path,sys.argv[1:4]);dst.mkdir(parents=True,exist_ok=True)
b=src.read_bytes();sha=lambda v:hashlib.sha256(v).hexdigest()
assert sha(b)=='da98d7614eefc81d694f9a2b8828bb19dcd2d0cc630ed814e6e11aa856834129'
magic,version,length=struct.unpack_from('<4sII',b);assert magic==b'glTF' and version==2 and length==len(b)
jl,tag=struct.unpack_from('<II',b,12);assert tag==0x4e4f534a
srcj=json.loads(b[20:20+jl]);j=copy.deepcopy(srcj)
bl,tag=struct.unpack_from('<II',b,20+jl);assert tag==0x004e4942
binary=b[28+jl:28+jl+bl];assert len(binary)==bl
assert len(j['buffers'])==1 and len(j['bufferViews'])==9 and len(j['images'])==3
assert {v['bufferView'] for v in j['accessors']}==set(range(6))
assert {v['bufferView'] for v in j['images']}==set(range(6,9))
geom_end=max(v.get('byteOffset',0)+v['byteLength'] for v in j['bufferViews'][:6])
assert geom_end==j['bufferViews'][6]['byteOffset']
names={'HiddenPaifang_Normal':'hidden_paifang_normal.png','HiddenPaifang_BaseColor':'hidden_paifang_albedo.png','HiddenPaifang_Roughness':'hidden_paifang_metallic_roughness.png'}
atlas={}
for image in j['images']:
 view=j['bufferViews'][image['bufferView']]
 d=binary[view['byteOffset']:view['byteOffset']+view['byteLength']]
 f=names[image['name']]
 assert d==(original_atlas/f).read_bytes(),f
 image['uri']=f;del image['bufferView'];atlas[f]={'bytes':len(d),'sha256':sha(d)}
geom=dst/'compact_paifang.bin';geom.write_bytes(binary[:geom_end])
j['bufferViews']=j['bufferViews'][:6];j['buffers'][0]={'uri':geom.name,'byteLength':geom_end}
out=dst/'compact_paifang.gltf';out.write_text(json.dumps(j,indent=2)+'\n')
assert all(j[k]==srcj[k] for k in srcj if k not in ('images','buffers','bufferViews'))
print(json.dumps({'source_sha256':sha(b),'source_bytes':len(b),'geometry_sha256':sha(geom.read_bytes()),'geometry_bytes':geom_end,'gltf_sha256':sha(out.read_bytes()),'exact_reused_atlases':atlas},indent=2))

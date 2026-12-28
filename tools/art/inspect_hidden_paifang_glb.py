"""Read embedded GLB chunks and verify real geometry and mapped PBR texture binding."""
from pathlib import Path
import json,struct,sys,io
from PIL import Image
p=Path(sys.argv[1]);b=p.read_bytes()
magic,version,length=struct.unpack_from("<4sII",b)
assert magic==b"glTF" and version==2 and length==len(b)
jl,tag=struct.unpack_from("<II",b,12);assert tag==0x4E4F534A
j=json.loads(b[20:20+jl])
bl,tag=struct.unpack_from("<II",b,20+jl);assert tag==0x004E4942
binary=b[28+jl:28+jl+bl]
assert len(j["meshes"])==1
primitive=j["meshes"][0]["primitives"][0]
assert len(j["meshes"][0]["primitives"])==1
mat=j["materials"][primitive["material"]];pbr=mat["pbrMetallicRoughness"]
binding={k:v for k,v in [("base",pbr.get("baseColorTexture")),("roughness",pbr.get("metallicRoughnessTexture")),("normal",mat.get("normalTexture"))]}
assert all(binding.values())
views=j["bufferViews"];textures=j["textures"];images=j["images"];ac=j["accessors"]
metrics={}
for key,v in binding.items():
 ti=textures[v["index"]];im=images[ti["source"]];view=views[im["bufferView"]];offset=view.get("byteOffset",0);data=binary[offset:offset+view["byteLength"]]
 with Image.open(io.BytesIO(data)) as image:
  metrics[key]={"image":im.get("name"),"size":image.size,"mode":image.mode,"byte_length":len(data),"texcoord":v.get("texCoord",0),"extrema":image.getextrema()}
  assert image.size[0]>=2048 and image.size[1]>=2048
  assert isinstance(metrics[key]["extrema"],tuple)
 assert f'TEXCOORD_{v.get("texCoord",0)}' in primitive["attributes"]
assert len({v["texcoord"] for v in metrics.values()})==1
assert "TANGENT" in primitive["attributes"] and "NORMAL" in primitive["attributes"]
assert "TEXCOORD_0" in primitive["attributes"] and "TEXCOORD_1" in primitive["attributes"]
print(json.dumps({"bytes":len(b),"triangle_count":ac[primitive["indices"]]["count"]//3,"vertices":ac[primitive["attributes"]["POSITION"]]["count"],"attributes":primitive["attributes"],"material":mat.get("name"),"bounds_min":ac[primitive["attributes"]["POSITION"]]["min"],"bounds_max":ac[primitive["attributes"]["POSITION"]]["max"],"embedded_pbr":metrics},indent=2))

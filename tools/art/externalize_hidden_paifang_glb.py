"""Losslessly externalize the reviewed Paifang GLB to standard glTF 2.0.
This deliberately handles the exact static asset's simple contiguous view
layout, fails closed if it changes, and never re-encodes image bytes. The
original GLB remains untouched. Run: python this.py <verified.glb> <outdir>.
"""
import pathlib,sys,struct,json,hashlib,base64,copy
src,dst=map(pathlib.Path,sys.argv[1:3]);dst.mkdir(parents=True,exist_ok=True)
b=src.read_bytes()
sha=lambda blob:hashlib.sha256(blob).hexdigest()
expected="ad4c42477d78c6033ccb8cffbe8827db31fb8ba2ec90e00e31a691e0df75a9d7"
assert sha(b)==expected,"Unexpected source GLB; review separately"
magic,version,length=struct.unpack_from("<4sII",b)
assert magic==b"glTF" and version==2 and length==len(b)
jl,tag=struct.unpack_from("<II",b,12);assert tag==0x4E4F534A
original=json.loads(b[20:20+jl]);j=copy.deepcopy(original)
bl,tag=struct.unpack_from("<II",b,20+jl);assert tag==0x004E4942
binary=b[28+jl:28+jl+bl];assert len(binary)==bl and 28+jl+bl==len(b)
assert len(j["buffers"])==1 and j["buffers"][0]["byteLength"]==bl
assert len(j["bufferViews"])==9 and len(j["images"])==3
assert "extensions" not in j and "extensionsUsed" not in j
assert all("sparse" not in a for a in j["accessors"])
geom_views={a["bufferView"] for a in j["accessors"]}
image_views={i["bufferView"] for i in j["images"]}
assert geom_views==set(range(6)) and image_views==set(range(6,9))
assert all(v["buffer"]==0 for v in j["bufferViews"])
geom_end=max(v.get("byteOffset",0)+v["byteLength"] for v in j["bufferViews"][:6])
assert geom_end==j["bufferViews"][6]["byteOffset"]==10_212_744
file_names={"HiddenPaifang_Normal":"hidden_paifang_normal.png","HiddenPaifang_BaseColor":"hidden_paifang_albedo.png","HiddenPaifang_Roughness":"hidden_paifang_metallic_roughness.png"}
extracts={}
for image in j["images"]:
 view=j["bufferViews"][image["bufferView"]]
 image_blob=binary[view["byteOffset"]:view["byteOffset"]+view["byteLength"]]
 assert image_blob.startswith(bytes.fromhex("89504e470d0a1a0a")) and image["mimeType"]=="image/png"
 fname=file_names[image["name"]]
 path=dst/fname;path.write_bytes(image_blob)
 image["uri"]=fname
 # For URI image, no bufferView. MIME remains valid and no payload changes.
 del image["bufferView"]
 extracts[fname]={"bytes":len(image_blob),"sha256":sha(image_blob),"original_buffer_view":view}
geometry=dst/"hidden_paifang.bin";geometry.write_bytes(binary[:geom_end])
j["bufferViews"]=j["bufferViews"][:6]
j["buffers"][0]={"uri":geometry.name,"byteLength":geom_end}
gltf=dst/"hidden_paifang.gltf";gltf.write_text(json.dumps(j,indent=2)+"\n")
# Verify exact untouched fields and embedded geometry, indices, UV and material references.
external=json.loads(gltf.read_text())
assert all(external[k]==original[k] for k in original if k not in ("buffers","bufferViews","images"))
assert external["bufferViews"]==original["bufferViews"][:6]
assert geometry.read_bytes()==binary[:geom_end]
for idx,image in enumerate(external["images"]):
 assert {k:v for k,v in image.items() if k!="uri"}=={k:v for k,v in original["images"][idx].items() if k!="bufferView"}
 assert sha((dst/image["uri"]).read_bytes())==extracts[image["uri"]]["sha256"]
report={"scope":"Exact lossless standard glTF URI externalization, original GLB preserved",
 "source_glb_sha256":sha(b),"source_glb_bytes":len(b),"geometry_bytes":geom_end,"geometry_sha256":sha(geometry.read_bytes()),"unchanged_fields":[k for k in original if k not in ("buffers","bufferViews","images")],
 "image_extraction":extracts,"files":{p.name:{"bytes":p.stat().st_size,"sha256":sha(p.read_bytes()),"base64_bytes":((p.stat().st_size+2)//3)*4} for p in sorted(dst.iterdir()) if p.is_file()}}
print(json.dumps(report,indent=2))

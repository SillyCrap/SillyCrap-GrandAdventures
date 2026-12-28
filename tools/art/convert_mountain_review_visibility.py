"""Blender 4.3 review compatibility only: preserve native mesh bytes, drop
KHR_node_visibility extension unsupported by its importer, and remove mesh
reference from explicitly invisible native nodes. No production asset mutation."""
import pathlib,struct,json,sys
src,dst=map(pathlib.Path,sys.argv[1:3]);b=src.read_bytes()
jl,tag=struct.unpack_from("<II",b,12);assert tag==0x4e4f534a
j=json.loads(b[20:20+jl]);binary=b[20+jl:]
hidden=[]
for i,n in enumerate(j["nodes"]):
 ext=n.get("extensions",{});vis=ext.pop("KHR_node_visibility",None)
 if vis and not vis.get("visible",True):
  if "mesh" in n:hidden.append((i,n.get("name")));n.pop("mesh")
 if ext=={}:n.pop("extensions",None)
for k in ["extensionsUsed","extensionsRequired"]:
 if "KHR_node_visibility" in j.get(k,[]):j[k].remove("KHR_node_visibility")
encoded=json.dumps(j,separators=(",",":")).encode();encoded+=b" " * ((-len(encoded))%4)
dst.write_bytes(struct.pack("<4sII",b"glTF",2,20+len(encoded)+len(binary))+struct.pack("<II",len(encoded),0x4e4f534a)+encoded+binary)
print("Native hidden meshes omitted",len(hidden));print("Original geometry binary byte-exact retained",len(binary))

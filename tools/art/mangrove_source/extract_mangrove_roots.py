"""Select the original named stilt_roots node without moving/rescaling/reconstructing any source geometry."""
import json,sys,pathlib,hashlib
root=pathlib.Path(sys.argv[1]);p=root/'mangrove-tree.gltf';d=json.loads(p.read_text())
node=next(n for n in d['nodes'] if n['name']=='stilt_roots');mesh=d['meshes'][node['mesh']]
assert mesh['name']=='stilt_roots'
assert len(mesh['primitives'])==1 and mesh['primitives'][0]['material']==0
assert d['accessors'][mesh['primitives'][0]['indices']]['count']//3==10284
assert d['materials'][0]['name']=='mangrove_bark'
node['mesh']=0
d['nodes']=[node];d['meshes']=[mesh];d['scenes']=[{'name':'Original stilt roots only','nodes':[0]}];d['scene']=0
d['materials']=d['materials'][:1];d['textures']=d['textures'][:2];d['images']=d['images'][:2]
# Same entire buffer and per-view/accessor references: exact source position/index/UV/color/normal/custom wind bytes.
(root/'mangrove-stilt-roots.gltf').write_text(json.dumps(d,indent=2))
print("root node original transform",node)

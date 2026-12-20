"""Pack a single embedded, extension-free GLB without obsolete editing buffers."""
import copy,json,struct,sys
from pathlib import Path
raw=Path(sys.argv[1]).read_bytes()
n,=struct.unpack_from('<I',raw,12)
g=json.loads(raw[20:20+n]);old=raw[28+n:]
assert len(g['buffers'])==1 and not g.get('extensionsUsed')
refs=[]
for mesh in g['meshes']:
    for prim in mesh['primitives']:
        if 'indices' in prim:refs.append((prim,'indices'))
        refs.extend((prim['attributes'],key) for key in prim['attributes'])
        for target in prim.get('targets',[]):
            refs.extend((target,key) for key in target)
for a in g['animations']:
    # Remove obsolete samplers as well as obsolete buffers from retargets.
    keep=sorted({ch['sampler'] for ch in a['channels']})
    pairs={old:i for i,old in enumerate(keep)}
    a['samplers']=[a['samplers'][i] for i in keep]
    for ch in a['channels']:ch['sampler']=pairs[ch['sampler']]
    for sampler in a['samplers']:
        refs.extend(((sampler,'input'),(sampler,'output')))
for skin in g['skins']:
    if 'inverseBindMatrices' in skin:refs.append((skin,'inverseBindMatrices'))
access=sorted({parent[key] for parent,key in refs})
idx={old:i for i,old in enumerate(access)}
for parent,key in refs:parent[key]=idx[parent[key]]
g['accessors']=[g['accessors'][a] for a in access]
views=[]
for a in g['accessors']:
    if 'bufferView' in a:views.append((a,'bufferView'))
    if 'sparse' in a:
        views.extend(((a['sparse']['indices'],'bufferView'),(a['sparse']['values'],'bufferView')))
for i in g['images']:
    if 'bufferView' in i:views.append((i,'bufferView'))
indices=sorted({parent[key] for parent,key in views})
vidx={old:i for i,old in enumerate(indices)}
for parent,key in views:parent[key]=vidx[parent[key]]
g['bufferViews']=[copy.deepcopy(g['bufferViews'][i]) for i in indices]
out=bytearray()
for view in g['bufferViews']:
    out.extend(bytes(-len(out)%4))
    start=view.get('byteOffset',0)
    view['byteOffset']=len(out)
    out.extend(old[start:start+view['byteLength']])
g['buffers'][0]['byteLength']=len(out)
out.extend(bytes(-len(out)%4))
blob=json.dumps(g,separators=(',',':')).encode()
blob+=b' '*(-len(blob)%4)
Path(sys.argv[2]).write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(blob)+len(out),len(blob),b'JSON')+blob+
    struct.pack('<I4s',len(out),b'BIN\0')+out)
print(len(raw),"->",28+len(blob)+len(out),"bytes; retained views",len(indices))

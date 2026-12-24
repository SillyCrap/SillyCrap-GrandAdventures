"""Compact generated Thunderhorn buffers into a native-ready glTF directory.
Usage: python compact_thunderhorn.py <generated_dir> <target_rig_dir>
Geometry and albedo remain referenced from the target rig directory's parent.
"""
import pathlib,json,sys
p=pathlib.Path(sys.argv[1]);doc=json.loads(next(p.glob("*.gltf")).read_text());n=2;orig=doc['buffers'];new=orig[:n];out=pathlib.Path(sys.argv[2]);out.mkdir(exist_ok=True,parents=True)
parts=[bytearray()]; mapping={}
for i,b in enumerate(orig[n:],n):
 raw=(p/b['uri']).read_bytes()
 if len(parts[-1])+len(raw)+3>6*1024*1024:parts.append(bytearray())
 dest=parts[-1]
 while len(dest)%4:dest.append(0)
 mapping[i]=(len(parts)-1+n,len(dest));dest.extend(raw)
for v in doc['bufferViews']:
 if v['buffer']<n:continue
 j,off=mapping[v['buffer']];v['buffer']=j;v['byteOffset']=v.get('byteOffset',0)+off
for i,b in enumerate(parts):
 name=f'thunderhorn_bellwraith_rig_native_{i:02}.bin';(out/name).write_bytes(b);new.append({'uri':name,'byteLength':len(b)})
for oldidx,(newidx,off) in mapping.items():
 raw=(p/orig[oldidx]['uri']).read_bytes();assert parts[newidx-n][off:off+len(raw)]==raw
doc['buffers']=new;(out/'thunderhorn_bellwraith_rig.gltf').write_text(json.dumps(doc,indent=2))

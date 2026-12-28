"""Relocate only image URIs to exact byte-identical existing texture paths."""
import json,hashlib,sys
from pathlib import Path
s,prior,master,pack,log=map(Path,sys.argv[1:])
p=s/'station_shell_rebuilt.gltf';j=json.loads(p.read_text())
existing={'station_source_color.jpg':('station_station_color.jpg',master)}
for name in ['station_refined_normal.png','station_refined_roughness.png','roof_tile_matched.png','roof_tile_matched_n.png','pump_a.png','pump_b.png']:
 existing[name]=(name,prior/name)
for name in ['cobbles.png','cobbles_n.png','timber.png','timber_n.png']:
 existing[name]=('../../textures/painted/'+name,pack/name)
new=[];reuse=[]
for img in j['images']:
 uri=img['uri'];f=s/uri
 if uri not in existing:new.append(uri);continue
 target,ref=existing[uri];assert f.read_bytes()==ref.read_bytes(),uri
 dst=s/target
 if dst!=f:dst.parent.mkdir(parents=True,exist_ok=True);f.replace(dst)
 img['uri']=target;reuse.append((target,hashlib.sha256(dst.read_bytes()).hexdigest()))
p.write_text(json.dumps(j,indent=2)+'\n');log.write_text(json.dumps(reuse,indent=2)+'\n')
print('reused',len(reuse),'new',new)

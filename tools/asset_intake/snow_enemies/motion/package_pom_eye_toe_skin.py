"""Pack exact standard glTF toe-skin buffer views into two small files.
No geometry, weight values or animation data changed.
Usage: python package_pom_eye_toe_skin.py path/to/pom_eye.gltf
"""
import pathlib,json,sys
p=pathlib.Path(sys.argv[1]);d=json.loads(p.read_text());i=next(k for k,b in enumerate(d['buffers'])if b['uri']=='pom_eye_toe_skin.bin');raw=(p.parent/d['buffers'][i]['uri']).read_bytes();views=[v for v in d['bufferViews'] if v['buffer']==i];split=views[2]['byteOffset'];assert split%4==0;new=len(d['buffers']);d['buffers'][i]={'uri':'pom_eye_toe_skin_00.bin','byteLength':split};d['buffers'].append({'uri':'pom_eye_toe_skin_01.bin','byteLength':len(raw)-split});
for v in views:
 if v['byteOffset']>=split:v['buffer']=new;v['byteOffset']-=split
(p.parent/'pom_eye_toe_skin_00.bin').write_bytes(raw[:split]);(p.parent/'pom_eye_toe_skin_01.bin').write_bytes(raw[split:]);p.write_text(json.dumps(d,separators=(',',':')))

"""Retime exact Queen source's idle curve without rebuilding its mesh."""
import json,struct,sys
from pathlib import Path
src=Path(sys.argv[1]).read_bytes(); out=Path(sys.argv[2])
ln,typ=struct.unpack_from('<I4s',src,12); off=20+ln
d=json.loads(src[20:off]); b=bytearray(src[off+8:])
a=d['animations'][0]; assert a['name']=='idle' and len(a['channels'])==4
indices={s['input'] for s in a['samplers']}; assert len(indices)==1
for i in indices:
 acc=d['accessors'][i]; view=d['bufferViews'][acc['bufferView']]
 assert acc['type']=='SCALAR' and acc['componentType']==5126
 o=view.get('byteOffset',0)+acc.get('byteOffset',0); n=acc['count']
 t=struct.unpack_from('<'+'f'*n,b,o); assert abs(t[-1]-1/6)<1e-6
 f=6/14
 struct.pack_into('<'+'f'*n,b,o,*[v*f for v in t])
 for field in ('min','max'):acc[field]=[v*f for v in acc[field]]
lines=json.dumps(d,separators=(',',':')).encode(); lines+=b' '*((-len(lines))%4)
out.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(lines)+len(b),len(lines),b'JSON')+lines+struct.pack('<I4s',len(b),b'BIN\0')+b)

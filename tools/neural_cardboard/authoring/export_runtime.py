"""Preserve exact aligned-card model/photo bytes in texture-oriented layout."""
from pathlib import Path
import sys,json,hashlib
import numpy as np
from PIL import Image
R=Path(__file__).parent; OUT=Path(sys.argv[1]);OUT.mkdir(parents=True,exist_ok=True)
z=np.load(R/'weights.npz')
shapes={}; hashes={}; lines=[]
for kind,n in [('G',4),('C',3)]:
 for i in range(n):
  w=z[f'{kind}W{i}'];b=z[f'{kind}B{i}'];I,O=w.shape; groups=(I+3)//4
  # Each destination row contains packed vec4 input weights and one bias texel.
  a=np.zeros((O,groups+1,4),dtype='<f4')
  a[:,:groups,:]=np.pad(w.T,( (0,0),(0,groups*4-I))).reshape(O,groups,4)
  a[:,groups,0]=b
  key=f'{kind.lower()}{i}';p=OUT/(key+'.bin');p.write_bytes(a.tobytes())
  shapes[key]=[groups+1,O,'RGBAF'];hashes[key]=hashlib.sha256(a.tobytes()).hexdigest()
  lines.append(f'// {key}: inputs {I}, outputs {O}, weight groups {groups}, bias {groups}')
cards=[]; descriptors=[]
for k in (1,2,3):
 a=np.asarray(Image.open(R/f'Card_{k}.png').convert('RGBA'),dtype=np.uint8)
 assert a.shape==(192,192,4)
 key=f'card_{k}';(OUT/(key+'.bin')).write_bytes(a.tobytes())
 shapes[key]=[192,192,'RGBA8'];hashes[key]=hashlib.sha256(a.tobytes()).hexdigest()
 descriptors.append(np.asarray(Image.fromarray(a,'RGBA').resize((4,4),Image.Resampling.BOX),dtype=np.uint8))
global_photo=np.stack(descriptors).reshape(12,4,4)
(OUT/'descriptor.bin').write_bytes(global_photo.tobytes())
shapes['descriptor']=[4,12,'RGBA8'];hashes['descriptor']=hashlib.sha256(global_photo.tobytes()).hexdigest()
(OUT/'resource_map.json').write_text(json.dumps({'shapes':shapes,'hashes':hashes},indent=2))
meta=json.loads((R/'reference_cards.json').read_text());bounds=z['bounds']
def f(v):return format(float(v),'.10g')+('.0' if float(v).is_integer() else '')
def vec(a):return f'vec{len(a)}('+','.join(f(x) for x in a)+')'
def select(name,values):
 typ='float' if np.isscalar(values[0]) else f'vec{len(values[0])}'
 lines.append(f'{typ} {name}(int k) {{')
 for i,v in enumerate(values):
  lines.append(('    if(k==%d)return '%i if i<2 else '    return ')+(f(v) if np.isscalar(v) else vec(v))+';')
 lines.append('}')
select('box_min',bounds[:,0]);select('box_max',bounds[:,1]);select('photo_center',[m['center'] for m in meta]);select('photo_dir',[m['view_direction'] for m in meta]);select('photo_scale',[m['ortho_scale'] for m in meta])
crop=[]
for m in meta:
 b=m['orthographic_bounds'];crop.append(np.array([max(0,int((b[0]-.025)*384)),max(0,int((b[1]-.025)*384)),min(384,int((b[2]+.025)*384)),min(384,int((b[3]+.025)*384))])/384.)
select('photo_crop',crop)
(OUT/'metadata.gdshaderinc').write_text('\n'.join(lines)+'\n')
print(json.dumps({'shapes':shapes,'hashes':hashes},indent=2))

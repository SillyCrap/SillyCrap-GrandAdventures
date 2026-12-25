import bpy, numpy as np, json, struct, hashlib,argparse,sys, math
from mathutils import Vector
from PIL import Image,ImageDraw
from pathlib import Path
parser=argparse.ArgumentParser()
parser.add_argument('--asset',default='tarot_04_tyrant_sergeant_cheeks_rigged.glb')
parser.add_argument('--texture',default=None)
parser.add_argument('--out',default='tarot4_poses.png')
a=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
if a.texture is None:
 a.texture=str(next(Path('source').glob('**/*.png')))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps=30
bpy.ops.import_scene.gltf(filepath=a.asset)
s=bpy.context.scene;s.render.fps=30
m=next(o for o in s.objects if o.type=='MESH')
arm=next(o for o in s.objects if o.type=='ARMATURE')
N=len(m.data.vertices)
print('REIMPORT',N,len(m.data.polygons),len(arm.data.bones),flush=True)
assert len(m.data.polygons)==360000 and len(arm.data.bones)==71
assert all(v.groups and abs(sum(g.weight for g in v.groups)-1)<1e-4 for v in m.data.vertices)
names={b.name for b in arm.data.bones}
for side in ('l','r'):
 for n in ('wing_upper','wing_fore','wing_wrist','thigh','shin','hock','foot','toe_hallux','claw_forward_outer','claw_forward_inner','claw_lateral','claw_hallux','primary_01_02','primary_05_02','jacket_flap','jacket_hem'):
  assert n+'_'+side in names
assert {"root","pelvis","spine","chest","neck","head","upper_beak","jaw","tail_01","tail_02","tail_central","tail_inner_l","tail_outer_r"}<=names
loops=m.data.uv_layers.active.data
UV=np.zeros((N,2),np.float32)
for l in m.data.loops:UV[l.vertex_index]=loops[l.index].uv[:]
tex_orig=np.asarray(Image.open(a.texture).convert('RGB'))
tex=tex_orig[np.clip(((1-UV[:,1])*(tex_orig.shape[0]-1)).astype(int),0,tex_orig.shape[0]-1),np.clip((UV[:,0]*(tex_orig.shape[1]-1)).astype(int),0,tex_orig.shape[1]-1)]
def vertices(mesh):
 x=np.empty(N*3,np.float32);mesh.vertices.foreach_get('co',x);return x.reshape(-1,3)
v=vertices(m.data);ed=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',ed);ed=ed.reshape(-1,2)
def lens(a):return np.linalg.norm(a[ed[:,1]]-a[ed[:,0]],axis=1)
orig=lens(v);keep=orig>1e-5
for t in arm.animation_data.nla_tracks:t.mute=True
arm.animation_data.action=None
out=np.full((1800,2000,3),[31,36,41],np.uint8)
def plot(co,row,col,side):
 co=np.asarray([list(m.matrix_world @ Vector(x)) for x in co])
 # Native Blender reimport has Z up and face -Y.
 scale=240
 xx=co[:,1] if side else co[:,0];depth=co[:,0] if side else -co[:,1]
 X=(xx*scale+250+col*500).astype(int)
 Y=((1.68-co[:,2])*scale+30+row*440).astype(int)
 order=np.argsort(depth);ok=(X[order]>=0)&(X[order]<out.shape[1])&(Y[order]>=0)&(Y[order]<out.shape[0]);order=order[ok]
 out[Y[order],X[order]]=tex[order]
total_bad=0;worst=0;results={}
for j,name in enumerate(('idle','walk')):
 act=next(a_ for a_ in bpy.data.actions if a_.name.startswith(name+'_') or a_.name==name)
 arm.animation_data.action=act
 start,end=map(round,act.frame_range);assert (start,end)==(1,60 if name=='idle' else 30)
 metrics=[];feet={k:[] for k in ('foot_l','foot_r','toe_forward_outer_l','toe_forward_outer_r')};wings={k:[] for k in ('wing_wrist_l','wing_wrist_r')}
 for i,f in enumerate(np.linspace(start,end,17)):
  s.frame_set(int(f));bpy.context.view_layer.update()
  ob=m.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=ob.to_mesh();p=vertices(mesh);ob.to_mesh_clear()
  ratio=lens(p)[keep]/orig[keep];newlen=lens(p)[keep];severe=(ratio>2)&(newlen-orig[keep]>.01)
  total_bad+=int(severe.sum());worst=max(worst,float(ratio.max()))
  metrics.append((int(f),float(np.percentile(ratio,99)),int(severe.sum()),float(ratio.max())))
  if severe.any():
   xyz=v[ed[keep][severe]].mean(axis=1)
   print('SEVERE',name,int(f),int(severe.sum()),'max_delta',float((newlen-orig[keep])[severe].max()),'bounds',xyz.min(axis=0),xyz.max(axis=0),flush=True)
  if i in (0,4,8,12):
   plot(p,j*2,(0,4,8,12).index(i),False);plot(p,j*2+1,(0,4,8,12).index(i),True)
  for bone,vals in [*feet.items(),*wings.items()]:vals.append(list(arm.matrix_world@arm.pose.bones[bone].head))
  assert arm.pose.bones['root'].location.length<1e-6
  if i==0:first=p.copy()
  if i==16:
   displacement=float(np.linalg.norm(p-first,axis=1).max());assert displacement<1e-5;print('ENDPOINT',name,displacement,flush=True)
 print('DEFORM',name,metrics,flush=True)
 for k,vs in [*feet.items(),*wings.items()]: print('MOTION',name,k,'range',np.ptp(np.asarray(vs),axis=0).tolist(),flush=True)
 results[name]={'metrics':metrics,'feet':feet,'wings':wings}
im=Image.fromarray(out);draw=ImageDraw.Draw(im)
for row,name in enumerate(('IDLE FRONT','IDLE SIDE','WALK FRONT','WALK SIDE')):
 draw.text((10,row*440+5),name,fill='white')
im.save(a.out)
# Preserve exact original embedded texture bytes and validate no animation edits.
def read_glb(path):
 with open(path,'rb') as f:
  magic,version,total=struct.unpack('<4sII',f.read(12));n,kind=struct.unpack('<I4s',f.read(8));j=json.loads(f.read(n));n,kind=struct.unpack('<I4s',f.read(8));bin=f.read(n)
 assert magic==b'glTF' and version==2
 return j,bin
source_hash=hashlib.file_digest(open(a.texture,'rb'),'sha256').hexdigest()
for path in [a.asset,*[str(p) for p in Path('.').glob('*rigged_*.glb')]]:
 j,bin=read_glb(path)
 assert len(j['images'])==1
 for img in j['images']:
  b=j['bufferViews'][img['bufferView']];data=bin[b.get('byteOffset',0):b.get('byteOffset',0)+b['byteLength']]
  h=hashlib.sha256(data).hexdigest();assert h==source_hash
  print('TEXTURE',path,len(data),h,flush=True)
 if path==a.asset:
  assert sorted(x['name'] for x in j['animations'])==['idle','walk'];assert len(j['skins'][0]['joints'])==71
  for anim in j['animations']:
   times=[j['accessors'][x['input']] for x in anim['samplers']]
   print('EXPORT',anim['name'],len(anim['channels']),'min',min(x['min'][0] for x in times),'max',max(x['max'][0] for x in times),flush=True)
 else:
  assert 'skins' not in j and 'animations' not in j
Path('pose_metrics.json').write_text(json.dumps({'samples':results,'severe_over_2x_plus_1cm':total_bad,'max_edge_ratio':worst},indent=2))
print('SEVERE_TOTAL',total_bad,'WORST_EDGE_RATIO',worst,flush=True)
assert total_bad==0,"Deformation threshold failed"
print('ALL NATIVE BLENDER CHECKS PASSED',flush=True)

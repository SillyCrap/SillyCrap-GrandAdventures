import bpy,numpy as np,json
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps=30
bpy.ops.import_scene.gltf(filepath='tarot_04_tyrant_sergeant_cheeks_rigged.glb')
s=bpy.context.scene;s.render.fps=30
m=next(o for o in s.objects if o.type=='MESH');arm=next(o for o in s.objects if o.type=='ARMATURE')
for t in arm.animation_data.nla_tracks:t.mute=True
arm.animation_data.action=None
N=len(m.data.vertices)
def verts(mesh):
 x=np.empty(N*3,np.float32);mesh.vertices.foreach_get('co',x);return x.reshape(-1,3)
v=verts(m.data)
print('REST',v.min(axis=0),v.max(axis=0),flush=True)
# Source low toe-only region, not rear tail fan.
# Blender importer retains same source axis coordinates.
l=(v[:,0]>.075)&(v[:,2]<.13)&(v[:,1]<.22)
r=(v[:,0]<-.075)&(v[:,2]<.13)&(v[:,1]<.22)
print('MASK',l.sum(),r.sum())
report={}
for kind in ['idle','walk']:
 act=next(x for x in bpy.data.actions if x.name.startswith(kind+'_') or x.name==kind);arm.animation_data.action=act
 f0,f1=map(round,act.frame_range)
 vals=[]
 for fr in range(f0,f1+1):
  s.frame_set(fr);bpy.context.view_layer.update()
  o=m.evaluated_get(bpy.context.evaluated_depsgraph_get());g=o.to_mesh();p=verts(g);o.to_mesh_clear()
  vals.append([fr,float(p[l,2].min()),float(p[r,2].min())])
 print('SOLE',kind,vals,flush=True)
 low=min(min(a[1:]) for a in vals);planted=max(min(a[1:]) for a in vals);raised=max(max(a[1:]) for a in vals)
 print('SOLE FLOOR RANGE',kind,low,planted,'raised',raised,flush=True)
 report[kind]={'min_floor':low,'max_planted_floor':planted,'max_raised':raised,'frames':vals}
Path('foot_contact_metrics.json').write_text(json.dumps(report,indent=2))
assert report['walk']['min_floor']>-.003 and report['walk']['max_planted_floor']<.004,report['walk']
assert report['walk']['max_raised']>.025,report['walk']
assert report['idle']['min_floor']>-.002
print('SOLE CONTACT PASS all 90 frames',flush=True)

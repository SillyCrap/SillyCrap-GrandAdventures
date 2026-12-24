import bpy,sys
from pathlib import Path
root=Path.cwd();key='PomKai'
bpy.ops.wm.open_mainfile(filepath=str(root/(key+'_anatomy_v3.blend')))
o=next(x for x in bpy.context.scene.objects if x.type=='MESH');r=next(x for x in bpy.context.scene.objects if x.type=='ARMATURE')
for cl in ['walk','run']:
 action=bpy.data.actions[cl]
 # Commander carries his actual pole more steadily while running;
 # reduce the two right-arm joint swings together, not staff relative to grip.
 count=0
 for fc in action.fcurves:
  if 'rotation_euler' not in fc.data_path:continue
  if not any(n in fc.data_path for n in ['upper_arm.R','forearm.R']):continue
  for p in fc.keyframe_points:
   p.co.y*=.43;p.handle_left.y*=.43;p.handle_right.y*=.43
  count+=1
 print(cl,'steady polearm channels',count,flush=True)
bpy.ops.wm.save_as_mainfile(filepath=str(root/(key+'_anatomy_v3b.blend')),compress=True)
bpy.ops.object.select_all(action='DESELECT');r.select_set(True);o.select_set(True);bpy.context.view_layer.objects.active=r
bpy.ops.export_scene.gltf(filepath=str(root/(key+'_anatomy_v3b.glb')),export_format='GLB',use_selection=True,export_yup=True,export_animation_mode='NLA_TRACKS',export_all_influences=False)

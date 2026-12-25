"""Actual Blender Workbench pose samples, ground reference, two angles; no animation reconstruction."""
import bpy,sys,math
from pathlib import Path
from mathutils import Vector
inp,out=map(Path,sys.argv[sys.argv.index('--')+1:]);out.mkdir(parents=True,exist_ok=True);bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(inp));arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');m=max((o for o in s.objects if o.type=='MESH' and any(md.type=='ARMATURE' for md in o.modifiers)),key=lambda x:len(x.data.vertices));pts=[m.matrix_world@Vector(c) for c in m.bound_box];lo=Vector(tuple(min(v[i] for v in pts) for i in range(3)));hi=Vector(tuple(max(v[i] for v in pts) for i in range(3)));ext=max(hi-lo);center=(lo+hi)*.5;target=Vector((center.x,center.y,(lo.z+hi.z)*.5))
# Floor only for isolated preview; not part of exported model.
def mat(name,col):
 m=bpy.data.materials.new(name);m.diffuse_color=(*col,1);return m
bpy.ops.mesh.primitive_plane_add(size=ext*5,location=(center.x,center.y,0));bpy.context.object.data.materials.append(mat('Review floor',(.17,.19,.22)))
for radius in [.55*ext,.75*ext]:
 bpy.ops.mesh.primitive_torus_add(major_radius=radius,minor_radius=.006*ext,location=(center.x,center.y,.008*ext),major_segments=64,minor_segments=8);bpy.context.object.data.materials.append(mat('Floor reference',(.39,.43,.46)))
bpy.ops.object.camera_add();cam=bpy.context.object;s.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=ext*1.45
s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=True;s.display.shading.show_cavity=False;s.display.shading.background_type='WORLD';s.world=bpy.data.worlds.new('Locomotion review');s.world.color=(.045,.055,.07);s.render.resolution_x=540;s.render.resolution_y=540;s.render.resolution_percentage=100;s.render.image_settings.file_format='PNG';s.display.render_aa='FXAA';ad=arm.animation_data
for tr in ad.nla_tracks:tr.mute=True
ad.action=next(x for x in bpy.data.actions if x.name=='walk' or x.name.startswith('walk_'))
index=0
for label,offset in [('front3q',Vector((2.9,-3.5,.65))),('side',Vector((4,-.5,.55)))]:
 cam.location=target+offset*ext;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
 for i in range(15):
  f=1+2*i;s.frame_set(f);bpy.context.view_layer.update();s.render.filepath=str(out/f'locomotion_{index:03}.png');bpy.ops.render.render(write_still=True);print('ACTUAL_LOCOMOTION_FRAME',label,index,f,flush=True);index+=1
print('TRUE_NATIVE_PREVIEW_DONE',index,flush=True)

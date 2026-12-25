import bpy,sys,math
from pathlib import Path
from mathutils import Vector
inp,out=map(Path,sys.argv[sys.argv.index('--')+1:]);out.mkdir(parents=True,exist_ok=True);bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(inp));arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');m=max((o for o in s.objects if o.type=='MESH' and any(md.type=='ARMATURE' for md in o.modifiers)),key=lambda x:len(x.data.vertices));pts=[m.matrix_world@Vector(c) for c in m.bound_box];lo=Vector(tuple(min(v[i] for v in pts) for i in range(3)));hi=Vector(tuple(max(v[i] for v in pts) for i in range(3)));ext=max(hi-lo);center=(lo+hi)*.5;target=Vector((center.x,center.y,hi.z*.48));
# Actual visual reference at world ground plane; character and prop are unchanged.
def mat(name,col):
 m=bpy.data.materials.new(name);m.diffuse_color=(*col,1);return m
bpy.ops.mesh.primitive_plane_add(size=ext*5,location=(center.x,center.y,0));floor=bpy.context.object;floor.name='Review_Ground_Reference';floor.data.materials.append(mat('Ground',(.15,.17,.20)))
for radius in [.5*ext,.74*ext]:
 bpy.ops.mesh.primitive_torus_add(major_radius=radius,minor_radius=.009*ext,location=(center.x,center.y,.009*ext),major_segments=72,minor_segments=8);bpy.context.object.data.materials.append(mat('Ground markings',(.33,.37,.42)))
bpy.ops.object.camera_add(location=target+Vector((2.9,-3.5,.65))*ext);cam=bpy.context.object;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=max(ext*1.55,hi.z*1.18);s.camera=cam
s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=True;s.display.shading.show_cavity=True;s.display.shading.cavity_type='BOTH';s.display.shading.background_type='WORLD';s.world=bpy.data.worlds.new('Hover review');s.world.color=(.045,.055,.07);s.render.resolution_x=600;s.render.resolution_y=600;s.render.resolution_percentage=100;s.render.image_settings.file_format='PNG';s.display.render_aa='FXAA';ad=arm.animation_data
for tr in ad.nla_tracks:tr.mute=True
index=0
for name,end,count in [('idle',60,24),('walk',30,12)]:
 ad.action=next(x for x in bpy.data.actions if x.name.startswith(name))
 for i in range(count):
  f=1+int(round(i*(end-1)/count));s.frame_set(f);bpy.context.view_layer.update();s.render.filepath=str(out/f'hover_{index:03}.png');bpy.ops.render.render(write_still=True);print('ACTUAL_HOVER_FRAME',index,name,f,flush=True);index+=1
print('TRUE_HOVER_PREVIEW_DONE',index,flush=True)

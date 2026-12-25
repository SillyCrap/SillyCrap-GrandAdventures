import bpy,sys,math
from mathutils import Vector
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:]
p=Path(args[0]);out=Path(args[1]);out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene;s.render.fps=30
bpy.ops.import_scene.gltf(filepath=str(p))
arm=next(o for o in s.objects if o.type=='ARMATURE')
for ob in list(s.objects):
 if ob.type=='MESH' and len(ob.data.vertices)==42 and not ob.data.materials:bpy.data.objects.remove(ob,do_unlink=True)
meshes=[o for o in s.objects if o.type=='MESH']
pts=[o.matrix_world@Vector(c) for o in meshes for c in o.bound_box]
lo=Vector(tuple(min(v[i] for v in pts) for i in range(3)));hi=Vector(tuple(max(v[i] for v in pts) for i in range(3)));center=(lo+hi)*.5;extent=max(hi-lo)
bpy.ops.object.camera_add(location=center+Vector((3.0,-1.35,.9))*extent)
cam=bpy.context.object;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=extent*1.52;s.camera=cam
s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=True;s.display.shading.show_cavity=True;s.display.shading.cavity_type='BOTH';s.display.shading.background_type='WORLD';s.world=bpy.data.worlds.new('Review');s.world.color=(.045,.055,.07);s.render.resolution_x=560;s.render.resolution_y=560;s.render.resolution_percentage=100;s.render.image_settings.file_format='PNG'
s.display.render_aa='8'
ad=arm.animation_data
for t in ad.nla_tracks:t.mute=True
for k,end in [('idle',60),('walk',30)]:
 act=next(x for x in bpy.data.actions if x.name.startswith(k));ad.action=act
 for i in range(end//3):
  f=1+i*3;s.frame_set(f);bpy.context.view_layer.update();s.render.filepath=str(out/f'{k}_{i:03}.png');bpy.ops.render.render(write_still=True)
 print('PREVIEW_DONE',p.name,k,end//3,flush=True)

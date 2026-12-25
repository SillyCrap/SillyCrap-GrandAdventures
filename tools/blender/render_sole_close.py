import bpy,sys,math
from mathutils import Vector
from pathlib import Path
p,out=map(Path,sys.argv[sys.argv.index('--')+1:sys.argv.index('--')+3]);view=sys.argv[sys.argv.index('--')+3];out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene;s.render.fps=30
bpy.ops.import_scene.gltf(filepath=str(p));arm=next(o for o in s.objects if o.type=='ARMATURE')
for ob in list(s.objects):
 if ob.type=='MESH' and len(ob.data.vertices)==42 and not ob.data.materials:bpy.data.objects.remove(ob,do_unlink=True)
ms=[o for o in s.objects if o.type=='MESH' and any(m.type=='ARMATURE' for m in o.modifiers)]
body=max(ms,key=lambda o:len(o.data.vertices))
pts=[o.matrix_world@Vector(c) for o in ms for c in o.bound_box];lo=Vector(tuple(min(v[i] for v in pts) for i in range(3)));hi=Vector(tuple(max(v[i] for v in pts) for i in range(3)));center=(lo+hi)*.5;extent=max(hi-lo)
floor=min((body.matrix_world@v.co).z for v in body.data.vertices)
# Preview-only ground and ruler grid. Absolute in-place gait has no root drift.
def mat(n,c):
 m=bpy.data.materials.new(n);m.diffuse_color=(*c,1);return m
ground=mat('Review Ground',(.23,.27,.29));grid=mat('Review Grid',(.39,.46,.48))
bpy.ops.mesh.primitive_plane_add(size=extent*3.5,location=(0,0,floor-.001));bpy.context.object.data.materials.append(ground)
# Thin grid helps judge foot planting, without modifying original mesh.
for i in range(-9,10):
 bpy.ops.mesh.primitive_cube_add(size=1,location=(0,i*.16,floor-.0003));o=bpy.context.object;o.scale=(extent*2.6,.004,.0004);o.data.materials.append(grid)
for i in range(-6,7):
 bpy.ops.mesh.primitive_cube_add(size=1,location=(i*.16,0,floor-.0003));o=bpy.context.object;o.scale=(.004,extent*3.1,.0004);o.data.materials.append(grid)
bpy.ops.object.camera_add(location=center+Vector((3,-1.25,.48))*extent);cam=bpy.context.object;look=center+Vector((0,0,-.055*extent));cam.rotation_euler=(look-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=extent*.82;look=Vector((center.x,center.y,floor+extent*.30));cam.location=look+Vector((3,-.75,.28) if view=='side' else (0,-3,.25))*extent;cam.rotation_euler=(look-cam.location).to_track_quat('-Z','Y').to_euler();s.camera=cam
s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=True;s.display.shading.show_cavity=False;s.display.shading.background_type='WORLD';s.world=bpy.data.worlds.new('Contact review');s.world.color=(.045,.055,.07);s.render.resolution_x=560;s.render.resolution_y=560;s.render.resolution_percentage=100;s.render.image_settings.file_format='PNG';s.display.render_aa='FXAA'
ad=arm.animation_data
for t in ad.nla_tracks:t.mute=True
ad.action=next(x for x in bpy.data.actions if x.name.startswith('walk'))
for i in range(30):
 s.frame_set(1+i);bpy.context.view_layer.update();s.render.filepath=str(out/f'walk_{i:03}.png');bpy.ops.render.render(write_still=True)
print('FULL_NATIVE_30_FRAME_WALK',p.name,flush=True)

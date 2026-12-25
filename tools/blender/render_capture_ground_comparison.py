#!/usr/bin/env python3
"""Native before/after motion preview: actual two GLB imports, one scene, 30fps.
Fixed matched camera, shared ground plane/track marks. No synthetic motion."""
import bpy,sys,math,pathlib,argparse
from mathutils import Vector
P=pathlib.Path;argv=sys.argv[sys.argv.index('--')+1:];a=argparse.ArgumentParser();a.add_argument('--before',type=P,required=True);a.add_argument('--after',type=P,required=True);a.add_argument('--output-prefix',type=P,required=True);a.add_argument('--ground-z',type=float,default=None);args=a.parse_args(argv)
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.fps=30;sc.render.fps_base=1.;sc.frame_start=1;sc.frame_end=30
sets=[]
for path in (args.before,args.after):
 old=set(bpy.data.objects);acts=set(bpy.data.actions);bpy.ops.import_scene.gltf(filepath=str(path));new=list(set(bpy.data.objects)-old);arm=next(o for o in new if o.type=='ARMATURE');meshes=[o for o in new if o.type=='MESH' and any(m.type=='ARMATURE' for m in o.modifiers)];others=[o for o in new if o.type=='MESH' and o not in meshes]
 for o in others:bpy.data.objects.remove(o,do_unlink=True)
 new=[o for o in new if o not in others];ad=arm.animation_data
 for t in ad.nla_tracks:t.mute=True
 ad.action=next(x for x in set(bpy.data.actions)-acts if x.name.startswith('walk'));arm.data.pose_position='REST';bpy.context.view_layer.update()
 coords=[o.matrix_world@Vector(c) for o in meshes for c in o.bound_box];lo=Vector(tuple(min(v[i] for v in coords) for i in range(3)));hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)));sets.append((new,arm,lo,hi))
height=max((hi-lo).z for _,_,lo,hi in sets);floor=args.ground_z if args.ground_z is not None else min(lo.z for _,_,lo,hi in sets);center=Vector((0.,0.,floor+height*.53));view=Vector((3.6,-1.05,.65)).normalized();rot=(-view).to_track_quat('-Z','Y');right=rot@Vector((1,0,0));gap=height*.60
for i,(new,arm,lo,hi) in enumerate(sets):
 delta=right*((i*2-1)*gap);delta.z=0.;
 for o in new:
  if o.parent is None:o.location+=delta
 arm.data.pose_position='POSE'
# Shared floor reference, no moving camera. Shallow grid bars mark actual zero floor.
def mat(name,c):
 m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);return m
floor_m=mat('Ground reference',(0.15,.18,.22));line_m=mat('Fixed reference lines',(.29,.36,.42));
bpy.ops.mesh.primitive_plane_add(size=height*4,location=(0,0,floor-.004));pl=bpy.context.object;pl.name='Fixed Ground';pl.data.materials.append(floor_m)
# Fixed world-plane grid, thin geometry, under the foot area.
for i in range(-9,10):
 d=i*height*.22
 for axis in (0,1):
  pos=[0.,0.,floor-.002];pos[axis]=d;bpy.ops.mesh.primitive_cube_add(size=1,location=pos);o=bpy.context.object;o.scale=((.005,height*3,.001) if axis==0 else (height*3,.005,.001));o.data.materials.append(line_m)
bpy.ops.object.camera_add(location=center+view*height*4);cam=bpy.context.object;cam.rotation_euler=rot.to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=height*2.65;sc.camera=cam
sc.render.engine='BLENDER_WORKBENCH';sh=sc.display.shading;sh.light='STUDIO';sh.color_type='TEXTURE';sh.show_shadows=False;sh.show_cavity=False;sh.cavity_type='BOTH';sh.background_type='WORLD';sc.world=bpy.data.worlds.new('Review');sc.world.color=(.035,.044,.055);sc.display.render_aa='OFF';sc.render.resolution_x=840;sc.render.resolution_y=546;sc.render.resolution_percentage=100
sc.render.image_settings.file_format='FFMPEG';sc.render.ffmpeg.format='MPEG4';sc.render.ffmpeg.codec='H264';sc.render.ffmpeg.constant_rate_factor='HIGH';sc.render.filepath=str(args.output_prefix);sc.render.use_file_extension=True
print('NATIVE_COMPARE',height,floor,'before',sets[0][1].animation_data.action.name,'after',sets[1][1].animation_data.action.name,flush=True);sc.frame_set(1);bpy.ops.render.render(animation=True);print('NATIVE_COMPARE_DONE',flush=True)

import bpy, math
from mathutils import Vector
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene;s.render.fps=30
bpy.ops.import_scene.gltf(filepath='tarot_04_tyrant_sergeant_cheeks_rigged.glb')
arm=next(o for o in s.objects if o.type=='ARMATURE')
for t in arm.animation_data.nla_tracks:t.mute=True
arm.animation_data.action=None
# Native actual mesh with original albedo, simple product-style technical stage.
s.render.engine='CYCLES';s.cycles.device='CPU';s.cycles.samples=32;s.cycles.use_denoising=False
s.render.resolution_x=720;s.render.resolution_y=720;s.render.resolution_percentage=100
s.world=bpy.data.worlds.new('SlateStudio');s.world.use_nodes=True
s.world.node_tree.nodes['Background'].inputs[0].default_value=(.10,.12,.16,1);s.world.node_tree.nodes['Background'].inputs[1].default_value=.25
s.view_settings.view_transform='AgX'
def aim(o,target):o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
def light(label,at,energy,size,color):
 d=bpy.data.lights.new(label,'AREA');d.energy=energy;d.shape='DISK';d.size=size;d.color=color
 o=bpy.data.objects.new(label,d);s.collection.objects.link(o);o.location=at;aim(o,(0,0,.8))
light('Warm key',(-2.8,-3.5,4.5),430,4.0,(1,.87,.71))
light('Cool fill',(3.3,-2.5,2.8),280,3.2,(.75,.85,1))
light('Rim',(.6,2.5,4.2),650,3.0,(.89,.92,1))
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.004))
floor=bpy.context.object;floor.name='Neutral QA Floor'
mat=bpy.data.materials.new('Slate floor');mat.diffuse_color=(.075,.10,.14,1);mat.use_nodes=True
bs=mat.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(.075,.10,.14,1);bs.inputs['Roughness'].default_value=.82
floor.data.materials.append(mat)
camdata=bpy.data.cameras.new('QA Film Camera');cam=bpy.data.objects.new('QA Film Camera',camdata);s.collection.objects.link(cam);s.camera=cam
camdata.type='ORTHO';camdata.ortho_scale=2.28
for actname,fr,name,at in [('idle',1,'tarot4_idle_native',(1.3,-4.2,2.1)),('walk',8,'tarot4_walk_native',(2.0,-4.2,2.0))]:
 act=next(x for x in bpy.data.actions if x.name.startswith(actname+'_') or x.name==actname);arm.animation_data.action=act
 s.frame_set(fr);bpy.context.view_layer.update()
 cam.location=at;aim(cam,(0,.06,.82))
 s.render.filepath=str(Path(name+'.png').resolve());bpy.ops.render.render(write_still=True)

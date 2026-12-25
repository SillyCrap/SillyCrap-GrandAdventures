import bpy, sys, math
from mathutils import Vector
from pathlib import Path
from PIL import Image,ImageDraw
root=Path(sys.argv[sys.argv.index('--')+1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(root/'tarot_07_cinder_draught_casey_rigged.glb'))
s=bpy.context.scene;s.render.fps=30
arm=next(o for o in s.objects if o.type=='ARMATURE')
for t in arm.animation_data.nla_tracks:t.mute=True
def track(obj,at): obj.rotation_euler=(Vector(at)-obj.location).to_track_quat('-Z','Y').to_euler()
def area(name,xyz,power,size,color):
    a=bpy.data.lights.new(name,'AREA');a.energy=power;a.shape='DISK';a.size=size;a.color=color
    o=bpy.data.objects.new(name,a);s.collection.objects.link(o);o.location=xyz;track(o,(0,0,.92))
area('Key',(-2.7,-3.3,4.2),640,4,(1,.84,.65))
area('Fill',(3.6,-3,2.3),410,3,(.56,.76,1))
area('Rim',(0.2,2.6,3.1),950,2.6,(.7,.78,1))
s.world=bpy.data.worlds.new('PreviewWorld');s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs[0].default_value=(.035,.05,.065,1);s.world.node_tree.nodes['Background'].inputs[1].default_value=.7
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.015))
ground=bpy.context.object;gm=bpy.data.materials.new('Matte slate');gm.diffuse_color=(.06,.07,.08,1);ground.data.materials.append(gm)
cam=bpy.data.cameras.new('ReviewCamera');co=bpy.data.objects.new('ReviewCamera',cam);s.collection.objects.link(co);s.camera=co;cam.type='ORTHO';cam.ortho_scale=2.55
s.render.engine='CYCLES';s.cycles.device='CPU';s.cycles.samples=32;s.cycles.use_denoising=False
s.render.resolution_x=640;s.render.resolution_y=640;s.render.resolution_percentage=100
s.render.image_settings.file_format='PNG'
specs=[('idle',15,(3.6,-3.6,1.95),'Idle three-quarter'),('walk',8,(-4.5,-1.3,1.65),'Walk stride A / side'),('walk',22,(4.5,-.65,1.75),'Walk stride B / side')]
imgs=[]
for j,(kind,frame,xyz,label) in enumerate(specs):
  act=next(a for a in bpy.data.actions if a.name==kind or a.name.startswith(kind+'_'))
  arm.animation_data.action=act;s.frame_set(frame);bpy.context.view_layer.update()
  co.location=xyz;track(co,(0,0,.74))
  s.render.filepath=str(root/f'solid_pose_{j}.png');bpy.ops.render.render(write_still=True)
  imgs.append((Image.open(s.render.filepath).convert('RGB'),label))
out=Image.new('RGB',(1920,682),'#161a23');dr=ImageDraw.Draw(out)
for j,(im,label) in enumerate(imgs):
 out.paste(im,(j*640,0));dr.text((j*640+16,650),label,fill='white')
out.save(root/'solid_preview.png')

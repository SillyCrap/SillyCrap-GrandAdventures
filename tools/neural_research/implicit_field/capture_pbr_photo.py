import bpy, sys, math, numpy as np, json
from pathlib import Path
from mathutils import Vector
W=Path(__file__).parent;source=Path(sys.argv[-1]);meta=json.loads((W/'teacher_meta.json').read_text())
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(source))
o=next(o for o in bpy.data.objects if o.type=='MESH')
M=o.matrix_world.copy(); center=Vector(meta['normalized_center']);s=meta['scale']
for v in o.data.vertices:v.co=(M@v.co-center)/s
o.matrix_world.identity();o.data.update()
# Keep original native texture/PBR and smooth normal treatment from import.
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=32;scene.cycles.use_denoising=False;scene.render.film_transparent=True
scene.render.resolution_x=384;scene.render.resolution_y=384;scene.render.resolution_percentage=100
scene.world=bpy.data.worlds.new('NeutralSky');scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.40,.50,.66,1);scene.world.node_tree.nodes['Background'].inputs[1].default_value=.55
for name,loc,power,size,color in [('Key',(-2.5,-3,4),450,3,(1,.87,.68)),('Fill',(3,-1,2),260,3,(.7,.85,1)),('Rim',(1,3,3),400,2,(1,.83,.62))]:
 d=bpy.data.lights.new(name,'AREA');d.energy=power;d.shape='DISK';d.size=size;d.color=color;ob=bpy.data.objects.new(name,d);scene.collection.objects.link(ob);ob.location=loc;ob.rotation_euler=(-ob.location).to_track_quat('-Z','Y').to_euler()
camdata=bpy.data.cameras.new('Camera');camdata.type='ORTHO';camdata.ortho_scale=2.38;camera=bpy.data.objects.new('Camera',camdata);scene.collection.objects.link(camera);scene.camera=camera
scene.view_settings.view_transform='AgX';scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA'
for i in [0,1,2,3,4,5,6,7]:
 az,el=np.radians(meta['angles'][i]);cam=3.5*np.array([np.cos(el)*np.sin(az),-np.cos(el)*np.cos(az),np.sin(el)])
 camera.location=Vector(cam);camera.rotation_euler=(-camera.location).to_track_quat('-Z','Y').to_euler()
 scene.render.filepath=str(W/f'pbr_teacher_{i:02d}.png');bpy.ops.render.render(write_still=True)

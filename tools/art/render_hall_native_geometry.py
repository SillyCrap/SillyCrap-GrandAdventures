"""Offline render of Godot-exported actual scene geometry, NOT a runtime frame."""
import bpy, sys, math
from mathutils import Vector
from pathlib import Path
args=sys.argv[sys.argv.index("--")+1:]
src,out=args
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
scene=bpy.context.scene
meshes=[o for o in scene.objects if o.type=='MESH']
print("mesh instances",len(meshes),"polygons",sum(len(o.data.polygons) for o in meshes),flush=True)
# Godot +Z maps to Blender -Y; native front-to-rear view.
def world(v): return Vector((v[0],-v[2],v[1]))
def area(name, pos,target,power,color,size):
    data=bpy.data.lights.new(name,'AREA');data.energy=power;data.color=color;data.shape='DISK';data.size=size
    obj=bpy.data.objects.new(name,data);scene.collection.objects.link(obj);obj.location=world(pos)
    obj.rotation_euler=(world(target)-obj.location).to_track_quat('-Z','Y').to_euler()
# GLTF light energy conversion varies; controlled look-development lighting.
for obj in list(scene.objects):
    if obj.type=='LIGHT':bpy.data.objects.remove(obj,do_unlink=True)
area('Overhead cool shaft',(0,15,18),(0,0,15),8500,(0.49,0.68,1.0),8)
area('Front fill',(-3,8,4),(0,1,14),2300,(0.76,0.82,1.0),7)
area('Rear shrine key',(1,8,26),(0,1,23),3200,(1.0,0.66,0.35),5)
area('Left warm mineral',(-9,-0.5,12),(-1,2,12),1800,(1,0.36,0.09),5)
area('Right violet mineral',(11,0,13),(3,2,12),1300,(0.62,0.23,1.0),5)
for i,(pos,col) in enumerate([((-9,3,21),(1,.35,.1)),((9,3,21),(.75,.3,1)),((0,4,12),(1,.65,.2))]):
    data=bpy.data.lights.new(f'Lantern bounce {i}','POINT');data.energy=250;data.color=col;data.shadow_soft_size=.55
    obj=bpy.data.objects.new(data.name,data);scene.collection.objects.link(obj);obj.location=world(pos)
worlddata=bpy.data.worlds.new('Cavern look');worlddata.use_nodes=True
worlddata.node_tree.nodes['Background'].inputs['Color'].default_value=(.10,.13,.19,1)
worlddata.node_tree.nodes['Background'].inputs['Strength'].default_value=.22
scene.world=worlddata
# Add mild atmosphere only to render review (not baked into game geometry).
bpy.ops.mesh.primitive_cube_add(size=1,location=world((0,8,15)))
fog=bpy.context.object;fog.name='Review atmosphere';fog.dimensions=(48,45,24)
mat=bpy.data.materials.new('Review haze');mat.use_nodes=True
n=mat.node_tree.nodes;n.clear();o=n.new('ShaderNodeOutputMaterial');v=n.new('ShaderNodeVolumePrincipled');v.inputs['Density'].default_value=.009;v.inputs['Color'].default_value=(.62,.70,.83,1);v.inputs['Anisotropy'].default_value=.3;mat.node_tree.links.new(v.outputs['Volume'],o.inputs['Volume']);fog.data.materials.append(mat)
# Native shader material is nonportable; use its documented minimum palette
# on the actual exported ravine surface (no new geometry).
for obj in meshes:
    if 'MeshInstance3D' in obj.name and obj.dimensions.x>43 and obj.dimensions.y>38 and obj.dimensions.z<.7 and obj.location.z < -4.5:
        m=bpy.data.materials.new('Ravine review shader translation');m.use_nodes=True
        n=m.node_tree.nodes;l=m.node_tree.links;p=n.get('Principled BSDF')
        tex=n.new('ShaderNodeTexWave');tex.wave_type='BANDS';tex.bands_direction='X';tex.inputs['Scale'].default_value=10;tex.inputs['Distortion'].default_value=6;tex.inputs['Detail'].default_value=4
        ramp=n.new('ShaderNodeValToRGB');ramp.color_ramp.elements[0].color=(.14,.018,.25,1);ramp.color_ramp.elements[1].color=(1,.33,.025,1);ramp.color_ramp.elements[1].position=.85
        l.new(tex.outputs['Color'],ramp.inputs[0]);l.new(ramp.outputs[0],p.inputs['Base Color']);l.new(ramp.outputs[0],p.inputs['Emission Color']);p.inputs['Emission Strength'].default_value=.9;p.inputs['Roughness'].default_value=.75
        obj.data.materials.clear();obj.data.materials.append(m)
# Camera framing for scene review, not gameplay camera.
camd=bpy.data.cameras.new('Review');cam=bpy.data.objects.new('Review',camd);scene.collection.objects.link(cam);scene.camera=cam
cam.location=world((-10.0,10.5,2.0));target=world((0.6,2.0,18.5));cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();camd.lens=24;camd.clip_end=110
scene.render.engine='CYCLES';scene.cycles.samples=48;scene.cycles.use_denoising=False;scene.cycles.max_bounces=5;scene.cycles.volume_bounces=1
scene.render.resolution_x=1400;scene.render.resolution_y=900;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.filepath=out
scene.view_settings.view_transform='AgX'
scene.use_nodes=True
t=scene.node_tree;t.nodes.clear();r=t.nodes.new('CompositorNodeRLayers');g=t.nodes.new('CompositorNodeGlare');g.glare_type='FOG_GLOW';g.quality='MEDIUM';g.threshold=1.3;c=t.nodes.new('CompositorNodeComposite');t.links.new(r.outputs['Image'],g.inputs['Image']);t.links.new(g.outputs['Image'],c.inputs['Image'])
bpy.ops.wm.save_as_mainfile(filepath=str(Path(out).with_suffix('.blend')))
bpy.ops.render.render(write_still=True)

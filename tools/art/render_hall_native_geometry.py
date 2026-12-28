"""Offline view of exact native GLTF-exported Hall meshes; not a runtime screenshot.
Only review lighting/camera, triplanar material projection and portable visual
translations of the Godot-specific ravine/wisp shaders are changed."""
import bpy, sys, math
from mathutils import Vector
from pathlib import Path
src,out=sys.argv[sys.argv.index("--")+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
scene=bpy.context.scene
meshes=[o for o in scene.objects if o.type=='MESH']
print("mesh instances",len(meshes),"triangles",sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in meshes),flush=True)
def world(v): return Vector((v[0],-v[2],v[1]))
def area(name,pos,target,power,color,size):
    data=bpy.data.lights.new(name,'AREA');data.energy=power;data.color=color;data.shape='DISK';data.size=size
    obj=bpy.data.objects.new(name,data);scene.collection.objects.link(obj);obj.location=world(pos);obj.rotation_euler=(world(target)-obj.location).to_track_quat('-Z','Y').to_euler()
def point(name,pos,power,color,r):
    data=bpy.data.lights.new(name,'POINT');data.energy=power;data.color=color;data.shadow_soft_size=r
    o=bpy.data.objects.new(name,data);scene.collection.objects.link(o);o.location=world(pos)
for obj in list(scene.objects):
    if obj.type=='LIGHT':bpy.data.objects.remove(obj,do_unlink=True)
area('Narrow cool ceiling shaft',(0,16,15),(0,1,13),6500,(0.45,0.65,1.0),5)
area('Warm temple side key',(-5,6,25),(0,1,22),1700,(1.0,.49,.22),3)
area('Cool jade edge',(9,6,18),(2,1,14),1300,(.43,.78,1.0),4)
area('Front mirror warm glint',(7,5,6),(0,1.8,12),1700,(1.0,.73,.36),3)
area('Under left mineral',(-8,-2,11),(-4,1,13),2200,(1,.35,.07),4)
area('Under right mineral',(9,-2,16),(7,1,17),1800,(.56,.16,1),4)
for i in range(13):
    x=-18+i*3
    point('Lantern %d'%i,(x,5.6+abs(x)*.035,24.5),40,[(1,.14,.045),(1,.46,.12),(.68,.17,.95)][i%3],.15)
for i,(pos,col) in enumerate([((-8,3,23),(1,.36,.1)),((8,3,23),(.70,.23,1)),((0,3,12),(1,.62,.18))]):
    point('Seal glow %d'%i,pos,100,col,.36)
wd=bpy.data.worlds.new('Cavern dark');wd.use_nodes=True
wd.node_tree.nodes['Background'].inputs['Color'].default_value=(.035,.055,.095,1)
wd.node_tree.nodes['Background'].inputs['Strength'].default_value=.16
scene.world=wd

# Native Godot triplanar material bindings do not have a standard glTF channel.
# Restore analogous world-space box projection on the same imported maps.
for mat in bpy.data.materials:
    if not mat.use_nodes:continue
    if mat.name.startswith(('rock','stone','paver_','jade','bronze')):
        n=mat.node_tree.nodes;l=mat.node_tree.links
        geo=n.new('ShaderNodeNewGeometry');scale=n.new('ShaderNodeVectorMath');scale.operation='SCALE';scale.inputs['Scale'].default_value=.38 if mat.name.startswith('rock') else (1.8 if mat.name.startswith('bronze') else .95)
        l.new(geo.outputs['Position'],scale.inputs[0])
        for tex in [x for x in n if x.type=='TEX_IMAGE']:
            tex.projection='BOX';tex.projection_blend=.24;l.new(scale.outputs[0],tex.inputs['Vector'])
    if mat.name.startswith('mineral_ravine'):
        n=mat.node_tree.nodes;l=mat.node_tree.links;n.clear();o=n.new('ShaderNodeOutputMaterial')
        p=n.new('ShaderNodeBsdfPrincipled');tex=n.new('ShaderNodeTexWave');tex.wave_type='BANDS';tex.bands_direction='X';tex.inputs['Scale'].default_value=14;tex.inputs['Distortion'].default_value=8;tex.inputs['Detail'].default_value=5
        coord=n.new('ShaderNodeTexCoord');l.new(coord.outputs['Generated'],tex.inputs['Vector'])
        ramp=n.new('ShaderNodeValToRGB');ramp.color_ramp.elements[0].color=(.027,.004,.095,1);ramp.color_ramp.elements[0].position=.10
        mid=ramp.color_ramp.elements.new(.64);mid.color=(.20,.018,.38,1)
        ramp.color_ramp.elements[2].color=(1,.36,.025,1);ramp.color_ramp.elements[2].position=.95
        l.new(tex.outputs['Color'],ramp.inputs[0]);l.new(ramp.outputs[0],p.inputs['Base Color']);l.new(ramp.outputs[0],p.inputs['Emission Color']);p.inputs['Emission Strength'].default_value=1.15;p.inputs['Roughness'].default_value=.75;l.new(p.outputs[0],o.inputs[0])
    if 'mineral_wisp' in mat.name:
        n=mat.node_tree.nodes;l=mat.node_tree.links;n.clear();o=n.new('ShaderNodeOutputMaterial')
        uv=n.new('ShaderNodeTexCoord');sep=n.new('ShaderNodeSeparateXYZ');l.new(uv.outputs['UV'],sep.inputs[0])
        # tapered across width, and toward both actual ribbon endpoints
        def mathnode(op,a,b=None):
            node=n.new('ShaderNodeMath');node.operation=op
            for i,x in enumerate([a,b]):
                if x is None:continue
                if isinstance(x,(int,float)):node.inputs[i].default_value=x
                else:l.new(x,node.inputs[i])
            return node.outputs[0]
        taper=mathnode('SINE',mathnode('MULTIPLY',sep.outputs['X'],math.pi))
        cross=mathnode('POWER',mathnode('MAXIMUM',mathnode('SUBTRACT',1,mathnode('MULTIPLY',mathnode('ABSOLUTE',mathnode('SUBTRACT',sep.outputs['Y'],.5)),2)),0),2.6)
        alpha=mathnode('MULTIPLY',mathnode('MULTIPLY',taper,cross),.35)
        emit=n.new('ShaderNodeEmission');emit.inputs['Color'].default_value=(.95,.57,.17,1) if 'gold' in mat.name else (.68,.15,.95,1);emit.inputs['Strength'].default_value=.9
        transparent=n.new('ShaderNodeBsdfTransparent');mix=n.new('ShaderNodeMixShader');l.new(alpha,mix.inputs[0]);l.new(transparent.outputs[0],mix.inputs[1]);l.new(emit.outputs[0],mix.inputs[2]);l.new(mix.outputs[0],o.inputs[0])

camd=bpy.data.cameras.new('Review');cam=bpy.data.objects.new('Review',camd);scene.collection.objects.link(cam);scene.camera=cam
cam.location=world((9.2,8.0,2.8));target=world((0.0,2.0,17.4));cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();camd.lens=23;camd.clip_end=110
scene.render.engine='CYCLES';scene.cycles.samples=40;scene.cycles.use_denoising=False;scene.cycles.max_bounces=5
scene.render.resolution_x=1500;scene.render.resolution_y=930;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.filepath=out;scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast'
scene.use_nodes=True;t=scene.node_tree;t.nodes.clear();r=t.nodes.new('CompositorNodeRLayers');g=t.nodes.new('CompositorNodeGlare');g.glare_type='FOG_GLOW';g.quality='MEDIUM';g.threshold=1.7;c=t.nodes.new('CompositorNodeComposite');t.links.new(r.outputs['Image'],g.inputs['Image']);t.links.new(g.outputs['Image'],c.inputs['Image'])
bpy.ops.wm.save_as_mainfile(filepath=str(Path(out).with_suffix('.blend')))
bpy.ops.render.render(write_still=True)

"""Offline Blender review of exact Godot exported native scene geometry.
Shader snapshot uses substitute procedural gold; not native gameplay pixels."""
import bpy,sys,math
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=args[0])
for m in bpy.data.materials:
 if 'Mist_snapshot' in m.name:
  m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;p=n.get("Principled BSDF")
  tex=n.new('ShaderNodeTexCoord');distance=n.new('ShaderNodeVectorMath');distance.operation='DISTANCE';distance.inputs[1].default_value=(.5,.5,0);l.new(tex.outputs['UV'],distance.inputs[0])
  ramp=n.new('ShaderNodeValToRGB');ramp.color_ramp.elements[0].position=0.0;ramp.color_ramp.elements[0].color=(.10,.10,.10,1);ramp.color_ramp.elements[1].position=.48;ramp.color_ramp.elements[1].color=(0,0,0,1);l.new(distance.outputs['Value'],ramp.inputs['Fac']);l.new(ramp.outputs[0],p.inputs['Alpha']);p.inputs['Base Color'].default_value=(1,.69,.26,1);p.inputs['Emission Color'].default_value=(1,.65,.18,1);p.inputs['Emission Strength'].default_value=.4
 if 'GoldenFlow_snapshot' in m.name:
  m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;p=n.get("Principled BSDF")
  tex=n.new("ShaderNodeTexNoise");tex.inputs['Scale'].default_value=7;tex.inputs['Detail'].default_value=4;tex.inputs['Roughness'].default_value=.65
  wave=n.new("ShaderNodeTexWave");wave.wave_type='RINGS';wave.rings_direction='Z';wave.inputs['Scale'].default_value=3;wave.inputs['Distortion'].default_value=15;wave.inputs['Detail'].default_value=6
  ramp=n.new('ShaderNodeValToRGB');ramp.color_ramp.elements[0].position=.06;ramp.color_ramp.elements[0].color=(.28,.085,.006,1);ramp.color_ramp.elements[1].position=.95;ramp.color_ramp.elements[1].color=(.96,.43,.06,1)
  mix=n.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=.6;l.new(tex.outputs['Fac'],mix.inputs[1]);l.new(wave.outputs['Color'],mix.inputs[2]);l.new(mix.outputs[0],ramp.inputs['Fac']);l.new(ramp.outputs['Color'],p.inputs['Base Color']);l.new(ramp.outputs['Color'],p.inputs['Emission Color']);p.inputs['Emission Strength'].default_value=.85
# Godot triplanar settings are not carried by glTF; explicitly approximate
# this projection in the offline review for the exact painted donor textures.
for m in bpy.data.materials:
 if not m.use_nodes: continue
 for node in list(m.node_tree.nodes):
  if node.type=='TEX_IMAGE' and node.image and any(x in node.image.name.lower() for x in ('cobbles','rock','stony_dirt_path','headwall','footing')):
   if any(x in node.image.name.lower() for x in ('boulders','rocks_a','rocks_b','rocks_c','rocks_d')): continue
   tex=m.node_tree.nodes.new('ShaderNodeTexCoord');scale=m.node_tree.nodes.new('ShaderNodeVectorMath');scale.operation='SCALE';scale.inputs['Scale'].default_value=.6
   # Geometry Position is in world coordinates, matching original triplanar concept.
   geo=m.node_tree.nodes.new('ShaderNodeNewGeometry');m.node_tree.links.new(geo.outputs['Position'],scale.inputs[0]);m.node_tree.links.new(scale.outputs['Vector'],node.inputs['Vector']);node.projection='BOX';node.projection_blend=.2
sc=bpy.context.scene
sc.render.engine='CYCLES';sc.cycles.samples=32;sc.cycles.use_denoising=False;sc.render.resolution_x=1152;sc.render.resolution_y=720;sc.render.resolution_percentage=100
sc.world.color=(.12,.10,.09)
# glTF import converts Y-up (Godot) to Blender Z-up, Godot +Z -> Blender -Y
def aim(o,target):o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
def area(name,pos,target,color,energy,size):
 data=bpy.data.lights.new(name,'AREA');data.energy=energy;data.color=color;data.shape='DISK';data.size=size;o=bpy.data.objects.new(name,data);sc.collection.objects.link(o);o.location=pos;aim(o,target)
area('Review sky fill',(0,-13,16),(0,-13,0),(.75,.84,1),1800,13)
area('Review gold bounce',(0,-13,6),(0,-13,0),(1,.61,.25),900,6)
area('Review camera fill',(0,0,6),(0,-12,2),(.86,.76,.62),950,9)
for suffix,pos,look in [('overview',(0,1.6,7.4),(0,-14,3.6)),('side',(-9,-5,6.8),(0,-14,3.2))]:
 cam=bpy.data.cameras.new(suffix);cam.lens=27;ob=bpy.data.objects.new(suffix,cam);sc.collection.objects.link(ob);ob.location=pos;aim(ob,look);sc.camera=ob
 sc.render.filepath=args[1].replace('.png','-'+suffix+'.png');bpy.ops.render.render(write_still=True)

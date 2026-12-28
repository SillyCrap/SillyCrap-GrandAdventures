"""Actual Godot scene export reimport into Blender; presentation light and
camera only. No owner concept image or separately invented geometry."""
import bpy,sys,pathlib
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:]
src,out=map(pathlib.Path,args[:2]);mode=args[2] if len(args)>2 else "ravine"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(src))
scene=bpy.context.scene
print("Imported authored nodes",len(scene.objects),"mesh",sum(o.type=='MESH' for o in scene.objects),flush=True)
world=bpy.data.worlds.new("Ravine darkness");scene.world=world;world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(.032,.052,.068,1)
world.node_tree.nodes['Background'].inputs[1].default_value=.34
# Restore native triplanar source texture projection lost in generic glTF export.
anchor=bpy.data.objects.new("Native local texture origin",None);scene.collection.objects.link(anchor)
for material in bpy.data.materials:
 if not material.use_nodes:continue
 n=material.node_tree.nodes;l=material.node_tree.links
 for node in list(n):
  if node.type!="TEX_IMAGE" or not node.image:continue
  name=node.image.name.lower()
  if not any(name.startswith(x) for x in ("rock","snow","planks","footing")):continue
  if "boulders" in name:continue
  tex=n.new("ShaderNodeTexCoord");tex.object=anchor
  mapping=n.new("ShaderNodeVectorMath");mapping.operation="SCALE";mapping.inputs[3].default_value=.55 if name.startswith("rock") else (.72 if name.startswith("planks") else .65)
  l.new(tex.outputs["Object"],mapping.inputs[0]);l.new(mapping.outputs["Vector"],node.inputs["Vector"]);node.projection="BOX";node.projection_blend=.23
# Add photographic review lights, preserving every physical scene geometry.
# Native emissive shader ravine doesn't serialize; use its review equivalent
# on the largest flat native abyss plate only, rather than adding geometry.
for ob in scene.objects:
 if ob.type!='MESH':continue
 if ob.dimensions.x>25 and ob.dimensions.y>45 and ob.dimensions.z<1:
  m=bpy.data.materials.new("Native shader ravine review equivalent");m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;n.clear()
  tex=n.new("ShaderNodeTexCoord");noise=n.new("ShaderNodeTexNoise");noise.inputs["Scale"].default_value=4;noise.inputs["Detail"].default_value=5;l.new(tex.outputs["Generated"],noise.inputs["Vector"])
  ramp=n.new("ShaderNodeValToRGB");ramp.color_ramp.elements[0].position=.20;ramp.color_ramp.elements[0].color=(.018,.06,.034,1);ramp.color_ramp.elements[1].position=.85;ramp.color_ramp.elements[1].color=(.68,.65,.14,1);l.new(noise.outputs["Fac"],ramp.inputs[0])
  em=n.new("ShaderNodeEmission");em.inputs["Strength"].default_value=1.5;l.new(ramp.outputs[0],em.inputs[0]);o=n.new("ShaderNodeOutputMaterial");l.new(em.outputs[0],o.inputs["Surface"]);ob.data.materials.clear();ob.data.materials.append(m)
def light(name,pos,target,color,power,size):
 data=bpy.data.lights.new(name,'AREA');data.energy=power;data.color=color;data.shape='DISK';data.size=size;o=bpy.data.objects.new(name,data);scene.collection.objects.link(o);o.location=pos;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
for y in [-6,-16,-24,-34,-42]:
 light("Overhead cold cave light",(0,y,11),(0,y,0),(.59,.73,.96),2600,6)
 light("Warm ravine fill",(-4,y,-3),(0,y,1),(.62,.88,.24),1000,4)
camera=bpy.data.cameras.new("Geometry review camera");ob=bpy.data.objects.new("Geometry review camera",camera);scene.collection.objects.link(ob);scene.camera=ob
if mode=="fan":
 ob.location=(4.0,-44.2,3.25);target=Vector((0,-40.6,1.9));camera.lens=35
 light("Fan face lantern review",(-1,-45,5),(0,-41,1),(.97,.88,.66),1050,4)
else:
 ob.location=(3.55,-5.9,5.4);target=Vector((0,-27.,.3));camera.lens=24
 light("Arrival cave opening",(3,-5,7),(0,-16,0),(.78,.88,1.),1700,5)
ob.rotation_euler=(target-ob.location).to_track_quat('-Z','Y').to_euler()
scene.render.engine='CYCLES';scene.cycles.samples=18;scene.cycles.use_denoising=False
scene.render.resolution_x=1100;scene.render.resolution_y=740;scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast'
scene.use_nodes=True;n=scene.node_tree.nodes;l=scene.node_tree.links;n.clear()
r=n.new('CompositorNodeRLayers');g=n.new('CompositorNodeGlare');g.glare_type='FOG_GLOW';g.threshold=1.5;g.size=6
c=n.new('CompositorNodeComposite');l.new(r.outputs['Image'],g.inputs['Image']);l.new(g.outputs['Image'],c.inputs['Image'])
scene.render.filepath=str(out)
bpy.ops.render.render(write_still=True)

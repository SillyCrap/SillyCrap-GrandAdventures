"""Apply a non-production art direction variant to the packed Blender master.
Run blender -b <packed.blend> --python this.py -- <output_directory>.
All changes are actual scene materials, meshes/curves, lights and volumes,
not painting or editing rendered pixels; the input master is not overwritten.
"""
import bpy, pathlib, sys, random
from mathutils import Vector
dst=pathlib.Path(sys.argv[sys.argv.index("--")+1]);dst.mkdir(parents=True,exist_ok=True)
scene=bpy.context.scene
random.seed(14)
# Redistribute dark weathered stone colors, preserving actual snow textures.
for name,factor in [("Weathered blued carved stone",.31),("Recessed dark masonry",.31),("Raised worn relief",.49),("Snow collected on stone ledges",.35),("Snow covered original curved tile geometry",.26)]:
 m=bpy.data.materials[name]
 ramp=next(n for n in m.node_tree.nodes if n.type=="VALTORGB")
 for e in ramp.color_ramp.elements:
  e.color=tuple(c*factor for c in e.color[:3])+(1,)
 for node in m.node_tree.nodes:
  if node.type=="MIX_RGB" and node.inputs[2].default_value[:3]==(0.07500000298023224,0.11500000208616257,0.04500000178813934):
   node.inputs[2].default_value=(.025,.046,.019,1)
# Thin the authored dimensional arcs and retain small bright cores.
for ob in scene.objects:
 if ob.type=="CURVE" and any(m.name.endswith("lightning") or "core" in m.name.lower() for m in ob.data.materials):
  ob.data.bevel_depth*=.55
# Veil actual curved ghost limbs with translucent, ragged noise and edge glow.
m=bpy.data.materials["Spectral claw darker body"];n=m.node_tree.nodes;l=m.node_tree.links;n.clear()
out=n.new("ShaderNodeOutputMaterial");coord=n.new("ShaderNodeTexCoord")
noise=n.new("ShaderNodeTexNoise");noise.inputs["Scale"].default_value=7.;noise.inputs["Detail"].default_value=6.;noise.inputs["Roughness"].default_value=.8
l.new(coord.outputs["Generated"],noise.inputs["Vector"])
ramp=n.new("ShaderNodeValToRGB");ramp.color_ramp.elements[0].position=.31;ramp.color_ramp.elements[0].color=(0,0,0,1);ramp.color_ramp.elements[1].position=.70;ramp.color_ramp.elements[1].color=(.38,.38,.38,1)
l.new(noise.outputs["Fac"],ramp.inputs[0])
layer=n.new("ShaderNodeLayerWeight");mult=n.new("ShaderNodeMath");mult.operation="MULTIPLY";l.new(layer.outputs["Fresnel"],mult.inputs[0]);l.new(ramp.outputs["Color"],mult.inputs[1])
transparent=n.new("ShaderNodeBsdfTransparent");glow=n.new("ShaderNodeEmission");glow.inputs["Color"].default_value=(.05,.54,.24,1);glow.inputs["Strength"].default_value=1.3
mix=n.new("ShaderNodeMixShader");l.new(mult.outputs[0],mix.inputs[0]);l.new(transparent.outputs[0],mix.inputs[1]);l.new(glow.outputs[0],mix.inputs[2]);l.new(mix.outputs[0],out.inputs["Surface"])
# Physically bounded rolling ink fog: each volume is confined to a mesh;
# density goes to zero at the bank edges and rides on turbulent noise.
def fog(name,position,scale,seed,density):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,radius=1,location=position)
 ob=bpy.context.object;ob.name=name;ob.scale=scale
 m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;n.clear()
 obj=n.new("ShaderNodeTexCoord")
 noise=n.new("ShaderNodeTexNoise");noise.inputs["Scale"].default_value=5.5;noise.inputs["Detail"].default_value=5;noise.inputs["Roughness"].default_value=.72
 add=n.new("ShaderNodeVectorMath");add.operation="ADD";add.inputs[1].default_value=(seed,seed*.47,seed*1.4);l.new(obj.outputs["Generated"],add.inputs[0]);l.new(add.outputs["Vector"],noise.inputs["Vector"])
 ramp=n.new("ShaderNodeValToRGB");ramp.color_ramp.elements[0].position=.23;ramp.color_ramp.elements[0].color=(0,0,0,1);ramp.color_ramp.elements[1].position=.72
 l.new(noise.outputs["Fac"],ramp.inputs[0])
 rad=n.new("ShaderNodeVectorMath");rad.operation="DISTANCE";rad.inputs[1].default_value=(.5,.5,.5);l.new(obj.outputs["Generated"],rad.inputs[0])
 fall=n.new("ShaderNodeMapRange");fall.clamp=True;fall.inputs["From Min"].default_value=.18;fall.inputs["From Max"].default_value=.48;fall.inputs["To Min"].default_value=1;fall.inputs["To Max"].default_value=0
 l.new(rad.outputs["Value"],fall.inputs["Value"])
 mul=n.new("ShaderNodeMath");mul.operation="MULTIPLY";l.new(fall.outputs["Result"],mul.inputs[0]);l.new(ramp.outputs["Color"],mul.inputs[1])
 amp=n.new("ShaderNodeMath");amp.operation="MULTIPLY";amp.inputs[1].default_value=density;l.new(mul.outputs[0],amp.inputs[0])
 vol=n.new("ShaderNodeVolumePrincipled");vol.inputs["Color"].default_value=(.27,.22,.34,1);vol.inputs["Anisotropy"].default_value=.15;l.new(amp.outputs[0],vol.inputs["Density"])
 output=n.new("ShaderNodeOutputMaterial");l.new(vol.outputs["Volume"],output.inputs["Volume"]);ob.data.materials.append(m)
for i,pos in enumerate([(-3.5,-1.1,.50),(3.4,-1.05,.53),(-2.6,-1.8,.34),(2.5,-1.75,.35),(0,-2.,.12),(-3.9,.1,.98),(3.85,.01,.99)]):
 fog("Local rolling shadow bank %02d"%i,pos,(1.45,0.90,.57 if i!=4 else .30),i*.8,7.4)
scene.world.node_tree.nodes["Background"].inputs[1].default_value=.16
bpy.data.lights["Cool winter broad key"].energy=1410
bpy.data.lights["Warm frontal reflected fill"].energy=320
bpy.data.lights["Cold ridge edge light"].energy=1850
for name,pos,color,energy in [("Jade rift glow",(.8,-.65,2.25),(.12,1,.28),60),("Rose rift glow",(-1,-.70,1.80),(1,.025,.34),65)]:
 light=bpy.data.lights.new(name,"POINT");light.color=color;light.energy=energy;light.shadow_soft_size=.48
 ob=bpy.data.objects.new(name,light);scene.collection.objects.link(ob);ob.location=pos
for name, pos, color, energy in [("Low mist jade rim",(-3.85,-.4,.8),(.18,.8,.42),34),("Low mist violet rim",(3.8,-.4,.85),(.55,.27,1),38)]:
 light=bpy.data.lights.new(name,"POINT");light.color=color;light.energy=energy;light.shadow_soft_size=.53
 ob=bpy.data.objects.new(name,light);scene.collection.objects.link(ob);ob.location=pos
scene.cycles.samples=64;scene.cycles.use_denoising=False
scene.render.resolution_x=1400;scene.render.resolution_y=1010
scene.render.filepath=str(dst/"Framed-Gateway-Shadow-Fog-Review.png")
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(dst/"Framed-Gateway-Shadow-Fog-Master.blend"))
bpy.ops.render.render(write_still=True)

"""Physically richer offline teacher. Uses exact existing game asset photos /
mesh silhouettes plus layered material detail; inference never reads these
source texture maps or runs these shader graphs."""
import bpy
def noise(nodes,scale,detail=3,rough=.65):
 n=nodes.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=scale;n.inputs['Detail'].default_value=detail;n.inputs['Roughness'].default_value=rough;return n
def math_node(nodes,links,op,a,b):
 n=nodes.new('ShaderNodeMath');n.operation=op
 for i,v in enumerate((a,b)):
  if isinstance(v,(int,float)):n.inputs[i].default_value=v
  else:links.new(v,n.inputs[i])
 return n.outputs[0]
def ramp(nodes,links,source,lo,hi,a,b):
 n=nodes.new('ShaderNodeValToRGB');n.color_ramp.elements[0].position=lo;n.color_ramp.elements[1].position=hi;n.color_ramp.elements[0].color=a;n.color_ramp.elements[1].color=b
 links.new(source,n.inputs[0]);return n.outputs['Color']
def mix(nodes,links,mode,factor,a,b):
 n=nodes.new('ShaderNodeMixRGB');n.blend_type=mode
 for i,v in enumerate((factor,a,b)):
  if isinstance(v,(int,float,tuple)):n.inputs[i].default_value=v
  else:links.new(v,n.inputs[i])
 return n.outputs[0]
def link_input(bs,n,l,name,v):
 if name not in bs.inputs:return
 if isinstance(v,(int,float,tuple)):bs.inputs[name].default_value=v
 else:l.new(v,bs.inputs[name])
def add_bump(bs,n,l,source,strength,distance):
 old=bs.inputs['Normal'].links[0].from_socket if bs.inputs['Normal'].is_linked else None
 b=n.new('ShaderNodeBump');b.inputs['Strength'].default_value=strength;b.inputs['Distance'].default_value=distance;l.new(source,b.inputs['Height'])
 if old:l.new(old,b.inputs['Normal'])
 l.new(b.outputs['Normal'],bs.inputs['Normal'])
def apply_hyper(scene):
 seen=set()
 for o in scene.objects:
  if o.type!='MESH':continue
  for m in o.data.materials:
   if not m or m in seen or not m.use_nodes:continue
   seen.add(m);n=m.node_tree.nodes;l=m.node_tree.links
   bs=next((x for x in n if x.type=='BSDF_PRINCIPLED'),None)
   if bs is None:continue
   # Texture coordinates in object space; detailed teacher-only maps.
   coord=n.new('ShaderNodeTexCoord'); gen=coord.outputs['Generated']
   g=noise(n,68,4); l.new(gen,g.inputs['Vector'])
   fine=noise(n,230,2,.72);l.new(gen,fine.inputs['Vector'])
   broad=noise(n,10,4,.6);l.new(gen,broad.inputs['Vector'])
   base=bs.inputs['Base Color'].links[0].from_socket if bs.inputs['Base Color'].is_linked else tuple(bs.inputs['Base Color'].default_value)
   grains=ramp(n,l,g.outputs['Fac'],.16,.85,(.64,.60,.56,1),(1.16,1.15,1.12,1))
   if o.pass_index==1:
    # Warm oxidized ceramic, visible micron-scale pores, worn rope and
    # realistic glossy amber where the original texture depicts honey.
    sep=n.new('ShaderNodeSeparateColor');sep.mode='RGB'
    if isinstance(base,tuple):sep.inputs[0].default_value=base
    else:l.new(base,sep.inputs[0])
    green=sep.outputs['Green'];red=sep.outputs['Red'];blue=sep.outputs['Blue']
    honey_mask=math_node(n,l,'MULTIPLY',math_node(n,l,'GREATER_THAN',green,.17),math_node(n,l,'GREATER_THAN',math_node(n,l,'SUBTRACT',red,blue),.32))
    aged=mix(n,l,'MULTIPLY',.56,base,grains)
    amber=mix(n,l,'MIX',.14,base,(.76,.25,.018,1))
    col=mix(n,l,'MIX',honey_mask,aged,amber)
    l.new(col,bs.inputs['Base Color'])
    rough=math_node(n,l,'ADD',math_node(n,l,'MULTIPLY',honey_mask,-.57),.71)
    link_input(bs,n,l,'Roughness',rough);link_input(bs,n,l,'Coat Weight',math_node(n,l,'MULTIPLY',honey_mask,.65));link_input(bs,n,l,'Coat Roughness',.12);link_input(bs,n,l,'IOR',1.47)
    add_bump(bs,n,l,g.outputs['Fac'],.40,.018);add_bump(bs,n,l,fine.outputs['Fac'],.19,.006)
   elif o.pass_index==2:
    # Granular exposed mineral surfaces, micro-pitting and frost patches
    # using source geometry slope rather than a baked flat grey.
    mineral=ramp(n,l,broad.outputs['Fac'],.2,.85,(.15,.18,.21,1),(.54,.59,.62,1))
    color=mix(n,l,'MIX',.6,base,mineral)
    color=mix(n,l,'MULTIPLY',.52,color,grains)
    geo=n.new('ShaderNodeNewGeometry'); sep=n.new('ShaderNodeSeparateXYZ');l.new(geo.outputs['Normal'],sep.inputs[0])
    top=math_node(n,l,'MAXIMUM',sep.outputs['Z'],0)
    frost=math_node(n,l,'MULTIPLY',math_node(n,l,'POWER',top,4),math_node(n,l,'GREATER_THAN',broad.outputs['Fac'],.56))
    color=mix(n,l,'MIX',frost,color,(.76,.84,.94,1));l.new(color,bs.inputs['Base Color'])
    link_input(bs,n,l,'Roughness',.83);add_bump(bs,n,l,g.outputs['Fac'],.65,.04);add_bump(bs,n,l,fine.outputs['Fac'],.30,.01)
   elif o.pass_index==3:
    # Actual wooden pole and red paper lantern; weathered wood detail,
    # paper weave, and subtle warm transmission/coat as modelled surface.
    sep=n.new('ShaderNodeSeparateColor');sep.mode='RGB'
    if isinstance(base,tuple):sep.inputs[0].default_value=base
    else:l.new(base,sep.inputs[0])
    red=sep.outputs['Red'];blue=sep.outputs['Blue'];green=sep.outputs['Green']
    paper=math_node(n,l,'MULTIPLY',math_node(n,l,'GREATER_THAN',math_node(n,l,'SUBTRACT',red,green),.13),math_node(n,l,'GREATER_THAN',red,.15))
    timber=mix(n,l,'MULTIPLY',.68,base,grains)
    silk=mix(n,l,'MULTIPLY',.25,base,grains)
    l.new(mix(n,l,'MIX',paper,timber,silk),bs.inputs['Base Color'])
    link_input(bs,n,l,'Roughness',math_node(n,l,'ADD',math_node(n,l,'MULTIPLY',paper,-.18),.78))
    link_input(bs,n,l,'Sheen Weight',math_node(n,l,'MULTIPLY',paper,.45))
    link_input(bs,n,l,'Emission Color',(.45,.045,.006,1));link_input(bs,n,l,'Emission Strength',math_node(n,l,'MULTIPLY',paper,.12))
    add_bump(bs,n,l,g.outputs['Fac'],.32,.024);add_bump(bs,n,l,fine.outputs['Fac'],.18,.007)
   elif o.pass_index==4:
    # High-frequency icy crystals over soft undulating snow with muted
    # blue ambient reflection; no high-res texture is supplied at runtime.
    macro=noise(n,16,5,.75);l.new(gen,macro.inputs['Vector'])
    snow=ramp(n,l,macro.outputs['Fac'],.13,.83,(.51,.62,.79,1),(.88,.95,1,1))
    glint=ramp(n,l,fine.outputs['Fac'],.48,.78,(.78,.87,1,1),(1.18,1.2,1.22,1))
    l.new(mix(n,l,'MULTIPLY',.53,snow,glint),bs.inputs['Base Color'])
    link_input(bs,n,l,'Roughness',.58);link_input(bs,n,l,'Subsurface Weight',.08)
    link_input(bs,n,l,'IOR',1.31);link_input(bs,n,l,'Coat Weight',.13);link_input(bs,n,l,'Coat Roughness',.25)
    add_bump(bs,n,l,macro.outputs['Fac'],.45,.045);add_bump(bs,n,l,fine.outputs['Fac'],.35,.013)
 # Realistic blue sky / diffuse transport and sun color. The background is
 # separate from neural surfaces; physically lit shadows and bounce enter
 # target only, not model inputs.
 scene.world.node_tree.nodes['Background'].inputs[1].default_value=.46
 scene.cycles.max_bounces=8;scene.cycles.diffuse_bounces=4;scene.cycles.glossy_bounces=4

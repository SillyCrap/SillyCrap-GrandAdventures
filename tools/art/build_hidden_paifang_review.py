"""Authoring derivative, not a production placed building. Reuses exact
snowbound cliff/dock gate roof source faces plus original stone relief/stairs.
Render actual 3D geometry in Blender; preserve donor files and source UVs.
Invocation: blender -b --python this.py -- <source_dir> <vortex_png> <output_dir>
"""
import bpy, math, random, bmesh, pathlib, sys, json, hashlib
from mathutils import Vector
from mathutils.noise import noise_vector
args=sys.argv[sys.argv.index("--")+1:]
SRC,VORTEX,OUT=map(pathlib.Path,args);OUT.mkdir(parents=True,exist_ok=True)
random.seed(18073)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene

# One common spatial mapping anchor. The source textures are real existing
# painted textures, not a photo of a flat portal pasted on a plane.
anchor=bpy.data.objects.new("StoneMaterialWorldMapping",None);scene.collection.objects.link(anchor)
def basic(name,col,rough=.8):
 m=bpy.data.materials.new(name);m.use_nodes=True;q=m.node_tree.nodes.get('Principled BSDF');q.inputs['Base Color'].default_value=(*col,1);q.inputs['Roughness'].default_value=rough;return m
def texture_img(path,normal=False):
 img=bpy.data.images.load(str(path),check_existing=True)
 if normal:img.colorspace_settings.name='Non-Color'
 return img
def rockmat(name,tint=(.22,.26,.28),roof=False,snow=False):
 m=basic(name,tint,.88);n=m.node_tree.nodes;l=m.node_tree.links;q=n.get('Principled BSDF')
 tex=n.new('ShaderNodeTexCoord');tex.object=anchor
 mapping=n.new('ShaderNodeVectorMath');mapping.operation='SCALE';mapping.inputs[3].default_value=.92 if not roof else 1.65;l.new(tex.outputs['Object'],mapping.inputs[0])
 img=n.new('ShaderNodeTexImage');img.image=texture_img(SRC/'rock.png');img.projection='BOX';img.projection_blend=.18;l.new(mapping.outputs['Vector'],img.inputs['Vector'])
 ramp=n.new('ShaderNodeValToRGB');ramp.color_ramp.elements[0].position=.08;ramp.color_ramp.elements[0].color=(*[c*.37 for c in tint],1)
 ramp.color_ramp.elements[1].position=.82;ramp.color_ramp.elements[1].color=(*[min(c*1.65,1.) for c in tint],1);l.new(img.outputs['Color'],ramp.inputs[0])
 col=ramp.outputs['Color']
 # Localized damp moss, only small weathered islands in the stone grain.
 if not roof:
  noise=n.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=1.9;noise.inputs['Detail'].default_value=4;l.new(tex.outputs['Object'],noise.inputs['Vector'])
  mask=n.new('ShaderNodeValToRGB');mask.color_ramp.elements[0].position=.59;mask.color_ramp.elements[1].position=.82;l.new(noise.outputs['Fac'],mask.inputs[0])
  moss=n.new('ShaderNodeMixRGB');moss.blend_type='MIX';l.new(mask.outputs[0],moss.inputs[0]);l.new(col,moss.inputs[1]);moss.inputs[2].default_value=(.075,.115,.045,1);col=moss.outputs[0]
 # Actual snow-cap material atop roof, visible individual curved tile faces.
 if roof or snow:
  geom=n.new('ShaderNodeNewGeometry');sep=n.new('ShaderNodeSeparateXYZ');l.new(geom.outputs['Normal'],sep.inputs[0])
  noise=n.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=3.9;noise.inputs['Detail'].default_value=4;l.new(tex.outputs['Object'],noise.inputs['Vector'])
  mult=n.new('ShaderNodeMath');mult.operation='MULTIPLY';mult.inputs[1].default_value=.30;l.new(noise.outputs['Fac'],mult.inputs[0])
  add=n.new('ShaderNodeMath');add.operation='ADD';l.new(sep.outputs['Z'],add.inputs[0]);l.new(mult.outputs[0],add.inputs[1])
  cap=n.new('ShaderNodeValToRGB');cap.color_ramp.elements[0].position=.83;cap.color_ramp.elements[1].position=.99;l.new(add.outputs[0],cap.inputs[0])
  snowtex=n.new('ShaderNodeTexImage');snowtex.image=texture_img(SRC/'snow.png');snowtex.projection='BOX';snowtex.projection_blend=.2;l.new(mapping.outputs['Vector'],snowtex.inputs['Vector'])
  snr=n.new('ShaderNodeValToRGB');snr.color_ramp.elements[0].color=(.36,.46,.57,1);snr.color_ramp.elements[1].color=(.87,.94,1.,1);l.new(snowtex.outputs['Color'],snr.inputs[0])
  m1=n.new('ShaderNodeMixRGB');l.new(cap.outputs[0],m1.inputs[0]);l.new(col,m1.inputs[1]);l.new(snr.outputs[0],m1.inputs[2]);col=m1.outputs[0]
 l.new(col,q.inputs['Base Color'])
 bump=n.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.55;bump.inputs['Distance'].default_value=.045;l.new(img.outputs['Color'],bump.inputs['Height']);l.new(bump.outputs['Normal'],q.inputs['Normal'])
 return m
stone=rockmat("Weathered blued carved stone",(.26,.30,.32))
dark=rockmat("Recessed dark masonry",(.10,.13,.14))
light=rockmat("Raised worn relief",(.35,.38,.39))
snowstone=rockmat("Snow collected on stone ledges",(.26,.30,.32),snow=True)
roofmat=rockmat("Snow covered original curved tile geometry",(.20,.24,.28),roof=True)
black=basic("Recessed shadow grooves",(.018,.022,.026))
snow=basic("Dense accumulated snow",(.77,.86,.94),.91)

def mat(o,m):
 o.data.materials.clear();o.data.materials.append(m);return o
def box(name,at,size,m=stone,bevel=.035,angle=0.):
 bpy.ops.mesh.primitive_cube_add(size=1,location=at);o=bpy.context.object;o.name=name
 o.dimensions=size;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if bevel>0:
  mod=o.modifiers.new("Weather-rounded stone edge","BEVEL");mod.width=bevel;mod.segments=3
  norm=o.modifiers.new("Stone planes","WEIGHTED_NORMAL")
 o.rotation_euler.y=angle
 return mat(o,m)

def oval(name,at,scale,m=light,rot=0.0,segments=24):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=segments,ring_count=16,location=at);o=bpy.context.object;o.name=name;o.scale=scale;o.rotation_euler.y=rot
 for p in o.data.polygons:p.use_smooth=True
 return mat(o,m)

def tube(name,pts,rads,m=light,res=3):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.resolution_u=4;c.bevel_depth=1.;c.bevel_resolution=res;c.use_fill_caps=True
 spl=c.splines.new('BEZIER');spl.bezier_points.add(len(pts)-1)
 for bp,p,r in zip(spl.bezier_points,pts,rads):
  bp.co=p;bp.handle_left_type='AUTO';bp.handle_right_type='AUTO';bp.radius=max(r,.002)
 o=bpy.data.objects.new(name,c);scene.collection.objects.link(o);c.materials.append(m);return o
def relief_scale_row(name,pts,rad,m=light,cols=3):
 verts=[];faces=[]
 for i in range(1,len(pts)-1):
  tang=(Vector(pts[i+1])-Vector(pts[i-1])).normalized()
  along=Vector((tang.x,0,tang.z)).normalized();cross=Vector((along.z,0,-along.x))
  radius=rad[i]
  for j in range(cols):
   lateral=(j-(cols-1)/2)*radius*.67
   center=Vector(pts[i])+cross*lateral+Vector((0,-radius*.70,0))
   # Separate embossed overlapping almond scales: actual raised relief,
   # not a texture painted to pretend depth.
   width=radius*.46;length=radius*.72
   outline=[(0,-1),(.84,-.25),(1,.35),(.56,.82),(0,1),(-.56,.82),(-1,.35),(-.84,-.25)]
   offset=len(verts)
   for x,y in outline:verts.append(center+cross*x*width+along*y*length)
   verts.append(center+Vector((0,-radius*.28,0))+along*length*.15)
   for k in range(8):faces.append((offset+k,offset+(k+1)%8,offset+8))
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
 o=bpy.data.objects.new(name,mesh);scene.collection.objects.link(o);mesh.materials.append(m)
 for poly in mesh.polygons:poly.use_smooth=True
 return o

def key_band(name,x0,x1,y,z,height=.12):
 # Carved Chinese-inspired repeated square fret, raised strips set into
 # shadow channel. Authored geometry, no invented legible text.
 box(name+" deep channel",((x0+x1)/2,y+.045,z),(x1-x0,.07,height*1.4),dark,.018)
 count=max(1,round((x1-x0)/.33));step=(x1-x0)/count
 for i in range(count):
  x=x0+step*i+.035;w=step-.065;h=height
  pts=[(x,y,z-h*.5),(x+w,y,z-h*.5),(x+w,y,z+h*.5),(x+w*.18,y,z+h*.5),(x+w*.18,y,z-h*.05),(x+w*.72,y,z-h*.05)]
  tube(name+str(i),pts,[.018]*len(pts),light,1)

# Wide continuous base with three low stone courses and real stair treads.
for layer,(width,depth,z) in enumerate([(8.9,2.75,.09),(8.5,2.36,.25),(8.12,1.92,.42)]):
 count=15
 for i in range(count):
  x=-width/2+(i+.5)*width/count
  box("Plinth course %d block %d"%(layer,i),(x,-.12,z),(width/count-.026,depth-random.uniform(0.,.07),.18),snowstone,.045,random.uniform(-.018,.018))
for i in range(4):
 depth=.42;centre_y=-1.73+i*.31;z=.07+i*.11
 for j in range(8):
  x=(j-3.5)*.55
  box("Worn separate stair tread",(x,centre_y,z),(.53,depth,.14),snowstone,.036,random.uniform(-.015,.015))
 for side in [-1,1]:
  box("Stair edge nosing",(side*2.35,centre_y,z+.02),(.22,depth,.17),snowstone,.037)

# Four substantial square masonry columns, side bay walls and stepped lintels.
columns=[(-3.40,.67,3.48),(-2.02,.82,4.08),(2.02,.82,4.08),(3.40,.67,3.48)]
for cx,w,top in columns:
 box("Pillar stepped foot",(cx,0,.58),(w+.38,1.03,.32),snowstone,.05)
 box("Pillar lower molding",(cx,0,.81),(w+.19,.91,.16),light,.035)
 height=top-.89
 for i in range(6):
  z=.89+(i+.5)*height/6
  box("Rustic stone column course",(cx,0,z),(w,.76,height/6-.016),stone,.045,random.uniform(-.012,.012))
 box("Capital carved slab",(cx,0,top),(w+.20,.94,.20),light,.045)
 box("Stepped cap",(cx,0,top+.14),(w+.39,1.05,.16),snowstone,.044)
 # A raised carved panel on each inner pillar.
 if abs(cx)<2.2:
  box("Carved pillar border plate",(cx,-.405,2.43),(w-.11,.125,2.83),dark,.048)
  box("Raised carved pillar field",(cx,-.473,2.43),(w-.23,.10,2.71),stone,.042)
  for s in [-1,1]:box("Raised column relief rail",(cx+s*(w*.39),-.53,2.43),(.045,.045,2.73),light,.013)
# Side solid masonry, clear central aperture width 3.2 and tall.
for s in [-1,1]:
 cx=s*2.72
 box("Side wall masonry backing",(cx,.00,2.02),(1.0,.55,2.9),dark,.03)
 for row in range(7):
  z=.65+row*.385
  for col in range(2):
   x=cx+(col-.5)*.41+(0.035 if row%2 else -.025)
   box("Side bay weathered ashlar",(x,-.20,z),(.39,.48,.365),stone,.031,random.uniform(-.018,.018))
 box("Side carved lintel",(cx,-.01,3.52),(1.63,.91,.35),light,.046)
 key_band("Stepped side fret",cx-.64,cx+.64,-.49,3.47,.11)
# Actual central architrave and secondary stepped brackets.
box("Main thick stone lintel",(0,0,3.89),(4.99,1.05,.72),stone,.05)
box("Recessed central frieze",(0,-.55,4.00),(4.42,.16,.57),dark,.04)
box("Raised dragon frieze",(0,-.65,4.00),(4.20,.10,.45),stone,.022)
key_band("Mid architrave geometric fret",-2.15,2.15,-.64,3.66,.105)
for side in [-1,1]:
 for i in range(3):
  box("Stepped under-lintel bracket",(side*(1.77-i*.145),-.28,3.49+i*.085),(.37,.79,.13),light,.025)
 box("Side projecting stone corbel",(side*2.04,-.46,4.30),(.45,.39,.34),light,.05)

# Exact donor roof faces selected from project assets; original unmodified
# source files and their UVs are kept. The derivative uses stone/snow finish.
donor_log=[]
def donor_roof(filename,cut,width,depth,height,at,label):
 before=set(bpy.data.objects)
 bpy.ops.import_scene.gltf(filepath=str(SRC/filename))
 o=next(x for x in bpy.context.selected_objects if x.type=='MESH')
 for extra in set(bpy.data.objects)-before-{o}:
  if extra.type!='MESH':bpy.data.objects.remove(extra,do_unlink=True)
 bpy.context.view_layer.objects.active=o;o.select_set(True)
 bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
 bm=bmesh.new();bm.from_mesh(o.data);original=len(bm.faces)
 bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z<cut],context='VERTS')
 kept=len(bm.faces);bm.to_mesh(o.data);bm.free()
 pts=[v.co for v in o.data.vertices]
 lo=Vector(tuple(min(v[i] for v in pts) for i in range(3)));hi=Vector(tuple(max(v[i] for v in pts) for i in range(3)))
 center=(lo+hi)/2;ratio=Vector((width/(hi.x-lo.x),depth/(hi.y-lo.y),height/(hi.z-lo.z)))
 for v in o.data.vertices:
  v.co=Vector(((v.co.x-center.x)*ratio.x,(v.co.y-center.y)*ratio.y,(v.co.z-lo.z)*ratio.z))
 o.location=at;o.name=label;mat(o,roofmat)
 donor_log.append({"source":filename,"cut_z":cut,"source_faces":original,"retained_faces":kept,"derived_dimensions":[width,depth,height]})
 return o
donor_roof("dock_gate.glb",.425,5.62,1.82,1.00,(0,0,4.36),"Main original dock tiled curled eave derivative")
for s in [-1,1]:
 donor_roof("cliff_gate.glb",.365,2.67,1.57,.67,(s*2.90,0,3.72),"Side original cliff roof derivative")
# Roof bases hide clipped underside and link to stone corbels.
box("Main roof seating beam",(0,0,4.39),(5.14,1.25,.22),snowstone,.055)
for s in [-1,1]:
 box("Wing roof seating beam",(s*2.90,0,3.72),(2.30,1.10,.19),snowstone,.045)

def dragon_head(name,x,y,z,s,scale=1.):
 def V(a,b,c):return (x+s*a*scale,y+b*scale,z+c*scale)
 # Layered carved serpentine face, nasal ridge, open recessed jaw, teeth.
 oval(name+" carved cranium",V(0,0,0),(.19*scale,.10*scale,.19*scale),light)
 oval(name+" muzzle",V(.17,-.07,-.04),(.22*scale,.12*scale,.105*scale),light)
 oval(name+" recessed mouth",V(.16,-.135,-.13),(.19*scale,.025*scale,.058*scale),black)
 tube(name+" upper lip",[V(.01,-.146,-.085),V(.19,-.17,-.085),V(.33,-.145,-.055)],[.043*scale,.035*scale,.024*scale],light)
 tube(name+" lower jaw",[V(.05,-.14,-.16),V(.20,-.17,-.18),V(.32,-.12,-.13)],[.051*scale,.038*scale,.020*scale],light)
 for k in range(4):
  u=.08+k*.057
  tube(name+" recessed tooth",[V(u,-.155,-.105),V(u+.015,-.174,-.158)],[.022*scale,.003],light,2)
 oval(name+" dark nostril",V(.31,-.168,-.014),(.042*scale,.018*scale,.025*scale),black)
 oval(name+" eye socket",V(.07,-.105,.048),(.080*scale,.036*scale,.062*scale),black)
 oval(name+" raised stone eye",V(.086,-.136,.05),(.048*scale,.025*scale,.041*scale),light)
 tube(name+" angry brow",[V(-.04,-.11,.095),V(.055,-.15,.13),V(.17,-.12,.085)],[.042*scale,.048*scale,.025*scale],light)
 for k in range(5):
  a=k*.18-.4
  tube(name+" mane spur",[V(-.13,-.028,.08-k*.046),V(-.29,-.060,.13-k*.047),V(-.39,-.041,.10-k*.043)],[.049*scale,.033*scale,.0035],light,3)
 for k in [0,1]:
  tube(name+" curved horn",[V(-.12-k*.065,-.004,.13),V(-.23-k*.055,-.02,.29),V(-.17-k*.03,-.03,.40)],[.055*scale,.033*scale,.004],light)
 for k in [0,1]:
  tube(name+" whisker curl",[V(.27,-.14,.005-k*.055),V(.39,-.20,.035-k*.12),V(.47,-.17,-.045-k*.08),V(.41,-.16,-.14-k*.055)],[.026*scale,.018*scale,.014*scale,.005],light,2)

# Each inner column has an actual sculpted, scaled serpentine relief.
for side in [-1,1]:
 cx=side*2.02
 pts=[];rad=[]
 for i in range(36):
  t=i/35.
  z=1.08+2.30*t
  x=cx+side*(.195*math.sin(t*math.pi*3.7+.1))*(.55+.45*t)
  pts.append((x,-.557,z));rad.append(.05+.115*math.sin(math.pi*t*.91)**.6)
 tube("Coiling carved pillar dragon",pts,rad,light,4)
 relief_scale_row("Embossed stone dragon scales",pts,rad,light,3)
 dragon_head("Pillar dragon head",pts[-1][0]+side*.015,-.60,pts[-1][2],-side,.80)
 for i,sig in [(11,side),(23,-side)]:
  x,y,z=pts[i]
  wrist=(x+sig*.21,y-.025,z-.09)
  tube("Carved dragon forearm",[(x,y,z),wrist,(wrist[0]+sig*.10,wrist[1]-.012,wrist[2]-.06)],[.075,.053,.032],light)
  for k in [-1,0,1]:
   tube("Carved articulated talon",[wrist,(wrist[0]+sig*.13,wrist[1]-.06,wrist[2]+.04*k),(wrist[0]+sig*.16,wrist[1]-.045,wrist[2]-.10+.04*k)],[.033,.02,.0038],light,3)
# Two smaller horizontal coiling dragons on the facing lintel.
for s in [-1,1]:
 pts=[(s*(.48+1.45*i/24),-.74,4.0+.09*math.sin(i*.47)) for i in range(25)]
 rad=[.055+.042*math.sin(math.pi*i/24) for i in range(25)]
 tube("Horizontal frieze dragon",pts,rad,light)
 relief_scale_row("Frieze scale mosaic",pts,rad,light,3)
 dragon_head("Frieze dragon carving",pts[0][0],-.76,pts[0][2],-s,.48)

# Central demonic guardian-mask sculpture: deep sockets, angry brows,
# ridged cheeks, horns, curved jaw and individual fangs.
oval("Demon lintel raised face",(0,-.82,4.04),(.30,.145,.30),light)
oval("Demon forehead crest",(0,-.89,4.21),(.155,.093,.16),light)
oval("Demon nasal bridge",(0,-.99,4.045),(.105,.067,.115),light)
oval("Demon broad nose",(0,-1.035,3.99),(.135,.058,.060),light)
oval("Demon recessed snarling mouth",(0,-.98,3.88),(.225,.032,.105),black)
tube("Demon sculpted lower jaw",[(-.24,-.93,3.93),(-.20,-.98,3.82),(0,-1.01,3.775),(.20,-.98,3.82),(.24,-.93,3.93)],[.063,.047,.066,.047,.063],light)
for s in [-1,1]:
 oval("Demon cheekbone",(s*.183,-.93,4.00),(.125,.09,.125),light,s*.3)
 oval("Demon eye socket",(s*.14,-.982,4.083),(.116,.025,.071),black,s*.36)
 oval("Demon stone eye",(s*.145,-1.005,4.085),(.071,.026,.045),light)
 tube("Demon angry brow",[ (s*.02,-.96,4.10),(s*.13,-1.014,4.17),(s*.25,-.96,4.20)],[.053,.073,.036],light)
 tube("Demon curling temple horn",[(s*.19,-.84,4.20),(s*.27,-.86,4.36),(s*.31,-.90,4.49),(s*.23,-.92,4.54)],[.087,.064,.041,.003],light)
 tube("Demon curved temple ear",[(s*.23,-.86,4.10),(s*.38,-.84,4.18),(s*.39,-.83,4.04),(s*.26,-.86,3.99)],[.07,.055,.05,.028],light)
 oval("Demon nostril",(s*.07,-1.083,3.98),(.035,.022,.024),black)
 tube("Demon moustache curl",[(s*.10,-1.02,3.965),(s*.25,-1.02,3.91),(s*.34,-.99,3.97),(s*.30,-.98,4.05)],[.044,.043,.034,.008],light)
 tube("Demon hooked fang",[(s*.16,-1.008,3.95),(s*.13,-1.026,3.86),(s*.11,-1.025,3.83)],[.036,.025,.004],light)
 for i in range(3):
  tube("Demon beard carving",[(s*(.04+i*.055),-.92,3.83),(s*(.06+i*.065),-.96,3.72-i*.012),(s*(.035+i*.09),-.93,3.68-i*.018)],[.041,.026,.003],light)
for i in range(6):
 x=(i-2.5)*.05
 tube("Demon short fang",[(x,-1.01,3.935),(x*.95,-1.025,3.884)],[.021,.002],light,2)

# Existing exact GLSL-derived vortex RGBA: actual render texture for the
# authoring preview only. Runtime uses gateway_shadow_vortex.gdshader, not
# a static image on the architecture.
vmat=bpy.data.materials.new("Actual vortex sample (offline review)");vmat.use_nodes=True;n=vmat.node_tree.nodes;l=vmat.node_tree.links;n.clear()
outn=n.new("ShaderNodeOutputMaterial");em=n.new("ShaderNodeEmission");em.inputs["Strength"].default_value=1.45
im=n.new("ShaderNodeTexImage");im.image=bpy.data.images.load(str(VORTEX));l.new(im.outputs["Color"],em.inputs["Color"]);l.new(em.outputs[0],outn.inputs[0])
mesh=bpy.data.meshes.new("Vortex aperture rectangular card")
mesh.from_pydata([(-1.63,.11,.49),(1.63,.11,.49),(1.63,.11,3.56),(-1.63,.11,3.56)],[],[(0,1,2,3)])
mesh.uv_layers.new(name="UVMap")
for index,uv in enumerate([(0,0),(1,0),(1,1),(0,1)]):mesh.uv_layers.active.data[index].uv=uv
card=bpy.data.objects.new("Framed violet-black aperture",mesh);scene.collection.objects.link(card);mesh.materials.append(vmat)

# Dimensional arcs projected across genuine stones. These are editable
# 3D curves in the review, not painted lightning. No colliders/game logic.
def emitter(name,col,power):
 m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;n.clear()
 em=n.new('ShaderNodeEmission');em.inputs[0].default_value=(*col,1);em.inputs[1].default_value=power
 o=n.new('ShaderNodeOutputMaterial');l.new(em.outputs[0],o.inputs[0]);return m
pink=emitter("Pink dimensional lightning",(.95,.055,.62),5)
jade=emitter("Jade dimensional lightning",(.035,1.,.37),5)
whitep=emitter("Pink hot core",(1.,.55,.94),8)
whitej=emitter("Jade hot core",(.54,1.,.77),8)
def bolt(name,knots,mat_,core,seed):
 rng=random.Random(seed)
 points=[]
 for index,(a,b) in enumerate(zip(knots,knots[1:])):
  av,bv=Vector(a),Vector(b);v=bv-av;steps=max(3,int(v.length/.11))
  for k in range(steps):
   t=k/steps;p=av.lerp(bv,t)
   if k!=0:
    deviation=Vector((rng.uniform(-.065,.065),rng.uniform(-.018,.018),rng.uniform(-.06,.06)))
    p+=deviation
   points.append(p)
 points.append(Vector(knots[-1]))
 for thick,finish in [(.016,mat_),(.007,core)]:
  c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.bevel_depth=thick;c.bevel_resolution=2
  s=c.splines.new('POLY');s.points.add(len(points)-1)
  for i,p in enumerate(points):
   s.points[i].co=(*p,1);s.points[i].radius=.5+.5*math.sin(math.pi*(i+.5)/len(points))
  o=bpy.data.objects.new(name,c);scene.collection.objects.link(o);c.materials.append(finish)
 # Smaller, genuinely separate branching arcs.
 for k in [len(points)//3,len(points)*2//3]:
  at=points[k];end=at+Vector((rng.uniform(-.55,.55),-.025,rng.uniform(-.50,.50)))
  mids=[at,at.lerp(end,.45)+Vector((rng.uniform(-.08,.08),0,.05)),end]
  c=bpy.data.curves.new(name+" branch",'CURVE');c.dimensions='3D';c.bevel_depth=.007;c.bevel_resolution=1
  s=c.splines.new('POLY');s.points.add(2)
  for i,p in enumerate(mids):s.points[i].co=(*p,1);s.points[i].radius=1.-i*.35
  o=bpy.data.objects.new(name+" branch",c);scene.collection.objects.link(o);c.materials.append(mat_)
bolt("Pink arc over left relief",[(-2.35,-.65,3.55),(-1.90,-.83,2.85),(-1.43,-.81,2.37),(-.84,-.80,2.52),(-.13,-.77,2.12)],pink,whitep,21)
bolt("Jade arc across right masonry",[(2.00,-.84,4.25),(1.65,-.80,3.82),(1.25,-.70,3.38),(.70,-.62,2.65)],jade,whitej,51)
bolt("Jade ground arc",[(-3.35,-.58,1.54),(-2.68,-.71,1.22),(-1.97,-.82,1.67),(-1.26,-.73,1.25),(-.82,-.61,.72)],jade,whitej,83)
bolt("Pink arc on right flank",[(.26,-.76,1.65),(.97,-.71,1.61),(1.48,-.73,2.11),(2.16,-.83,1.80),(2.85,-.63,2.44),(3.43,-.53,2.22)],pink,whitep,43)

# Spectral claw silhouettes emerge from inside the membrane, low/mid
# and upper edge. Actual tapered claw mesh curves, not a flat decal.
spectral=basic("Spectral claw darker body",(.025,.12,.105),.42)
sp=spectral.node_tree.nodes.get("Principled BSDF");sp.inputs['Emission Color'].default_value=(.10,.40,.24,1);sp.inputs['Emission Strength'].default_value=.55
for side,z0 in [(-1,1.05),(1,2.55)]:
 x0=side*1.0
 def S(x,y,z):return (x0+side*x,y,z0+z)
 tube("Spectral emerging arm",[S(-.65,-.19,.1),S(-.33,-.38,.20),S(.09,-.54,.04),S(.15,-.71,-.05)],[.10,.12,.15,.11],spectral,5)
 oval("Spectral claw articulated palm",S(.18,-.70,-.035),(.21,.10,.13),spectral)
 for k in range(3):
  start=S(.18+k*.065,-.74,.10-k*.075)
  bend=S(.43+k*.045,-.82,.26-k*.18)
  end=S(.59+k*.025,-.91,.04-k*.20)
  hook=S(.42+k*.05,-.95,-.16-k*.14)
  tube("Curved spectral hooked finger",[start,bend,end,hook],[.071,.067,.046,.004],spectral,5)
  tube("Jade claw edge vein",[Vector(start)+Vector((0,-.05,0)),Vector(bend)+Vector((0,-.05,0)),Vector(end)+Vector((0,-.035,0)),hook],[.011,.017,.013,.003],jade,3)
 tube("Pink spectral arm vein",[S(-.55,-.26,.10),S(-.23,-.47,.25),S(.11,-.68,.07)],[.013,.016,.009],pink)
# Real low-poly floating stone shards in the aperture, present only visually.
for i in range(9):
 x=random.uniform(-1.48,1.48);z=random.uniform(.75,3.42)
 if abs(x)<.37: x+=.62 if x>=0 else -.62
 bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=random.uniform(.075,.16),location=(x,-random.uniform(.18,.54),z))
 o=bpy.context.object;o.name="Floating weathered stone shard";o.scale=(random.uniform(.7,1.4),random.uniform(.70,1.15),random.uniform(.65,1.4));o.rotation_euler=(random.random()*2,random.random()*2,random.random()*2);mat(o,stone)
 for v in o.data.vertices:v.co*=random.uniform(.84,1.15)
# Native preview backdrop only: snow shelf, irregular rubble and low local
# floor at the edges. No volumetric fog is modeled in this neutral preview.
box("Neutral snow review floor",(0,0,-.12),(12.,6.8,.20),snowstone,.1)
for i in range(20):
 s=-1 if i%2 else 1;x=s*random.uniform(3.65,4.85);y=random.uniform(-1.48,1.3);z0=.10
 bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=random.uniform(.12,.28),location=(x,y,z0))
 o=bpy.context.object;o.name="Weathered rubble review";o.scale=(1.4,.85,.70);mat(o,snowstone)

# Camera/lighting: actual 3D authoring render on neutral winter backdrop.
scene.render.engine='CYCLES';scene.cycles.samples=64;scene.cycles.use_denoising=False
scene.render.resolution_x=1400;scene.render.resolution_y=1010;scene.render.resolution_percentage=100
scene.world=bpy.data.worlds.new("Winter winter");scene.world.use_nodes=True
scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.075,.10,.16,1);scene.world.node_tree.nodes['Background'].inputs[1].default_value=.55
center=Vector((0,0,2.65));camd=bpy.data.cameras.new("Authoring review");cam=bpy.data.objects.new("Authoring review",camd);scene.collection.objects.link(cam)
cam.location=(.30,-15.8,7.0);cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();camd.type='ORTHO';camd.ortho_scale=9.5;scene.camera=cam
def area(name,at,power,color,size):
 l=bpy.data.lights.new(name,'AREA');o=bpy.data.objects.new(name,l);scene.collection.objects.link(o);o.location=at;o.rotation_euler=(center-o.location).to_track_quat('-Z','Y').to_euler();l.energy=power;l.color=color;l.shape='DISK';l.size=size
area("Cool winter broad key",(-6,-8,10),2400,(.76,.86,1.),6.0)
area("Warm frontal reflected fill",(4,-5,5),900,(.93,.84,.71),6.)
area("Cold ridge edge light",(2,4,8.9),2600,(.57,.76,1.),5.)
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.use_nodes=True;n=scene.node_tree.nodes;l=scene.node_tree.links;n.clear()
rl=n.new('CompositorNodeRLayers');gl=n.new('CompositorNodeGlare');gl.glare_type='FOG_GLOW';gl.quality='HIGH';gl.threshold=1.1;gl.size=7
comp=n.new('CompositorNodeComposite');l.new(rl.outputs['Image'],gl.inputs['Image']);l.new(gl.outputs['Image'],comp.inputs['Image'])
scene.render.image_settings.file_format='PNG';scene.render.filepath=str(OUT/'Framed-Gateway-Authoring-Review.png')
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Framed-Gateway-Authoring.blend'))
bpy.ops.render.render(write_still=True)
report={"scope":"Actual Blender authoring derivative with source-backed clipped roof geometry and original carved-relief meshes/curves, non-production review; no native placement, real fog/weather, runtime geometry LOD, collision or completed dungeon claim.","donors":donor_log,"objects":len(scene.objects),"mesh_vertices":sum(len(o.data.vertices) for o in scene.objects if o.type=='MESH'),"mesh_faces":sum(len(o.data.polygons) for o in scene.objects if o.type=='MESH'),"curve_objects":sum(o.type=='CURVE' for o in scene.objects),"source_sha256":{p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in [SRC/'dock_gate.glb',SRC/'cliff_gate.glb',SRC/'rock.png',SRC/'snow.png',VORTEX]}}
(OUT/'authoring-report.json').write_text(json.dumps(report,indent=2)+"\n")
print(json.dumps(report))

# -*- coding: utf-8 -*-
"""Original Chef's Pocket Spice Rack. Blender 4.3+, no external textures.
Usage: blender -b --python author_chef_spice_rack.py -- <stage-root>
Local Blender X/right, -Y/front, Z/up; runtime glTF X/right Y/up +Z/front.
"""
import bpy, math, numpy as np, sys, os
from mathutils import Vector
from pathlib import Path
out=Path(sys.argv[-1]).resolve()
model=out/"assets/models/cosmetics/chef_lantern_pass_spice_rack.glb"
master=out/"tools/art/chef_spice_rack_source/chef_lantern_pass_spice_rack_master.blend"
model.parent.mkdir(parents=True,exist_ok=True);master.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for m in list(bpy.data.materials): bpy.data.materials.remove(m)
N=256
y,x=np.mgrid[0:N,0:N];u=x/N;v=y/N
def image(name,c,noncolor=False):
 a=np.asarray(c,np.float32)
 if a.ndim==2:a=np.dstack([a,a,a])
 a=np.dstack([a,np.ones((N,N),np.float32)])
 im=bpy.data.images.new(name,width=N,height=N,alpha=False)
 if noncolor:im.colorspace_settings.name="Non-Color"
 im.pixels.foreach_set(np.clip(a,0,1).ravel());im.pack();return im
def material(name,base,rough,metal,style,seed):
 rng=np.random.default_rng(seed)
 n=rng.random((N,N))-.5
 if style=="cloth":
  height=.55*np.sin(2*np.pi*36*u)*np.sin(2*np.pi*36*v)+.16*n; var=.065
 elif style=="leather":
  height=.36*np.sin(2*np.pi*(17*u+3*np.sin(11*v)))*np.sin(2*np.pi*(19*v+2*np.sin(9*u)))+.32*n;var=.07
 elif style=="metal":
  height=.2*np.sin(2*np.pi*28*v)+.40*(rng.random((N,1))-.5)+.08*n;var=.06
 elif style=="paper":
  height=.35*n+.17*np.sin(2*np.pi*13*u)*np.sin(2*np.pi*11*v);var=.045
 else:
  height=.15*np.sin(2*np.pi*(5*u+3*v))+.15*np.sin(2*np.pi*22*v)+.12*n;var=.05
 col=np.clip(np.array(base)[None,None,:]*(1+var*height[:,:,None])+.018*n[:,:,None],0,1)
 gx=(np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*.13
 gy=(np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*.13
 normal=np.dstack([-gx,-gy,np.ones_like(gx)]);normal/=np.linalg.norm(normal,axis=2,keepdims=True);normal=normal*.5+.5
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*base,1)
 ns=m.node_tree.nodes;links=m.node_tree.links;p=ns.get("Principled BSDF");p.inputs["Metallic"].default_value=metal
 # Packed image maps become ordinary runtime glTF textures.
 for suffix,im in [("Albedo",image(name+" · Albedo",col)),("Roughness",image(name+" · Roughness",np.clip(rough+.10*height,.02,.98),True)),("Normal",image(name+" · Normal",normal,True))]:
  t=ns.new("ShaderNodeTexImage");t.name=suffix;t.image=im
  if suffix=="Albedo":links.new(t.outputs["Color"],p.inputs["Base Color"])
  elif suffix=="Roughness":links.new(t.outputs["Color"],p.inputs["Roughness"])
  else:
   nm=ns.new("ShaderNodeNormalMap");nm.inputs["Strength"].default_value=.72;links.new(t.outputs["Color"],nm.inputs["Color"]);links.new(nm.outputs["Normal"],p.inputs["Normal"])
 return m
canvas=material("Petrol waxed cooking cloth",(.11,.29,.27),.81,.0,"cloth",21)
binding=material("Ox-blood leather binding",(.37,.12,.085),.64,.0,"leather",22)
brass=material("Aged brass fasteners",(.68,.43,.19),.37,.87,"metal",23)
paper=material("Parchment labels and cotton seams",(.82,.70,.47),.86,.0,"paper",24)
cinnabar=material("Terracotta chilli stoneware",(.67,.22,.12),.43,.07,"glaze",25)
jade=material("Jade herb glazed porcelain",(.26,.57,.37),.36,.05,"glaze",26)
amber=material("Honey amber spice glaze",(.80,.49,.19),.45,.08,"glaze",27)
dark=material("Dark cork and ink",(.23,.155,.085),.78,.0,"leather",28)
parts=[]
def add(obj,m):
 obj.data.materials.append(m);parts.append(obj);return obj
def box(name,pos,dim,m,bev=.004,rot=(0,0,0)):
 bpy.ops.mesh.primitive_cube_add(size=1,location=pos,rotation=rot);o=bpy.context.object;o.name=name;o.dimensions=dim
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 b=o.modifiers.new("Soft sewn edge","BEVEL");b.width=bev;b.segments=3
 bpy.ops.object.modifier_apply(modifier=b.name)
 # UVs from Blender cube keep each surface textured.
 return add(o,m)
def tube(name,pts,r,m,res=2):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.resolution_u=1;c.bevel_depth=r;c.bevel_resolution=res;c.resolution_u=1
 sp=c.splines.new('POLY');sp.points.add(len(pts)-1)
 for p,co in zip(sp.points,pts):p.co=(*co,1)
 c.use_fill_caps=True
 o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);bpy.context.view_layer.objects.active=o
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.ops.object.convert(target='MESH');return add(bpy.context.object,m)
def lathe(name,pos,profile,m,seg=24):
 # Profile includes tiny nonzero radii at ends; cap polygons close geometry.
 vs=[];fs=[]
 for z,r in profile:
  for i in range(seg):
   a=2*math.pi*i/seg;vs.append((pos[0]+math.cos(a)*r,pos[1]+math.sin(a)*r,pos[2]+z))
 for j in range(len(profile)-1):
  for i in range(seg):fs.append((j*seg+i,j*seg+(i+1)%seg,(j+1)*seg+(i+1)%seg,(j+1)*seg+i))
 fs.append(tuple(range(seg-1,-1,-1)));fs.append(tuple((len(profile)-1)*seg+i for i in range(seg)))
 me=bpy.data.meshes.new(name);me.from_pydata(vs,[],fs);me.update();o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o)
 uv=me.uv_layers.new(name="UVMap");h=profile[-1][0]-profile[0][0]
 for poly in me.polygons:
  poly.use_smooth=len(poly.vertices)==4
  for li in poly.loop_indices:
   ind=me.loops[li].vertex_index;j,i=divmod(ind,seg);uu=i/seg
   if i==0 and any((k%seg)==seg-1 for k in poly.vertices):uu=1.
   uv.data[li].uv=(uu,(profile[j][0]-profile[0][0])/max(.0001,h))
 return add(o,m)
def sphere(name,p,sc,mat):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,location=p);o=bpy.context.object;o.name=name;o.scale=sc
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 for f in o.data.polygons:f.use_smooth=True
 return add(o,mat)
# Curved front-of-belly model origin chosen at actual native hips anchor.
# The rack stays within the existing apron silhouette and clips into clothing
# only at short concealed retaining straps. Slightly angled side wings.
box("Padded back panel",(0,-.011,-.013),(.214,.028,.100),canvas,.011)
box("Leather bottom saddle",(0,-.032,-.053),(.209,.050,.021),binding,.007)
tube("Raised outer leather edging",[(-.101,-.024,.027),(-.109,-.026,.010),(-.109,-.029,-.036),(-.099,-.040,-.058),(.099,-.040,-.058),(.109,-.029,-.036),(.109,-.026,.010),(.101,-.024,.027)],.0031,binding,2)
# Two genuine retaining loops curl backward to the coat, hidden back ends.
for side in [-1,1]:
 x0=side*.077
 pts=[(x0,-.017,.028),(x0,-.006,.045),(x0,.008,.046),(x0,.017,.033),(x0,.014,.016)]
 tube("Over-coat leather strap "+str(side),pts,.006,binding,2)
 # brass stud on visible tab
 sphere("Brass tab rivet "+str(side),(x0,-.021,.027),(.005,.003,.005),brass)
 # small outward binding extensions tuck around coat curvature instead of hanging free
 box("Side belt tongue "+str(side),(side*.111,-.004,-.004),(.044,.013,.04),binding,.005,rot=(0,0,-side*.22))
# Original lathed pottery vials. Deliberately noticeably different shapes.
bottles=[(-.069,-.052,.052,.022,cinnabar,"Paprika pot"),(0,-.056,.072,.024,jade,"Jade herb flask"),(.069,-.052,.057,.021,amber,"Honey spice jar")]
for idx,(xx,yy,h,r,mat,name) in enumerate(bottles):
 z0=-.047
 pr=[(0,r*.67),(.004,r*.90),(.011,r),(h*.66,r*.97),(h*.80,r*.82),(h*.91,r*.56),(h,r*.55)]
 lathe(name,(xx,yy,z0),pr,mat)
 # embossed shoulder bands and base rings
 lathe(name+" glazed foot",(xx,yy,z0),[(.004,r*.90),(.006,r*.98),(.009,r*.98),(.010,r*.93)],mat,24)
 lathe(name+" neck collar",(xx,yy,z0),[(h-.005,r*.54),(h-.003,r*.68),(h+.002,r*.68)],brass if idx!=1 else mat,24)
 cr=r*.65
 lathe(name+" hand-cut cork",(xx,yy,z0),[(h+.001,cr*.84),(h+.003,cr),(h+.014,cr*.91),(h+.017,cr*.72)],dark,20)
 # Wrap label around vessel; quads follow cylinder profile and remain distinct.
 lathe(name+" hand-cut paper label",(xx,yy,z0),[(.015,r*1.006),(.018,r*1.017),(h*.60,r*1.016),(h*.64,r*1.0)],paper,24)
 # tiny raised icon on front-facing label band, not printed text too small to read.
 labelz=z0+h*.36;front=yy-r*1.02-.0015
 if idx==0:
  tube("Pepper icon",[(xx-.008,front,labelz+.007),(xx+.003,front-.002,labelz+.004),(xx+.006,front-.002,labelz-.002),(xx-.001,front,labelz-.007)],.0024,cinnabar,1)
  tube("Pepper stem",[(xx-.008,front,labelz+.007),(xx-.012,front,labelz+.010)],.0018,jade,1)
 elif idx==1:
  # leaf glyph, small teardrop and central vein
  sphere("Herb icon",(xx,front,labelz),(.008,.0016,.004),jade)
  tube("Herb vein",[(xx-.008,front-.002,labelz-.003),(xx+.005,front-.002,labelz+.003)],.001,dark,1)
 else:
  for dx,dz in [(-.006,-.003),(.006,-.003),(0,.005)]:
   sphere("Spice dot",(xx+dx,front,labelz+dz),(.0026,.0018,.0026),binding)
 # stitched pocket bottom band around each bottle; open top and no floating.
 xc=xx
 pts=[]
 for k in range(13):
  a=math.pi+math.pi*k/12
  pts.append((xc+math.cos(a)*(r+.006),yy+math.sin(a)*(r+.006),-.034))
 tube("Leather vessel cradle "+str(idx),pts,.0045,binding,2)
 # front lower lined canvas panel extends just enough to cradle bottle
 box("Cloth stitched sleeve "+str(idx),(xx,yy-r-.003,-.040),(.050,.007,.021),canvas,.004)
# Lower horizontal belt across pocket (keeps bottles seated) with stitched edge.
box("Binding keeper across rack",(0,-.080,-.045),(.202,.009,.016),binding,.0035)
for k in range(19):
 q=-.093+k*.0105
 tube("Individual visible sewing stitch "+str(k),[(q,-.086,-.049),(q+.004,-.086,-.044)],.0009,paper,1)
# Tiny central stamped latch clasp + brass eye
box("Central latch plate",(0,-.091,-.046),(.026,.009,.021),brass,.004)
box("Latch leather inset",(0,-.096,-.046),(.016,.003,.012),binding,.0025)
sphere("Latch rivet",(0,-.100,-.045),(.0035,.002,.0035),brass)
# Bend the organizer to the actual asymmetric Chef coat contour. Keep each
# pottery component rigid; only the padded rack, seams, and belt flex in rest.
def curve_shift(x):
 q=max(-1.12,min(1.12,x/.108))
 return .047*q*q+.017*q
for o in parts:
 if o.type!='MESH':continue
 inv=o.matrix_world.inverted()
 ws=[o.matrix_world@v.co for v in o.data.vertices]
 center=sum((v.x for v in ws))/max(1,len(ws))
 rigid=any(k in o.name for k in ["pot","flask","jar","icon","Pepper","Herb","Spice dot","vessel cradle","sleeve"])
 for v,p in zip(o.data.vertices,ws):
  p.y+=curve_shift(center if rigid else p.x);v.co=inv@p
# Actual broad leather straps extend backward to the measured coat flanks.
# Not decorative tabs suspended in front of the belly. Rear tips deliberately
# enter the coat a few millimetres; never cross the arm/leg hinge.
def strap_ribbon(name,pts,width,thickness):
 verts=[];faces=[]
 for j,p in enumerate(pts):
  before=Vector(pts[max(0,j-1)]);after=Vector(pts[min(len(pts)-1,j+1)])
  tangent=(after-before).normalized();n=Vector((tangent.y,-tangent.x,0))*thickness*.5
  center=Vector(p)
  verts.extend([tuple(center+n+Vector((0,0,-width/2))),tuple(center+n+Vector((0,0,width/2))),tuple(center-n+Vector((0,0,width/2))),tuple(center-n+Vector((0,0,-width/2)))])
 for j in range(len(pts)-1):
  for i in range(4):faces.append((j*4+i,j*4+(i+1)%4,(j+1)*4+(i+1)%4,(j+1)*4+i))
 faces += [(3,2,1,0),tuple((len(pts)-1)*4+i for i in range(4))]
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
 uv=me.uv_layers.new(name="UVMap")
 for poly in me.polygons:
  for li in poly.loop_indices:
   v=me.loops[li].vertex_index;a,b=divmod(v,4);uv.data[li].uv=(a/(len(pts)-1),b*.25)
 o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);add(o,binding)
 # a narrow seam on top, matching the original pouch's leather.
 tube(name+" stitched top edge",[(p[0],p[1],p[2]+width*.5) for p in pts],.0012,paper,1)
strap_ribbon("Left body hugging waist strap",[(-.104,.019,-.009),(-.126,.036,-.009),(-.144,.055,-.009),(-.148,.091,-.009),(-.13,.119,-.008)],.027,.006)
strap_ribbon("Right body hugging waist strap",[(.104,.050,-.009),(.121,.080,-.009),(.134,.112,-.009),(.136,.148,-.009),(.120,.174,-.008)],.027,.006)

# Seam placement is intentional; every part remains editable in source.
for o in parts:
 if o.type=='MESH':
  o.name=o.name[:62]
bpy.ops.object.select_all(action='DESELECT')
for o in parts:o.select_set(True)
bpy.context.view_layer.objects.active=parts[0]
# Record fit anchor and source semantics without embedding the private character mesh.
bpy.context.scene["fit_model"]="cat_frantic.glb (exact 9bc453625f877f30099ed202eea0196bfa880440)"
bpy.context.scene["fit_bone"]="hips";bpy.context.scene["fit_godot_rest_anchor"]=(.024,.272,.312)
bpy.ops.wm.save_as_mainfile(filepath=str(master),compress=True)
# Runtime: one indexed mesh, multiple material surfaces; no transforms or colliders.
bpy.ops.object.join();o=bpy.context.object;o.name="PocketSpiceRack"
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.export_scene.gltf(filepath=str(model),export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_image_format='AUTO',export_texcoords=True,export_normals=True)
print("SPICE RACK",len(o.data.vertices),sum(len(p.vertices)-2 for p in o.data.polygons),"materials",len(o.data.materials),model.stat().st_size)

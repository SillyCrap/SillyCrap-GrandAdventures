"""Original Sky Scout animal-mecha barding, fitted to Larry's real saddle envelope. blender -b -P this.py -- <output root>."""
import bpy, math, numpy as np, sys
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[-1]).resolve()
dest=out/'assets/models/cosmetics';mp=out/'tools/art/larry_sky_scout_barding_source/larry_cloud_dock_sky_scout_barding_master.blend'
dest.mkdir(parents=True,exist_ok=True);mp.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for m in list(bpy.data.materials):bpy.data.materials.remove(m)
N=128;y,x=np.mgrid[0:N,0:N];u=x/N;v=y/N
def image(name,c,nc=False):
 a=np.asarray(c,np.float32)
 if a.ndim==2:a=np.dstack([a,a,a])
 a=np.dstack([a,np.ones((N,N),np.float32)])
 im=bpy.data.images.new(name,width=N,height=N,alpha=False)
 if nc:im.colorspace_settings.name="Non-Color"
 im.pixels.foreach_set(np.clip(a,0,1).ravel());im.pack();return im
def material(name,col,rough,metal,kind,seed):
 rng=np.random.default_rng(seed);noise=rng.random((N,N))-.5
 if kind=='canvas':h=.37*np.sin(2*np.pi*19*u)*np.sin(2*np.pi*21*v)+.20*noise
 elif kind=='fleece':h=.50*noise+.22*np.sin(2*np.pi*12*u)*np.sin(2*np.pi*17*v)
 elif kind=='leather':h=.27*np.sin(2*np.pi*11*u)*np.sin(2*np.pi*13*v)+.33*noise
 else:h=.12*np.sin(2*np.pi*31*v)+.12*noise
 base=np.clip(np.array(col)[None,None,:]*(1+.18*h[:,:,None])+.015*noise[:,:,None],0,1)
 dx=-.24*(np.roll(h,-1,axis=1)-np.roll(h,1,axis=1));dy=-.24*(np.roll(h,-1,axis=0)-np.roll(h,1,axis=0))
 norm=np.dstack([dx,dy,np.ones_like(dx)]);norm/=np.linalg.norm(norm,axis=2,keepdims=True);norm=norm*.5+.5
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*col,1)
 ns=m.node_tree.nodes;links=m.node_tree.links;bs=ns.get("Principled BSDF");bs.inputs['Metallic'].default_value=metal
 for k,im in [('Albedo',image(name+' Albedo',base)),('Roughness',image(name+' Roughness',np.clip(rough+.09*h,.02,.95),True)),('Normal',image(name+' Normal',norm,True))]:
  t=ns.new('ShaderNodeTexImage');t.image=im;t.name=k
  if k=='Albedo':links.new(t.outputs['Color'],bs.inputs['Base Color'])
  elif k=='Roughness':links.new(t.outputs['Color'],bs.inputs['Roughness'])
  else:
   nm=ns.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.8;links.new(t.outputs['Color'],nm.inputs['Normal'] if 'Normal' in nm.inputs else nm.inputs['Color']);links.new(nm.outputs['Normal'],bs.inputs['Normal'])
 return m
ceramic=material("Snow ivory enamel armor ceramic",(.76,.79,.75),.47,.20,'metal',301)
teal=material("Jadeite deep blue green enamel",(.10,.32,.32),.36,.42,'metal',302)
charcoal=material("Charcoal flexible articulated gasket",(.045,.064,.074),.78,.02,'leather',303)
alloy=material("Weathered exposed gunmetal edges",(.24,.29,.32),.44,.65,'metal',304)
brass=material("Warm bronze fastener",(.60,.40,.20),.45,.68,'metal',305)
parts=[]
def loc(p):return Vector((p[0],-p[2],p[1]))
def mesh(name,verts,faces,mat):
 me=bpy.data.meshes.new(name);me.from_pydata([loc(p) for p in verts],[],faces);me.update();o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);me.materials.append(mat);parts.append(o)
 uv=me.uv_layers.new(name='UVMap')
 for poly in me.polygons:
  for li in poly.loop_indices:
   p=me.vertices[me.loops[li].vertex_index].co
   uv.data[li].uv=(p.y*.9+p.x*.7+.5,p.z*1.3+.5)
 # positive consistent normals
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
 return o
def bevel(o,r=.005):
 bpy.context.view_layer.objects.active=o
 mod=o.modifiers.new('Precision softened armor edges','BEVEL');mod.width=r;mod.segments=2;mod.limit_method='ANGLE';bpy.ops.object.modifier_apply(modifier=mod.name)
 return o
def plate(name,points,normal,thick,mat,r=.004):
 v=np.asarray(points,float);n=np.array(normal,float);n/=np.linalg.norm(n);back=v-thick*n
 vs=[*v,*back];l=len(v);faces=[tuple(range(l)),tuple(reversed(range(l,2*l)))]
 for i in range(l):j=(i+1)%l;faces.append((i,j,l+j,l+i))
 return bevel(mesh(name,vs,faces,mat),r)
def tube(name,pts,r,mat,cyclic=False):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.resolution_u=1;c.bevel_depth=r;c.bevel_resolution=1;c.use_fill_caps=not cyclic
 sp=c.splines.new('POLY');sp.points.add(len(pts)-1)
 for p,co in zip(sp.points,pts):p.co=(*loc(co),1)
 sp.use_cyclic_u=cyclic;o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.convert(target='MESH')
 o=bpy.context.object;o.data.materials.append(mat);parts.append(o);return o
def bolt(name,pt,normal,rad=.008,depth=.006,mat=alloy,sides=8):
 bpy.ops.mesh.primitive_cylinder_add(vertices=sides,radius=rad,depth=depth,location=loc(pt))
 o=bpy.context.object;o.name=name
 n=loc(normal);o.rotation_euler=n.to_track_quat('Z','Y').to_euler()
 o.data.materials.append(mat);parts.append(o)
 return o
# Cross-section follows surveyed actual loaded hips-posed saddle, not a generic box.
# Three separated transverse dorsal shells, with distinct outline and plate design.
# Each section z centers and widths reflect the taper of Larry's real saddle.
for idx,(z0,z1,span,ytop) in enumerate([(-.186,-.081,.355,.239),(-.311,-.200,.375,.256),(-.441,-.329,.314,.241)]):
 # Upper center ridge and left-right sloping shell shoulders. Split faceted surfaces.
 for sign in [-1,1]:
  def P(x,y,z):return (sign*x,y,z)
  normal=(0,1,0)
  points=[P(0,ytop+.019,z0+.016),P(.13,ytop+.019,z0),P(.18,ytop+.007,z0+.016),P(.18,ytop+.007,z1-.019),P(.12,ytop+.019,z1),P(0,ytop+.019,z1-.013)]
  plate('Ivory ceramic dorsal ridge %d'%idx,points,normal,.019,ceramic)
  # Sloped outer shell; near center overlap as real separate armor seam.
  points=[P(.175,ytop+.006,z0+.016),P(span-.018,.158 if idx!=2 else .145,z0+.031),P(span,.137 if idx!=2 else .128,z0+.045),P(span,.137 if idx!=2 else .128,z1-.030),P(span-.025,.167 if idx!=2 else .155,z1-.015),P(.175,ytop+.006,z1-.019)]
  plate('Beveled shoulder armor facet %d'%idx,points,(sign*.4,.9,0),.021,ceramic)
  # Exposed diagonal alloy seam on outer shoulder, and inset geometric jade stripe.
  tube('Exposed graphite joint seam',[P(.18,ytop+.023,z0+.02),P(span-.016,.178,z0+.035),P(span+.003,.151,z0+.045)],.005,alloy)
  points=[P(.213,ytop-.000,z0+.032),P(.257,ytop-.028,z0+.045),P(.263,ytop-.031,z1-.027),P(.215,ytop-.000,z1-.04)]
  plate('Jadeite identification stripe %d'%idx,points,(sign*.30,.96,0),.004,teal,.002)
  for x in [.09,.15]:
   bolt('Recessed hex dorsal fastener',P(x,ytop+.022,z0+.029),(0,1,0),.006,.005)
# Two real fitted saddle attachment rails fill the deliberately safe upper clearance.
# Lowest rail surface is Y=.201, just above the surveyed highest source saddle skin.
for sign in [-1,1]:
 def P(x,y,z):return (sign*x,y,z)
 rail=[P(.070,.217,-.429),P(.126,.217,-.429),P(.142,.217,-.384),P(.142,.217,-.146),P(.126,.212,-.093),P(.070,.212,-.093)]
 plate("Charcoal padded saddle mount rail",rail,(0,1,0),.016,charcoal,.004)
 for z,top in [(-.132,.248),(-.255,.265),(-.385,.251)]:
  bracket=[P(.082,top,z-.023),P(.129,top,z-.023),P(.129,top,z+.023),P(.082,top,z+.023)]
  plate("Raised alloy saddle mount bracket",bracket,(0,1,0),top-.213,alloy,.004)
  bolt("Bronze recessed mount cap",P(.106,top+.002,z),(0,1,0),.006,.004,brass)
# Side armor on the saddlebag flanks. It leaves all lower legs and rump clear.
# Separate inset side plates vary by z, flared center shell, compact rear.
for sign in [-1,1]:
 def P(x,y,z):return (sign*x,y,z)
 for idx,(z0,z1,xmin,xmax,lo,hi) in enumerate([(-.185,-.081,.368,.384,-.077,.137),(-.317,-.196,.381,.400,-.119,.140),(-.442,-.328,.325,.345,-.065,.130)]):
  # Right rear waist remains open for Larry's Emergency Rubber Chicken strap.
  # An abbreviated upper panel leaves the mascot's belly and legs visible.
  if sign==1 and idx==2:lo=.022
  # Native side shape avoid the belly; thickness uses survey-safe inner cut.
  pts=[P(xmin,hi,z0+.025),P(xmax,hi-.035,z0+.007),P(xmax,lo+.033,z0+.012),P(xmin,lo,z0+.052),P(xmax,lo+.028,z1-.010),P(xmax,hi-.030,z1-.013),P(xmin,hi,z1-.030)]
  plate('Charcoal shoulder suspension gasket %d'%idx,[(x+sign*.004,y,z) for x,y,z in pts],(sign,0,0),.019,charcoal,.004)
  pts2=[P(xmax+.013,hi-.011,z0+.030),P(xmax+.019,hi-.045,z0+.020),P(xmax+.021,lo+.035,z0+.028),P(xmax+.008,lo+.005,z0+.057),P(xmax+.018,lo+.032,z1-.019),P(xmax+.019,hi-.034,z1-.025),P(xmax+.009,hi-.010,z1-.036)]
  plate('Ceramic saddle flank guard %d'%idx,pts2,(sign,0,0),.019,ceramic,.005)
  # Inset angular reinforcement ribs on the dominant middle panel.
  if idx==1:
   xx=xmax+.024
   poly=[P(xx,.078,-.29),P(xx,.047,-.31),P(xx,-.047,-.29),P(xx,-.063,-.235),P(xx,.005,-.219),P(xx,.064,-.233)]
   plate("Dark central vent surround",poly,(sign,0,0),.010,alloy,.005)
   for j in range(3):
    yy=-.035+j*.027
    pts3=[P(xx+.008,yy,-.285),P(xx+.008,yy+.010,-.28),P(xx+.008,yy+.016,-.24),P(xx+.008,yy+.005,-.239)]
    plate("Jadeite inset cooling grille",pts3,(sign,0,0),.008,teal,.002)
   for y,z in [(.095,-.29),(-.065,-.26),(.09,-.228)]:
    bolt("Bronze recessed armor bolt",P(xx+.005,y,z),(sign,0,0),.006,.004,brass)
  elif not (sign==1 and idx==2):
   xx=xmax+.024
   poly=[P(xx,hi-.050,z0+.029),P(xx,hi-.062,z0+.041),P(xx,lo+.062,z1-.03),P(xx,lo+.078,z1-.023)]
   plate("Jadeite beveled rail stripe",poly,(sign,0,0),.006,teal,.002)
# Central spine panel and decorative flush indicator, not a weapon or projection.
for z in [-.132,-.248,-.384]:
 plate("Flush graphite dorsal hinge",[(-.048,.279,z-.018),(.048,.279,z-.018),(.063,.279,z+.018),(-.063,.279,z+.018)],(0,1,0),.025,alloy,.003)
 plate("Jadeite inset dorsal panel",[(-.029,.282,z-.011),(.029,.282,z-.011),(.034,.282,z+.010),(-.034,.282,z+.010)],(0,1,0),.006,teal,.002)
# Anchor to existing hips; center mount reference is real Godot rest coordinates.
center=Vector((0,.10,-.26))
bpy.context.scene['hero_source']='Larry exact GLB Git blob 3dbefb8110b444f445e3a84041fe0ce721f129b8'
bpy.context.scene['fit_note']='hips Vector3(0,.10,-.26), back; actual 12 sampled pose envelope and original saddle dimensions'
# Master is editable in original body coordinate axes, export only shifts the mount origin.
bpy.ops.wm.save_as_mainfile(filepath=str(mp),compress=True)
bpy.ops.object.select_all(action='DESELECT')
for o in parts:o.location-=loc(center);o.select_set(True)
bpy.context.view_layer.objects.active=parts[0];bpy.ops.object.join();o=bpy.context.object;o.name="LarryJadeiteSkyScoutBarding"
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
file=dest/'larry_cloud_dock_sky_scout_barding.glb'
bpy.ops.export_scene.gltf(filepath=str(file),export_format='GLB',use_selection=True,export_apply=True,export_materials='EXPORT',export_image_format='AUTO',export_texcoords=True,export_normals=True)
print('LARRY BARDING',len(o.data.vertices),sum(len(f.vertices)-2 for f in o.data.polygons),len(o.data.materials),file.stat().st_size)

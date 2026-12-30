"""Original emergency honey milk canteen for the exact Super Slug native pelvis mount.
Run: blender -b --python author_slug_emergency_flask.py -- OUTPUT_DIRECTORY
Blender +Z up, -Y forward. Mesh component origins are Godot rest-model mount
points; no character model, skin, pose, rig or body physics is edited.
All image maps are original material-directed procedural paintings.
"""
import bpy, math, sys
from mathutils import Vector, Matrix
from pathlib import Path
import numpy as np
pi=math.pi
OUT=Path(sys.argv[sys.argv.index('--')+1]).resolve();OUT.mkdir(parents=True,exist_ok=True)

def reset():bpy.ops.wm.read_factory_settings(use_empty=True)
def put_image(name,a,noncolor=False):
 a=np.asarray(a,dtype=np.float32)
 if a.ndim==2:a=np.repeat(a[:,:,None],3,axis=2)
 h,w,_=a.shape;g=bpy.data.images.new(name,width=w,height=h,alpha=True)
 if noncolor:g.colorspace_settings.name='Non-Color'
 rgba=np.concatenate((np.clip(a,0,1),np.ones((h,w,1),dtype=np.float32)),axis=2)
 g.pixels.foreach_set(rgba.flatten());g.update();g.pack();return g
def mat(name,color,rough=.6,metal=0.,pattern='solid',seed=4):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
 nodes=m.node_tree.nodes;p=nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*color,1);p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
 if pattern=='solid':return m
 n=256;rng=np.random.default_rng(seed);u,v=np.meshgrid(np.arange(n)/n,np.arange(n)/n)
 cloud=np.sin(u*19+np.sin(v*12)*1.3)*np.cos(v*17-u*7)
 speck=rng.normal(0,.035,(n,n))
 if pattern=='bamboo':
  fibers=np.sin(u*2*pi*54+2*np.sin(v*14)+.5*np.cos(v*53));grain=.6*fibers+.25*np.sin(u*2*pi*8+v)
  h=.35*fibers+.25*grain;var=.08*cloud+.10*grain+speck
 elif pattern=='jade':
  veins=np.exp(-((np.sin(18*u+8*np.sin(v*10.))+0.1)*5)**2)
  h=.25*cloud+.32*veins;var=.16*cloud-.24*veins+speck*.6
 elif pattern=='paper':
  # Subtle longitudinal paper-fiber relief and natural interleaved cross-grain.
  fibers=np.sin(u*2*pi*53+.44*np.sin(v*2*pi*3)+.23*np.sin(v*39))
  cross=np.sin(v*2*pi*37+.23*np.cos(u*31))
  h=.12*fibers+.036*cross+.028*speck
  var=.022*fibers+.014*cloud+speck*.20
 elif pattern=='drumskin':
  # Stretched skin pores and directional fibrous microstructure.
  pores=np.maximum(0,rng.normal(0,1,(n,n))-1.2)
  fibers=np.sin(u*2*pi*41+.25*np.sin(v*28))
  h=.045*fibers-.018*pores+.022*cloud
  var=.025*cloud-.016*pores+.012*fibers
 elif pattern=='lacquer':
  # Thin lacquer wears in slight directional polishing scratches, not rough wood bump.
  polish=np.sin(u*2*pi*59+.5*np.sin(v*12))
  h=.034*polish+.012*cloud+.015*speck
  var=.008*polish+.018*cloud+.012*speck
 elif pattern=='porcelain':
  # Fine hand-glazed celadon: low-relief irregular kiln crazing with no repeating waves.
  sites=rng.uniform(0.,1.,(180,2))
  first=np.full((n,n),4.);second=first.copy()
  for sx,sy in sites:
   dx=np.abs(u-sx);dy=np.abs(v-sy)
   d=np.minimum(dx,1-dx)**2+np.minimum(dy,1-dy)**2
   second=np.minimum(second,np.maximum(first,d));first=np.minimum(first,d)
  fissure=np.exp(-((np.sqrt(second)-np.sqrt(first))/.0016)**2)
  h=.012*fissure+.018*speck
  var=.018*cloud-.045*fissure+speck*.16
 elif pattern=='eggshell':
  freckles=np.maximum(0,rng.normal(0,1,(n,n))-1.45)
  h=.035*speck+.014*freckles+.02*cloud
  var=.018*cloud-.17*freckles+speck*.35
 elif pattern=='carrot':
  fibers=np.sin(u*2*pi*26+.4*np.sin(v*16)+.22*np.cos(v*48))
  h=.11*fibers+.04*np.sin(v*2*pi*8+1.2*np.sin(u*4*pi))+.035*speck
  var=.025*fibers+.028*cloud+speck*.55
 elif pattern=='cloth':
  a=np.sin(2*pi*u*52+.12*np.sin(v*60));b=np.sin(2*pi*v*48)
  h=.48*a*b+.23*a+.23*b;var=.09*a*b+.055*cloud+speck
 elif pattern=='leather':
  h=.52*np.sin(u*87+v*67)*np.cos(u*69-v*83)+.26*cloud+speck*.7
  var=.13*cloud+.07*h+speck
 elif pattern=='metal':
  h=.18*np.sin(v*2*pi*91+u*.7)+.21*cloud;var=.14*cloud+.034*np.sin(v*2*pi*91)+speck*.6
 else:
  h=.26*cloud+.13*speck;var=.075*cloud+speck*.5
 rgb=np.asarray(color)[None,None,:]*(1+var[:,:,None]);r=np.clip(rough+.055*cloud+.045*speck,.08,.98)
 gy,gx=np.gradient(h);normal=np.stack((-gx*1.4,-gy*1.4,np.ones_like(gx)),2);normal/=np.linalg.norm(normal,axis=2,keepdims=True)
 for label,im,inp in [('albedo',put_image(name+'_albedo',rgb),p.inputs['Base Color']),('roughness',put_image(name+'_roughness',r,True),p.inputs['Roughness'])]:
  t=nodes.new('ShaderNodeTexImage');t.image=im;m.node_tree.links.new(t.outputs['Color'],inp)
 t=nodes.new('ShaderNodeTexImage');t.image=put_image(name+'_normal',(normal+1)*.5,True)
 normalmap=nodes.new('ShaderNodeNormalMap');normalmap.inputs['Strength'].default_value={'paper':.42,'drumskin':.40,'lacquer':.30,'metal':.42,'bamboo':.55,'cloth':.60,'leather':.50}.get(pattern,.5)
 m.node_tree.links.new(t.outputs['Color'],normalmap.inputs['Color']);m.node_tree.links.new(normalmap.outputs['Normal'],p.inputs['Normal'])
 return m
def mesh(name,vs,faces,m,uv=None):
 d=bpy.data.meshes.new(name+' mesh');d.from_pydata(vs,[],faces);d.update()
 o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o);d.materials.append(m)
 for p in d.polygons:p.use_smooth=True
 if uv:
  l=d.uv_layers.new(name='UVMap')
  for p in d.polygons:
   for i,idx in enumerate(p.loop_indices):l.data[idx].uv=uv[p.index][i]
 return o
def sphere(name,loc,scale,m,seg=28,rings=16):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=rings,location=loc)
 o=bpy.context.object;o.name=name;o.scale=scale;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 o.data.materials.append(m)
 for p in o.data.polygons:p.use_smooth=True
 return o
def tube(name,points,radius,m,n=10):
 pp=[Vector(q) for q in points];verts=[];faces=[];uv=[]
 for i,p in enumerate(pp):
  tang=(pp[min(i+1,len(pp)-1)]-pp[max(i-1,0)]).normalized()
  ref=Vector((0,0,1)) if abs(tang.z)<.94 else Vector((1,0,0))
  a=tang.cross(ref).normalized();b=tang.cross(a).normalized()
  for j in range(n):
   t=2*pi*j/n;verts.append(p+radius*(math.cos(t)*a+math.sin(t)*b))
 for i in range(len(pp)-1):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n))
   uv.append([(j/n,i/(len(pp)-1)),((j+1)/n,i/(len(pp)-1)),((j+1)/n,(i+1)/(len(pp)-1)),(j/n,(i+1)/(len(pp)-1))])
 faces.extend([tuple(reversed(range(n))),tuple(range((len(pp)-1)*n,len(pp)*n))]);circle=[(.5+.45*math.cos(2*pi*j/n),.5+.45*math.sin(2*pi*j/n)) for j in range(n)];uv.extend([list(reversed(circle)),circle])
 return mesh(name,verts,faces,m,uv)
def loft(name,rows,m,n=48):
 # Cross-section in XY, z profile. Include inside return rows for genuine wall thickness.
 verts=[];faces=[];uv=[]
 for z,r,dx,dy in rows:
  for j in range(n):
   a=2*pi*j/n;verts.append((dx+r*math.cos(a),dy+r*math.sin(a),z))
 for i in range(len(rows)-1):
  for j in range(n):
   a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n));uv.append([(j/n,i/(len(rows)-1)),((j+1)/n,i/(len(rows)-1)),((j+1)/n,(i+1)/(len(rows)-1)),(j/n,(i+1)/(len(rows)-1))])
 for i in [0,len(rows)-1]:
  inds=list(range(i*n,(i+1)*n));uvrow=[(.5+.45*math.cos(2*pi*j/n),.5+.45*math.sin(2*pi*j/n)) for j in range(n)]
  if i==0:inds.reverse();uvrow.reverse()
  faces.append(inds);uv.append(uvrow)
 return mesh(name,verts,faces,m,uv)
def torus(name,loc,r,t,m,rot=(0,0,0),major=32):
 bpy.ops.mesh.primitive_torus_add(major_segments=major,minor_segments=8,location=loc,rotation=rot,major_radius=r,minor_radius=t)
 o=bpy.context.object;o.name=name;o.data.materials.append(m)
 for p in o.data.polygons:p.use_smooth=True
 return o
def strap(name,points,width,m):
 # Flat fabric/leather strap following surface; cross-section is a real band.
 pp=[Vector(q) for q in points];vs=[];faces=[];uv=[]
 for i,p in enumerate(pp):vs.extend([p+Vector((0,-width*.5,0)),p+Vector((0,width*.5,0))])
 for i in range(len(pp)-1):faces.append((2*i,2*i+1,2*i+3,2*i+2));uv.append([(0,i/(len(pp)-1)),(1,i/(len(pp)-1)),(1,(i+1)/(len(pp)-1)),(0,(i+1)/(len(pp)-1))])
 o=mesh(name,vs,faces,m,uv);mod=o.modifiers.new('Actual strap thickness','SOLIDIFY');mod.thickness=.006;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name);return o
def export(name):
 # Merge all visual pieces into one scene mesh, retaining material slots;
 # sparse small accessory, no gameplay bones or effects.
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
 # Preserve editable named individual components in the packed original master.
 bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(name+'_master.blend')))
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join();o=bpy.context.object;o.name=name
 bpy.context.scene.cursor.location=(0.,0.,0.);bpy.ops.object.origin_set(type='ORIGIN_CURSOR');bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
 o.data.calc_loop_triangles();print('ART',name,'triangles',len(o.data.loop_triangles),'materials',len(o.data.materials))
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_yup=True,export_apply=True,export_animations=False,export_materials='EXPORT',export_cameras=False,export_lights=False)

def box(name,loc,half,m,bevel=.006):
 bpy.ops.mesh.primitive_cube_add(size=2,location=loc);o=bpy.context.object;o.name=name;o.scale=half
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 o.data.materials.append(m);v=o.modifiers.new('Rounded material edge','BEVEL');v.width=bevel;v.segments=3
 bpy.ops.object.modifier_apply(modifier=v.name)
 return o
def side_profile(name,outline,x1,x2,m):
 vs=[(x,y,z) for x in (x1,x2) for y,z in outline];n=len(outline)
 faces=[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
 ys=[p[0] for p in outline];zs=[p[1] for p in outline]
 uvp=[((y-min(ys))/(max(ys)-min(ys)),(z-min(zs))/(max(zs)-min(zs))) for y,z in outline]
 uv=[list(reversed(uvp)),uvp]+[[(i/n,0),((i+1)/n,0),((i+1)/n,1),(i/n,1)] for i in range(n)]
 o=mesh(name,vs,faces,m,uv);bpy.context.view_layer.objects.active=o
 v=o.modifiers.new('Hand rounded edge','BEVEL');v.width=.003;v.segments=3;bpy.ops.object.modifier_apply(modifier=v.name)
 return o
def scale_all(f):
 for o in bpy.context.scene.objects:
  if o.type=="MESH":
   o.location*=f;o.scale*=f







def elliptical(name,rows,m,n=36):
    vs=[];uv=[];faces=[]
    for z,rx,ry,xc,yc in rows:
        for j in range(n):
            a=j*2*pi/n;vs.append((xc+rx*math.cos(a),yc+ry*math.sin(a),z))
    for i in range(len(rows)-1):
        for j in range(n):
            a=i*n+j;b=i*n+(j+1)%n;faces.append((a,b,b+n,a+n))
            uv.append([(j/n,i/(len(rows)-1)),((j+1)/n,i/(len(rows)-1)),((j+1)/n,(i+1)/(len(rows)-1)),(j/n,(i+1)/(len(rows)-1))])
    for i in [0,len(rows)-1]:
        inds=list(range(i*n,(i+1)*n));uvrow=[(.5+.45*math.cos(2*pi*j/n),.5+.45*math.sin(2*pi*j/n)) for j in range(n)]
        if i==0:inds.reverse();uvrow.reverse()
        faces.append(inds);uv.append(uvrow)
    return mesh(name,vs,faces,m,uv)

def flask():
    reset()
    enamel=mat('Weathered blue-green enamel canteen',(.055,.31,.34),.48,.12,'lacquer',seed=16)
    brass=mat('Warm old brass cap and raised rims',(.64,.39,.09),.45,.56,'metal',seed=24)
    leather=mat('Oxblood harness leather',(.25,.053,.035),.82,0,'leather',seed=12)
    cream=mat('Cream enamel lightning emblem and piping',(.86,.77,.51),.51,0,'porcelain',seed=18)
    # Local origin is belt loop: compact flask hangs just below it, in front.
    # Native mount on pelvis at (-.19,.36,.295), tilted away from dominant left arm.
    rows=[(-.147,.031,.018,0,-.018),(-.142,.050,.029,0,-.024),(-.128,.062,.035,0,-.027),(-.073,.066,.038,0,-.030),(-.040,.058,.036,0,-.029),(-.026,.044,.031,0,-.027),(-.014,.025,.023,0,-.025),(.006,.023,.020,0,-.024)]
    elliptical('Flattened sculpted enamel milk flask',rows,enamel)
    elliptical('Brass foot protection',[(z,rx+.002,ry+.002,x,y) for z,rx,ry,x,y in rows[:3]],brass,32)
    elliptical('Neck retaining flange',[(-.013,.027,.023,0,-.025),(-.007,.030,.025,0,-.025),(-.003,.028,.022,0,-.024)],brass,32)
    elliptical('Knurled screw lid',[(.001,.024,.022,0,-.024),(.007,.027,.024,0,-.024),(.024,.027,.024,0,-.024),(.030,.022,.020,0,-.024)],brass,32)
    for j in range(16):
        a=2*pi*j/16
        tube('Individual lid knurl',[(.027*math.cos(a),-.024+.024*math.sin(a),.008),(.027*math.cos(a),-.024+.024*math.sin(a),.023)],.0014,brass,5)
    # Native gold belt remains exposed: two short harness loops, then retaining band.
    for x in [-.038,.038]:
        tube('Leather loop folded over belt',[(x,.026,.030),(x,.039,.022),(x,.033,.003),(x,.009,-.022),(x,-.006,-.045)],.0065,leather,8)
        sphere('Belt-loop brass stud',(x,.009,-.019),(.006,.003,.006),brass,12,8)
    elliptical('Full narrow leather retaining band',[(-.112,.066,.039,0,-.030),(-.095,.067,.040,0,-.030)],leather,36)
    for z in [-.110,-.097]:
        for j in range(16):
            a=j*2*pi/16
            # actual small stitching, visible under high resolution
            tube('Cream harness stitching',[(.0678*math.cos(a),-.03+.0408*math.sin(a),z),(.0678*math.cos(a+.10),-.03+.0408*math.sin(a+.10),z)],.0008,cream,5)
    # Embossed shield badge and raised hand-modeled angular superhero lightning.
    # Forward is Blender -Y = Godot +Z.
    o=box('Rounded brass badge base',(0,-.068,-.065),(.038,.003,.033),brass,.003)
    o=box('Cream badge inset',(0,-.072,-.065),(.031,.002,.026),cream,.002)
    pts=[(-.006,-.039),(.012,-.039),(.002,-.060),(.016,-.060),(-.011,-.092),(-.003,-.069),(-.017,-.069)]
    vs=[(x,y,z) for y in [-.075,-.079] for x,z in pts]
    n=len(pts);faces=[tuple(range(n)),tuple(reversed(range(n,n*2)))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    uv=[[( (vs[i][0]+.03)/.06,(vs[i][2]+.10)/.08 ) for i in f] for f in faces]
    mesh('Raised emergency lightning emblem',vs,faces,enamel,uv)
    # Small front honey-drop finial keeps character specific identity.
    sphere('Raised honey droplet',(0,-.05,-.128),(.008,.005,.011),brass,14,9)
    export('slug_cloud_dock_emergency_milk_flask')

flask()

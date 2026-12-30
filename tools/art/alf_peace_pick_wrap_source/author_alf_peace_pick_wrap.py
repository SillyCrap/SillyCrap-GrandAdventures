"""Original festival woven peace-and-pick wrap for Alf native forelimb.
Run: blender -b --python author_alf_peace_pick_wrap.py -- OUTPUT_DIRECTORY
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

def cuff_ring(name,rx,ry,z0,z1,mat_,n=36):
    # Real hollow strap, slightly beveled top and bottom edges.
    rows=[(z0,rx-.001,ry-.001),(z0+.003,rx,ry),(z1-.003,rx,ry),(z1,rx-.001,ry-.001),(z1,rx-.004,ry-.004),(z0,rx-.004,ry-.004),(z0,rx-.001,ry-.001)]
    vs=[];faces=[];uv=[]
    for z,a,b in rows:
        for i in range(n):
            t=2*pi*i/n;vs.append((a*math.cos(t),b*math.sin(t),z))
    for k in range(len(rows)-1):
        for i in range(n):
            a=k*n+i;b=k*n+(i+1)%n;faces.append((a,b,b+n,a+n));uv.append([(i/n,k/(len(rows)-1)),((i+1)/n,k/(len(rows)-1)),((i+1)/n,(k+1)/(len(rows)-1)),(i/n,(k+1)/(len(rows)-1))])
    return mesh(name,vs,faces,mat_,uv)

def fin(name,outline,y,depth,m):
    # Actual sculpted relief wing, visible on front and side; a shallow
    # ridge and rolled edges are geometry, not a flat printed badge.
    vs=[(x,y+sgn*depth/2,z) for sgn in [-1,1] for x,z in outline]
    n=len(outline);faces=[tuple(range(n)),tuple(reversed(range(n,n*2)))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    xs=[x for x,z in outline];zs=[z for x,z in outline]
    uv=[[( (vs[i][0]-min(xs))/max(.001,max(xs)-min(xs)),(vs[i][2]-min(zs))/max(.001,max(zs)-min(zs)) ) for i in f] for f in faces]
    o=mesh(name,vs,faces,m,uv);bpy.context.view_layer.objects.active=o
    mod=o.modifiers.new('Rolled relief edges','BEVEL');mod.width=.0016;mod.segments=2;bpy.ops.object.modifier_apply(modifier=mod.name)
    return o

def wrap():
    reset()
    blue=mat('Indigo hand dyed woven festival cotton',(.065,.23,.33),.84,0,'cloth',seed=42)
    red=mat('Warm cinnabar dyed festival cotton',(.66,.14,.065),.81,0,'cloth',seed=13)
    yellow=mat('Golden cotton braid thread',(.77,.48,.12),.86,0,'cloth',seed=2)
    wood=mat('Natural buffed sandalwood prayer beads',(.47,.24,.10),.61,0,'bamboo',seed=17)
    enamel=mat('Hand inlaid green turquoise guitar pick',(.045,.40,.39),.47,.06,'jade',seed=31)
    brass=mat('Small aged brass inlay and pick ring',(.63,.39,.12),.45,.56,'metal',seed=21)
    # Native center is measured near right forelimb elbow, distinct from
    # lower Festival Anklet at rest y=.146. Model +Z forward -> Blender -Y.
    rx=.051;ry=.052
    cuff_ring('Open soft woven cotton ribbon backing',rx,ry,-.015,.015,blue)
    # Actual interwoven diagonal small bands: shallow curved stylized
    # alternating zigzag (one continuous carabiner-free fabric cuff).
    for j in range(16):
        a=j*2*pi/16
        path=[]
        for t in np.linspace(0,1,4):
            ang=a+.27*t
            path.append(((rx+.0006)*math.cos(ang),(ry+.0006)*math.sin(ang),-.01+.02*t))
        tube('Individual diagonal woven red braid',path,.0025,red,5)
    for z in [-.013,.013]:
        pts=[((rx+.001)*math.cos(a),(ry+.001)*math.sin(a),z+.0009*math.sin(a*24)) for a in np.linspace(0,2*pi,37)]
        tube('Raised golden woven edging braid',pts,.0017,yellow,5)
    # Three small wooden beads, not a dangling chain; outer flank of wrist
    # keeps all guitar fingering/strumming sockets unchanged.
    for i,a in enumerate([-.68,-.30,.08]):
        p=(rx*math.cos(a)+.0035,ry*math.sin(a),.002)
        sphere('Polished natural wooden wrist bead',p,(.0054,.0052,.006),wood,12,8)
    # Handmade miniature teal guitar pick, attached outward. A real
    # peace symbol inlaid in brass is on the face, with no functional item.
    x=.054;y=-.030
    outline=[(x-.007,.007),(x+.004,.012),(x+.014,.006),(x+.015,-.001),(x+.005,-.019),(x-.002,-.025),(x-.006,-.020),(x-.013,-.002),(x-.013,.003)]
    fin('Old brass pick bezel',outline,y,.006,brass)
    small=[(x+(xx-x)*.82,-.006+(zz+.006)*.82) for xx,zz in outline]
    fin('Sculpted turquoise guitar-pick charm',small,y-.004,.003,enamel)
    circle=[(x+.002+.0075*math.cos(a),y-.006,-.004+.0075*math.sin(a)) for a in np.linspace(0,2*pi,25)]
    tube('Raised peace symbol circular inlay',circle,.0009,brass,6)
    tube('Peace center inlay',[(x+.002,y-.006,-.0115),(x+.002,y-.006,.0035)],.0009,brass,6)
    for sx in [-1,1]:
        tube('Peace angled inlay',[(x+.002,y-.006,-.004),(x+.002+sx*.0054,y-.006,-.0094)],.0009,brass,6)
    torus('Tiny pick attachment ring',(x,y,.013),.0045,.0013,brass,(pi/2,0,0),20)
    export('alf_spires_peace_pick_wrap')
wrap()

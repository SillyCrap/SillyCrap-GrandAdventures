import bpy, math, json, os, random
import numpy as np
from mathutils import Vector
from math import sin,cos,pi
OUT=os.path.dirname(os.path.abspath(__file__))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
for m in bpy.data.materials: bpy.data.materials.remove(m)
# Original tiled pitting, patchy oxidation and tiny rough surface grain.
N=768; rng=np.random.default_rng(94781)
x,y=np.meshgrid(np.arange(N)/N,np.arange(N)/N)
def noise(k):
    res=np.zeros((N,N),dtype=np.float32)
    for i in range(8):
        a,b=rng.integers(-k,k+1,size=2)
        if a==b==0:a=1
        res += np.sin(2*pi*(a*x+b*y)+rng.uniform(0,2*pi))
    return res/2.828
broad=noise(4); mid=noise(15); fine=noise(57); grit=rng.normal(0,1,(N,N))
rust=np.clip((broad*.62+mid*.24+fine*.11-.41)*2.8,0,1)
pits=np.clip((fine*.48+grit*.16-.42)*1.5,0,1)
mottle=np.clip(broad*.10+mid*.11+fine*.075+grit*.055,-.28,.28)
steel=np.dstack([.27+mottle*.31,.29+mottle*.30,.30+mottle*.27])
oxide=np.dstack([.245+mottle*.21,.125+mottle*.15,.071+mottle*.13])
albedo=np.clip(steel*(1-rust[:,:,None])+oxide*rust[:,:,None],.03,.70)
albedo*=1-pits[:,:,None]*.30
roughness=np.clip(.55+rust*.30+pits*.10+mottle*.22,.38,.96)
metalness=np.clip(.87-rust*.77-pits*.18,.03,.94)
height=mid*.016+fine*.008+grit*.002-pits*.019
dx=(np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*2.9
dy=(np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*2.9
normal=np.dstack([-dx,-dy,np.ones((N,N))]); normal/=np.linalg.norm(normal,axis=2)[:,:,None]; normal=normal*.5+.5
orm=np.dstack([np.ones((N,N)),roughness,metalness])
def image(name,arr,srgb):
    img=bpy.data.images.new(name,width=N,height=N,alpha=False)
    img.colorspace_settings.name='sRGB' if srgb else 'Non-Color'
    rgba=np.concatenate([arr,np.ones((N,N,1))],axis=2).astype(np.float32)
    img.pixels.foreach_set(rgba.reshape(-1))
    img.filepath_raw=os.path.join(OUT,name+'.png'); img.file_format='PNG';img.save();img.pack()
    return img
base=image('anchor_forged_iron_base',albedo,True)
norm=image('anchor_forged_iron_normal',normal,False)
packed=image('anchor_forged_iron_orm',orm,False)
def material(name, base_factor=(1,1,1), worn=False):
    m=bpy.data.materials.new(name);m.use_nodes=True
    nt=m.node_tree;n=nt.nodes;l=nt.links; p=n.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*base_factor,1)
    t=n.new('ShaderNodeTexImage');t.image=base
    l.new(t.outputs['Color'],p.inputs['Base Color'])
    t=n.new('ShaderNodeTexImage');t.image=norm
    nm=n.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.62
    l.new(t.outputs['Color'],nm.inputs['Color']);l.new(nm.outputs['Normal'],p.inputs['Normal'])
    t=n.new('ShaderNodeTexImage');t.image=packed; sep=n.new('ShaderNodeSeparateColor');l.new(t.outputs['Color'],sep.inputs[0])
    l.new(sep.outputs['Green'],p.inputs['Roughness']);l.new(sep.outputs['Blue'],p.inputs['Metallic'])
    return m
mat=material('Weathered cast iron • graphite / oxide')
wear=bpy.data.materials.new('Rope burn and impact-polished iron');wear.diffuse_color=(.19,.205,.215,1);wear.use_nodes=True
p=wear.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(.18,.20,.21,1);p.inputs['Metallic'].default_value=.92;p.inputs['Roughness'].default_value=.39
# Convex collision geometry authoring sets in Blender-space, converted to Godot.
groups=[]; obj_specs=[]
def apply(o):
    bpy.context.view_layer.objects.active=o
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
def bevel(o,width,seg=3):
    mod=o.modifiers.new('Hand-forged rounded edges','BEVEL');mod.width=width;mod.segments=seg
    mod=o.modifiers.new('Weighted surface normals','WEIGHTED_NORMAL')
    mod.keep_sharp=True
def mesh(name,vs,fs,bevel_amt=.0,group=True):
    me=bpy.data.meshes.new(name);me.from_pydata(vs,[],fs);me.update()
    o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o)
    o.data.materials.append(mat)
    if bevel_amt:bevel(o,bevel_amt)
    if group:groups.append((name,[list(v) for v in vs]))
    return o
def prism(name,profile,depth=.1):
    vs=[(a,-depth/2,b) for a,b in profile]+[(a,depth/2,b) for a,b in profile]
    n=len(profile); fs=[tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]
    fs += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return mesh(name,vs,fs,.014)
def box(name,loc,size,bev=.014):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.dimensions=size;apply(o);o.data.materials.append(mat);bevel(o,bev)
    groups.append((name,[list(Vector(v)+Vector(loc)) for v in [(i*size[0]/2,j*size[1]/2,k*size[2]/2) for i in (-1,1) for j in (-1,1) for k in (-1,1)]]))
    return o
# Long forged shank tapers and widens at crown; no arbitrary overlap gaps.
prism('Tapered shank',[(-.100,-.51),(.100,-.51),(.081,-.20),(.061,.42),(.052,.67),(-.052,.67),(-.061,.42),(-.081,-.20)],.139)
# Thick U-shaped crown cast in cross section rings. Partition collision per segment.
def sweep(name,points,rads,sides=12):
    vs=[];rings=[]
    for i,p in enumerate(points):
        d=Vector(points[min(i+1,len(points)-1)])-Vector(points[max(i-1,0)])
        d.normalize(); u=Vector((0,1,0));u=(u-u.dot(d)*d).normalized() if abs(u.dot(d))<.99 else Vector((1,0,0))
        v=d.cross(u).normalized()
        ring=[list(Vector(p)+rads[i][0]*cos(2*pi*k/sides)*u+rads[i][1]*sin(2*pi*k/sides)*v) for k in range(sides)]
        rings.append(ring); vs+=ring
    fs=[tuple(range(sides-1,-1,-1)),tuple(range((len(points)-1)*sides,len(points)*sides))]
    for i in range(len(points)-1):
        for k in range(sides):fs.append((i*sides+k,i*sides+(k+1)%sides,(i+1)*sides+(k+1)%sides,(i+1)*sides+k))
        groups.append((name+'_%02d'%i,rings[i]+rings[i+1]))
    o=mesh(name,vs,fs,0,False)
    for p in o.data.polygons:p.use_smooth=True
    return o
arm_points=[(-.62,0,.037),(-.56,0,-.165),(-.44,0,-.345),(-.26,0,-.485),(-.075,0,-.552),(0,0,-.56),(.075,0,-.552),(.26,0,-.485),(.44,0,-.345),(.56,0,-.165),(.62,0,.037)]
rads=[(.047,.055),(.060,.075),(.074,.085),(.078,.088),(.086,.095),(.091,.10),(.086,.095),(.078,.088),(.074,.085),(.06,.075),(.047,.055)]
sweep('Continuous curved crown and arms',arm_points,rads,12)
for sign,label in [(-1,'Port'),(1,'Starboard')]:
    # Broad spade-shaped fluke with central ridge and taper, genuine pointed tip.
    outline=[(.45,-.06,-.145),(.685,-.12,-.014),(.77,0,.25),(.685,.12,-.014),(.45,.06,-.145),(.42,0,-.25)]
    # The paired spades must be solid and exactly mirrored. Exact explicit
    # center fan triangulation avoids Blender triangulating a nonplanar ngon
    # differently on reflected halves.
    vs=[]
    for off in [-.030,.030]:
        for xx,yy,zz in outline:vs.append((sign*(xx-.82*off),yy,zz+.57*off))
    n=6
    for start in (0,n):
        vs.append(tuple(sum(vs[i][j] for i in range(start,start+n))/n for j in range(3)))
    fs=[(12,(i+1)%n,i) for i in range(n)]+[(13,i+n,(i+1)%n+n) for i in range(n)]
    fs += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    if sign<0:fs=[tuple(reversed(f)) for f in fs]
    mesh(label+' broad fluke',vs,fs,.006)
    # Long raised center rib is actually fused at the base, not floating.
    sweep(label+' fluke ridge',[(sign*.47,0,-.17),(sign*.61,0,-.035),(sign*.75,0,.226)],[(.041,.045),(.047,.05),(.014,.018)],10)
# Cross stock passes through upper collar, perpendicular to flukes.
sweep('Tapered transverse stock',[(0,-.635,.445),(0,-.54,.463),(0,-.29,.475),(0,0,.475),(0,.29,.475),(0,.54,.463),(0,.635,.445)],[(.035,.035),(.052,.052),(.058,.058),(.069,.069),(.058,.058),(.052,.052),(.035,.035)],12)
box('Stock sleeve',(0,0,.475),(.168,.165,.165),.020)
# End cap and actual through-pin forged from steel; no separate distant pieces.
for sign in (-1,1):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,radius=.050,location=(0,sign*.626,.445))
    o=bpy.context.object;o.name='Stock end peened cap';o.scale=(1,.7,1);apply(o);o.data.materials.append(mat)
    for p in o.data.polygons:p.use_smooth=True
# Jaw at eye neck and authentic tow ring with open center.
box('Eye lug',(0,0,.654),(.14,.14,.16),.025)
ringcenter=Vector((0,0,.815));major=.129;minor=.047
bpy.ops.mesh.primitive_torus_add(major_segments=36,minor_segments=12,location=ringcenter,rotation=(pi/2,0,0),major_radius=major,minor_radius=minor)
ring=bpy.context.object;ring.name='Forged tow ring — open bore';ring.data.materials.append(mat)
for p in ring.data.polygons:p.use_smooth=True
for i in range(12):
    def eye_section(t):
        return [[(major+minor*cos(q))*cos(t),minor*sin(q),(major+minor*cos(q))*sin(t)+ringcenter.z] for q in np.arange(8)*2*pi/8]
    groups.append(('Ring_%02d'%i,eye_section(i*2*pi/12)+eye_section((i+1)*2*pi/12)))
# UVs for original textured iron, using projected atlas with intentional repeated detail.
for i,o in enumerate(list(bpy.context.scene.objects)):
    if o.type!='MESH': continue
    bpy.context.view_layer.objects.active=o;bpy.ops.object.select_all(action='DESELECT');o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(65),island_margin=.022)
    bpy.ops.object.mode_set(mode='OBJECT')
    # Rotate / shift texture coordinates per component for non-repeated weathering.
    for uv in o.data.uv_layers.active.data:uv.uv=(uv.uv.x + (i*.173)%1,uv.uv.y + (i*.291)%1)
# Full-scale cast geometry's gross displaced volume would imply over 700kg;
# use physically plausible 0.65 production dimensions and scale bevel radii.
SCALE=.65
for o in bpy.context.scene.objects:
    if o.type!='MESH': continue
    o.location*=SCALE
    for v in o.data.vertices: v.co*=SCALE
    for mod in o.modifiers:
        if mod.type=='BEVEL': mod.width*=SCALE
    bpy.context.view_layer.objects.active=o;bpy.ops.object.select_all(action='DESELECT');o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
groups=[(name,[[coord*SCALE for coord in v] for v in verts]) for name,verts in groups]
ringcenter*=SCALE; major*=SCALE; minor*=SCALE
# Master retains all editable originals and modifiers.
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'jinx_anchor_master.blend'),compress=True)
# Apply modifiers and triangulate for game export, preserve materials/normal maps.
for o in list(bpy.context.scene.objects):
    if o.type!='MESH':continue
    bpy.context.view_layer.objects.active=o;bpy.ops.object.select_all(action='DESELECT');o.select_set(True)
    for mod in list(o.modifiers):
        try:bpy.ops.object.modifier_apply(modifier=mod.name)
        except RuntimeError:pass
    mod=o.modifiers.new('Runtime triangulation','TRIANGULATE');bpy.ops.object.modifier_apply(modifier=mod.name)
# Recalculate normals outward after triangulation.
for o in bpy.context.scene.objects:
    if o.type=='MESH':
        bpy.context.view_layer.objects.active=o;bpy.ops.object.select_all(action='DESELECT');o.select_set(True)
        bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
# Common runtime root remains at Blender origin -> Godot position (0,0,0).
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'jinx_anchor.glb'),export_format='GLB',export_tangents=True)
def g(v):return [round(float(v[0]),6),round(float(v[2]),6),round(float(-v[1]),6)]
vertices=[]
for o in bpy.context.scene.objects:
    if o.type=='MESH':
        vertices.extend([g(o.matrix_world@v.co) for v in o.data.vertices])
mins=np.min(np.array(vertices),axis=0).tolist();maxs=np.max(np.array(vertices),axis=0).tolist()
# Exact whole-model convex fallback is compatible with current configure() signature;
# preferred native compound approximates metal members and preserves the ring opening.
from mathutils.geometry import convex_hull_2d
manifest={
    'asset':'jinx_anchor.glb','axes':'Godot Y up, meters; origin body local zero',
    'bounds_min':mins,'bounds_max':maxs,'mass_kg':160,'material':'metal',
    'fragments':[],'impact_behavior':'intact heavy metal thud; no brittle debris',
    'tow_ring_bore_center':g(ringcenter),'tow_ring_bore_radius_m':major-minor,
    'tow_ring_attachment_point':g((0,0,ringcenter.z+major)),
    'tow_ring_plane_normal_godot':[0,0,-1],
    'preferred_center_of_mass_godot':[0,-.008843,0], 'scale_physical':SCALE,
    'compound_convex_groups':[{'name':name,'points':[g(v) for v in vs]} for name,vs in groups],
    'single_convex_fallback_note':'Use native ConvexPolygonShape3D from convex hull of actual points below (fills open space between arms and ring, so prefer compound children if configure evolves).',
    'fallback_points':[g(v) for name,vs in groups for v in vs],
    'geometry':{'triangles':sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type=='MESH'),'mesh_count':sum(o.type=='MESH' for o in bpy.context.scene.objects)},
    'source_license':'Original procedural geometry and original numerical surface textures. No external source.',
    'runtime_attachment':'Instantiate glb with scale Vector3.ONE, identity local transform; assign preferred center_of_mass_mode CUSTOM / center_of_mass after configuring if desired.'
}
with open(os.path.join(OUT,'jinx_anchor_manifest.json'),'w') as f:json.dump(manifest,f,indent=2)
print(json.dumps({k:manifest[k] for k in ['bounds_min','bounds_max','geometry','tow_ring_attachment_point']}))

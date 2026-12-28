import bpy,sys,bmesh,collections,json,pathlib
from mathutils import Vector
src,out=sys.argv[sys.argv.index('--')+1:];bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=src)
o=next(o for o in bpy.context.scene.objects if o.type=='MESH');v=[o.matrix_world@x.co for x in o.data.vertices];parent=list(range(len(v)));r={}
def root(i):
 while parent[i]!=i:parent[i]=parent[parent[i]];i=parent[i]
 return i
def union(a,b):
 a,b=root(a),root(b)
 if a!=b:parent[b]=a
for i,p in enumerate(v):
 k=tuple(round(x,5) for x in p)
 if k in r:union(i,r[k])
 else:r[k]=i
for e in o.data.edges:union(*e.vertices)
groups=collections.defaultdict(list)
for i in range(len(v)):groups[root(i)].append(i)
remove=[];kept=[];removed=[]
for inds in groups.values():
 lo=[min(v[i][k] for i in inds) for k in range(3)];hi=[max(v[i][k] for i in inds) for k in range(3)]
 cx=(lo[0]+hi[0])*.5
 # Main central curved roof, two richly carved inner pillars, center mask,
 # inner frieze and their original stone plinth/steps are retained. Only
 # complete annex pieces and original outer plinth blocks are removed.
 if abs(cx)>2.50:remove.extend(inds);removed.append([len(inds),lo,hi])
 else:kept.append([len(inds),lo,hi])
bm=bmesh.new();bm.from_mesh(o.data);bm.verts.ensure_lookup_table();bmesh.ops.delete(bm,geom=[bm.verts[i] for i in remove],context='VERTS');bm.to_mesh(o.data);bm.free()
o.name='Compact Central Bay Paifang'
bpy.context.view_layer.objects.active=o;o.select_set(True)
o.data.update()
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',use_selection=True,export_materials='EXPORT',export_animations=False,export_tangents=True,export_texcoords=True,export_normals=True)
with open(str(pathlib.Path(out).with_suffix('.json')),'w') as f:json.dump({'source_vertices':len(v),'kept_components':len(kept),'removed_components':len(removed),'kept_vertices':len(o.data.vertices),'removed_vertices':len(remove),'triangles':len(o.data.polygons),'original_uv_layers':[layer.name for layer in o.data.uv_layers],'bounds':[list(o.matrix_world@Vector(c)) for c in o.bound_box],'kept':kept,'removed':removed},f)

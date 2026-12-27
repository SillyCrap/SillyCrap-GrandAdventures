"""Exact offline fixture transform census, same source GLB/normalization as
the training capture; class bounds and interior samples for runtime mapping."""
import bpy,sys,numpy as np,json
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[-2]);out=Path(sys.argv[-1]);bpy.ops.wm.read_factory_settings(use_empty=True)
classes=[]
for k,(rel,pos,target) in enumerate([('assets/models/props/honey_jar.glb',(-.4,.1,0),1.05),('assets/models/kit/boulders.glb',(1.05,.48,0),1.7),('assets/models/kit/lantern_post.glb',(-1.15,.75,0),2.1)],1):
 before=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(p/rel));objs=[o for o in set(bpy.data.objects)-before if o.type=='MESH']
 acc=[o.matrix_world@Vector(v) for o in objs for v in o.bound_box];mn=Vector(tuple(min(c[i] for c in acc) for i in range(3)));mx=Vector(tuple(max(c[i] for c in acc) for i in range(3)))
 scale=target/max(mx-mn);center=Vector(((mn.x+mx.x)/2,(mn.y+mx.y)/2,mn.z))
 # Exact teacher coordinate normalisation, same as capture.py.
 verts=np.concatenate([np.array([tuple(Vector(pos)+scale*((o.matrix_world@v.co)-center)) for v in o.data.vertices]) for o in objs],axis=0)
 corners=np.array([tuple(Vector(pos)+scale*(a-center)) for a in acc])
 # Runtime raw import may have different per-mesh duplicates; bounds and
 # position samples are invariant to glTF importer vertex dedup.
 samples=verts[np.linspace(0,len(verts)-1,min(32,len(verts))).astype(int)].tolist()
 classes.append({'id':k,'path':rel,'bbox_min':corners.min(0).tolist(),'bbox_max':corners.max(0).tolist(),'samples':samples})
bpy.ops.mesh.primitive_plane_add(size=24);mesh=bpy.context.object.data
plane=[{'position':list(mesh.vertices[l.vertex_index].co),'uv':list(mesh.uv_layers.active.data[i].uv)} for i,l in enumerate(mesh.loops)]
out.write_text(json.dumps({'classes':classes,'plane_uv':plane},indent=2));print('fixture bounds',[(a['id'],a['bbox_min'],a['bbox_max']) for a in classes],plane)

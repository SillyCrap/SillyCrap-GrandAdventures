import bpy,numpy as np,hashlib,json,sys,pathlib
def digest(arr):return hashlib.sha256(arr.tobytes()).hexdigest()
def audit(path):
 bpy.ops.wm.open_mainfile(filepath=str(pathlib.Path(path).resolve()))
 o=next(o for o in bpy.context.scene.objects if o.type=="MESH");a=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
 m=o.data
 p=np.empty(len(m.vertices)*3,np.float32);m.vertices.foreach_get("co",p)
 edges=np.empty(len(m.edges)*2,np.int32);m.edges.foreach_get("vertices",edges)
 loops=np.empty(len(m.loops),np.int32);m.loops.foreach_get("vertex_index",loops)
 uv=np.empty(len(m.uv_layers.active.data)*2,np.float32);m.uv_layers.active.data.foreach_get("uv",uv)
 # Hash packed actual source image, and stable bone rest hierarchy.
 images={im.name:hashlib.sha256(bytes(im.packed_file.data)).hexdigest() for im in bpy.data.images if im.packed_file}
 bones={b.name:[b.parent.name if b.parent else "",list(b.head_local),list(b.tail_local),list(sum([list(row) for row in b.matrix_local],[]))] for b in a.data.bones}
 motions={}
 for ac in bpy.data.actions:
  motions[ac.name]=[(fc.data_path,fc.array_index,[(tuple(k.co),tuple(k.handle_left),tuple(k.handle_right),k.interpolation) for k in fc.keyframe_points]) for fc in ac.fcurves]
 # Record original normalized skin per vertex for exact edit count.
 w=[tuple((g.group,g.weight) for g in vert.groups) for vert in m.vertices]
 return {"verts":len(m.vertices),"faces":len(m.polygons),"positions":digest(p),"edges":digest(edges),"loops":digest(loops),"uv":digest(uv),"images":images,"bones":bones,"actions":motions},w
before,w0=audit("tarot_02_venom_coil_serpent_queen_editable.blend")
after,w1=audit("serpent-strike-fix/tarot_02_venom_coil_serpent_queen_editable.blend")
for key in before:
 assert before[key]==after[key],key
 print("EXACT",key, before[key] if key not in ["bones","actions"] else len(before[key]),flush=True)
def norm(w):return dict(w)
changed=[i for i,(a,b) in enumerate(zip(w0,w1)) if norm(a)!=norm(b)]
print("EXACT GEOMETRY AND ANIMATION; WEIGHT ROWS EDITED",len(changed))
open("serpent-strike-fix/preservation.json","w").write(json.dumps({k:v for k,v in before.items() if k not in ["bones","actions"]}|{"bone_count":len(before["bones"]),"motion_count":len(before["actions"]),"weight_rows_edited":len(changed)},indent=2))

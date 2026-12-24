import bpy,numpy as np,json,hashlib,os,sys
# Usage: blender -b -t 2 -P this.py -- SOURCE.blend OUTPUT_PREFIX radius inner iterations
src_path,p,radius_arg,inner_arg,iterations_arg=sys.argv[sys.argv.index('--')+1:]
radius=float(radius_arg);inner=float(inner_arg);iterations=int(iterations_arg)
from collections import defaultdict
bpy.ops.wm.open_mainfile(filepath=os.path.abspath(src_path))
obj=next(o for o in bpy.context.scene.objects if o.type=="MESH");arm=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
for tr in arm.animation_data.nla_tracks:tr.mute=True
arm.animation_data.action=None
N=len(obj.data.vertices);v=np.empty((N,3),np.float32);obj.data.vertices.foreach_get("co",v.ravel())
e=np.empty((len(obj.data.edges),2),np.int32);obj.data.edges.foreach_get("vertices",e.ravel())
base=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);good=base>.002
names=[b.name for b in obj.vertex_groups]; idx={n:i for i,n in enumerate(names)}
w=np.zeros((N,len(names)),np.float32)
for vertex in obj.data.vertices:
 for g in vertex.groups:w[vertex.index,g.group]=g.weight
def measure():
 results=[]
 for clip in ["Idle","Venomous_Gaze_Preview","Toxic_Serpent_Strike_Preview"]:
  arm.animation_data.action=bpy.data.actions[clip]
  for f in [int(arm.animation_data.action.frame_range[1]/2),int(arm.animation_data.action.frame_range[1]/3)]:
   bpy.context.scene.frame_set(f);bpy.context.view_layer.update();ev=obj.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ev.to_mesh();p=np.empty_like(v);m.vertices.foreach_get("co",p.ravel());ev.to_mesh_clear()
   q=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1)/np.maximum(base,1e-8)
   bad=np.where((q>1.6)&good)[0]
   results.append({"clip":clip,"frame":f,"p99":float(np.quantile(q[good],.99)),"above_1_6":len(bad),"max":float(q[good].max()),"bad_edges":bad.tolist()})
 return results
before=measure()
# Geodesic envelope around actual severe edges. This patch follows the welded
# surface rather than bounding boxes, so no neighboring crossed hands are touched.
import heapq
severe=np.unique(np.concatenate([np.array(r["bad_edges"],dtype=np.int32) for r in before]))
seeds=np.unique(e[severe].ravel())
adj=defaultdict(list)
for j,(va,vb) in enumerate(e):
 adj[int(va)].append((int(vb),float(base[j])))
 adj[int(vb)].append((int(va),float(base[j])))
dist=np.full(N,np.inf,np.float32)
heap=[]
for seed in seeds:dist[seed]=0;heapq.heappush(heap,(0.0,int(seed)))

while heap:
 cost,at=heapq.heappop(heap)
 if cost>dist[at]+1e-7 or cost>radius:continue
 for nxt,d in adj[at]:
  c=cost+d
  if c<=radius and c<dist[nxt]:
   dist[nxt]=c;heapq.heappush(heap,(c,nxt))
def smooth(a,b,t):
 q=np.clip((t-a)/(b-a),0,1);return q*q*(3-2*q)
alpha=(1-smooth(inner,radius,dist))
local=np.flatnonzero(alpha>.001)
print("geodesic region",len(local),flush=True)
# Preserve exact boundary, harmonically smooth all local weights using
# inverse-length weighted edges; the original weights are a weak anchor.
nw=w.copy()
src=np.concatenate([e[:,0],e[:,1]]);dst=np.concatenate([e[:,1],e[:,0]])
ew=np.tile(1/np.maximum(.003,base),2)
D=np.bincount(dst,weights=ew,minlength=N)
for k in range(iterations):
 out=np.empty_like(nw)
 for j in range(len(names)):
  av=np.bincount(dst,weights=ew*nw[src,j],minlength=N)/np.maximum(D,1e-9)
  out[:,j]=np.where(D>0,av,nw[:,j])
 nw=w*(1-alpha[:,None])+(nw*.22+out*.78)*alpha[:,None]
nw/=np.maximum(nw.sum(1,keepdims=True),1e-8)
i=np.argpartition(nw,-8,axis=1)[:,-8:]; ww=np.take_along_axis(nw,i,1);ww/=np.maximum(ww.sum(1,keepdims=True),1e-8)
# Original untouched vertex data is never rewritten.
for vi in local:
 for g in list(obj.data.vertices[int(vi)].groups):obj.vertex_groups[g.group].remove([int(vi)])
 for j,s in zip(i[vi],ww[vi]):
  if s>.00001:obj.vertex_groups[int(j)].add([int(vi)],float(s),"REPLACE")
after=measure()
for old,new in zip(before,after):
 print(old["clip"],old["frame"],old["above_1_6"],"->",new["above_1_6"],old["max"],"->",new["max"],"new severe",len(set(new["bad_edges"])-set(old["bad_edges"])),flush=True)
print("rows",len(local),flush=True)
# Save candidate separately, preserve original editable source.
arm.animation_data.action=None
for b in arm.pose.bones:b.rotation_euler=(0,0,0)
bpy.context.scene.frame_set(1)
for tr in arm.animation_data.nla_tracks:tr.mute=False
bpy.ops.object.select_all(action="DESELECT");arm.select_set(True);obj.select_set(True);bpy.context.view_layer.objects.active=arm
os.makedirs(os.path.dirname(os.path.abspath(p)),exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(p+"_editable.blend"),compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(p+".glb"),export_format="GLB",use_selection=True,export_yup=True,export_extras=True,export_animation_mode="ACTIONS",export_animations=True,export_all_influences=True,export_materials="EXPORT",export_image_format="AUTO")
for result in before+after:result.pop("bad_edges")
open(p+"_metrics.json","w").write(json.dumps({"edited_rows":len(local),"before":before,"after":after,"rest_position_sha256":hashlib.sha256(v.tobytes()).hexdigest(),"edge_sha256":hashlib.sha256(e.tobytes()).hexdigest()},indent=2))

extends SceneTree
const CLOTH = preload("res://larry_scarf_cloth.gd")
class FixtureActor extends Node3D:
 var death_rig = null
func _initialize(): call_deferred("run")
func vec(v:Vector3)->Array:
 return [v.x,v.y,v.z]
func vecs(a:PackedVector3Array)->Array:
 var result:Array=[]
 for v:Vector3 in a:result.append(vec(v))
 return result
func trans(t:Transform3D)->Array:
 return [vec(t.basis.x),vec(t.basis.y),vec(t.basis.z),vec(t.origin)]
func run():
 var args:=OS.get_cmdline_user_args()
 var output:=args[1]
 var doc:=GLTFDocument.new()
 var state:=GLTFState.new()
 assert(doc.append_from_file(args[0],state)==OK)
 var actor:=FixtureActor.new()
 var model:=doc.generate_scene(state) as Node3D
 actor.add_child(model);root.add_child(actor)
 var rig:=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var player:=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var scarf:=model.find_child("LarryDetachedScarf",true,false) as MeshInstance3D
 assert(scarf!=null and scarf.mesh is ArrayMesh)
 var before:=scarf.mesh as ArrayMesh
 var sim:=CLOTH.attach(scarf,actor,rig)
 assert(sim!=null and sim._mesh!=null)
 sim.set_physics_process(false);player.active=false
 var arr:=before.surface_get_arrays(0)
 var after:Array=sim._mesh.surface_get_arrays(0)
 var uv:Array=[]
 for t in arr[Mesh.ARRAY_TEX_UV]:uv.append([t.x,t.y])
 var meta={"source_sha256":FileAccess.get_sha256(args[0]),"asset_scale":sim._asset_scale,"cage_rest":vecs(sim._cage_rest),"rest_vertices":vecs(arr[Mesh.ARRAY_VERTEX]),"uv":uv,"indices":Array(arr[Mesh.ARRAY_INDEX]),"bone_ids":Array(after[Mesh.ARRAY_BONES]),"weights":Array(after[Mesh.ARRAY_WEIGHTS]),"edges":Array(sim._edges),"edge_rest_lengths":Array(sim._lengths),"cage_weight":Array(sim._weight),"source_local_transform":trans(scarf.transform),"transport_bind_rest":[],"recordings":[]}
 for i in sim._transport.get_bone_count():meta.transport_bind_rest.append(trans(sim._transport.get_bone_rest(i)))
 assert(sim._point_count==arr[Mesh.ARRAY_VERTEX].size())
 assert(arr[Mesh.ARRAY_TEX_UV]==after[Mesh.ARRAY_TEX_UV] and arr[Mesh.ARRAY_INDEX]==after[Mesh.ARRAY_INDEX])
 var overall_peak:=0.0
 var overall_strain:=0.0
 for take in 3:
  var rows:Array=[]
  actor.position=Vector3.ZERO;actor.rotation=Vector3.ZERO
  # Each take genuine animation stream; a distinct motion trajectory is
  # withheld for future simulation training. No network prediction here.
  var action: StringName = &"idle" if take==0 else &"walk"
  assert(player.has_animation(action))
  var length:=player.get_animation(action).length
  player.active=true; player.play(action);player.seek(0,true);player.advance(0);player.active=false
  rig.force_update_all_bone_transforms();sim.reset_cloth()
  for tick in 180:
   var t:=float(tick)/60.
   var phase:=fmod(t*(0.85 if take==2 else 1.),length)
   player.active=true;player.seek(phase,true);player.advance(0);player.active=false
   rig.force_update_all_bone_transforms()
   actor.position=Vector3(.07*sin(t*4.7+take*.5),.025*absf(sin(t*5.1)), -((.4 if take==0 else .88)*t+.05*cos(t*3.)))
   actor.rotation.y=.16*sin(t*(3.7 if take==2 else 2.7)+take*.6)
   var before_current:PackedVector3Array=sim._current.duplicate();var previous:PackedVector3Array=sim._previous.duplicate()
   sim._physics_process(1./60.)
   sim._transport.force_update_all_bone_transforms()
   var xforms:Array=[]
   for i in sim._transport.get_bone_count():xforms.append(trans(sim._transport.get_bone_global_pose(i)))
   rows.append({"tick":tick,"time":t,"action":String(action),"phase":phase/length,"actor_transform":trans(actor.global_transform),"source_transform":trans(scarf.global_transform),"neck_pose":trans(rig.get_bone_global_pose(rig.find_bone("neck"))),"chest_pose":trans(rig.get_bone_global_pose(rig.find_bone("chest"))),"input_current":vecs(before_current),"input_previous":vecs(previous),"targets":vecs(sim._targets),"output_current":vecs(sim._current),"transport_pose":xforms})
   for i in sim.COUNT:overall_peak=maxf(overall_peak,sim._current[i].distance_to(sim._targets[i]))
   for i in sim._lengths.size():
    if sim._stretch[i]>.8:overall_strain=maxf(overall_strain,sim._current[sim._edges[i*2]].distance_to(sim._current[sim._edges[i*2+1]])/sim._lengths[i])
  meta.recordings.append({"take":take,"heldout":take==2,"records":rows})
 print("Native cloth real solver 3 actual idle/walk sequences, 540 simulation frames, 42 cage particles, vertices=",sim._point_count," peak_motion=",overall_peak," max_structural_strain=",overall_strain)
 assert(overall_peak>.01 and overall_strain<1.4)
 meta["peak_displacement"]=overall_peak;meta["max_structural_strain"]=overall_strain
 var f:=FileAccess.open(output,FileAccess.WRITE);assert(f!=null);f.store_string(JSON.stringify(meta));f.close()
 actor.free();quit()

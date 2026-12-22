extends SceneTree
## Actual coliseum collider/terrain and lazy scenic spectator rigs.
## Observe near and far local-player wake, true skeletal cheering and official dialogue.
const P:=preload("res://scripts/pit_coliseum_plan.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var high=load("res://scripts/high_mountain.gd").new()
 high.name="HighMountain";root.add_child(high)
 high.w=int((high.X1-high.X0)/4.)+1;high.d=int((high.Z1-high.Z0)/4.)+1
 high.heights.resize(high.w*high.d)
 const X0:=-212.;const X1:=-108.;const Z0:=-696.;const Z1:=-520.
 var cols:=int((X1-X0)/4.)+1;var rows:=int((Z1-Z0)/4.)+1
 var heights:=PackedFloat32Array();heights.resize(cols*rows)
 for j in rows:
  for i in cols:
   var x:=X0+i*4.;var z:=Z0+j*4.;var y:float=high.height_at(x,z)
   high.heights[int((z-high.Z0)/4.)*high.w+int((x-high.X0)/4.)]=y
   heights[j*cols+i]=y
 var floor_:=StaticBody3D.new();floor_.name="Ground";high.add_child(floor_)
 var hm:=HeightMapShape3D.new();hm.map_width=cols;hm.map_depth=rows;hm.map_data=heights
 var cs:=CollisionShape3D.new();cs.shape=hm;cs.scale=Vector3(4.,1.,4.);floor_.add_child(cs)
 floor_.position=Vector3((X0+X1)*.5,0,(Z0+Z1)*.5)
 var arena=load("res://scripts/pit_coliseum.gd").new().build(high);high.add_child(arena)
 var bowl=load("res://scripts/props/checkpoint_hitbox.gd").new()
 high.add_child(bowl);bowl.position=Vector3(P.FIRE.x,high.land_face_y(P.FIRE.x,P.FIRE.z)+.015,P.FIRE.z)
 for i in 8:await physics_frame

 arena.set_physics_process(false) # isolate scenic audience, no fake combat input
 var host:=FakeHost.new();root.add_child(host);host.add_to_group("stiffles_graphics_host")
 var p:=Node3D.new();root.add_child(p);p.position=Vector3.ZERO
 var slot:=FakeSlot.new();slot.pet=p;host.players=[slot]
 var fans=arena.get_node("HoneyPitSpectators")
 for i in 40:await process_frame
 var failed:bool=fans.awake_count!=0 or not fans.cast.is_empty()
 print("PIT AUDIENCE distant wake=",fans.awake_count)
 p.position=P.CENTER
 for i in 100:await process_frame
 var count:int=fans.awake_count
 if count<13:failed=true
 print("PIT AUDIENCE seated cast=",fans.cast.size()," awake=",count)
 var data:Array=[]
 for entry in fans.cast:
  if not is_instance_valid(entry.node) or entry.node.find_children("*","Skeleton3D",true,false).is_empty():continue
  var sk:Skeleton3D=entry.node.find_children("*","Skeleton3D",true,false)[0]
  data.append({"sk":sk,"ap":entry.clip,"old":pose(sk),"motion":0,"cheer":0,"node":entry.node})
 arena.active_bout=true
 for i in 640:
  await process_frame
  if i%8!=0:continue
  for d in data:
   var next:=pose(d.sk);var amount:=0.
   for j in next.size():amount=maxf(amount,d.old[j].angle_to(next[j]))
   if amount>.025:
    d.motion+=1
    if d.ap.current_animation=="fidget":d.cheer+=1
   d.old=next
 for d in data:
  print("PIT AUDIENCE ",d.node.name," ",d.node.get_meta("spectator_species")," skeletal samples=",d.motion," cheers=",d.cheer)
  if d.motion<8 or d.cheer<3 or d.ap.get_animation("idle").loop_mode!=Animation.LOOP_LINEAR or not d.node.find_children("*","CollisionObject3D",true,false).is_empty():failed=true
 if data.size()!=fans.cast.size() or fans.gestures<=data.size() or not is_instance_valid(fans.announcer_speech) or fans.announcer_speech.revision<1 or not fans.announcer.find_children("*","CollisionObject3D",true,false).is_empty():failed=true
 print("PIT AUDIENCE real gestures=",fans.gestures," official speech=",fans.announcer_speech.text)
 arena.active_bout=false
 p.position=Vector3.ZERO
 for i in 60:await process_frame
 var paused:bool=fans.awake_count==0
 for d in data:
  if d.ap.active or d.node.visible:paused=false
 print("PIT AUDIENCE distant animations paused=",paused)
 if not paused:failed=true
 for i in 800:await process_frame
 var released:bool=fans.cast.all(func(entry):return not is_instance_valid(entry.node)) and not is_instance_valid(fans.announcer)
 print("PIT AUDIENCE distant rigs released=",released)
 high.queue_free();await process_frame
 quit(1 if failed or not released else 0)
func pose(sk:Skeleton3D)->Array:
 var out:Array=[]
 for i in sk.get_bone_count():out.append(sk.get_bone_pose_rotation(i))
 return out
class FakeHost extends Node:
 var players:Array=[]
class FakeSlot extends RefCounted:
 var remote:=false
 var leaving:=false
 var pet:Node3D
